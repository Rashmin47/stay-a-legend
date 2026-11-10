class_name Visitor
extends CharacterBody2D
## A visitor on the mountain (GD §6, PLAN.md §4.1). One script for every type: differences
## come from VisitorData flags, not subclasses. T13: WALK_TRAIL and LEAVE only.
## Origin is at the feet. Call setup() before adding to the tree.

enum State { WALK_TRAIL, INVESTIGATE, ALARMED, PHOTOGRAPH, LEAVE }

const ARRIVE_DISTANCE: float = 8.0
const DESPAWN_FADE_S: float = 0.4
const BOB_HEIGHT: float = 2.0
const BOB_STRIDE_PX: float = 22.0
const SHADOW_SIZE: Vector2 = Vector2(22.0, 7.0)

@export var data: VisitorData

var state: State = State.WALK_TRAIL
## Last movement direction; the vision cone (T14) points this way.
var facing: Vector2 = Vector2.RIGHT

var _trail: Trail
var _waypoints: PackedVector2Array = []
var _waypoint_index: int = 0
var _leave_target: Vector2 = Vector2.ZERO
var _distance_walked: float = 0.0
var _leaving: bool = false

@onready var _body: Sprite2D = $Body


func setup(trail: Trail, visitor_data: VisitorData) -> void:
	_trail = trail
	data = visitor_data


func _ready() -> void:
	assert(data != null and _trail != null, "Visitor: call setup() before adding to the tree")
	_waypoints = _trail.get_global_waypoints()
	global_position = _waypoints[0]
	_waypoint_index = 1
	if data.idle_texture != null:
		_body.texture = data.idle_texture
		_body.offset.y = -data.idle_texture.get_height() * 0.5
	EventBus.visitor_spawned.emit(self)


func _physics_process(_delta: float) -> void:
	match state:
		State.WALK_TRAIL:
			_walk_trail()
		State.LEAVE:
			_walk_out()


func set_state(new_state: State) -> void:
	if new_state == state:
		return
	state = new_state
	if state == State.LEAVE:
		_leave_target = _nearest_trail_end()
	EventBus.visitor_state_changed.emit(self, state)


func _walk_trail() -> void:
	if _waypoint_index >= _waypoints.size():
		set_state(State.LEAVE)
		return
	if _move_toward(_waypoints[_waypoint_index]):
		_waypoint_index += 1


func _walk_out() -> void:
	if _move_toward(_leave_target):
		_despawn()


## Moves at data.speed; returns true once within ARRIVE_DISTANCE of `target`.
func _move_toward(target: Vector2) -> bool:
	var to_target: Vector2 = target - global_position
	if to_target.length() <= ARRIVE_DISTANCE:
		velocity = Vector2.ZERO
		return true
	facing = to_target.normalized()
	velocity = facing * data.speed
	var start: Vector2 = global_position
	move_and_slide()
	_update_visual(global_position.distance_to(start))
	return false


func _nearest_trail_end() -> Vector2:
	var entrance: Vector2 = _trail.get_entrance()
	var exit_point: Vector2 = _trail.get_exit()
	if global_position.distance_squared_to(entrance) < global_position.distance_squared_to(exit_point):
		return entrance
	return exit_point


func _despawn() -> void:
	if _leaving:
		return
	_leaving = true
	set_physics_process(false)
	EventBus.visitor_left.emit(self)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, DESPAWN_FADE_S)
	tween.tween_callback(queue_free)


func _update_visual(moved: float) -> void:
	_distance_walked += moved
	_body.position.y = -absf(sin(_distance_walked / BOB_STRIDE_PX * PI)) * BOB_HEIGHT
	if absf(facing.x) > 0.1:
		_body.flip_h = facing.x < 0.0


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, SHADOW_SIZE / SHADOW_SIZE.x)
	draw_circle(Vector2.ZERO, SHADOW_SIZE.x, Color(Palette.NIGHT_BLUE, 0.25))
	draw_set_transform_matrix(Transform2D.IDENTITY)
