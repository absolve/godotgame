class_name StaticTile
extends StaticBody2D

const TERRAIN_LAYER: int = 1
const BUMPABLE_LAYER: int = 64

var tileType: String = ""

@onready var tileVisual: Polygon2D = $visual


func configure(tileData: Dictionary) -> void:
	tileType = str(tileData.get("type", ""))
	add_to_group(tileType)
	var tileX: float = float(tileData.get("x", 0))
	var tileY: float = float(tileData.get("y", 0))
	var offsetX: float = float(tileData.get("offsetX", 0))
	var offsetY: float = float(tileData.get("offsetY", 0))
	position = Vector2(
		(tileX + 0.5) * GameType.BLOCK_SIZE + offsetX,
		(tileY + 0.5) * GameType.BLOCK_SIZE + offsetY
	)
	collision_layer = TERRAIN_LAYER

	# brick/box 的外观由各自子场景决定，这里只给通用图块补占位色
	match tileType:
		"brick", "box":
			collision_layer |= BUMPABLE_LAYER
		"pipe":
			tileVisual.color = Color(0.12, 0.62, 0.18)
		"collision":
			tileVisual.color = Color(0.35, 0.35, 0.38)
		_:
			push_warning("StaticTile received unsupported tile type '%s'" % tileType)
