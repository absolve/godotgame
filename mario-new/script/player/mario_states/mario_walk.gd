extends State


var mario: Mario:
	get:
		return actor as Mario


func enter(_msg: Dictionary = {}) -> void:
	mario.playAnimation(&"walk")


func physicsUpdate(delta: float) -> void:
	if not mario.is_on_floor():
		transitionTo(&"Fall")
		return
	if mario.isBig and mario.isDownHeld():
		transitionTo(&"Crouch")
		return
	mario.updateGroundMovement(delta)
	if mario.isJumpJustPressed():
		transitionTo(&"Jump")
	elif mario.getMoveAxis() == 0.0 and is_zero_approx(mario.velocity.x):
		transitionTo(&"Stand")
