class_name Visitor
extends CharacterBody2D
## A visitor on the mountain (GD §6, PLAN.md §4.1). One script for every type: differences
## come from VisitorData flags, not subclasses. States so far: WALK_TRAIL and LEAVE (T15 adds
## the rest). Looks for the Yeti every scan_interval_s and fills `notice` (0..1).
## Origin is at the feet. Call setup() before adding to the tree.

enum State { WALK_TRAIL, INVESTIGATE, ALARMED, PHOTOGRAPH, LEAVE }

const ARRIVE_DISTANCE: float = 8.0
const DESPAWN_FADE_S: float = 0.4
const BOB_HEIGHT: float = 2.0
const BOB_STRIDE_PX: float = 22.0
const SHADOW_SIZE: Vector2 = Vector2(22.0, 7.0)
## Notice UI above the head (visitor art is about 72 px tall in game).
const NOTICE_BAR_Y: float = -84.0
const NOTICE_BAR_SIZE: Vector2 = Vector2(40.0, 6.0)
const BADGE_Y: float = -104.0
const BADGE_RADIUS: float = 10.0

@export var data: VisitorData

var state: State = State.WALK_TRAIL
## Last movement direction; the vision cone turns toward it.
var facing: Vector2 = Vector2.RIGHT
## 0..1. investigate_at shows "?", 1.0 shows "!" (states react in T15).
var notice: float = 0.0

var _target: Yeti
## Mirrors EventBus.hide_changed (emitted by the Yeti from T09).
var _target_hidden: bool = false
var _scan_timer: Timer
var _trail: Trail
var _waypoints: PackedVector2Array = []
var _waypoint_index: int = 0
var _leave_target: Vector2 = Vector2.ZERO
var _distance_walked: float = 0.0
var _leaving: bool = false

@onready var _body: Sprite2D = $Body
@onready var _cone: VisionCone = $VisionCone


## `target` is the Yeti this visitor looks for.
func setup(trail: Trail, visitor_data: VisitorData, target: Yeti) -> void:
	_trail = trail
	data = visitor_data
	_target = target


func _ready() -> void:
	assert(data != null and _trail != null, "Visitor: call setup() before adding to the tree")
	_waypoints = _trail.get_global_waypoints()
	global_position = _waypoints[0]
	_waypoint_index = 1
	if _waypoints.size() > 1:
		facing = (_waypoints[1] - _waypoints[0]).normalized()
	if data.idle_texture != null:
		_body.texture = data.idle_texture
		_body.offset.y = -data.idle_texture.get_height() * 0.5
	_cone.setup(data.vision_range, data.vision_angle_deg)
	_cone.rotation = facing.angle()
	EventBus.hide_changed.connect(_on_hide_changed)
	_scan_timer = Timer.new()
	_scan_timer.wait_time = GameState.balance.scan_interval_s
	_scan_timer.process_callback = Timer.TIMER_PROCESS_PHYSICS  # Raycasts need the physics step.
	_scan_timer.autostart = true
	_scan_timer.timeout.connect(_scan)
	add_child(_scan_timer)
	EventBus.visitor_spawned.emit(self)


func _physics_process(_delta: float) -> void:
	_cone.rotation = lerp_angle(_cone.rotation, facing.angle(), GameState.balance.cone_turn_rate)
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


## Looks for the Yeti and updates `notice`. Runs on the scan timer.
func _scan() -> void:
	var balance: BalanceData = GameState.balance
	var old_notice: float = notice
	notice = VisionCone.notice_step(notice, _yeti_exposure(balance), balance.scan_interval_s,
			balance.notice_time_s * data.notice_time_mult, balance.notice_decay_per_s)
	_cone.notice = notice
	if not is_equal_approx(old_notice, notice):
		queue_redraw()


## Exposure per second if the Yeti is visible right now, else 0.
func _yeti_exposure(balance: BalanceData) -> float:
	if _target == null or not is_instance_valid(_target):
		return 0.0
	var eye: Vector2 = _cone.global_position
	var yeti_pos: Vector2 = _target.global_position
	var distance: float = eye.distance_to(yeti_pos)
	if _target_hidden and not data.ignores_cover and distance > balance.close_detect_px:
		return 0.0
	if not VisionCone.in_cone(eye, _cone.get_facing(), yeti_pos, _cone.cone_range, _cone.half_angle):
		return 0.0
	if _cone.is_blocked(eye, yeti_pos):
		return 0.0
	return VisionCone.exposure(distance, _cone.cone_range, _mode_mult(balance),
			balance.exposure_near, balance.exposure_far)


func _mode_mult(balance: BalanceData) -> float:
	match _target.move_mode:
		Yeti.MoveMode.SNEAK:
			return balance.exposure_sneak_mult
		Yeti.MoveMode.SPRINT:
			return balance.exposure_sprint_mult
	return 1.0


func _on_hide_changed(is_hidden: bool) -> void:
	_target_hidden = is_hidden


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
	_scan_timer.stop()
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
	if notice > 0.01:
		_draw_notice_bar()
	if notice >= 1.0:
		_draw_badge(true)
	elif notice >= GameState.balance.investigate_at:
		_draw_badge(false)


func _draw_notice_bar() -> void:
	var color: Color = Palette.TEAHOUSE_AMBER.lerp(Palette.PRAYER_FLAG_RED, notice)
	var origin: Vector2 = Vector2(-NOTICE_BAR_SIZE.x * 0.5, NOTICE_BAR_Y)
	draw_rect(Rect2(origin, NOTICE_BAR_SIZE), Color(Palette.NIGHT_BLUE, 0.7))
	draw_rect(Rect2(origin, Vector2(NOTICE_BAR_SIZE.x * notice, NOTICE_BAR_SIZE.y)), color)


## "?" (curious) or "!" (spotted), drawn as shapes so they read without color or text.
func _draw_badge(alert: bool) -> void:
	var center: Vector2 = Vector2(0.0, BADGE_Y)
	var ink: Color = Palette.PRAYER_FLAG_RED if alert else Palette.OUTLINE_INK
	draw_circle(center, BADGE_RADIUS, Palette.SNOW_WHITE)
	draw_arc(center, BADGE_RADIUS, 0.0, TAU, 24, Palette.OUTLINE_INK, 1.5, true)
	if alert:
		draw_rect(Rect2(center + Vector2(-1.5, -7.0), Vector2(3.0, 9.0)), ink)
	else:
		draw_arc(center + Vector2(0.0, -2.5), 3.5, PI, TAU + PI * 0.5, 12, ink, 2.0, true)
		draw_line(center + Vector2(0.0, 1.0), center + Vector2(0.0, 3.0), ink, 2.0)
	draw_circle(center + Vector2(0.0, 5.5), 1.6, ink)
