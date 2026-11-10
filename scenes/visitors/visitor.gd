class_name Visitor
extends CharacterBody2D
## A visitor on the mountain (GD §6, PLAN.md §4.1). One script for every type: differences
## come from VisitorData flags, not subclasses. Looks for the Yeti every scan_interval_s and
## fills `notice` (0..1):
##   WALK_TRAIL -(notice >= investigate_at)-> INVESTIGATE (walk to last sighting, give up after a while)
##   any -(notice = 1)-> ALARMED (stop, face, photo_windup_s countdown ring) -> PHOTOGRAPH (re-check:
##   caught or blurry) -> caught: LEAVE (ASSUMPTION: done, stops reacting) / blurry: WALK_TRAIL.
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
## Feedback: wind-up jitter, photo flash, leaving cone dims.
const WINDUP_JITTER_PX: float = 1.5
const FLASH_Y: float = -50.0
const CAUGHT_FLASH_RADIUS: float = 70.0
const BLURRY_FLASH_RADIUS: float = 40.0
const FLASH_FADE_S: float = 0.35
const CAUGHT_SHAKE: float = 6.0
const CAUGHT_SHAKE_S: float = 0.25
const LEAVING_CONE_OPACITY_MULT: float = 0.35
## Feedback when a visitor finds prints: a little hop, then it studies them for a moment.
const TRACK_HOP_PX: float = 8.0
const TRACK_LOOK_S: float = 0.8

@export var data: VisitorData

var state: State = State.WALK_TRAIL
## Last movement direction; the vision cone turns toward it.
var facing: Vector2 = Vector2.RIGHT
## 0..1. investigate_at shows "?", 1.0 shows "!".
var notice: float = 0.0
## True after this visitor caught the Yeti on camera.
var got_photo: bool = false

var _target: Yeti
## Mirrors EventBus.hide_changed (emitted by the Yeti from T09).
var _target_hidden: bool = false
var _last_seen_pos: Vector2 = Vector2.ZERO
var _investigate_target: Vector2 = Vector2.ZERO
var _investigate_time: float = 0.0
## &"yeti" (walk to last sighting) or &"track" (walk to prints and inspect them).
var _investigate_kind: StringName = &"yeti"
var _track_spot: Vector2 = Vector2.ZERO
var _inspected: bool = false
var _footprints: FootprintLayer
var _scan_timer: Timer
## One-shot: wind-up (ALARMED) and the hold after the shutter (PHOTOGRAPH).
var _state_timer: Timer
var _flash_alpha: float = 0.0
var _flash_radius: float = 0.0
var _flash_color: Color = Palette.SNOW_WHITE
var _trail: Trail
var _waypoints: PackedVector2Array = []
var _waypoint_index: int = 0
var _leave_target: Vector2 = Vector2.ZERO
var _distance_walked: float = 0.0
var _leaving: bool = false

@onready var _body: Sprite2D = $Body
@onready var _cone: VisionCone = $VisionCone


## `target` is the Yeti this visitor looks for; `footprints` lets it spot tracks.
func setup(trail: Trail, visitor_data: VisitorData, target: Yeti, footprints: FootprintLayer = null) -> void:
	_trail = trail
	data = visitor_data
	_target = target
	_footprints = footprints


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
	_state_timer = Timer.new()
	_state_timer.one_shot = true
	_state_timer.process_callback = Timer.TIMER_PROCESS_PHYSICS  # The photo re-check raycasts.
	_state_timer.timeout.connect(_on_state_timer)
	add_child(_state_timer)
	EventBus.visitor_spawned.emit(self)


func _physics_process(delta: float) -> void:
	_cone.rotation = lerp_angle(_cone.rotation, facing.angle(), GameState.balance.cone_turn_rate)
	match state:
		State.WALK_TRAIL:
			_walk_trail()
		State.INVESTIGATE:
			_investigate_step(delta)
		State.ALARMED:
			_windup_step()
		State.LEAVE:
			_walk_out()


func set_state(new_state: State) -> void:
	if new_state == state:
		return
	var balance: BalanceData = GameState.balance
	state = new_state
	_body.position.x = 0.0
	match state:
		State.INVESTIGATE:
			_investigate_time = 0.0
			_inspected = false
			if _investigate_kind == &"track":
				_investigate_target = _clamped_target(_track_spot, balance.investigate_max_px)
			else:
				_investigate_target = _clamped_target(_last_seen_pos, balance.investigate_max_px)
				EventBus.visitor_noticed.emit(self, &"yeti", _last_seen_pos)
		State.ALARMED:
			velocity = Vector2.ZERO
			_state_timer.start(balance.photo_windup_s)
		State.PHOTOGRAPH:
			_state_timer.start(balance.photo_hold_s)
		State.LEAVE:
			_leave_target = _nearest_trail_end()
			_cone.opacity *= LEAVING_CONE_OPACITY_MULT
			_cone.queue_redraw()
	queue_redraw()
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


## Walks toward the last sighting (or the prints), then looks around until giving up.
func _investigate_step(delta: float) -> void:
	_investigate_time += delta
	if _investigate_time >= GameState.balance.investigate_give_up_s:
		set_state(State.WALK_TRAIL)
		return
	var arrived: bool = _move_toward(_investigate_target)
	if arrived and _investigate_kind == &"track" and not _inspected:
		_inspect_tracks()


## At the prints: if they are still there, report them (Proof via GameState) with a hop.
## Erased or faded prints: nothing to report. Either way, linger briefly, then go back.
func _inspect_tracks() -> void:
	var balance: BalanceData = GameState.balance
	_inspected = true
	var found: int = 0
	if _footprints != null:
		found = _footprints.report_trail(_investigate_target, balance.track_report_radius_px)
	if found > 0:
		EventBus.visitor_noticed.emit(self, &"track", _investigate_target)
		var hop: Tween = create_tween()
		hop.tween_property(_body, "position:y", -TRACK_HOP_PX, 0.1)
		hop.tween_property(_body, "position:y", 0.0, 0.12)
	# Look at the spot for TRACK_LOOK_S, then the give-up timer sends it back to the trail.
	_investigate_time = maxf(_investigate_time, balance.investigate_give_up_s - TRACK_LOOK_S)


## Stands still facing the last sighting; the jitter and ring show the countdown.
func _windup_step() -> void:
	var to_sighting: Vector2 = _last_seen_pos - global_position
	if not to_sighting.is_zero_approx():
		facing = to_sighting.normalized()
	_body.position.x = sin(Time.get_ticks_msec() * 0.06) * WINDUP_JITTER_PX
	queue_redraw()


func _on_state_timer() -> void:
	match state:
		State.ALARMED:
			_take_photo()
		State.PHOTOGRAPH:
			if got_photo:
				set_state(State.LEAVE)
			else:
				notice = GameState.balance.notice_after_photo
				_cone.notice = notice
				set_state(State.WALK_TRAIL)


## The shutter: the Yeti must STILL be visible right now to be caught.
func _take_photo() -> void:
	var caught: bool = _yeti_exposure(GameState.balance) > 0.0
	got_photo = caught
	if caught:
		_flash(Palette.SNOW_WHITE, CAUGHT_FLASH_RADIUS)
		EventBus.shake_requested.emit(CAUGHT_SHAKE, CAUGHT_SHAKE_S)
	else:
		_flash(Palette.GLACIER_BLUE, BLURRY_FLASH_RADIUS)
		var wobble: Tween = create_tween()
		wobble.tween_property(_body, "rotation", 0.15, 0.08)
		wobble.tween_property(_body, "rotation", -0.15, 0.12)
		wobble.tween_property(_body, "rotation", 0.0, 0.08)
	set_state(State.PHOTOGRAPH)
	EventBus.photo_taken.emit(self, caught, _target.global_position if caught else _last_seen_pos)


func _flash(color: Color, radius: float) -> void:
	_flash_color = color
	_flash_radius = radius
	var tween: Tween = create_tween()
	tween.tween_method(_set_flash_alpha, 1.0, 0.0, FLASH_FADE_S)


func _set_flash_alpha(value: float) -> void:
	_flash_alpha = value
	queue_redraw()


## Limits how far an investigation can pull a visitor off its trail.
func _clamped_target(point: Vector2, max_distance: float) -> Vector2:
	var offset: Vector2 = point - global_position
	if offset.length() <= max_distance:
		return point
	return global_position + offset.normalized() * max_distance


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
	if state == State.ALARMED or state == State.PHOTOGRAPH:
		return  # Committed to the photo; the shutter does its own check.
	var balance: BalanceData = GameState.balance
	var old_notice: float = notice
	var seen_exposure: float = 0.0 if state == State.LEAVE else _yeti_exposure(balance)
	if seen_exposure > 0.0:
		_last_seen_pos = _target.global_position
		EventBus.yeti_in_view.emit(self)
	var notice_time: float = balance.notice_time_s * data.notice_time_mult
	var track_exposure: float = 0.0
	if seen_exposure <= 0.0 and state == State.WALK_TRAIL:
		track_exposure = _track_exposure(balance)
	if track_exposure > 0.0:
		# Tracks raise curiosity only up to "?": they never trigger a photo on their own.
		var raised: float = VisionCone.notice_step(notice, track_exposure, balance.scan_interval_s,
				notice_time, balance.notice_decay_per_s)
		notice = minf(raised, maxf(notice, balance.investigate_at))
	else:
		notice = VisionCone.notice_step(notice, seen_exposure, balance.scan_interval_s,
				notice_time, balance.notice_decay_per_s)
	_cone.notice = notice
	if not is_equal_approx(old_notice, notice):
		queue_redraw()
	_react_to_notice(seen_exposure > 0.0, balance)


func _react_to_notice(seen_now: bool, balance: BalanceData) -> void:
	match state:
		State.WALK_TRAIL, State.INVESTIGATE:
			if notice >= 1.0:
				set_state(State.ALARMED)
			elif state == State.WALK_TRAIL and notice >= balance.investigate_at:
				_investigate_kind = &"yeti" if seen_now else &"track"
				set_state(State.INVESTIGATE)
			elif state == State.INVESTIGATE and seen_now:
				_investigate_kind = &"yeti"
				_investigate_target = _clamped_target(_last_seen_pos, balance.investigate_max_px)


## Notice per second from the strongest unreported print in sight (0 if none).
func _track_exposure(balance: BalanceData) -> float:
	if _footprints == null:
		return 0.0
	var eye: Vector2 = _cone.global_position
	var footprint: FootprintLayer.Footprint = _footprints.strongest_unreported_in_cone(eye,
			_cone.get_facing(), _cone.cone_range * balance.track_sight_mult, _cone.half_angle,
			balance.track_min_strength)
	if footprint == null or _cone.is_blocked(eye, footprint.position):
		return 0.0
	_track_spot = footprint.position
	return footprint.strength() * balance.track_exposure * (0.5 + data.curiosity)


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
	_state_timer.stop()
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
	if _flash_alpha > 0.0:
		draw_circle(Vector2(0.0, FLASH_Y), _flash_radius * (1.5 - _flash_alpha * 0.5), Color(_flash_color, _flash_alpha * 0.8))
	if state == State.LEAVE:
		return  # Done reacting: no bar, no badge.
	if notice > 0.01:
		_draw_notice_bar()
	if notice >= 1.0 or state == State.ALARMED or state == State.PHOTOGRAPH:
		_draw_badge(true)
		if state == State.ALARMED:
			_draw_windup_ring()
	elif notice >= GameState.balance.investigate_at:
		_draw_badge(false)


## Countdown to the shutter around the "!" badge: escape before it closes.
func _draw_windup_ring() -> void:
	var progress: float = 1.0 - _state_timer.time_left / _state_timer.wait_time
	var start: float = -PI * 0.5
	draw_arc(Vector2(0.0, BADGE_Y), BADGE_RADIUS + 4.0, start, start + TAU * progress, 24,
			Palette.PRAYER_FLAG_RED, 3.0, true)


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
