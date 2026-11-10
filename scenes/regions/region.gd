class_name Region
extends Node2D
## One playable map (PLAN.md §2). Owns its ground, its boundary and the holder nodes that
## gameplay fills: Entrances, Trails, Villages, Covers. RegionData (T28) will point at a scene
## like this one; until then each region scene sets `bounds` in the Inspector.
## Placeholder art only: flat paper-cut ground, no tiles.

const FRAME_WIDTH: float = 12.0
const TUFT_RADIUS: float = 4.0

@export var bounds: Rect2 = Rect2(Vector2.ZERO, Vector2(2560.0, 1440.0))
## Invisible walls just outside `bounds`, so the playable area is exactly `bounds`.
@export var boundary_thickness: float = 32.0
@export var tuft_spacing: float = 96.0

@onready var entrances: Node2D = $Entrances
@onready var trails: Node2D = $Trails
@onready var villages: Node2D = $Villages
@onready var covers: Node2D = $Covers


func _ready() -> void:
	_build_boundary_walls()


## Keeps the camera inside the map; called by game.gd once the region is added.
func apply_camera_limits(camera: Camera2D) -> void:
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)


func _draw() -> void:
	draw_rect(bounds, Palette.SNOW_WHITE)
	# Snow tufts: offset every other row so the grid does not read as a grid.
	var rows: int = int(bounds.size.y / tuft_spacing)
	var cols: int = int(bounds.size.x / tuft_spacing)
	for row: int in rows:
		for col: int in cols:
			var offset: float = tuft_spacing * 0.5 if row % 2 == 1 else 0.0
			var pos: Vector2 = bounds.position + Vector2(
				col * tuft_spacing + offset, row * tuft_spacing)
			draw_circle(pos, TUFT_RADIUS, Palette.GLACIER_BLUE)
	draw_rect(bounds, Palette.ICE_SHADOW, false, FRAME_WIDTH)


func _build_boundary_walls() -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "Boundary"
	body.collision_layer = 1  # World
	body.collision_mask = 0
	add_child(body)
	var half: float = boundary_thickness * 0.5
	_add_wall(body, Vector2(bounds.get_center().x, bounds.position.y - half),
			Vector2(bounds.size.x, boundary_thickness))
	_add_wall(body, Vector2(bounds.get_center().x, bounds.end.y + half),
			Vector2(bounds.size.x, boundary_thickness))
	_add_wall(body, Vector2(bounds.position.x - half, bounds.get_center().y),
			Vector2(boundary_thickness, bounds.size.y))
	_add_wall(body, Vector2(bounds.end.x + half, bounds.get_center().y),
			Vector2(boundary_thickness, bounds.size.y))


func _add_wall(body: StaticBody2D, center: Vector2, size: Vector2) -> void:
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = size
	var collider: CollisionShape2D = CollisionShape2D.new()
	collider.shape = shape
	collider.position = center
	body.add_child(collider)
