class_name Yeti
extends CharacterBody2D
## The player. Walk / sneak (hold sneak) / sprint (hold sprint). GD §4, PLAN.md §3.1.
## Origin is at the feet. Draws a placeholder paper-cut blob until real art exists.

enum MoveMode { WALK, SNEAK, SPRINT }

## Placeholder shape, in pixels (ART_STYLE §5: about 96 px tall).
const BODY_HEIGHT: float = 92.0
const BODY_HALF_WIDTH: float = 34.0
const SHAG_POINTS: int = 28
const SHAG_JITTER: float = 4.0
const OUTLINE_WIDTH: float = 2.5
## Visual feedback: bob height per stride and how low the Yeti crouches when sneaking.
const BOB_HEIGHT: float = 3.0
const SNEAK_SQUASH: float = 0.85

var move_mode: MoveMode = MoveMode.WALK
var facing: Vector2 = Vector2.DOWN

var _body_points: PackedVector2Array = []
var _shadow_points: PackedVector2Array = []
var _distance_walked: float = 0.0
var _bob: float = 0.0
var _squash: float = 1.0


func _ready() -> void:
	_body_points = _make_shaggy_ellipse()
	_shadow_points = _ellipse(Vector2.ZERO, BODY_HALF_WIDTH * 0.9, 9.0, 20)


func _physics_process(delta: float) -> void:
	var balance: BalanceData = GameState.balance
	var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	_set_move_mode(_pick_mode(input_dir))

	var target_velocity: Vector2 = input_dir * _speed_for(move_mode, balance)
	velocity = velocity.move_toward(target_velocity, balance.acceleration * delta)
	var start: Vector2 = global_position
	move_and_slide()

	if not input_dir.is_zero_approx():
		facing = input_dir.normalized()
	_update_visual(global_position.distance_to(start), balance)


func _pick_mode(input_dir: Vector2) -> MoveMode:
	if Input.is_action_pressed(&"sneak"):
		return MoveMode.SNEAK
	if Input.is_action_pressed(&"sprint") and not input_dir.is_zero_approx():
		return MoveMode.SPRINT
	return MoveMode.WALK


func _set_move_mode(mode: MoveMode) -> void:
	if mode == move_mode:
		return
	move_mode = mode
	EventBus.move_mode_changed.emit(move_mode)


func _speed_for(mode: MoveMode, balance: BalanceData) -> float:
	match mode:
		MoveMode.SNEAK:
			return balance.sneak_speed
		MoveMode.SPRINT:
			return balance.sprint_speed
	return balance.walk_speed


## Step bob while moving, crouch while sneaking.
func _update_visual(moved: float, balance: BalanceData) -> void:
	var new_bob: float = 0.0
	if moved > 0.01:
		_distance_walked += moved
		new_bob = absf(sin(_distance_walked / balance.stride_px * PI)) * BOB_HEIGHT
	else:
		_distance_walked = 0.0
	var new_squash: float = SNEAK_SQUASH if move_mode == MoveMode.SNEAK else 1.0
	new_squash = lerpf(_squash, new_squash, 0.25)
	if not is_equal_approx(new_bob, _bob) or not is_equal_approx(new_squash, _squash):
		_bob = new_bob
		_squash = new_squash
		queue_redraw()


func _draw() -> void:
	draw_colored_polygon(_shadow_points, Color(Palette.NIGHT_BLUE, 0.25))
	var body_transform: Transform2D = Transform2D(0.0, Vector2(1.0 + (1.0 - _squash) * 0.5, _squash), 0.0, Vector2(0.0, -_bob))
	var body: PackedVector2Array = body_transform * _body_points
	draw_colored_polygon(body, Palette.YETI_FUR)
	var outline: PackedVector2Array = body.duplicate()
	outline.append(body[0])
	draw_polyline(outline, Palette.OUTLINE_INK, OUTLINE_WIDTH, true)
	# Eyes shift toward the facing direction so the player can read where the Yeti looks.
	var eye_center: Vector2 = body_transform * Vector2(0.0, -BODY_HEIGHT * 0.68) + facing * Vector2(8.0, 4.0)
	draw_circle(eye_center + Vector2(-9.0, 0.0), 3.5, Palette.OUTLINE_INK)
	draw_circle(eye_center + Vector2(9.0, 0.0), 3.5, Palette.OUTLINE_INK)


func _make_shaggy_ellipse() -> PackedVector2Array:
	var center: Vector2 = Vector2(0.0, -BODY_HEIGHT * 0.5)
	var points: PackedVector2Array = _ellipse(center, BODY_HALF_WIDTH, BODY_HEIGHT * 0.5, SHAG_POINTS)
	for i: int in points.size():
		if i % 2 == 1:  # Every other point pokes out, like torn paper fur.
			points[i] = center + (points[i] - center) * (1.0 + SHAG_JITTER / BODY_HALF_WIDTH)
	return points


static func _ellipse(center: Vector2, radius_x: float, radius_y: float, count: int) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in count:
		var angle: float = TAU * i / count
		points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points
