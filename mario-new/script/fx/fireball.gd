class_name Fireball
extends "res://script/object.gd"
## Fireball —— 火球：水平飞行、落地反弹、撞墙或命中敌人后消失（DESIGN.md §4.3）。
##
## 命中判定沿用顶块那套：用 slide 碰撞而非 Area 信号，避免晚一帧。

const BOOM_TIME: float = 0.2
const MAX_LIFETIME: float = 4.0
const FLOOR_NORMAL_Y: float = -0.7
const WALL_NORMAL_X: float = 0.7
const CEILING_NORMAL_Y: float = 0.7

var gravity: float = GameType.FIREBALL_GRAVITY
var isBooming: bool = false
var age: float = 0.0

@onready var visual: Polygon2D = $visual


func _ready() -> void:
	add_to_group("fireball")
	type = "fireball"


func explode() -> void:
	if isBooming:
		return
	isBooming = true
	collision_layer = 0
	velocity = Vector2.ZERO
	visual.scale = Vector2(1.6, 1.6)
	var fade := create_tween()
	fade.tween_property(visual, "modulate:a", 0.0, BOOM_TIME)
	fade.tween_callback(queue_free)


func hitEnemy(enemy: Enemy) -> void:
	if not enemy.isDead:
		enemy.startDeathJump(dir)
		Game.addScore(GameType.getFireballScore(enemy.type))
		SoundUtil.playSfx("shoot")
	explode()


func _physics_process(delta: float) -> void:
	if isBooming:
		return
	age += delta
	if age >= MAX_LIFETIME:
		queue_free()
		return

	velocity.y = minf(velocity.y + gravity * delta, GameType.FIREBALL_MAX_FALL_SPEED)
	velocity.x = GameType.FIREBALL_SPEED * dir
	move_and_slide()
	checkCollisions()


## 地面反弹、墙面消失、撞顶转为下落、命中敌人击杀（旧 fireball.gd:100-127）
func checkCollisions() -> void:
	for i: int in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var enemy := collision.get_collider() as Enemy
		if enemy != null:
			hitEnemy(enemy)
			return
		var normal := collision.get_normal()
		if normal.y <= FLOOR_NORMAL_Y:
			velocity.y = -GameType.FIREBALL_BOUNCE_SPEED
		elif absf(normal.x) >= WALL_NORMAL_X:
			explode()
		elif normal.y >= CEILING_NORMAL_Y:
			velocity.y = 1.0
