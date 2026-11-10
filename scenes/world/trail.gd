class_name Trail
extends Path2D
## A walking trail (PLAN.md §4.4): visitors follow its points from the first (entrance)
## to the last (exit). Straight segments between points, drawn as packed snow.
## Edit the points in the Godot editor; keep both ends inside the region bounds.

const TRAIL_WIDTH: float = 44.0
const TRAIL_ALPHA: float = 0.55


## Trail points in global coordinates, entrance first.
func get_global_waypoints() -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in curve.point_count:
		points.append(to_global(curve.get_point_position(i)))
	return points


func get_entrance() -> Vector2:
	return to_global(curve.get_point_position(0))


func get_exit() -> Vector2:
	return to_global(curve.get_point_position(curve.point_count - 1))


func _draw() -> void:
	if curve == null or curve.point_count < 2:
		return
	var points: PackedVector2Array = []
	for i: int in curve.point_count:
		points.append(curve.get_point_position(i))
	draw_polyline(points, Color(Palette.GLACIER_BLUE, TRAIL_ALPHA), TRAIL_WIDTH, true)
	for point: Vector2 in points:  # Round the joints so the path reads as one soft strip.
		draw_circle(point, TRAIL_WIDTH * 0.5, Color(Palette.GLACIER_BLUE, TRAIL_ALPHA))
