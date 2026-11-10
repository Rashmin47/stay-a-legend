extends Node2D
## One day of play: world, Yeti, visitors, day controller, HUD (PLAN.md §2 game.tscn tree).
## The region is instanced here and pushed behind everything; RegionData picks the scene in T28.

const REGION_SCENE: PackedScene = preload("res://scenes/regions/langtang.tscn")
const VISITOR_SCENE: PackedScene = preload("res://scenes/visitors/visitor.tscn")
## Debug spawn (F2) until the wave spawner (T30). F2 cycles types from T35.
const DEBUG_VISITOR: VisitorData = preload("res://content/visitors/trekker.tres")

var _region: Region
## Holds every visitor. Drawn under the Yeti until y-sorting arrives with props (T42).
var _visitors: Node2D

@onready var _yeti: Yeti = $Yeti
@onready var _footprints: FootprintLayer = $FootprintLayer
@onready var _camera: Camera2D = $Yeti/Camera2D


func _ready() -> void:
	_region = REGION_SCENE.instantiate() as Region
	add_child(_region)
	move_child(_region, 0)
	_region.apply_camera_limits(_camera)
	_visitors = Node2D.new()
	_visitors.name = "Visitors"
	add_child(_visitors)
	move_child(_visitors, _yeti.get_index())
	_yeti.global_position = _region.bounds.get_center()
	_camera.reset_smoothing()


func spawn_visitor(visitor_data: VisitorData, trail_index: int = 0) -> Visitor:
	var trails: Array[Node] = _region.trails.get_children()
	if trail_index >= trails.size():
		push_error("Game: region has no trail %d" % trail_index)
		return null
	var visitor: Visitor = VISITOR_SCENE.instantiate() as Visitor
	visitor.setup(trails[trail_index] as Trail, visitor_data, _yeti, _footprints)
	_visitors.add_child(visitor)
	return visitor


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F2:
		spawn_visitor(DEBUG_VISITOR)
		get_viewport().set_input_as_handled()
