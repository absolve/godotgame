class_name Firework
extends Node2D
## Firework —— 关底烟花：升空爆开并飘出分数（mari0 fireworkboom）。
##
## 只做表现与加分，不参与物理；爆完自弃。

const RISE_HEIGHT: float = 64.0
const RISE_TIME: float = 0.3
const BURST_TIME: float = 0.45

@export var scoreIndex: int = 0

var scoreValue: int = 0

@onready var burst: Polygon2D = $burst
@onready var scoreLabel: Label = $scoreLabel


func _ready() -> void:
	add_to_group("firework")


func launch() -> void:
	scoreValue = GameType.FIREWORK_SCORES[scoreIndex % GameType.FIREWORK_SCORES.size()]
	scoreLabel.text = str(scoreValue)
	scoreLabel.visible = false
	burst.modulate.a = 0.0
	burst.scale = Vector2(0.25, 0.25)
	var rise := create_tween()
	rise.tween_property(self, "position:y", position.y - RISE_HEIGHT, RISE_TIME)
	rise.tween_callback(explode)


func explode() -> void:
	SoundUtil.playSfx("boom")
	Game.addScore(scoreValue)
	scoreLabel.visible = true
	burst.modulate.a = 1.0
	var burstTween := create_tween()
	burstTween.set_parallel(true)
	burstTween.tween_property(burst, "scale", Vector2(1.5, 1.5), BURST_TIME)
	burstTween.tween_property(burst, "modulate:a", 0.0, BURST_TIME)
	burstTween.chain().tween_callback(queue_free)
