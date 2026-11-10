class_name FootprintLayer
extends Node2D
## All Yeti footprints (GD §4, PLAN.md §4.1). One node draws every print from a capped pool.
## Listens to EventBus.footprint_placed (emitted by the Yeti each stride), alternates left and
## right feet, points prints along the walking direction, fades them over their lifetime.
## Visitors query it with get_in_cone() (T17); erasing uses get_in_radius() (T10).

## One footprint. strength() is how visible it is right now (0..1).
class Footprint:
	extends RefCounted
	var position: Vector2
	var angle: float
	var depth: float
	var lifetime: float
	var age: float = 0.0
	## True once a visitor has found and reported these prints (no Proof twice).
	var reported: bool = false

	func strength() -> float:
		return depth * clampf(1.0 - age / lifetime, 0.0, 1.0)


## A short-lived snow puff where prints were erased.
class Puff:
	extends RefCounted
	var position: Vector2
	var age: float = 0.0


## The Yeti finds the layer through this group (T10 erasing).
const GROUP: StringName = &"footprint_layer"
const MAX_PRINTS: int = 300
const AGE_STEP_S: float = 0.2
## Snow puff shown where a print was erased.
const PUFF_RADIUS: float = 9.0
const PUFF_LIFE_S: float = 0.45
const PUFF_ALPHA: float = 0.7
## Lifetime = track_lifetime_s * (LIFETIME_BASE + depth * LIFETIME_PER_DEPTH):
## faint sneak prints vanish in ~23 s, sprint prints last ~40 s.
const LIFETIME_BASE: float = 0.5
const LIFETIME_PER_DEPTH: float = 0.85
## Left and right feet sit this far either side of the walking line.
const FOOT_SIDE_OFFSET: float = 9.0
## Prints closer than this count as one trail when a visitor reports them.
const TRAIL_LINK_PX: float = 48.0
## Prints further apart than this start a new trail (direction is not inherited).
const TRAIL_GAP_PX: float = 80.0
const MAX_ALPHA: float = 0.6
## Stamp shape, local space, toes pointing up (-y).
const SOLE_SIZE: Vector2 = Vector2(7.5, 10.5)
const TOE_RADIUS: float = 2.6
const TOE_POSITIONS: Array[Vector2] = [Vector2(-5.5, -11.0), Vector2(0.0, -13.5), Vector2(5.5, -11.0)]

var _prints: Array[Footprint] = []
var _puffs: Array[Puff] = []
var _sole_points: PackedVector2Array = []
var _last_stamp: Vector2 = Vector2.INF
var _next_left: bool = true


func _ready() -> void:
	add_to_group(GROUP)
	_sole_points = _make_sole()
	EventBus.footprint_placed.connect(add_print)
	var timer: Timer = Timer.new()
	timer.wait_time = AGE_STEP_S
	timer.autostart = true
	timer.timeout.connect(_age_prints.bind(AGE_STEP_S))
	add_child(timer)


## Records a print where the Yeti's feet are. `depth` 0..1 (BalanceData.track_depth_*).
func add_print(feet_pos: Vector2, depth: float) -> void:
	var direction: Vector2 = Vector2.UP
	if _last_stamp != Vector2.INF and feet_pos.distance_to(_last_stamp) < TRAIL_GAP_PX:
		direction = (feet_pos - _last_stamp).normalized()
	if direction.is_zero_approx():
		direction = Vector2.UP
	_last_stamp = feet_pos

	var side: Vector2 = direction.orthogonal() * (FOOT_SIDE_OFFSET if _next_left else -FOOT_SIDE_OFFSET)
	_next_left = not _next_left

	var footprint: Footprint = Footprint.new()
	footprint.position = feet_pos + side
	footprint.angle = direction.angle() + PI * 0.5
	footprint.depth = clampf(depth, 0.0, 1.0)
	footprint.lifetime = GameState.balance.track_lifetime_s * (LIFETIME_BASE + footprint.depth * LIFETIME_PER_DEPTH)
	_prints.append(footprint)
	if _prints.size() > MAX_PRINTS:
		_prints.pop_front()
	queue_redraw()


func get_count() -> int:
	return _prints.size()


func get_in_radius(center: Vector2, radius: float) -> Array[Footprint]:
	var found: Array[Footprint] = []
	var radius_sq: float = radius * radius
	for footprint: Footprint in _prints:
		if footprint.position.distance_squared_to(center) <= radius_sq:
			found.append(footprint)
	return found


## Removes every print within `radius` of `center` and puffs snow where they were.
## Returns how many prints were erased (T10).
func erase_in_radius(center: Vector2, radius: float) -> int:
	var found: Array[Footprint] = get_in_radius(center, radius)
	if found.is_empty():
		return 0
	var kept: Array[Footprint] = []
	for footprint: Footprint in _prints:
		if footprint in found:
			var puff: Puff = Puff.new()
			puff.position = footprint.position
			_puffs.append(puff)
		else:
			kept.append(footprint)
	_prints = kept
	queue_redraw()
	return found.size()


## Marks the trail of prints found at `center` as reported: every print chained to it
## (each within TRAIL_LINK_PX of the next), up to `max_radius` away. Returns how many prints
## were newly reported (0 = nothing there, e.g. erased).
func report_trail(center: Vector2, max_radius: float) -> int:
	var pool: Array[Footprint] = get_in_radius(center, max_radius)
	var frontier: Array[Footprint] = []
	for footprint: Footprint in pool:
		if footprint.position.distance_to(center) <= TRAIL_LINK_PX:
			frontier.append(footprint)
	var newly_reported: int = 0
	var visited: Dictionary[Footprint, bool] = {}
	while not frontier.is_empty():
		var current: Footprint = frontier.pop_back()
		if visited.has(current):
			continue
		visited[current] = true
		if not current.reported:
			current.reported = true
			newly_reported += 1
		for other: Footprint in pool:
			if not visited.has(other) and other.position.distance_to(current.position) <= TRAIL_LINK_PX:
				frontier.append(other)
	return newly_reported


## Strongest unreported print inside a cone at or above `min_strength`, or null.
## Line of sight is NOT checked here.
func strongest_unreported_in_cone(origin: Vector2, facing: Vector2, cone_range: float,
		half_angle: float, min_strength: float) -> Footprint:
	var best: Footprint = null
	for footprint: Footprint in get_in_cone(origin, facing, cone_range, half_angle):
		if footprint.reported or footprint.strength() < min_strength:
			continue
		if best == null or footprint.strength() > best.strength():
			best = footprint
	return best


## Prints inside a vision cone. `half_angle` in radians, `facing` need not be normalized.
## Line of sight is NOT checked here; the caller raycasts if needed.
func get_in_cone(origin: Vector2, facing: Vector2, cone_range: float, half_angle: float) -> Array[Footprint]:
	var found: Array[Footprint] = []
	var range_sq: float = cone_range * cone_range
	var forward: Vector2 = facing.normalized()
	for footprint: Footprint in _prints:
		var to_print: Vector2 = footprint.position - origin
		if to_print.length_squared() > range_sq:
			continue
		if to_print.is_zero_approx() or absf(forward.angle_to(to_print)) <= half_angle:
			found.append(footprint)
	return found


func _age_prints(step: float) -> void:
	if _prints.is_empty() and _puffs.is_empty():
		return
	var kept: Array[Footprint] = []
	for footprint: Footprint in _prints:
		footprint.age += step
		if footprint.age < footprint.lifetime:
			kept.append(footprint)
	_prints = kept
	var live_puffs: Array[Puff] = []
	for puff: Puff in _puffs:
		puff.age += step
		if puff.age < PUFF_LIFE_S:
			live_puffs.append(puff)
	_puffs = live_puffs
	queue_redraw()


func _draw() -> void:
	for footprint: Footprint in _prints:
		var color: Color = Color(Palette.ICE_SHADOW, footprint.strength() * MAX_ALPHA)
		var stamp_scale: float = 0.85 + footprint.depth * 0.3
		draw_set_transform(footprint.position, footprint.angle, Vector2(stamp_scale, stamp_scale))
		draw_colored_polygon(_sole_points, color)
		for toe: Vector2 in TOE_POSITIONS:
			draw_circle(toe, TOE_RADIUS, color)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for puff: Puff in _puffs:
		var t: float = clampf(puff.age / PUFF_LIFE_S, 0.0, 1.0)
		draw_circle(puff.position, lerpf(PUFF_RADIUS * 0.4, PUFF_RADIUS, t),
				Color(Palette.SNOW_WHITE, (1.0 - t) * PUFF_ALPHA))


static func _make_sole() -> PackedVector2Array:
	var points: PackedVector2Array = []
	var count: int = 14
	for i: int in count:
		var angle: float = TAU * i / count
		points.append(Vector2(cos(angle) * SOLE_SIZE.x, sin(angle) * SOLE_SIZE.y))
	return points
