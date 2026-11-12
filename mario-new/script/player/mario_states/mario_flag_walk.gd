extends State
## FlagWalk —— 旗杆收尾：短暂停顿后向右跑向城堡（mari0 flaganimationdelay + speedx 段）。
##
## 关卡里城堡前常有台阶/碰撞块，走不到规定距离时以"被挡住"视为进城堡。

## 被挡住多久算抵达城堡门口
const BLOCKED_TIME: float = 0.25
## 单帧位移小于该值视为没走动（move_and_slide 不会清零 velocity，只能看位移）
const BLOCKED_MOVE: float = 0.5

var blockedTime: float = 0.0
var lastX: float = 0.0

var mario: Mario:
	get:
		return actor as Mario


func enter(_msg: Dictionary = {}) -> void:
	blockedTime = 0.0
	lastX = mario.position.x
	mario.pauseTimer = GameType.FLAG_PAUSE_TIME
	mario.facingRight = true
	mario.ani.flip_h = false


func physicsUpdate(delta: float) -> void:
	var m: Mario = mario
	if m.pauseTimer > 0.0:
		m.pauseTimer -= delta
		lastX = m.position.x
		return

	stateTime += delta
	m.flagWalkForward(delta)
	if m.position.x >= m.flagX + GameType.FLAG_WALK_DISTANCE or isBlockedAtCastle(m, delta):
		m.playAnimation(&"stand")
		m.controlEnabled = false
		m.visible = false  # 走进城堡，镜头交给关底收尾
		Game.finishLevel()


## 贴着墙却基本没位移：视为已抵达城堡门口
func isBlockedAtCastle(m: Mario, delta: float) -> bool:
	var moved: float = m.position.x - lastX
	lastX = m.position.x
	if not m.is_on_wall() or moved >= BLOCKED_MOVE:
		blockedTime = 0.0
		return false
	blockedTime += delta
	return blockedTime >= BLOCKED_TIME
