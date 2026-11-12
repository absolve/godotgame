class_name Bg
extends Node2D
## Bg —— 背景装饰图块：纯渲染、无碰撞、无物理（DESIGN.md §5.2）。
##
## spriteIndex 直接对应 `sprite/bg_frames.tres` 里的动画名（旧版 bg.gd 同规则）。

var spriteIndex: int = 0

@onready var ani: AnimatedSprite2D = $ani


func _ready() -> void:
	add_to_group("bg")


func configure(tileData: Dictionary) -> void:
	var tileX: float = float(tileData.get("x", 0))
	var tileY: float = float(tileData.get("y", 0))
	position = Vector2(
		(tileX + 0.5) * GameType.BLOCK_SIZE,
		(tileY + 0.5) * GameType.BLOCK_SIZE
	)
	spriteIndex = int(tileData.get("spriteIndex", 0))
	applyFrame()


func applyFrame() -> void:
	var frameCount: int = ani.sprite_frames.get_animation_names().size()
	if spriteIndex < 0 or spriteIndex >= frameCount:
		push_warning("Bg spriteIndex %d out of range (0..%d)" % [spriteIndex, frameCount - 1])
		spriteIndex = 0
	ani.play(str(spriteIndex))
