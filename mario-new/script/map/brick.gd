class_name Brick
extends BumpableTile
## Brick —— 砖块图块：大形态顶碎并生成 4 块碎片，小形态只弹跳（DESIGN.md §5.2）。

const PIECE_OFFSETS: Array[Vector2] = [
	Vector2(-8, -8),
	Vector2(8, -8),
	Vector2(-8, 8),
	Vector2(8, 8),
]
const PIECE_VELOCITIES: Array[Vector2] = [
	Vector2(-110, -290),
	Vector2(110, -290),
	Vector2(-90, -170),
	Vector2(90, -170),
]


func startBumped(isBigMario: bool) -> void:
	if not isBigMario:
		super(isBigMario)
		return
	breakApart()


func breakApart() -> void:
	SoundUtil.playSfx("brickBreak")
	Game.addScore(GameType.BRICK_SCORE)
	Game.brickBroken.emit(global_position)
	for i: int in PIECE_OFFSETS.size():
		spawnPiece(PIECE_OFFSETS[i], PIECE_VELOCITIES[i])
	queue_free()


func spawnPiece(offset: Vector2, pieceVelocity: Vector2) -> void:
	var piece: BrickPiece = GameType.BRICK_PIECE_SCENE.instantiate() as BrickPiece
	piece.position = global_position + offset
	get_parent().add_child(piece)
	piece.launch(pieceVelocity)
