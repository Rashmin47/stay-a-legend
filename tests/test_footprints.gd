extends TestCase
## FootprintLayer: pool cap, alternating feet, fading, radius and cone queries.


func _layer() -> FootprintLayer:
	return FootprintLayer.new()


func test_feet_alternate_sides_of_the_walking_line() -> void:
	var layer: FootprintLayer = _layer()
	layer.add_print(Vector2(0, 0), 0.6)
	layer.add_print(Vector2(28, 0), 0.6)
	layer.add_print(Vector2(56, 0), 0.6)
	var found: Array[FootprintLayer.Footprint] = layer.get_in_radius(Vector2(28, 0), 100.0)
	assert_eq(found.size(), 3)
	assert_true(signf(found[1].position.y) != signf(found[2].position.y), "left/right alternate")
	layer.free()


func test_pool_is_capped() -> void:
	var layer: FootprintLayer = _layer()
	for i: int in FootprintLayer.MAX_PRINTS + 25:
		layer.add_print(Vector2(i * 28, 0), 0.6)
	assert_eq(layer.get_count(), FootprintLayer.MAX_PRINTS)
	assert_eq(layer.get_in_radius(Vector2.ZERO, 30.0).size(), 0, "oldest prints dropped first")
	layer.free()


func test_deeper_prints_last_longer_and_fade() -> void:
	var layer: FootprintLayer = _layer()
	layer.add_print(Vector2(0, 0), 0.3)  # sneak
	layer.add_print(Vector2(500, 0), 1.0)  # sprint (far away: separate trail)
	var sneak: FootprintLayer.Footprint = layer.get_in_radius(Vector2(0, 0), 20.0)[0]
	var sprint: FootprintLayer.Footprint = layer.get_in_radius(Vector2(500, 0), 20.0)[0]
	assert_true(sneak.lifetime > 15.0 and sneak.lifetime < 30.0, "sneak ~23 s, got %f" % sneak.lifetime)
	assert_true(sprint.lifetime > 35.0 and sprint.lifetime < 45.0, "sprint ~40 s, got %f" % sprint.lifetime)
	var strength_before: float = sneak.strength()
	layer._age_prints(10.0)
	assert_true(sneak.strength() < strength_before, "prints fade with age")
	layer._age_prints(20.0)
	assert_eq(layer.get_count(), 1, "sneak print gone after 30 s, sprint print remains")
	layer.free()


func test_cone_query_respects_range_and_angle() -> void:
	var layer: FootprintLayer = _layer()
	layer.add_print(Vector2(100, 0), 0.6)  # straight ahead
	layer.add_print(Vector2(0, 300), 0.6)  # 90 degrees off (new trail: > TRAIL_GAP_PX)
	layer.add_print(Vector2(500, 0), 0.6)  # beyond range
	var half_angle: float = deg_to_rad(35.0)
	var seen: Array[FootprintLayer.Footprint] = layer.get_in_cone(Vector2.ZERO, Vector2.RIGHT, 220.0, half_angle)
	assert_eq(seen.size(), 1)
	assert_true(seen[0].position.x > 80.0 and seen[0].position.x < 120.0, "only the print ahead")
	layer.free()


func test_strongest_unreported_skips_faint_and_reported() -> void:
	var layer: FootprintLayer = _layer()
	layer.add_print(Vector2(100, 0), 0.2)  # too faint
	layer.add_print(Vector2(400, 0), 1.0)  # separate trail, strongest
	var half_angle: float = deg_to_rad(35.0)
	var best: FootprintLayer.Footprint = layer.strongest_unreported_in_cone(Vector2.ZERO, Vector2.RIGHT, 500.0, half_angle, 0.25)
	assert_true(best != null and best.position.x > 380.0, "strong print found")
	assert_eq(layer.report_trail(best.position, 30.0), 1, "first report counts")
	assert_eq(layer.report_trail(best.position, 30.0), 0, "second report finds nothing new")
	assert_true(layer.strongest_unreported_in_cone(Vector2.ZERO, Vector2.RIGHT, 500.0, half_angle, 0.25) == null,
			"reported and faint prints are ignored")
	layer.free()


func test_report_trail_follows_connected_prints_only() -> void:
	var layer: FootprintLayer = _layer()
	for i: int in 8:
		layer.add_print(Vector2(0, i * 28), 1.0)  # one connected line, 196 px long
	layer.add_print(Vector2(150, 0), 1.0)  # separate print, not chained
	assert_eq(layer.report_trail(Vector2(0, 0), 200.0), 8, "whole line, not the loose print")
	assert_eq(layer.report_trail(Vector2(150, 0), 200.0), 1, "loose print is its own trail")
	layer.free()
