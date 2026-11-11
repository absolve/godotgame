class_name Koopa
extends Enemy
## Koopa —— 绿龟：走地 → 被踩成壳 → 踢出滑行；滑行中的壳撞到其他敌人按连杀计分。
##
## 状态沿用旧版 koopa.gd：walking / shell / revive / sliding，
## 壳静止 10s 后重新起身，被再次踩到则停下（连杀计数清零）。

## 壳变回乌龟的时间（旧 reviveTime=600 帧，按 60fps 折算为秒）
const SHELL_REVIVE_TIME: float = 10.0
## 剩余 200 帧时进入起身阶段（旧 koopa.gd:63）
const SHELL_REVIVE_WARN: float = SHELL_REVIVE_TIME - 200.0 / 60.0
## 踢出静止壳的固定得分（旧 mario1.gd:906）
const KICK_SCORE: int = 500

@export var shapeWalk: RectangleShape2D = null
@export var shapeShell: RectangleShape2D = null

var shellTimer: float = 0.0

@onready var shellVisual: Polygon2D = $shell_visual
@onready var hitArea: Area2D = $hit_area


func _ready() -> void:
	super()
	type = "koopa"
	applyShellShape(false)
	hitArea.body_entered.connect(onHitAreaEntered)


func onStompedByMario(mario: Mario) -> void:
	match status:
		&"walking":
			becomeShell()
		&"shell", &"revive":
			kickShell(mario)
		&"sliding":
			stopShell()


func onTouchedByMario(mario: Mario) -> void:
	if status == &"shell" or status == &"revive":
		kickShell(mario)
		return
	mario.hurt()


func updateEnemyMovement(delta: float) -> void:
	match status:
		&"sliding":
			velocity.x = GameType.SHELL_SLIDE_SPEED * dir
		&"shell", &"revive":
			velocity.x = 0.0
			updateRevive(delta)
		_:
			velocity.x = walkSpeed * dir


func becomeShell() -> void:
	status = &"shell"
	shellTimer = 0.0
	combo = 0
	dir = -dir
	updateFacing()
	applyShellShape(true)


func kickShell(mario: Mario) -> void:
	dir = 1 if position.x > mario.position.x else -1
	status = &"sliding"
	combo = 0
	applyShellShape(true)
	Game.addScore(KICK_SCORE)
	SoundUtil.playSfx("shoot")
	# 旧版踢壳后马里奥水平速度衰减 1/4（mario1.gd:907）
	mario.velocity.x *= 0.75


func stopShell() -> void:
	status = &"shell"
	shellTimer = 0.0
	combo = 0
	velocity.x = 0.0


func updateRevive(delta: float) -> void:
	shellTimer += delta
	if shellTimer >= SHELL_REVIVE_TIME:
		status = &"walking"
		shellTimer = 0.0
		applyShellShape(false)
	elif shellTimer >= SHELL_REVIVE_WARN:
		status = &"revive"


## 壳形态更矮，脚底保持在同一位置（形状偏移随高度调整）
func applyShellShape(isShellForm: bool) -> void:
	if isShellForm:
		bodyShape.shape = shapeShell
		bodyShape.position = Vector2(0, 0)
	else:
		bodyShape.shape = shapeWalk
		bodyShape.position = Vector2(0, -8)
	visual.visible = not isShellForm
	shellVisual.visible = isShellForm


## 滑行中的壳撞到其它敌人：翻转坠落 + 连杀计分（旧 koopa.gd:220-241）
func onHitAreaEntered(body: Node2D) -> void:
	if status != &"sliding":
		return
	var other := body as Enemy
	if other == null or other == self or other.isDead:
		return
	other.startDeathJump(dir)
	if combo < GameType.KOOPA_SCORE.size():
		Game.addScore(GameType.KOOPA_SCORE[combo])
		combo += 1
		return
	Game.addExtraLife()
