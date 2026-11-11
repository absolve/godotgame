extends State


var mario: Mario:
	get:
		return actor as Mario


func enter(_msg: Dictionary = {}) -> void:
	mario.playAnimation(&"fall")


func physicsUpdate(delta: float) -> void:
	if mario.is_on_floor():
		if mario.getMoveAxis() == 0.0:
			transitionTo(&"Stand")
		else:
			transitionTo(&"Walk")
		return
	mario.updateAirMovement(delta)
