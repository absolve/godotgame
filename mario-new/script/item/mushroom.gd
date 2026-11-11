class_name Mushroom
extends Item
## Mushroom —— 超级蘑菇：升起后水平行走，撞墙转向；小马里奥吃下变大。

const WALK_SPEED: float = 60.0
const EMERGE_DURATION: float = 1.0


func _ready() -> void:
	type = "mushroom"
	super()


func getItem(mario: Mario) -> void:
	if not mario.isBig:
		mario.setBigMode(true)
	super(mario)


func startMoving() -> void:
	dir = 1
	velocity.x = moveSpeed


func _physics_process(delta: float) -> void:
	super(delta)
	if is_on_wall():
		dir = -dir
		velocity.x = moveSpeed * dir
		setFacing(dir > 0)
