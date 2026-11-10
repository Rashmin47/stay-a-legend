extends TestCase
## VisionCone static math: cone membership, exposure falloff, notice fill and decay.
## Numbers from GD §9 / BalanceData: trekker 220 px, 70 degrees; notice_time 1.2 s.

const RANGE: float = 220.0
const HALF_ANGLE: float = 0.6108652  # 35 degrees
const NEAR: float = 1.6
const FAR: float = 0.6
const NOTICE_TIME: float = 1.2
const DECAY: float = 0.5
const DT: float = 0.1


func test_in_cone_ahead_edge_and_behind() -> void:
	var origin: Vector2 = Vector2.ZERO
	assert_true(VisionCone.in_cone(origin, Vector2.RIGHT, Vector2(150, 0), RANGE, HALF_ANGLE), "straight ahead")
	assert_true(VisionCone.in_cone(origin, Vector2.RIGHT, Vector2(100, 60), RANGE, HALF_ANGLE), "31 degrees off")
	assert_true(not VisionCone.in_cone(origin, Vector2.RIGHT, Vector2(100, 90), RANGE, HALF_ANGLE), "42 degrees off")
	assert_true(not VisionCone.in_cone(origin, Vector2.RIGHT, Vector2(-50, 0), RANGE, HALF_ANGLE), "behind")
	assert_true(not VisionCone.in_cone(origin, Vector2.RIGHT, Vector2(230, 0), RANGE, HALF_ANGLE), "out of range")


func test_in_cone_follows_facing() -> void:
	assert_true(VisionCone.in_cone(Vector2(10, 10), Vector2.UP, Vector2(10, -100), RANGE, HALF_ANGLE))
	assert_true(not VisionCone.in_cone(Vector2(10, 10), Vector2.UP, Vector2(120, 10), RANGE, HALF_ANGLE))


func test_exposure_falls_off_with_distance() -> void:
	assert_near(VisionCone.exposure(0.0, RANGE, 1.0, NEAR, FAR), NEAR)
	assert_near(VisionCone.exposure(RANGE, RANGE, 1.0, NEAR, FAR), FAR)
	assert_true(VisionCone.exposure(50.0, RANGE, 1.0, NEAR, FAR) > VisionCone.exposure(150.0, RANGE, 1.0, NEAR, FAR))


func test_sneaking_fills_slower_than_sprinting() -> void:
	var sneak: float = VisionCone.exposure(100.0, RANGE, 0.6, NEAR, FAR)
	var sprint: float = VisionCone.exposure(100.0, RANGE, 1.4, NEAR, FAR)
	assert_true(_seconds_to_fill(sneak) > _seconds_to_fill(sprint))


func test_close_walk_fills_in_about_a_second() -> void:
	var close: float = VisionCone.exposure(40.0, RANGE, 1.0, NEAR, FAR)
	var seconds: float = _seconds_to_fill(close)
	assert_true(seconds > 0.6 and seconds < 1.1, "close walk fill ~0.8 s, got %f" % seconds)
	var edge: float = VisionCone.exposure(RANGE, RANGE, 1.0, NEAR, FAR)
	assert_true(_seconds_to_fill(edge) > 1.8, "edge of range gives time to react")


func test_notice_decays_when_unseen_and_clamps() -> void:
	assert_near(VisionCone.notice_step(0.5, 0.0, 1.0, NOTICE_TIME, DECAY), 0.0)
	assert_near(VisionCone.notice_step(0.2, 0.0, DT, NOTICE_TIME, DECAY), 0.15)
	assert_near(VisionCone.notice_step(0.95, 1.6, 1.0, NOTICE_TIME, DECAY), 1.0)


func _seconds_to_fill(exposure_per_s: float) -> float:
	var notice: float = 0.0
	var seconds: float = 0.0
	while notice < 1.0 and seconds < 10.0:
		notice = VisionCone.notice_step(notice, exposure_per_s, DT, NOTICE_TIME, DECAY)
		seconds += DT
	return seconds
