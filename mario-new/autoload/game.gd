extends Node

signal levelLoaded(levelName: String)
signal levelLoadFailed(filePath: String, reason: String)
signal marioJumped
signal marioLanded
signal itemCollected(itemType: String)
signal brickBroken(tilePosition: Vector2)
signal scoreChanged(score: int)
signal coinsChanged(coins: int)
signal livesChanged(lives: int)
signal timeChanged(seconds: int)
signal timeBonusTicked(remainingTime: int)
signal timeUp
signal levelFinished
signal respawnRequested
signal gameOver
signal lowTimeReached

const COINS_PER_LIFE: int = 100
## 剩余时间低于该值时切换加速版 BGM（旧版低时间提醒）
const LOW_TIME_SECONDS: float = 100.0

var lives: int = 3
var score: int = 0
var coins: int = 0
## 关卡 BGM 逻辑名（level_map 从 JSON 的 music 字段写入，星星无敌结束后要切回）
var levelBgmName: String = "overworld"
## 关卡编号显示名（结算画面与 HUD 的 WORLD 字段）
var worldName: String = "1-1"
## 关卡剩余时间（秒），由 level_map 用 JSON 的 time 字段启动倒计时
var timeRemaining: float = 0.0
## 上次广播给 HUD 的整数秒，避免每帧重发
var timeShown: int = -1
var levelActive: bool = false
## 时间到是否已广播（只发一次，之后时钟停在 0 等死亡流程处理）
var timeUpEmitted: bool = false
## 低时间提醒是否已广播
var lowTimeEmitted: bool = false
## 时间分结算累计器（mari0 subtractscore 阶段的 while 循环改为每帧扣减）
var timeBonusActive: bool = false
var timeBonusAccum: float = 0.0
## 本关结算是否已完成（levelFinished 一次性发射）
var levelFinishLatched: bool = false
## 关底烟花数量（抓杆时按剩余时间个位定，mari0 flag()）
var fireworkCount: int = 0


## 开局：关卡载入完成后调用，接管时钟与结算状态
func startLevel(levelTime: float) -> void:
	timeRemaining = levelTime
	timeShown = -1
	levelActive = true
	timeUpEmitted = false
	lowTimeEmitted = false
	timeBonusActive = false
	timeBonusAccum = 0.0
	levelFinishLatched = false
	fireworkCount = 0
	notifyTimeChange()


func stopClock() -> void:
	levelActive = false


## 新开一局（从欢迎界面进关时调用）
func resetRun() -> void:
	score = 0
	coins = 0
	lives = 3
	coinsChanged.emit(coins)
	livesChanged.emit(lives)


func addExtraLife() -> void:
	lives += 1
	livesChanged.emit(lives)


func addCoin() -> void:
	coins += 1
	addScore(GameType.COIN_SCORE)
	coinsChanged.emit(coins)
	if coins % COINS_PER_LIFE == 0:
		addExtraLife()


func addScore(points: int) -> void:
	score = maxi(score + points, 0)
	scoreChanged.emit(score)


## 扣命与流转：命还在→请求重生，命用尽→游戏结束（触发点在 MS-2 死亡流程）
func loseLife() -> void:
	if not levelActive:
		return
	levelActive = false
	lives -= 1
	livesChanged.emit(lives)
	if lives <= 0:
		gameOver.emit()
	else:
		respawnRequested.emit()


## 抓杆高度定分档（mari0 mario:flag() 的 flagvalues 循环）
func getFlagScore(touchHeight: float) -> int:
	for i: int in GameType.FLAG_HEIGHT_BANDS.size():
		if touchHeight < GameType.FLAG_HEIGHT_BANDS[i]:
			return GameType.FLAG_SCORES[i]
	return GameType.FLAG_SCORES[GameType.FLAG_SCORES.size() - 1]


## 关底烟花数量：剩余时间个位为 1/3/6 时按该数放，否则不放（mari0 flag()）
func countFireworks(timeValue: float) -> int:
	var lastDigit: int = int(ceilf(timeValue)) % 10
	if lastDigit == 1 or lastDigit == 3 or lastDigit == 6:
		return lastDigit
	return 0


## 旗杆走开后的时间分结算（mari0 subtractscore 段），扣完自动发 levelFinished
func finishLevel() -> void:
	stopClock()
	if levelFinishLatched:
		return
	if timeBonusActive:
		return
	if is_zero_approx(timeRemaining):
		levelFinishLatched = true
		levelFinished.emit()
		return
	timeBonusActive = true
	SoundUtil.playSfx("score")


func updateTimeBonus(delta: float) -> void:
	if not timeBonusActive:
		return
	timeBonusAccum += delta
	while (
			timeBonusAccum >= GameType.FLAG_TIME_TICK
			and timeRemaining > 0.0
	):
		timeBonusAccum -= GameType.FLAG_TIME_TICK
		timeRemaining = maxf(timeRemaining - 1.0, 0.0)
		addScore(GameType.FLAG_TIME_SCORE)
		timeBonusTicked.emit(int(ceilf(timeRemaining)))
	if timeRemaining <= 0.0:
		timeBonusActive = false
		levelFinishLatched = true
		levelFinished.emit()
	notifyTimeChange()


func notifyTimeChange() -> void:
	var seconds: int = int(ceilf(timeRemaining))
	if seconds == timeShown:
		return
	timeShown = seconds
	timeChanged.emit(seconds)


func _process(delta: float) -> void:
	if timeBonusActive:
		updateTimeBonus(delta)
		return
	if not levelActive:
		return
	# 时间到只广播一次，死亡流转由 Mario 处理
	timeRemaining = maxf(timeRemaining - delta, 0.0)
	notifyTimeChange()
	if timeRemaining <= LOW_TIME_SECONDS and not lowTimeEmitted:
		lowTimeEmitted = true
		lowTimeReached.emit()
	if timeRemaining <= 0.0 and not timeUpEmitted:
		timeUpEmitted = true
		timeUp.emit()
