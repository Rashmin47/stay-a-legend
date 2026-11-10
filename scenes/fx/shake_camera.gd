class_name ShakeCamera
extends Camera2D
## Screen shake for big moments (ART_STYLE §6). Listens to EventBus.shake_requested and
## moves the camera `offset` only, so the follow target and limits are untouched.
## F9 shakes the screen in debug builds, to tune the feel (T11).

const DEBUG_KEY: Key = KEY_F9
const DEBUG_STRENGTH: float = 0.7
const DEBUG_DURATION_S: float = 0.35

var _time_left: float = 0.0
var _duration: float = 0.0
var _strength: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	EventBus.shake_requested.connect(shake)


func _process(delta: float) -> void:
	if _time_left <= 0.0:
		return
	_time_left = maxf(_time_left - delta, 0.0)
	var falloff: float = _time_left / maxf(_duration, 0.001)
	offset = Vector2(
		_rng.randf_range(-1.0, 1.0),
		_rng.randf_range(-1.0, 1.0)) * _strength * falloff
	if _time_left <= 0.0:
		offset = Vector2.ZERO


## Strength is in pixels; a longer shake lasts longer but decays the same way.
func shake(strength: float, duration: float) -> void:
	if strength <= 0.0 or duration <= 0.0:
		return
	_strength = maxf(strength, _strength * _time_left / maxf(_duration, 0.001))
	_duration = duration
	_time_left = duration


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.physical_keycode != DEBUG_KEY:
		return
	shake(DEBUG_STRENGTH, DEBUG_DURATION_S)
