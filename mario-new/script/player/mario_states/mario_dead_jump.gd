extends State
## DeadJump —— 死亡跳跃（非受控）：抛弹道穿出关卡后扣命（DESIGN.md §3.1）。
##
## 期间关闭输入与地形碰撞：不读按键、穿砖直落，与旧版一致。


var mario: Mario:
	get:
		return actor as Mario


func enter(_msg: Dictionary = {}) -> void:
	var m: Mario = mario
	m.controlEnabled = false
	m.collision_mask = 0
	m.velocity = Vector2(0.0, -GameType.MARIO_DEATH_JUMP_SPEED)
	m.playAnimation(&"stand")  # TODO: 死亡帧素材缺失


func physicsUpdate(delta: float) -> void:
	var m: Mario = mario
	m.updateDeathMovement(delta)
	if m.position.y >= GameType.LEVEL_FLOOR_Y:
		m.onDeathOffscreen()
