extends Node2D
## Screen router: menu <-> game <-> game over (PLAN.md §2).
## For now it paints the Night Blue background and starts the game directly.

const GAME_SCENE: PackedScene = preload("res://scenes/game/game.tscn")

@onready var _background: ColorRect = $Background


func _ready() -> void:
	_background.color = Palette.NIGHT_BLUE
	add_child(GAME_SCENE.instantiate())
