class_name LevelMap
extends Node2D

const STATIC_TILE_SCENE: PackedScene = preload("res://scene/static.tscn")
const MARIO_SCENE: PackedScene = preload("res://scene/player/mario.tscn")
const FLAGPOLE_SCENE: PackedScene = preload("res://scene/map/flagpole.tscn")
const BG_SCENE: PackedScene = preload("res://scene/map/bg.tscn")
const CASTLE_SCENE: PackedScene = preload("res://scene/map/castle.tscn")
const FIREWORK_SCENE: PackedScene = preload("res://scene/fx/firework.tscn")
const LEVEL_CLEAR_SCENE: PackedScene = preload("res://scene/ui/level_clear.tscn")
const WELCOME_SCENE_PATH: String = "res://scene/ui/welcome.tscn"
## 图块类型 → 专用场景；未列出的类型走 static.tscn 占位外观
const SUPPORTED_TILE_SCENES: Dictionary[String, PackedScene] = {
	"brick": preload("res://scene/map/brick.tscn"),
	"box": preload("res://scene/map/box.tscn"),
	"pipe": STATIC_TILE_SCENE,
	"collision": STATIC_TILE_SCENE,
}

@export_file("*.json") var levelPath: String = "res://level/1-1.json"

@onready var tileContainer: Node2D = $Tiles
@onready var cameraFollow: CameraFollow = $Camera2D

var mario: Mario = null
var levelWidth: float = 0.0
var flagX: float = 0.0
var flagImage: Polygon2D = null
var hasFlagTile: bool = false
var hasCastleTile: bool = false
var castleTileX: int = 0
## 关底城堡（castleFlag 标记格生成，升旗与烟花都挂在它上面）
var castle: Castle = null
## 待生成敌人（进相机范围才实例化，DESIGN.md §5.3）
var enemySpawns: Array[Dictionary] = []
## 已生成敌人，用于出屏回收
var activeEnemies: Array[Enemy] = []


func _ready() -> void:
	Game.levelFinished.connect(onLevelFinished)
	Game.respawnRequested.connect(onRespawnRequested)
	Game.gameOver.connect(onGameOver)
	loadLevel(levelPath)


func loadLevel(filePath: String) -> bool:
	Game.levelFinishLatched = false
	if not FileAccess.file_exists(filePath):
		var missingReason: String = "Level file does not exist"
		push_error("%s: %s" % [missingReason, filePath])
		Game.levelLoadFailed.emit(filePath, missingReason)
		return false

	var file: FileAccess = FileAccess.open(filePath, FileAccess.READ)
	if file == null:
		var openReason: String = "Could not open level file (error %d)" % FileAccess.get_open_error()
		push_error("%s: %s" % [openReason, filePath])
		Game.levelLoadFailed.emit(filePath, openReason)
		return false

	var parser: JSON = JSON.new()
	var parseResult: Error = parser.parse(file.get_as_text())
	if parseResult != OK:
		var parseReason: String = "JSON parse error at line %d: %s" % [
			parser.get_error_line(),
			parser.get_error_message()
		]
		push_error("%s: %s" % [parseReason, filePath])
		Game.levelLoadFailed.emit(filePath, parseReason)
		return false

	var levelData: Variant = parser.data
	if not levelData is Dictionary:
		var rootReason: String = "Level JSON root must be an object"
		push_error("%s: %s" % [rootReason, filePath])
		Game.levelLoadFailed.emit(filePath, rootReason)
		return false

	var tileDataValue: Variant = levelData.get("data", null)
	var spawnValue: Variant = levelData.get("marioPos", null)
	if not tileDataValue is Array or not spawnValue is Dictionary:
		var schemaReason: String = "Level must contain a data array and marioPos object"
		push_error("%s: %s" % [schemaReason, filePath])
		Game.levelLoadFailed.emit(filePath, schemaReason)
		return false

	var tileDataArray: Array = tileDataValue
	var spawnData: Dictionary = spawnValue
	var maxTileX: int = 0
	var skippedTypes: Dictionary = {}
	var flagTileX: int = 0
	var flagTileY: int = 13
	hasFlagTile = false
	hasCastleTile = false
	enemySpawns.clear()
	activeEnemies.clear()
	for tileValue: Variant in tileDataArray:
		if not tileValue is Dictionary:
			continue
		var tileData: Dictionary = tileValue
		var tileX: int = int(tileData.get("x", 0))
		maxTileX = maxi(maxTileX, tileX)
		var tileType: String = str(tileData.get("type", ""))
		if tileType == "flag":
			hasFlagTile = true
			flagTileX = tileX
			flagTileY = int(tileData.get("y", 13))
			continue
		if tileType == "castleFlag":
			hasCastleTile = true
			castleTileX = tileX
			continue
		if tileType == "bg":
			addBackground(tileData)
			continue
		if GameType.ENEMY_SPAWN_SCENES.has(tileType):
			enemySpawns.append(makeEnemySpawn(tileType, tileData))
			continue
		if not SUPPORTED_TILE_SCENES.has(tileType):
			skippedTypes[tileType] = int(skippedTypes.get(tileType, 0)) + 1
			continue

		var tile: StaticTile = SUPPORTED_TILE_SCENES[tileType].instantiate() as StaticTile
		tileContainer.add_child(tile)
		tile.configure(tileData)

	var spawnTileX: int = int(spawnData.get("x", 2))
	var mapWidthTiles: int = maxi(int(levelData.get("mapSize", 0)), maxTileX + 1)
	mapWidthTiles = maxi(mapWidthTiles, spawnTileX + 1)
	levelWidth = float(maxi(mapWidthTiles, 1) * GameType.BLOCK_SIZE)
	var spawnX: float = (float(spawnTileX) + 0.5) * GameType.BLOCK_SIZE
	var spawnY: float = (float(spawnData.get("y", 12)) + 0.5) * GameType.BLOCK_SIZE
	mario = MARIO_SCENE.instantiate() as Mario
	mario.position = Vector2(spawnX, spawnY)
	add_child(mario)
	cameraFollow.configure(mario, levelWidth)
	mario.cameraFollow = cameraFollow

	if hasFlagTile:
		setupFlagpole(flagTileX, flagTileY, mario)
	if hasCastleTile:
		setupCastle()

	if not skippedTypes.is_empty():
		print("Skipped unsupported map tile types: ", skippedTypes)
	var worldName: String = str(levelData.get("mapName", filePath.get_file().get_basename()))
	Game.worldName = worldName
	Game.levelLoaded.emit(worldName)
	Game.startLevel(float(levelData.get("time", 400)))
	startLevelBgm(str(levelData.get("music", "overworld")))
	return true


## 背景装饰：纯渲染节点，挂在图块容器下（z_index 已在场景里设为 -10）
func addBackground(tileData: Dictionary) -> void:
	var background: Bg = BG_SCENE.instantiate() as Bg
	tileContainer.add_child(background)
	background.configure(tileData)


## 城堡：标记格中心对齐、底边贴地表线（当前只做地上关卡）
func setupCastle() -> void:
	castle = CASTLE_SCENE.instantiate() as Castle
	castle.position = Vector2((float(castleTileX) + 0.5) * GameType.BLOCK_SIZE, 13.0 * GameType.BLOCK_SIZE)
	add_child(castle)


## 关卡 BGM：记录逻辑名供星星无敌结束后切回，并重置低时间加速状态
func startLevelBgm(musicName: String) -> void:
	Game.levelBgmName = musicName if SoundUtil.BGM_STREAMS.has(musicName) else "overworld"
	SoundUtil.setLowTime(false)
	SoundUtil.playBgm(Game.levelBgmName)


## 旗杆布置：标记格 → 杆位置与触发参数（mari0 game.lua flagx = x-1）
func setupFlagpole(tileX: int, markerY: int, flagMario: Mario) -> void:
	# mari0 惯例：flag 标记在杆顶格；杆底锚定在本列地面行（markerY + 杆高 = 地面）
	var surfaceY: float = 13.0 * GameType.BLOCK_SIZE  # 地表线（行 13 顶面），当前仅地上关卡有旗杆
	var poleCenterX: float = (float(tileX) + 0.5) * GameType.BLOCK_SIZE
	var poleX: float = poleCenterX + GameType.FLAG_POLE_X_OFFSET
	var flagpole: Node2D = FLAGPOLE_SCENE.instantiate()
	flagpole.position = Vector2(poleX, surfaceY)
	add_child(flagpole)
	flagImage = flagpole.get_node("flag_image") as Polygon2D
	flagX = poleCenterX
	flagMario.flagX = poleX
	flagMario.flagImage = flagImage
	# 顶端安全区：杆顶 + 16px 内不触发（mari0 y > 2.2 tile）
	flagMario.flagTouchMinY = surfaceY - GameType.FLAG_POLE_HEIGHT + 16.0
	flagMario.flagPoleTopY = flagImage.global_position.y
	# 落点基线：杆底地面顶面 + 2px（mari0 68/16 tile 终点）
	flagMario.flagBottomY = surfaceY + 2.0


## 关底收尾：镜头移到城堡 → 升旗 → 按数量放烟花 → 通关结算画面（mari0 castleflagmove / firework 段）
func onLevelFinished() -> void:
	SoundUtil.playSfx("levelEnd")
	focusCastle()
	var flagTime: float = 0.0
	if castle != null:
		flagTime = castle.raiseFlag()
	await get_tree().create_timer(maxf(flagTime, 0.2)).timeout
	for i: int in range(Game.fireworkCount):
		spawnFirework(i)
		await get_tree().create_timer(GameType.FIREWORK_DELAY).timeout
	await get_tree().create_timer(GameType.FIREWORK_END_TIME).timeout
	showLevelClear()


## 收尾镜头：画面移到城堡（相机仍锁定，不再跟随玩家）
func focusCastle() -> void:
	if castle == null:
		return
	cameraFollow.focusOn(castle.position.x)


func spawnFirework(index: int) -> void:
	var firework: Firework = FIREWORK_SCENE.instantiate() as Firework
	firework.scoreIndex = index
	var origin: Vector2 = Vector2(levelWidth - 96.0, 300.0)
	if castle != null:
		origin = castle.global_position
	firework.position = origin + Vector2(0, -150.0)
	add_child(firework)
	firework.launch()


## 通关结算画面（接下一关留给 MS-8）
func showLevelClear() -> void:
	add_child(LEVEL_CLEAR_SCENE.instantiate())


## 死亡后重开本关（MS-2 接入死亡触发点；整场重载保证图块/敌人/计时一致复位）
func onRespawnRequested() -> void:
	get_tree().reload_current_scene.call_deferred()


func onGameOver() -> void:
	SoundUtil.playSfx("gameOver")
	SoundUtil.stopBgm()
	get_tree().change_scene_to_file(WELCOME_SCENE_PATH)


## 敌人出场记录：位置取图块中心，朝向沿用旧版 dir 字段
func makeEnemySpawn(enemyType: String, tileData: Dictionary) -> Dictionary:
	var spawnX: float = (float(tileData.get("x", 0)) + 0.5) * GameType.BLOCK_SIZE
	var spawnY: float = (float(tileData.get("y", 0)) + 0.5) * GameType.BLOCK_SIZE
	return {
		"scene": GameType.ENEMY_SPAWN_SCENES[enemyType],
		"position": Vector2(spawnX, spawnY),
		"dir": -1 if str(tileData.get("dir", "left")) == "left" else 1,
	}


## 进/出相机范围的敌人生成与回收（DESIGN.md §5.3）
func updateEnemySpawns() -> void:
	var activateX: float = cameraFollow.getViewRightEdge() + GameType.ENEMY_SPAWN_AHEAD_DISTANCE
	for i: int in range(enemySpawns.size() - 1, -1, -1):
		var spawn: Dictionary = enemySpawns[i]
		if (spawn["position"] as Vector2).x > activateX:
			continue
		spawnEnemy(spawn)
		enemySpawns.remove_at(i)

	var despawnX: float = cameraFollow.getViewLeftEdge() - GameType.ENEMY_DESPAWN_BEHIND_DISTANCE
	for i: int in range(activeEnemies.size() - 1, -1, -1):
		var enemy: Enemy = activeEnemies[i]
		if (
				not is_instance_valid(enemy)
				or enemy.position.x < despawnX
				or enemy.position.y > GameType.LEVEL_FLOOR_Y
		):
			activeEnemies.remove_at(i)


func spawnEnemy(spawn: Dictionary) -> void:
	var enemy: Enemy = (spawn["scene"] as PackedScene).instantiate() as Enemy
	enemy.spawnPosition = spawn["position"]
	enemy.spawnDir = int(spawn["dir"])
	add_child(enemy)
	activeEnemies.append(enemy)


func _physics_process(_delta: float) -> void:
	updateEnemySpawns()
