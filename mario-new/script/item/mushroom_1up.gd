class_name Mushroom1Up
extends Mushroom
## Mushroom1Up —— 绿色 1UP 蘑菇：行为同超级蘑菇，吃下加一条命。


func _ready() -> void:
	type = "mushroom1up"
	super()


func getItem(_mario: Mario) -> void:
	Game.addExtraLife()
	SoundUtil.playSfx("oneUp")
	queue_free()
