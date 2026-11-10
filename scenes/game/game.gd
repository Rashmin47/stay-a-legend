extends Node2D
## One day of play: world, Yeti, visitors, day controller, HUD (PLAN.md §2 game.tscn tree).

## TEMPORARY greybox ground so movement is visible. Replaced by the region scene in T06.
const TEMP_GROUND_SIZE: Vector2 = Vector2(2560.0, 1440.0)
const TEMP_TUFT_SPACING: float = 96.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, TEMP_GROUND_SIZE), Palette.SNOW_WHITE)
	var rows: int = int(TEMP_GROUND_SIZE.y / TEMP_TUFT_SPACING)
	var cols: int = int(TEMP_GROUND_SIZE.x / TEMP_TUFT_SPACING)
	for row: int in rows:
		for col: int in cols:
			var offset: float = TEMP_TUFT_SPACING * 0.5 if row % 2 == 1 else 0.0
			var pos: Vector2 = Vector2(col * TEMP_TUFT_SPACING + offset, row * TEMP_TUFT_SPACING)
			draw_circle(pos, 4.0, Palette.GLACIER_BLUE)
