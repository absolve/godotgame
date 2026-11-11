class_name Goomba
extends Enemy
## Goomba —— 栗子怪：只会左右行走撞墙转向，可被踩死（1-1 主力敌人）。


func _ready() -> void:
	super()
	type = "goomba"
