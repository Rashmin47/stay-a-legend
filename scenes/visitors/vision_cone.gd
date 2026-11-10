class_name VisionCone
extends Node2D
## A visitor's sight (PLAN.md §4.1). Draws the soft wedge (Amber -> Red with notice) and
## owns the pure detection math as static functions, unit-tested in tests/test_vision.gd.
## Points along +x; the owner rotates it. Detection uses this node's actual rotation,
## so what the player sees is exactly what can spot them.

const ARC_SEGMENTS: int = 18
const EDGE_WIDTH: float = 1.5

## Physics layer 4 "Occluder" (rocks, trees): blocks line of sight.
const OCCLUDER_MASK: int = 1 << 3

## 0..1 overall alpha of the wedge. Accessibility setting later (T55).
@export var opacity: float = 0.22

var cone_range: float = 220.0
var half_angle: float = deg_to_rad(35.0)
## 0..1, drives the color. Set by the owner after each scan.
var notice: float = 0.0:
	set(value):
		if not is_equal_approx(value, notice):
			notice = value
			queue_redraw()

var _wedge: PackedVector2Array = []


func setup(range_px: float, angle_deg: float) -> void:
	cone_range = range_px
	half_angle = deg_to_rad(angle_deg) * 0.5
	_wedge = _make_wedge(cone_range, half_angle)
	queue_redraw()


## True if a ray from `from` to `to` hits an occluder.
func is_blocked(from: Vector2, to: Vector2) -> bool:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, OCCLUDER_MASK)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func get_facing() -> Vector2:
	return Vector2.from_angle(global_rotation)


## Is `point` inside the cone (range and angle only, no occlusion)?
static func in_cone(origin: Vector2, facing: Vector2, point: Vector2, range_px: float, half_angle_rad: float) -> bool:
	var to_point: Vector2 = point - origin
	if to_point.length() > range_px:
		return false
	if to_point.is_zero_approx():
		return true
	return absf(facing.angle_to(to_point)) <= half_angle_rad


## Notice gained per second of full sight: strong up close, weak at the edge of range.
static func exposure(distance: float, range_px: float, mode_mult: float, near: float, far: float) -> float:
	var t: float = clampf(distance / range_px, 0.0, 1.0) if range_px > 0.0 else 1.0
	return lerpf(near, far, t) * mode_mult


## One scan step. Fills by exposure * dt / notice_time while seen, else decays.
static func notice_step(current: float, seen_exposure: float, dt: float, notice_time: float, decay_per_s: float) -> float:
	if seen_exposure > 0.0:
		return clampf(current + seen_exposure * dt / notice_time, 0.0, 1.0)
	return clampf(current - decay_per_s * dt, 0.0, 1.0)


func _draw() -> void:
	if _wedge.is_empty():
		return
	var color: Color = Palette.TEAHOUSE_AMBER.lerp(Palette.PRAYER_FLAG_RED, notice)
	draw_colored_polygon(_wedge, Color(color, opacity))
	var edge: PackedVector2Array = _wedge.duplicate()
	edge.append(_wedge[0])
	draw_polyline(edge, Color(color, opacity * 1.6), EDGE_WIDTH, true)


static func _make_wedge(range_px: float, half_angle_rad: float) -> PackedVector2Array:
	var points: PackedVector2Array = [Vector2.ZERO]
	for i: int in ARC_SEGMENTS + 1:
		var angle: float = lerpf(-half_angle_rad, half_angle_rad, float(i) / ARC_SEGMENTS)
		points.append(Vector2.from_angle(angle) * range_px)
	return points
