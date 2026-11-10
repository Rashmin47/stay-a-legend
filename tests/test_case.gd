class_name TestCase
extends RefCounted
## Base class for headless tests. Put tests in res://tests/test_*.gd,
## extend TestCase, and name each test method test_*().

var failures: PackedStringArray = []


func assert_true(condition: bool, message: String = "") -> void:
	if not condition:
		_fail("expected true. %s" % message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if actual != expected:
		_fail("expected %s, got %s. %s" % [str(expected), str(actual), message])


func assert_near(actual: float, expected: float, epsilon: float = 0.001, message: String = "") -> void:
	if absf(actual - expected) > epsilon:
		_fail("expected %f (+/- %f), got %f. %s" % [expected, epsilon, actual, message])


func _fail(text: String) -> void:
	failures.append(text)
