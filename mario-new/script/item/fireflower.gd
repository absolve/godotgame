class_name Fireflower
extends Item
## Fireflower —— 火焰花：静止不动，吃下后转为火焰形态（换色见着色器）。


func _ready() -> void:
	type = "fireflower"
	usesGravity = false
	super()


func getItem(mario: Mario) -> void:
	mario.setCostume(GameType.Costume.Fire)
	super(mario)
