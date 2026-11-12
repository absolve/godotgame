extends CanvasLayer
## 通关结算画面：显示本关总分、金币与剩余生命，确认后回欢迎界面。
##
## 接下一关（1-2）留给 MS-8，届时把确认分支改为切换关卡。

const WELCOME_SCENE_PATH: String = "res://scene/ui/welcome.tscn"

@onready var worldValue: Label = $Panel/WorldValue
@onready var scoreValue: Label = $Panel/ScoreValue
@onready var coinsValue: Label = $Panel/CoinsValue
@onready var livesValue: Label = $Panel/LivesValue


func _ready() -> void:
	worldValue.text = str(Game.worldName)
	scoreValue.text = "%07d" % Game.score
	coinsValue.text = "x%02d" % Game.coins
	livesValue.text = "x%02d" % Game.lives


func _unhandled_input(event: InputEvent) -> void:
	if (
			event.is_action_pressed("p1_jump")
			or event.is_action_pressed("p1_action")
			or event.is_action_pressed("ui_accept")
	):
		get_tree().change_scene_to_file(WELCOME_SCENE_PATH)
