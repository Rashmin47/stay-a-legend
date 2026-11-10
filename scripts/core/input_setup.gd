class_name InputSetup
extends RefCounted
## Registers every gameplay input action in code (PLAN.md §4.6), so remapping (T56)
## and touch controls (T58) never need hand-edits to project.godot.
## Called once from GameState._ready(). Debug keys (F2, F3, F9) are not actions.

const MOVE_DEADZONE: float = 0.2

## action -> keyboard keys
const KEYS: Dictionary[StringName, Array] = {
	&"move_up": [KEY_W, KEY_UP],
	&"move_down": [KEY_S, KEY_DOWN],
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"sneak": [KEY_SHIFT],
	&"sprint": [KEY_SPACE],
	&"erase": [KEY_E],
	&"plant_clue": [KEY_Q],
	&"cycle_clue": [KEY_TAB],
	&"spook": [KEY_R],
	&"pause": [KEY_ESCAPE],
}

## move action -> [joypad axis, direction]
const STICK: Dictionary[StringName, Array] = {
	&"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	&"move_down": [JOY_AXIS_LEFT_Y, 1.0],
	&"move_left": [JOY_AXIS_LEFT_X, -1.0],
	&"move_right": [JOY_AXIS_LEFT_X, 1.0],
}


static func ensure_actions() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, MOVE_DEADZONE)
		for keycode: int in KEYS[action]:
			var key_event: InputEventKey = InputEventKey.new()
			key_event.physical_keycode = keycode as Key
			InputMap.action_add_event(action, key_event)
		if STICK.has(action):
			var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
			motion.axis = STICK[action][0] as JoyAxis
			motion.axis_value = STICK[action][1]
			InputMap.action_add_event(action, motion)
	print_verbose("InputSetup: %d actions" % KEYS.size())
