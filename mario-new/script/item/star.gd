class_name Star
extends Item
## Star —— 无敌星：升起后边走边弹跳；吃下后获得无敌（效果待实现）。

const BOUNCE_SPEED: float = 350.0
const HOP_SPEED: float = 80.0
const EMERGE_DURATION: float = 0.5


func _ready() -> void:
	type = "star"
	super()


func getItem(mario: Mario) -> void:
	mario.startInvincible(GameType.STAR_INVINCIBLE_TIME)
	super(mario)


func startMoving() -> void:
	dir = 1
	velocity.x = HOP_SPEED


func _physics_process(delta: float) -> void:
	super(delta)
	if is_on_floor():
		velocity.y = -BOUNCE_SPEED
	if is_on_wall():
		dir = -dir
		velocity.x = HOP_SPEED * dir
		setFacing(dir > 0)
