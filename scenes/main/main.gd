extends Node2D
## Screen router: menu <-> game <-> game over (PLAN.md §2).
## For now it only paints the Night Blue background.

@onready var _background: ColorRect = $Background


func _ready() -> void:
	InputSetup.register_defaults()
	_background.color = Palette.NIGHT_BLUE
