class_name Mario
extends "res://script/object.gd"

const FIREBALL_SCENE: PackedScene = preload("res://scene/fx/fireball.tscn")
const FIREBALL_SPAWN_OFFSET: float = 14.0
const BODY_HALF_WIDTH: float = 11.0
const ACTION_LEFT: StringName = &"left"
const ACTION_RIGHT: StringName = &"right"
const ACTION_UP: StringName = &"up"
const ACTION_DOWN: StringName = &"down"
const ACTION_JUMP: StringName = &"jump"
const ACTION_RUN: StringName = &"action"
const CEILING_NORMAL_MIN_Y: float = 0.7        # 顶到天花板时被向下推出，法线朝下（DESIGN.md §2.5）
const BUMP_EDGE_TOLERANCE: float = 3.0         # 水平重叠不足 3px 视为擦边（DESIGN.md §2.5）
const BUMP_FALL_SPEED: float = 1.0             # 顶撞后转为微小下落（旧版 yVel = 1）
const HURT_INVINCIBLE_TIME: float = 0.3        # 受伤无敌帧（旧 mario1.gd:30 hurtInvincibleEndime=300ms）
const HURT_BLINK_INTERVAL: float = 0.05        # 无敌期间可见性交替节奏

@export var playerId: int = 1
## 三型身体碰撞体与两套帧集（在场景 Inspector 里赋值，DESIGN.md §2.3）
@export var shapeSmall: RectangleShape2D = null
@export var shapeBig: RectangleShape2D = null
@export var shapeCrouch: RectangleShape2D = null
@export var framesSmall: SpriteFrames = null
@export var framesBig: SpriteFrames = null

@onready var stateMachine: StateMachine = $StateMachine
@onready var ani: AnimatedSprite2D = $ani
@onready var bodyShape: CollisionShape2D = $shape
@onready var bodyArea: Area2D = $body_area
@onready var bodyAreaShape: CollisionShape2D = $body_area/body_shape

var cameraFollow: CameraFollow = null
var facingRight: bool = true
var wasOnFloor: bool = false
var isBig: bool = false
var isCrouching: bool = false
var isFire: bool = false
var costume: GameType.Costume = GameType.Costume.Normal
## 旗杆参数（由 level_map.setupFlagpole 注入，见 DESIGN 旗杆流程）
var flagX: float = 0.0
var flagTouchMinY: float = 0.0
var flagPoleTopY: float = 0.0
var flagSlideDistance: float = 0.0
var flagBottomY: float = 0.0
var flagFinished: bool = false
## 非受控表演期间关闭输入/移动（不用 set_physics_process，它会级联关掉 StateMachine 子节点）
var controlEnabled: bool = true
## 旗面节点（level_map 注入，滑杆阶段与身体同步下降）
var flagImage: Polygon2D = null
## 旗杆走开阶段的停顿倒计时（FlagWalk 状态使用）
var pauseTimer: float = 0.0
## 死亡流程标记：isDying 防重复进入，deathHandled 保证只扣一次命
var isDying: bool = false
var deathHandled: bool = false
## 受伤无敌帧剩余时间与闪烁累计器
var hurtInvincibleTime: float = 0.0
var hurtBlinkAccum: float = 0.0
## 星星无敌：剩余时间、配色闪烁计时与当前配色序号
var invincibleTime: float = 0.0
var starFlashAccum: float = 0.0
var starPaletteIndex: int = 0
var starActive: bool = false
## 火球发射冷却
var shootCooldown: float = 0.0


func _ready() -> void:
	type = "mario"
	add_to_group("mario")
	ani.flip_h = not facingRight
	# 材质是场景子资源，多实例共享，复制后各自持有调色板参数
	ani.material = (ani.material as ShaderMaterial).duplicate()
	applyPaletteSource()
	bodyArea.body_entered.connect(onBodyAreaEntered)
	Game.timeUp.connect(onTimeUp)


func updateGroundMovement(delta: float) -> void:
	if not controlEnabled:
		return
	var direction: float = getMoveAxis()
	if direction != 0.0:
		_set_facing_direction(direction)
		var running: bool = isRunHeld()
		var acceleration: float = (
			GameType.MARIO_RUN_ACCELERATION
			if running
			else GameType.MARIO_ACCELERATION
		)
		var maxSpeed: float = (
			GameType.MARIO_RUN_MAX_SPEED
			if running
			else GameType.MARIO_WALK_MAX_SPEED
		)
		if velocity.x * direction < 0.0:
			velocity.x = move_toward(
				velocity.x,
				0.0,
				GameType.MARIO_SLIDE_FRICTION * delta
			)
		else:
			velocity.x = move_toward(velocity.x, direction * maxSpeed, acceleration * delta)
	else:
		velocity.x = move_toward(
			velocity.x,
			0.0,
			GameType.MARIO_SLIDE_FRICTION * delta
		)

	move_and_slide()
	applyHorizontalLimits()


func updateAirMovement(delta: float) -> void:
	if not controlEnabled:
		return
	var direction: float = getMoveAxis()
	if direction != 0.0:
		_set_facing_direction(direction)
		var running: bool = isRunHeld()
		var acceleration: float = (
			GameType.MARIO_RUN_ACCELERATION
			if running
			else GameType.MARIO_ACCELERATION
		)
		var maxSpeed: float = (
			GameType.MARIO_RUN_MAX_SPEED
			if running
			else GameType.MARIO_WALK_MAX_SPEED
		)
		velocity.x = move_toward(velocity.x, direction * maxSpeed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, GameType.MARIO_ACCELERATION * delta)

	var gravity: float = GameType.MARIO_GRAVITY
	if velocity.y < 0.0 and isJumpHeld():
		gravity = GameType.MARIO_JUMP_GRAVITY
	velocity.y = minf(
		velocity.y + gravity * delta,
		GameType.MARIO_MAX_FALL_SPEED
	)
	var rising: bool = velocity.y < 0.0
	move_and_slide()
	if rising:
		tryBumpCeiling()
	applyHorizontalLimits()


func startJump() -> void:
	velocity.y = -GameType.MARIO_JUMP_SPEED
	SoundUtil.playSfx("jump")
	Game.marioJumped.emit()


## 星星无敌：计时期间配色闪烁、触敌反杀、免疫伤害（旧 invincibleEndime=720 帧）
func startInvincible(duration: float) -> void:
	invincibleTime = duration
	starActive = true
	starFlashAccum = 0.0
	starPaletteIndex = 0
	SoundUtil.playBgm("star")
	applyStarPalette()


func updateInvincibility(delta: float) -> void:
	if not starActive:
		return
	invincibleTime = maxf(invincibleTime - delta, 0.0)
	if invincibleTime > 0.0:
		starFlashAccum += delta
		if starFlashAccum >= GameType.STAR_FLASH_INTERVAL:
			starFlashAccum = 0.0
			starPaletteIndex = (starPaletteIndex + 1) % GameType.STAR_PALETTES.size()
			applyStarPalette()
		return

	starActive = false
	applyPalette()
	SoundUtil.playBgm(Game.levelBgmName)


func applyStarPalette() -> void:
	var paletteMaterial := ani.material as ShaderMaterial
	if paletteMaterial == null:
		return
	paletteMaterial.set_shader_parameter("target_colors", GameType.STAR_PALETTES[starPaletteIndex])


## 发射火球：火焰形态、冷却 0.2s、同屏最多 2 发（旧 mario1.gd:1451 shootFireball）
func shootFireball() -> void:
	if not isFire or not controlEnabled or shootCooldown > 0.0:
		return
	if get_tree().get_nodes_in_group("fireball").size() >= GameType.FIREBALL_MAX_ALIVE:
		return
	shootCooldown = GameType.FIREBALL_SHOOT_COOLDOWN
	var fireball: Fireball = FIREBALL_SCENE.instantiate() as Fireball
	fireball.position = position + Vector2(FIREBALL_SPAWN_OFFSET * (1 if facingRight else -1), -4.0)
	fireball.dir = 1 if facingRight else -1
	get_parent().add_child(fireball)
	SoundUtil.playSfx("fireball")


## 受伤（MS-3 敌人接触调用）：大形态变小并开启无敌帧，小形态直接死亡（DESIGN.md §2.6 / §3.3）
func hurt() -> void:
	if isDying or hurtInvincibleTime > 0.0 or starActive:
		return
	if isBig:
		setBigMode(false)
		if isFire:
			setCostume(GameType.Costume.Normal)
		# 蹲姿中受伤要退回站立，否则会以小形态卡在 Crouch 状态
		if stateMachine.currentName() == &"Crouch":
			stateMachine.transitionTo(&"Stand")
		hurtInvincibleTime = HURT_INVINCIBLE_TIME
		SoundUtil.playSfx("shrink")
		return
	die()


## 死亡：切入 DeadJump 非受控状态
func die() -> void:
	if isDying or flagFinished:
		return
	isDying = true
	controlEnabled = false
	hurtInvincibleTime = 0.0
	starActive = false
	invincibleTime = 0.0
	ani.visible = true
	SoundUtil.playSfx("death")
	stateMachine.transitionTo(&"DeadJump")


## 死亡跳跃：不读输入、无碰撞阻挡，自由坠落出屏
func updateDeathMovement(delta: float) -> void:
	velocity.y = minf(
		velocity.y + GameType.MARIO_DEATH_GRAVITY * delta,
		GameType.MARIO_MAX_FALL_SPEED
	)
	move_and_slide()


## 坠出关卡后交回 Game 扣命（每次死亡只处理一次）
func onDeathOffscreen() -> void:
	if deathHandled:
		return
	deathHandled = true
	Game.loseLife()


func onTimeUp() -> void:
	die()


## 无敌帧闪烁：用可见性交替，不新建节点（DESIGN.md §3.3）
func updateHurtBlink(delta: float) -> void:
	hurtInvincibleTime = maxf(hurtInvincibleTime - delta, 0.0)
	hurtBlinkAccum += delta
	if hurtBlinkAccum < HURT_BLINK_INTERVAL:
		return
	hurtBlinkAccum = 0.0
	if hurtInvincibleTime <= 0.0:
		ani.visible = true
		return
	ani.visible = not ani.visible


## 身体碰撞体底缘世界 y（旗杆落点/分档高度/踩敌判定都以此为准）
func bodyBottomY() -> float:
	return bodyShape.global_position.y + (bodyShape.shape as RectangleShape2D).size.y * 0.5


func flagBodyRightX() -> float:
	return bodyShape.global_position.x + (bodyShape.shape as RectangleShape2D).size.x * 0.5


## 滑杆阶段：线性插值 + 旗帜同距跟随（mari0 flagydistance/flagdescendtime）
func updateFlagSlide(elapsed: float) -> void:
	var descended: float = flagSlideDistance * elapsed / GameType.FLAG_SLIDE_TIME
	position.y = flagBottomY - flagSlideDistance + descended
	setFlagImageY(flagPoleTopY + descended)


func setFlagImageY(descendedY: float) -> void:
	if flagImage != null and is_instance_valid(flagImage):
		flagImage.global_position.y = descendedY


## 旗杆触发检测（Jump 状态每物理帧调用；mari0 x+width >= flagx 且 y 低于顶端安全区）
func tryGrabFlag() -> void:
	if flagX == 0.0 or flagFinished:
		return
	if (
			flagBodyRightX() >= flagX
			and bodyBottomY() > flagTouchMinY
	):
		grabFlag()


## 抓杆（mari0 mario:flag()）：冻结控制、定分档、进 FlagSlide
func grabFlag() -> void:
	flagFinished = true
	if cameraFollow != null:
		cameraFollow.locked = true
	bodyArea.monitoring = false
	var touchBottomY: float = bodyBottomY()
	Game.addScore(Game.getFlagScore(maxf(flagBottomY - touchBottomY, 0.0)))
	Game.fireworkCount = Game.countFireworks(Game.timeRemaining)
	flagSlideDistance = maxf(flagBottomY - touchBottomY, 0.0)
	stateMachine.transitionTo(&"FlagSlide")


## 走开阶段：定速向右 + 重力，不经输入驱动（mari0 speedx=4.27 奔跑档速度）
## 走这条路径是因为 updateGroundMovement 会把无输入的横向速度按滑行摩擦清零
func flagWalkForward(delta: float) -> void:
	velocity.y = minf(velocity.y + GameType.MARIO_GRAVITY * delta, GameType.MARIO_MAX_FALL_SPEED)
	velocity.x = GameType.MARIO_RUN_MAX_SPEED
	move_and_slide()
	applyHorizontalLimits()


func playAnimation(animationName: StringName) -> void:
	if ani.animation != animationName:
		ani.play(animationName)


func setBigMode(isBigNow: bool) -> void:
	applyForm(isBigNow, false)


## 蹲下 / 起身（只有大形态能蹲）
func setCrouch(isCrouching: bool) -> void:
	applyForm(isBig, isCrouching and isBig)


## 形态切换：换碰撞体与帧集，脚底世界坐标保持不变（DESIGN.md §2.3 / §2.4）
func applyForm(newIsBig: bool, newIsCrouching: bool) -> void:
	var target := shapeSmall
	if newIsBig:
		target = shapeCrouch if newIsCrouching else shapeBig
	var previous := bodyShape.shape as RectangleShape2D
	if previous != target:
		position.y += (previous.size.y - target.size.y) * 0.5
		bodyShape.shape = target
		bodyAreaShape.shape = target
	isBig = newIsBig
	isCrouching = newIsCrouching
	applyFormFrames(target)


func applyFormFrames(target: RectangleShape2D) -> void:
	var frames := framesBig if isBig else framesSmall
	if ani.sprite_frames != frames:
		ani.sprite_frames = frames
	# 帧高 64（大形态）或 32（小形态），让画面底缘贴住碰撞体底缘
	var frameHeight: float = 64.0 if isBig else 32.0
	ani.position.y = (target.size.y - frameHeight) * 0.5
	if ani.animation != &"" and frames.has_animation(ani.animation):
		ani.play(ani.animation)


## 起身前确认头顶有空间，避免在低缝里顶进地形
func canStandUp() -> bool:
	var target := shapeBig if isBig else shapeSmall
	var current := bodyShape.shape as RectangleShape2D
	if current == target:
		return true
	var liftY: float = position.y - (target.size.y - current.size.y) * 0.5
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = target
	params.transform = Transform2D(0.0, Vector2(position.x, liftY))
	params.collision_mask = 1
	params.collide_with_areas = false
	return get_world_2d().direct_space_state.intersect_shape(params, 1).is_empty()


func isDownHeld() -> bool:
	return Input.is_action_pressed(getActionName(ACTION_DOWN))


## 蹲姿移动：不加速，只按蹲下摩擦减速（DESIGN.md §4.1 crouchFriction）
func updateCrouchMovement(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, GameType.MARIO_CROUCH_FRICTION * delta)
	move_and_slide()
	applyHorizontalLimits()


## 切换外观形态（普通/火焰），通过调色板着色器换色，不换素材
func setCostume(newCostume: GameType.Costume) -> void:
	costume = newCostume
	isFire = newCostume == GameType.Costume.Fire
	applyPalette()


## 源色只需设置一次：贴图实际用色见 GameType.MARIO_COLOR_SLOTS
func applyPaletteSource() -> void:
	var paletteMaterial := ani.material as ShaderMaterial
	if paletteMaterial == null:
		return
	paletteMaterial.set_shader_parameter("source_colors", GameType.MARIO_COLOR_SLOTS)
	applyPalette()


func applyPalette() -> void:
	var paletteMaterial := ani.material as ShaderMaterial
	if paletteMaterial == null:
		return
	var targetColors: Array[Color] = (
		GameType.MARIO_PALETTE_FIRE
		if costume == GameType.Costume.Fire
		else GameType.MARIO_PALETTE_NORMAL
	)
	paletteMaterial.set_shader_parameter("target_colors", targetColors)


func onBodyAreaEntered(body: Node2D) -> void:
	if isDying or (flagX != 0.0 and flagFinished):
		return
	var item := body as Item
	if item != null and is_instance_valid(item):
		item.getItem(self)
		return
	var enemy := body as Enemy
	if enemy != null and is_instance_valid(enemy):
		interactEnemy(enemy)


## 踩敌 / 受伤分流（DESIGN.md §2.6）：下落且脚底不低于敌人中心才算踩到，
## 具体反应交给敌人自己（龟壳会被踢，普通敌人受伤或死亡）
func interactEnemy(enemy: Enemy) -> void:
	if starActive:
		killEnemyByStar(enemy)
		return
	if velocity.y > 0.0 and bodyBottomY() <= enemy.global_position.y:
		stompEnemy(enemy)
		return
	enemy.onTouchedByMario(self)


## 踩敌成功：马里奥反弹、连击计分，敌人决定自身下场
func stompEnemy(enemy: Enemy) -> void:
	combo += 1
	Game.addScore(GameType.getComboScore(combo))
	velocity.y = -GameType.STOMP_BOUNCE_SPEED
	SoundUtil.playSfx("stomp")
	enemy.onStompedByMario(self)


## 星星无敌触敌反杀：翻转坠落 + 固定 100 分（旧 mario1.gd:900-903）
func killEnemyByStar(enemy: Enemy) -> void:
	var knockDir: int = 1 if position.x < enemy.position.x else -1
	Game.addScore(GameType.SCORE_LIST[0])
	SoundUtil.playSfx("shoot")
	enemy.startDeathJump(knockDir)


## 按玩家 id 拼出输入动作名（p1_/p2_ 前缀，键位映射见 project.godot [input]）
func getActionName(suffix: StringName) -> StringName:
	return StringName("p%d_%s" % [playerId, suffix])


func getMoveAxis() -> float:
	return Input.get_axis(getActionName(ACTION_LEFT), getActionName(ACTION_RIGHT))


func isJumpHeld() -> bool:
	return Input.is_action_pressed(getActionName(ACTION_JUMP))


func isJumpJustPressed() -> bool:
	return Input.is_action_just_pressed(getActionName(ACTION_JUMP))


func isRunHeld() -> bool:
	return Input.is_action_pressed(getActionName(ACTION_RUN))


## 顶撞判定：上升段撞到可顶图块时触发，擦边则改为水平推出（DESIGN.md §2.5）
## 只用 slide 法线判定：上升撞顶时 is_on_ceiling() 并不可靠
func tryBumpCeiling() -> void:
	for i: int in get_slide_collision_count():
		var collision := get_slide_collision(i)
		if collision.get_normal().y < CEILING_NORMAL_MIN_Y:
			continue
		var tile := collision.get_collider() as BumpableTile
		if tile == null:
			continue
		if correctBumpEdge(tile):
			return
		velocity.y = BUMP_FALL_SPEED
		tile.startBumped(isBig)
		return


## 擦边修正：水平重叠 < 3px 时不顶块，把人推出块边缘；返回是否发生了修正
func correctBumpEdge(tile: BumpableTile) -> bool:
	var tileLeft: float = tile.global_position.x - GameType.BLOCK_SIZE * 0.5
	var tileRight: float = tile.global_position.x + GameType.BLOCK_SIZE * 0.5
	var halfWidth: float = (bodyShape.shape as RectangleShape2D).size.x * 0.5
	var bodyCenterX: float = bodyShape.global_position.x
	var overlap: float = (
			minf(bodyCenterX + halfWidth, tileRight)
			- maxf(bodyCenterX - halfWidth, tileLeft)
		)
	if overlap >= BUMP_EDGE_TOLERANCE:
		return false

	if bodyCenterX < tile.global_position.x:
		position.x = tileLeft - halfWidth
	else:
		position.x = tileRight + halfWidth
	return true


func _set_facing_direction(direction: float) -> void:
	facingRight = direction > 0.0
	ani.flip_h = not facingRight


func applyHorizontalLimits() -> void:
	if cameraFollow == null:
		return
	position.x = clampf(
		position.x,
		cameraFollow.getPlayerMinX(BODY_HALF_WIDTH),
		cameraFollow.getPlayerMaxX(BODY_HALF_WIDTH)
	)


func _physics_process(delta: float) -> void:
	if not wasOnFloor and is_on_floor():
		Game.marioLanded.emit()
		combo = 0
	wasOnFloor = is_on_floor()
	if Input.is_action_just_pressed("debugTeleport") and flagX > 0.0 and not flagFinished:
		# 调试：F9 站到旗杆前地面，便于验证完整流程
		position = Vector2(flagX - 120.0, 403.0)
		velocity = Vector2.ZERO
	if hurtInvincibleTime > 0.0:
		updateHurtBlink(delta)
	shootCooldown = maxf(shootCooldown - delta, 0.0)
	updateInvincibility(delta)
	if Input.is_action_just_pressed(getActionName(ACTION_RUN)):
		shootFireball()
	# 掉出关卡底部判定死亡（mari0 self.y >= 15 tile）
	if not isDying and position.y >= GameType.LEVEL_FLOOR_Y:
		die()
