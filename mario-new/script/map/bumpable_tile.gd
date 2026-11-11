class_name BumpableTile
extends StaticTile
## BumpableTile —— 可顶撞图块基类（砖块/箱子），统一顶撞接口（CODE_STYLE §2.4）。
##
## 顶撞由 [method Mario.tryBumpCeiling] 在上升段命中天花板时调用，
## 图块本体只做表现（视觉弹跳）与自身行为，不改动碰撞体。

const HOP_HEIGHT: float = 8.0
const HOP_TIME: float = 0.06


## 被顶撞：isBigMario 为真时大形态效果（碎砖/出道具），否则仅弹跳
func startBumped(isBigMario: bool) -> void:
	hopVisual()


func hopVisual() -> void:
	SoundUtil.playSfx("brickHit")
	if tileVisual == null or not is_instance_valid(tileVisual):
		return
	tileVisual.position = Vector2.ZERO
	var hop := create_tween()
	hop.tween_property(tileVisual, "position:y", -HOP_HEIGHT, HOP_TIME)
	hop.tween_property(tileVisual, "position:y", 0.0, HOP_TIME)
