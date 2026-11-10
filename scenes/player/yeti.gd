class_name Yeti
extends CharacterBody2D
## The player. Walk / sneak (hold sneak) / sprint (hold sprint). GD §4, PLAN.md §3.1.
## Origin is at the feet; the Body sprite draws the current pose with a paper shadow.

enum MoveMode { WALK, SNEAK, SPRINT }

## Sprite is 2x art shown at scale 0.5, so the Yeti reads about 96 px tall (ART_STYLE §5).
const SPRITE_FACES_RIGHT: bool = true
const SHADOW_HALF_WIDTH: float = 30.0
const SHADOW_HALF_HEIGHT: float = 9.0
const SHADOW_POINTS: int = 20
## Visual feedback: bob height per stride, and the crouch squash while sneaking.
const BOB_HEIGHT: float = 3.0
## The sneak texture is already crouched, so this stays 1 until T11 animates the stretch.
const SNEAK_SQUASH: float = 1.0

## Hiding feedback: fade to half alpha with a small paper wobble while in cover.
const HIDDEN_ALPHA: float = 0.5
const HIDE_WOBBLE: float = 0.09

## Erase tracks (T10): hold the key and stand still to brush the prints around the feet away.
const ERASE_RING_RADIUS: float = 26.0
const ERASE_RING_WIDTH: float = 4.0
const ERASE_RING_POINTS: int = 32

## Juice (T11): snow kicked up while sprinting and a squash-stretch on every mode change.
const SNOW_PUFF: PackedScene = preload("res://scenes/fx/snow_puff.tscn")
const PUFF_INTERVAL_S: float = 0.18
const STRETCH_SQUASH: Vector2 = Vector2(1.12, 0.88)
const STRETCH_OVERSHOOT: Vector2 = Vector2(0.94, 1.06)

## Plantable clues (T22). Tab cycles, Q plants the selected one.
const CLUE_SCENE: PackedScene = preload("res://scenes/world/clue.tscn")
const CLUE_PATHS: Array[String] = [
	"res://content/clues/fur.tres",
	"res://content/clues/footprint.tres",
	"res://content/clues/howl.tres",
]

## Idle frame; also used for walking and sprinting. Both set in yeti.tscn.
@export var idle_texture: Texture2D
@export var sneak_texture: Texture2D

@onready var _body: Sprite2D = $Body

var move_mode: MoveMode = MoveMode.WALK
var facing: Vector2 = Vector2.DOWN
## Sprint fuel (GD §9): drains while sprinting, refills whenever the Yeti is not sprinting.
var stamina: float = 0.0
## True while standing in a cover zone (T09); visitors cannot see a hidden Yeti outside
## their close-detect radius. Named is_hidden because CharacterBody2D already has `hidden`.
var is_hidden: bool = false

var _cover_count: int = 0
var _hide_tween: Tween = null
var _erase_progress: float = 0.0
var _footprints: FootprintLayer = null
var _puff_timer: float = 0.0
var _stretch: Vector2 = Vector2.ONE
var _stretch_tween: Tween = null
var _clues: Array[ClueData] = []
var _clue_index: int = 0
var _clue_cooldown: float = 0.0

var _shadow_points: PackedVector2Array = []
var _body_base_scale: Vector2 = Vector2.ONE
var _distance_walked: float = 0.0
var _stride_progress: float = 0.0
var _bob: float = 0.0
var _squash: float = 1.0


func _ready() -> void:
	_shadow_points = _ellipse(Vector2.ZERO, SHADOW_HALF_WIDTH, SHADOW_HALF_HEIGHT, SHADOW_POINTS)
	_body_base_scale = _body.scale
	_refresh_pose()
	stamina = GameState.balance.stamina_max
	_footprints = get_tree().get_first_node_in_group(FootprintLayer.GROUP) as FootprintLayer
	for path: String in CLUE_PATHS:
		var clue: ClueData = load(path) as ClueData
		if clue != null:
			_clues.append(clue)
	# Deferred, so the HUD (added after the Yeti) has connected before the first signal.
	_emit_stamina.call_deferred()
	_emit_clue_selected.call_deferred()


func _physics_process(delta: float) -> void:
	var balance: BalanceData = GameState.balance
	var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	_handle_clue_input(delta)
	_set_move_mode(_pick_mode(input_dir))

	var target_velocity: Vector2 = input_dir * _speed_for(move_mode, balance)
	velocity = velocity.move_toward(target_velocity, balance.acceleration * delta)
	var start: Vector2 = global_position
	move_and_slide()

	if not input_dir.is_zero_approx():
		facing = input_dir.normalized()
	var moved: float = global_position.distance_to(start)
	_leave_tracks(moved, balance)
	_update_stamina(delta, balance)
	_update_erase(delta, input_dir, balance)
	_update_juice(delta, moved)
	_update_visual(moved, balance)


func _pick_mode(input_dir: Vector2) -> MoveMode:
	if Input.is_action_pressed(&"sneak"):
		return MoveMode.SNEAK
	if Input.is_action_pressed(&"sprint") and stamina > 0.0 and not input_dir.is_zero_approx():
		return MoveMode.SPRINT
	return MoveMode.WALK


## Sprinting burns stamina; walking, sneaking and standing all refill it (GD §9).
## Hitting zero drops the Yeti back to walking on the next frame.
func _update_stamina(delta: float, balance: BalanceData) -> void:
	if move_mode == MoveMode.SPRINT:
		stamina -= balance.sprint_cost_per_s * delta
	else:
		# Cover makes breathing back easier (GD §4: hiding regenerates stamina).
		var regen: float = balance.stamina_regen_per_s
		if is_hidden:
			regen *= balance.cover_regen_mult
		stamina += regen * delta
	var clamped: float = clampf(stamina, 0.0, balance.stamina_max)
	if is_equal_approx(clamped, stamina):
		return
	stamina = clamped
	_emit_stamina()


## Called by every Cover the Yeti walks into. Zones are counted, so standing between two
## rocks does not flicker when one zone ends.
func enter_cover() -> void:
	_cover_count += 1
	_set_hidden(true)


func exit_cover() -> void:
	_cover_count = maxi(0, _cover_count - 1)
	_set_hidden(_cover_count > 0)


func _set_hidden(value: bool) -> void:
	if value == is_hidden:
		return
	is_hidden = value
	EventBus.hide_changed.emit(is_hidden)
	_play_hide_tween()


## Fades to half alpha and wobbles like a paper cut-out, then settles.
func _play_hide_tween() -> void:
	if _hide_tween != null:
		_hide_tween.kill()
	_hide_tween = create_tween().set_parallel(true)
	_hide_tween.tween_property(_body, "modulate:a", HIDDEN_ALPHA if is_hidden else 1.0, 0.18)
	_hide_tween.tween_property(_body, "rotation", HIDE_WOBBLE if is_hidden else -HIDE_WOBBLE * 0.5, 0.1)
	_hide_tween.chain().tween_property(_body, "rotation", 0.0, 0.3) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _emit_stamina() -> void:
	EventBus.stamina_changed.emit(stamina, GameState.balance.stamina_max)


## Tab cycles the selected clue; Q plants it if stamina and cooldown allow (T22).
func _handle_clue_input(delta: float) -> void:
	_clue_cooldown = maxf(_clue_cooldown - delta, 0.0)
	if Input.is_action_just_pressed(&"cycle_clue"):
		_cycle_clue()
	if Input.is_action_just_pressed(&"plant_clue"):
		_try_plant_clue()


func _cycle_clue() -> void:
	if _clues.is_empty():
		return
	_clue_index = (_clue_index + 1) % _clues.size()
	_emit_clue_selected()


func _emit_clue_selected() -> void:
	if _clues.is_empty():
		return
	EventBus.clue_selected.emit(_clues[_clue_index])


func _try_plant_clue() -> void:
	if _clues.is_empty():
		return
	var clue: ClueData = _clues[_clue_index]
	if _clue_cooldown > 0.0 or stamina < clue.stamina_cost:
		_play_no_wobble()
		return
	stamina = maxf(stamina - clue.stamina_cost, 0.0)
	_emit_stamina()
	_clue_cooldown = clue.cooldown_s
	_spawn_clue(clue)


func _spawn_clue(clue: ClueData) -> void:
	var clue_node: Clue = CLUE_SCENE.instantiate() as Clue
	clue_node.setup(clue)
	_clue_holder().add_child(clue_node)
	clue_node.global_position = global_position
	_spawn_puff()
	EventBus.clue_planted.emit(clue, clue_node.global_position)


## Clues live under Game/Clues so they draw under the Yeti.
func _clue_holder() -> Node:
	var parent: Node = get_parent()
	var holder: Node = parent.get_node_or_null("Clues")
	return holder if holder != null else parent


## Refusal feedback: a quick vertical "no" squash.
func _play_no_wobble() -> void:
	var tween: Tween = _restart_stretch_tween()
	tween.tween_property(self, "_stretch", Vector2(0.9, 1.12), 0.05)
	tween.tween_property(self, "_stretch", Vector2(1.06, 0.94), 0.06)
	tween.tween_property(self, "_stretch", Vector2.ONE, 0.08)


func _restart_stretch_tween() -> Tween:
	if _stretch_tween != null:
		_stretch_tween.kill()
	_stretch_tween = create_tween()
	return _stretch_tween


## Holding erase fills a ring; any movement cancels it and restarts the timer (T10).
func _update_erase(delta: float, input_dir: Vector2, balance: BalanceData) -> void:
	if not Input.is_action_pressed(&"erase") or not input_dir.is_zero_approx():
		_reset_erase()
		return
	var erase_time: float = maxf(GameState.get_stat(&"erase_time", balance.erase_time_s), 0.01)
	_erase_progress = minf(_erase_progress + delta / erase_time, 1.0)
	queue_redraw()
	if _erase_progress >= 1.0:
		_finish_erase(balance)


func _reset_erase() -> void:
	if _erase_progress <= 0.0:
		return
	_erase_progress = 0.0
	queue_redraw()


func _finish_erase(balance: BalanceData) -> void:
	_erase_progress = 0.0
	queue_redraw()
	if _footprints == null:
		return
	var erased: int = _footprints.erase_in_radius(global_position, balance.erase_radius_px)
	if erased > 0:
		EventBus.tracks_erased.emit(erased, global_position)


func _set_move_mode(mode: MoveMode) -> void:
	if mode == move_mode:
		return
	move_mode = mode
	_refresh_pose()
	_play_mode_stretch()
	EventBus.move_mode_changed.emit(move_mode)


## Swaps to the crouched pose while sneaking. The sprite is centred, so its offset
## keeps the feet on the origin whatever the texture height is.
func _refresh_pose() -> void:
	var texture: Texture2D = sneak_texture if move_mode == MoveMode.SNEAK else idle_texture
	if texture == null:
		return
	_body.texture = texture
	_body.offset.y = -texture.get_height() * 0.5


## One footprint per stride; depth (how visible and long-lasting) depends on the move mode.
func _leave_tracks(moved: float, balance: BalanceData) -> void:
	if moved <= 0.01:
		return
	_stride_progress += moved
	if _stride_progress < balance.stride_px:
		return
	_stride_progress -= balance.stride_px
	EventBus.footprint_placed.emit(global_position, _track_depth_for(move_mode, balance))


func _track_depth_for(mode: MoveMode, balance: BalanceData) -> float:
	match mode:
		MoveMode.SNEAK:
			return balance.track_depth_sneak
		MoveMode.SPRINT:
			return balance.track_depth_sprint
	return balance.track_depth_walk


func _speed_for(mode: MoveMode, balance: BalanceData) -> float:
	match mode:
		MoveMode.SNEAK:
			return balance.sneak_speed
		MoveMode.SPRINT:
			return balance.sprint_speed
	return balance.walk_speed


## Step bob and crouch squash now live on the sprite, so the shadow stays put.
func _update_visual(moved: float, balance: BalanceData) -> void:
	var new_bob: float = 0.0
	if moved > 0.01:
		_distance_walked += moved
		new_bob = absf(sin(_distance_walked / balance.stride_px * PI)) * BOB_HEIGHT
	else:
		_distance_walked = 0.0
	var new_squash: float = SNEAK_SQUASH if move_mode == MoveMode.SNEAK else 1.0
	_bob = new_bob
	_squash = lerpf(_squash, new_squash, 0.25)
	_body.position.y = -_bob
	_body.scale = Vector2(
		_body_base_scale.x * _stretch.x * (1.0 + (1.0 - _squash) * 0.5),
		_body_base_scale.y * _stretch.y * _squash)
	# flip_h only follows left/right movement, so looking up or down keeps the last side.
	_body.flip_h = (facing.x < 0.0) if SPRITE_FACES_RIGHT else (facing.x > 0.0)


## Snow puffs trail the feet while sprinting (T11).
func _update_juice(delta: float, moved: float) -> void:
	if move_mode != MoveMode.SPRINT or moved <= 0.01:
		_puff_timer = 0.0
		return
	_puff_timer += delta
	if _puff_timer < PUFF_INTERVAL_S:
		return
	_puff_timer = 0.0
	_spawn_puff()


func _spawn_puff() -> void:
	var puff: CPUParticles2D = SNOW_PUFF.instantiate() as CPUParticles2D
	var holder: Node = get_tree().get_first_node_in_group(&"fx")
	if holder == null:
		holder = get_parent()
	holder.add_child(puff)
	puff.global_position = global_position + Vector2(0.0, -4.0)
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


## Squash, overshoot, settle: a paper-cut bounce on every mode change.
func _play_mode_stretch() -> void:
	var tween: Tween = _restart_stretch_tween()
	tween.tween_property(self, "_stretch", STRETCH_SQUASH, 0.07)
	tween.tween_property(self, "_stretch", STRETCH_OVERSHOOT, 0.09)
	tween.tween_property(self, "_stretch", Vector2.ONE, 0.13)


func _draw() -> void:
	draw_colored_polygon(_shadow_points, Color(Palette.NIGHT_BLUE, 0.25))
	if _erase_progress <= 0.0:
		return
	draw_arc(Vector2.ZERO, ERASE_RING_RADIUS, 0.0, TAU, ERASE_RING_POINTS,
			Color(Palette.NIGHT_BLUE, 0.45), ERASE_RING_WIDTH, true)
	draw_arc(Vector2.ZERO, ERASE_RING_RADIUS, -PI * 0.5, -PI * 0.5 + TAU * _erase_progress,
			ERASE_RING_POINTS, Palette.MOUNTAIN_GOLD, ERASE_RING_WIDTH, true)


static func _ellipse(center: Vector2, radius_x: float, radius_y: float, count: int) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in count:
		var angle: float = TAU * i / count
		points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points
