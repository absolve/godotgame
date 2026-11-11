extends State
## FlagSlide —— 抓杆下滑阶段（mari0 animation == "flag" 的 climbing 段）。
##
## 非受控状态：不读输入、不调 move_and_slide（DESIGN.md §3.1），
## 位置由 stateTime 线性插值，旗帜与身体同速下降。


var mario: Mario:
	get:
		return actor as Mario


func enter(_msg: Dictionary = {}) -> void:
	var m: Mario = mario
	m.controlEnabled = false
	m.velocity = Vector2.ZERO
	# 滑杆期间贴杆中心
	m.position.x = m.flagX
	m.flagBottomY = m.bodyBottomY() + m.flagSlideDistance
	m.playAnimation(&"stand")  # TODO: 换 climb 帧（mari0 0.07s 交替，素材缺失）


func physicsUpdate(delta: float) -> void:
	var m: Mario = mario
	stateTime += delta
	if stateTime < GameType.FLAG_SLIDE_TIME:
		m.updateFlagSlide(stateTime)
		return

	m.position.y = m.flagBottomY
	# 落到杆右侧（mari0 x = flagx+6/16），避开杆旁地形砖后继续走开
	m.position.x = m.flagX + 18.0
	m.setFlagImageY(m.flagPoleTopY + m.flagSlideDistance)
	m.controlEnabled = true
	transitionTo(&"FlagWalk")
