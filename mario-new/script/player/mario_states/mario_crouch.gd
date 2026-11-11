extends State
## Crouch —— 蹲下（仅大形态）：按住下键维持蹲姿，松开且头顶有空间才起身。


var mario: Mario:
	get:
		return actor as Mario


func enter(_msg: Dictionary = {}) -> void:
	mario.setCrouch(true)
	mario.playAnimation(&"crouch")


func exit() -> void:
	mario.setCrouch(false)


func physicsUpdate(delta: float) -> void:
	var m: Mario = mario
	if not m.is_on_floor():
		transitionTo(&"Fall")
		return

	m.updateCrouchMovement(delta)
	if not m.isDownHeld() and m.canStandUp():
		transitionTo(&"Stand")
