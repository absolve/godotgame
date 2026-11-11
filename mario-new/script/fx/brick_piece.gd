class_name BrickPiece
extends Node2D
## BrickPiece —— 砖块碎片（占位图形），手动重力飞行，出屏即回收。
##
## 不做物理碰撞：碎片只负责视觉，与旧版一致（DESIGN.md §5.2 图块行为）。

const GRAVITY: float = 1200.0
const LIFETIME: float = 2.0

var velocity: Vector2 = Vector2.ZERO

var age: float = 0.0


func _ready() -> void:
	add_to_group("brickPiece")
	set_physics_process(true)


func launch(velocityVector: Vector2) -> void:
	velocity = velocityVector


func _physics_process(delta: float) -> void:
	age += delta
	if age >= LIFETIME:
		queue_free()
		return

	velocity.y = minf(velocity.y + GRAVITY * delta, GameType.MARIO_MAX_FALL_SPEED)
	position += velocity * delta
	rotation += velocity.x * delta * 0.004
