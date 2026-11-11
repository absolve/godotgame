class_name Enemy
extends "res://script/object.gd"
## Enemy —— 敌人基类：走地、撞墙转向、被踩/被接触的默认反应（DESIGN.md §6.1）。
##
## 本体 layer=enemy、mask=terrain：不物理阻挡马里奥，接触由马里奥的 bodyArea 报告后
## 回调本类的 [method onStompedByMario] / [method onTouchedByMario]，具体敌人覆盖分流。
## 出场位置与朝向由关卡加载器写入 [member spawnPosition] / [member spawnDir]。

## 翻转坠落参数（旧 enemy.gd:39-46 startDeathJump）
const DEATH_JUMP_UP_SPEED: float = 300.0
const DEATH_JUMP_X_SPEED: float = 45.0
const DEATH_JUMP_GRAVITY: float = 1200.0
## 压扁停留时长（占位表现，音效待 MS-6）
const STOMP_DEAD_TIME: float = 0.25

@export var walkSpeed: float = 55.0

var gravity: float = GameType.ENEMY_GRAVITY
var spawnPosition: Vector2 = Vector2.ZERO
var spawnDir: int = -1
var isDead: bool = false

@onready var bodyShape: CollisionShape2D = $shape
@onready var visual: Polygon2D = $visual


func _ready() -> void:
	add_to_group("enemy")
	status = &"walking"
	if spawnPosition != Vector2.ZERO:
		position = spawnPosition
	dir = spawnDir
	velocity.x = walkSpeed * dir


## 被马里奥从上方踩到（默认：直接踩死）
func onStompedByMario(_mario: Mario) -> void:
	stomp()


## 被马里奥侧面碰到（默认：马里奥受伤）
func onTouchedByMario(mario: Mario) -> void:
	mario.hurt()


## 被壳/火球/星星击杀：翻转坠落出屏（旧 enemy.gd startDeathJump）
func startDeathJump(knockDir: int) -> void:
	if isDead:
		return
	isDead = true
	status = &"deadJump"
	collision_layer = 0
	gravity = DEATH_JUMP_GRAVITY
	dir = knockDir
	velocity = Vector2(DEATH_JUMP_X_SPEED * knockDir, -DEATH_JUMP_UP_SPEED)
	visual.scale.y = -1.0


## 子类覆盖：按自身状态决定水平速度
func updateEnemyMovement(_delta: float) -> void:
	velocity.x = walkSpeed * dir


## 占位外观是 Polygon2D，用缩放镜像表示朝向
func updateFacing() -> void:
	visual.scale.x = 1.0 if dir > 0 else -1.0


## 被踩扁后退场，同时清掉碰撞层避免尸体再次伤人
func stomp() -> void:
	if isDead:
		return
	isDead = true
	status = &"dead"
	collision_layer = 0
	velocity = Vector2.ZERO
	set_physics_process(false)
	var squash := create_tween()
	squash.tween_property(visual, "scale", Vector2(1.25, 0.35), 0.08)
	squash.tween_interval(STOMP_DEAD_TIME)
	squash.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	if status == &"deadJump":
		updateDeathJump(delta)
		return

	velocity.y = minf(velocity.y + GameType.ENEMY_GRAVITY * delta, GameType.ENEMY_MAX_FALL_SPEED)
	updateEnemyMovement(delta)
	move_and_slide()
	if is_on_wall():
		dir = -dir
		updateFacing()


## 翻转坠落：不受地形阻挡，掉出关卡即回收
func updateDeathJump(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, GameType.ENEMY_MAX_FALL_SPEED)
	position += velocity * delta
	if position.y >= GameType.LEVEL_FLOOR_Y:
		queue_free()
