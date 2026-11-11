extends State
## FlagWalk —— 旗杆收尾：短暂停顿后向右跑出屏幕（mari0 flaganimationdelay + speedx 段）。


var mario: Mario:
	get:
		return actor as Mario


func enter(_msg: Dictionary = {}) -> void:
	mario.pauseTimer = GameType.FLAG_PAUSE_TIME
	mario.facingRight = true
	mario.ani.flip_h = false


func physicsUpdate(delta: float) -> void:
	var m: Mario = mario
	if m.pauseTimer > 0.0:
		m.pauseTimer -= delta
		return

	stateTime += delta
	m.flagWalkForward(delta)
	if m.position.x >= m.flagX + GameType.FLAG_WALK_DISTANCE:
		m.playAnimation(&"stand")
		m.controlEnabled = false
		Game.finishLevel()
