class_name Castle
extends Node2D
## Castle —— 关底城堡：占位建筑 + 会升起的旗帜（mari0 castleflagmove 段）。

@onready var flag: Sprite2D = $flag

var isRaised: bool = false


## 升旗：旗帜从杆底升到杆顶，返回耗时供上层串后续流程
func raiseFlag() -> float:
	if isRaised:
		return 0.0
	isRaised = true
	var duration: float = GameType.CASTLE_FLAG_HEIGHT / GameType.CASTLE_FLAG_SPEED
	var rise := create_tween()
	rise.tween_property(flag, "position:y", flag.position.y - GameType.CASTLE_FLAG_HEIGHT, duration)
	return duration
