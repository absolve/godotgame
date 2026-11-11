extends State


var mario: Mario:
	get:
		return actor as Mario


func enter(_msg: Dictionary = {}) -> void:
	mario.playAnimation(&"jump")
	mario.startJump()


func physicsUpdate(delta: float) -> void:
	mario.updateAirMovement(delta)
	if mario.velocity.y < 0.0:
		mario.tryGrabFlag()
	if mario.velocity.y >= 0.0:
		transitionTo(&"Fall")
