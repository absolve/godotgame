class_name Item
extends "res://script/object.gd"
## Item —— 可拾取物品基类（蘑菇/火花/星星/1UP）。
##
## 场景继承 scene/item/item.tscn（本体 layer=item、mask=terrain）。
## 拾取判定由马里奥的 pickupArea 触发后调用 [method getItem]。
## 从箱子里钻出用 [method startEmerge]（Tween 直移，DESIGN.md §6.2）。

@export var moveSpeed: float = 60.0
@export var usesGravity: bool = true
@export var emergeDuration: float = 1.0
@export var selfEmerge: bool = false

var isMoving: bool = false

@onready var visual: Polygon2D = $visual


func _ready() -> void:
	add_to_group("item")
	if selfEmerge:
		startEmerge()


## 被马里奥碰到时生效，子类覆盖实现各自效果（本方法负责释放物品自身）
func getItem(_mario: Mario) -> void:
	SoundUtil.playSfx("itemEat")
	Game.itemCollected.emit(type)
	queue_free()


## 从出生点缓缓升起（箱子内向上钻出），期间关闭碰撞避免与箱体互推
func startEmerge() -> void:
	var collisionShape := get_node_or_null("shape") as CollisionShape2D
	if collisionShape != null:
		collisionShape.disabled = true
	set_physics_process(false)
	var rise := create_tween()
	rise.tween_property(self, "position", position - Vector2(0, GameType.BLOCK_SIZE), emergeDuration)
	rise.finished.connect(onEmergeFinished)


func onEmergeFinished() -> void:
	var collisionShape := get_node_or_null("shape") as CollisionShape2D
	if collisionShape != null:
		collisionShape.disabled = false
	set_physics_process(true)


## 被箱子顶出时的出场方式：默认缓缓升起，子类可覆盖（金币是弹出即消失）
func emergeFromBox() -> void:
	startEmerge()


## 落地后即可活动；箱顶出场由升起结束触发，关卡里直接摆放的靠落地触发
func beginMoving() -> void:
	if isMoving:
		return
	isMoving = true
	startMoving()


## 子类各自的运动方式（蘑菇行走、星星边跳边走）
func startMoving() -> void:
	pass


## 占位外观是 Polygon2D，没有 flip_h，用缩放镜像表示朝向
func setFacing(isFacingRight: bool) -> void:
	visual.scale.x = 1.0 if isFacingRight else -1.0


func _physics_process(delta: float) -> void:
	if usesGravity:
		velocity.y = minf(
			velocity.y + GameType.MARIO_GRAVITY * delta,
			GameType.MARIO_MAX_FALL_SPEED
		)
	move_and_slide()
	if is_on_floor():
		beginMoving()
