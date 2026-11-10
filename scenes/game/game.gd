extends Node2D
## One day of play: world, Yeti, visitors, day controller, HUD (PLAN.md §2 game.tscn tree).
## The region is instanced here and pushed behind everything; RegionData picks the scene in T28.

const REGION_SCENE: PackedScene = preload("res://scenes/regions/langtang.tscn")

@onready var _yeti: Yeti = $Yeti
@onready var _camera: Camera2D = $Yeti/Camera2D


func _ready() -> void:
	var region: Region = REGION_SCENE.instantiate() as Region
	add_child(region)
	move_child(region, 0)
	region.apply_camera_limits(_camera)
	_yeti.global_position = region.bounds.get_center()
	_camera.reset_smoothing()
