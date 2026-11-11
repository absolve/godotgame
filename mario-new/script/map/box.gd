class_name Box
extends BumpableTile
## Box —— 问号箱：顶一次吐出内容物并转为已开启状态（DESIGN.md §5.2）。
##
## 内容物由关卡 JSON 的 spriteIndex 决定（GameType.BOX_CONTENT）。

var status: GameType.BoxState = GameType.BoxState.Resting
## 内容物索引，来自关卡 JSON 的 spriteIndex
var contentIndex: int = 0


func configure(tileData: Dictionary) -> void:
	super(tileData)
	status = GameType.BoxState.Resting
	contentIndex = int(str(tileData.get("spriteIndex", 0)))


func startBumped(_isBigMario: bool) -> void:
	if status == GameType.BoxState.Opened:
		hopVisual()
		return
	status = GameType.BoxState.Opened
	spawnContent()
	if tileVisual != null:
		tileVisual.color = GameType.BOX_OPENED_COLOR


func spawnContent() -> void:
	var objType: GameType.ObjType = GameType.BOX_CONTENT.get(contentIndex, GameType.ObjType.Coin)
	var scene: PackedScene = GameType.OBJ_SCENES.get(objType) as PackedScene
	if scene == null:
		push_warning("Box has no scene mapped for content type '%s'" % objType)
		return

	var item: Item = scene.instantiate() as Item
	item.global_position = Vector2(global_position.x, global_position.y - GameType.BLOCK_SIZE * 0.5)
	get_parent().add_child(item)
	SoundUtil.playSfx("itemAppear")
	item.emergeFromBox()
