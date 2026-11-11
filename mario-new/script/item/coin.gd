class_name Coin
extends Item
## Coin —— 金币：从箱子上方弹出、短暂停留后消失（占位图形）。
##
## 不参与行走与重力，碰到马里奥即加金币；超时自动回收。

const POP_HEIGHT: float = 40.0
const POP_TIME: float = 0.28
const HOLD_TIME: float = 0.5
const FALL_TIME: float = 0.34


func _ready() -> void:
	type = "coin"
	usesGravity = false
	super()


func getItem(_mario: Mario) -> void:
	Game.addCoin()
	Game.itemCollected.emit(type)
	SoundUtil.playSfx("coin")
	queue_free()


## 金币不缓缓升起，而是弹出后消失
func emergeFromBox() -> void:
	var collisionShape := get_node_or_null("shape") as CollisionShape2D
	if collisionShape != null:
		collisionShape.disabled = true
	var startY: float = position.y
	var pop := create_tween()
	pop.tween_property(self, "position:y", startY - POP_HEIGHT, POP_TIME)
	pop.tween_interval(HOLD_TIME)
	pop.tween_property(self, "position:y", startY, FALL_TIME)
	pop.callback.connect(queue_free)
