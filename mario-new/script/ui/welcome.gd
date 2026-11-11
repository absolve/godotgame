extends Node2D
## 欢迎界面：菜单选择 + 开局入口。
##
## 目前只有 1 人游戏可用，其余菜单项留给后续里程碑（DEVELOPMENT_PLAN §七）。

const LEVEL_SCENE_PATH: String = "res://scene/test/test_level.tscn"
const SELECTION_START_Y: float = 264.0
const SELECTION_STEP_Y: float = 35.0

var selectedIndex: int = 0

@onready var selection: Sprite2D = $Control/Options/Selection
@onready var options: Array[Label] = [
	$Control/Options/OnePlayer,
	$Control/Options/TwoPlayer,
	$Control/Options/SelectWorld,
	$Control/Options/MapEditor,
	$Control/Options/Settings,
]


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.36, 0.58, 0.98, 1))
	refreshSelection()


func moveSelection(step: int) -> void:
	selectedIndex = clampi(selectedIndex + step, 0, options.size() - 1)
	refreshSelection()


func chooseOption() -> void:
	if selectedIndex == 0:
		startGame()
		return
	print("该菜单项尚未实现，先用 1 PLAYER GAME 进关")


func startGame() -> void:
	Game.resetRun()
	get_tree().change_scene_to_file(LEVEL_SCENE_PATH)


func refreshSelection() -> void:
	selection.position.y = SELECTION_START_Y + SELECTION_STEP_Y * float(selectedIndex)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("p1_up") or event.is_action_pressed("ui_up"):
		moveSelection(-1)
	elif event.is_action_pressed("p1_down") or event.is_action_pressed("ui_down"):
		moveSelection(1)
	elif (
			event.is_action_pressed("p1_jump")
			or event.is_action_pressed("p1_action")
			or event.is_action_pressed("ui_accept")
	):
		chooseOption()
