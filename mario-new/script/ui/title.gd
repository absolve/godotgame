extends CanvasLayer

@onready var player_titles: Array[Label] = [
	$Bar/Player1Title,
	$Bar/Player2Title,
	$Bar/Player3Title,
	$Bar/Player4Title,
]
@onready var player_scores: Array[Label] = [
	$Bar/Player1Score,
	$Bar/Player2Score,
	$Bar/Player3Score,
	$Bar/Player4Score,
]
@onready var player_coins: Array[Label] = [
	$Bar/Player1Coins,
	$Bar/Player2Coins,
	$Bar/Player3Coins,
	$Bar/Player4Coins,
]
@onready var world_value: Label = $Bar/WorldValue
@onready var time_value: Label = $Bar/TimeValue
@onready var lives_value: Label = $Bar/LivesValue


func _ready() -> void:
	Game.scoreChanged.connect(onScoreChanged)
	Game.coinsChanged.connect(onCoinsChanged)
	Game.livesChanged.connect(onLivesChanged)
	Game.timeChanged.connect(onTimeChanged)
	Game.levelLoaded.connect(onLevelLoaded)
	set_player_score(1, Game.score)
	set_player_coins(1, Game.coins)
	set_lives(Game.lives)
	set_time(int(ceilf(Game.timeRemaining)))


func onScoreChanged(newScore: int) -> void:
	set_player_score(1, newScore)


func onCoinsChanged(newCoins: int) -> void:
	set_player_coins(1, newCoins)


func onLivesChanged(newLives: int) -> void:
	set_lives(newLives)


func onTimeChanged(seconds: int) -> void:
	set_time(seconds)


func onLevelLoaded(levelName: String) -> void:
	set_world(levelName)


func set_player_score(player_index: int, score: int) -> void:
	if not _is_valid_player_index(player_index):
		return
	_activate_player(player_index)
	player_scores[player_index - 1].text = "%07d" % maxi(score, 0)


func set_player_coins(player_index: int, coins: int) -> void:
	if not _is_valid_player_index(player_index):
		return
	_activate_player(player_index)
	player_coins[player_index - 1].text = "x%02d" % maxi(coins, 0)


func set_world(world: String) -> void:
	world_value.text = world


func set_time(seconds: int) -> void:
	time_value.text = "%03d" % maxi(seconds, 0)


func set_lives(lifeCount: int) -> void:
	lives_value.text = "x%02d" % maxi(lifeCount, 0)


func _is_valid_player_index(player_index: int) -> bool:
	if player_index < 1 or player_index > 4:
		push_error("Unsupported player index for title HUD: %d" % player_index)
		return false
	return true


func _activate_player(player_index: int) -> void:
	var player_array_index: int = player_index - 1
	player_titles[player_array_index].remove_theme_color_override("font_color")
	player_scores[player_array_index].remove_theme_color_override("font_color")
	player_coins[player_array_index].remove_theme_color_override("font_color")
