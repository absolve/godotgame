extends Node
## SoundUtil —— 音频单例：BGM 与音效播放（素材沿用旧项目 mario1/sounds 的对应文件）。
##
## 结构在 `scene/audio/sound_util.tscn`：一个 bgm 播放器 + 6 个音效播放器的池；
## 逻辑名到资源的映射在本脚本的表里，播放时轮询下一个播放器（同一音效可叠放）。

const SFX_STREAMS: Dictionary[String, AudioStream] = {
	"jump": preload("res://sound/jump.ogg"),
	"stomp": preload("res://sound/stomp.ogg"),
	"brickBreak": preload("res://sound/blockbreak.ogg"),
	"brickHit": preload("res://sound/blockhit.ogg"),
	"coin": preload("res://sound/coin.ogg"),
	"itemEat": preload("res://sound/mushroomeat.ogg"),
	"itemAppear": preload("res://sound/mushroomappear.ogg"),
	"oneUp": preload("res://sound/oneup.ogg"),
	"shrink": preload("res://sound/shrink.ogg"),
	"shoot": preload("res://sound/shot.ogg"),
	"fireball": preload("res://sound/fireball.ogg"),
	"boom": preload("res://sound/boom.ogg"),
	"score": preload("res://sound/scorering.ogg"),
	"death": preload("res://sound/death.ogg"),
	"gameOver": preload("res://sound/gameover.ogg"),
	"levelEnd": preload("res://sound/levelend.ogg"),
}

const BGM_STREAMS: Dictionary[String, AudioStream] = {
	"overworld": preload("res://sound/overworld.ogg"),
	"overworldFast": preload("res://sound/overworld-fast.ogg"),
	"star": preload("res://sound/starmusic.ogg"),
	"starFast": preload("res://sound/starmusic-fast.ogg"),
}

## 低时间时改用同名 + "Fast" 的加速版（旧 soundsUtil.gd:66 playBgm）
const LOW_TIME_SUFFIX: String = "Fast"

var bgmName: String = ""
var isLowTime: bool = false
var nextSfxIndex: int = 0

@onready var bgmPlayer: AudioStreamPlayer = $bgmPlayer
@onready var sfxPlayers: Array[AudioStreamPlayer] = [
	$sfxPool/sfx0,
	$sfxPool/sfx1,
	$sfxPool/sfx2,
	$sfxPool/sfx3,
	$sfxPool/sfx4,
	$sfxPool/sfx5,
]


func _ready() -> void:
	for bgmStream: AudioStream in BGM_STREAMS.values():
		if bgmStream is AudioStreamOggVorbis:
			(bgmStream as AudioStreamOggVorbis).loop = true
	Game.lowTimeReached.connect(onLowTimeReached)


func onLowTimeReached() -> void:
	setLowTime(true)


func playSfx(sfxName: String) -> void:
	var stream: AudioStream = SFX_STREAMS.get(sfxName)
	if stream == null:
		push_warning("SoundUtil has no sfx mapped for '%s'" % sfxName)
		return
	var player: AudioStreamPlayer = sfxPlayers[nextSfxIndex]
	nextSfxIndex = (nextSfxIndex + 1) % sfxPlayers.size()
	player.stream = stream
	player.play()


func playBgm(newBgmName: String) -> void:
	if newBgmName == bgmName and bgmPlayer.playing:
		return
	bgmName = newBgmName
	restartBgm()


func stopBgm() -> void:
	bgmPlayer.stop()
	bgmName = ""


## 剩余时间过低时切换加速版 BGM（旧 isLowTime + playLastBgm）
func setLowTime(isLowTimeNow: bool) -> void:
	if isLowTime == isLowTimeNow:
		return
	isLowTime = isLowTimeNow
	if bgmName != "":
		restartBgm()


func restartBgm() -> void:
	var stream: AudioStream = resolveBgmStream()
	if stream == null:
		push_warning("SoundUtil has no bgm mapped for '%s'" % bgmName)
		return
	bgmPlayer.stream = stream
	bgmPlayer.play()


func resolveBgmStream() -> AudioStream:
	var key: String = bgmName
	if isLowTime and BGM_STREAMS.has(bgmName + LOW_TIME_SUFFIX):
		key = bgmName + LOW_TIME_SUFFIX
	return BGM_STREAMS.get(key)
