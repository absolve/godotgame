class_name CameraFollow
extends Camera2D

@export_range(0.1, 0.5, 0.05) var followOffsetRatio: float = 0.33
@export var lockBacktracking: bool = true

var target: Node2D = null
var levelWidth: float = 0.0
var viewWidth: float = 640.0
## 旗杆结算期间冻结滚动（mari0 screenboundary["flag"]）
var locked: bool = false


func configure(followTarget: Node2D, widthPixels: float) -> void:
	target = followTarget
	levelWidth = widthPixels
	viewWidth = get_viewport_rect().size.x
	var halfWidth: float = viewWidth * 0.5
	position = Vector2(halfWidth, get_viewport_rect().size.y * 0.5)
	reset_smoothing()


func getPlayerMinX(bodyHalfWidth: float) -> float:
	return position.x - viewWidth * 0.5 + bodyHalfWidth


## 可视区右缘（敌人动态生成判定用）
func getViewRightEdge() -> float:
	return position.x + viewWidth * 0.5


## 可视区左缘（敌人出屏回收判定用）
func getViewLeftEdge() -> float:
	return position.x - viewWidth * 0.5


## 强制把画面中心移到指定 x（关底收尾用，仍保持 locked 不跟随玩家）
func focusOn(focusX: float) -> void:
	var halfWidth: float = viewWidth * 0.5
	position.x = clampf(focusX, halfWidth, maxf(halfWidth, levelWidth - halfWidth))


func getPlayerMaxX(bodyHalfWidth: float) -> float:
	return levelWidth - bodyHalfWidth


func _physics_process(_delta: float) -> void:
	if locked or not is_instance_valid(target):
		return

	var halfWidth: float = viewWidth * 0.5
	var maxCameraX: float = max(halfWidth, levelWidth - halfWidth)
	var desiredX: float = target.position.x - viewWidth * followOffsetRatio
	if lockBacktracking:
		position.x = max(position.x, desiredX)
	else:
		position.x = desiredX
	position.x = clampf(position.x, halfWidth, maxCameraX)
