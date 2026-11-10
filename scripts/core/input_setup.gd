class_name InputSetup
extends RefCounted
## Registers every input action in code (GD §4). The Input Map stays empty in project.godot
## so the actions work identically on desktop, Android and Web.
## Called once from main.gd; safe to call again.

const MOVE_UP: StringName = &"move_up"
const MOVE_DOWN: StringName = &"move_down"
const MOVE_LEFT: StringName = &"move_left"
const MOVE_RIGHT: StringName = &"move_right"
const SNEAK: StringName = &"sneak"
const SPRINT: StringName = &"sprint"
const ERASE: StringName = &"erase"
const PLANT_CLUE: StringName = &"plant_clue"
const CYCLE_CLUE: StringName = &"cycle_clue"
const SPOOK: StringName = &"spook"
const PAUSE: StringName = &"pause"

## Action name -> keys. Physical key codes, so WASD keeps its place on any layout.
const BINDINGS: Dictionary[StringName, Array] = {
	MOVE_UP: [KEY_W, KEY_UP],
	MOVE_DOWN: [KEY_S, KEY_DOWN],
	MOVE_LEFT: [KEY_A, KEY_LEFT],
	MOVE_RIGHT: [KEY_D, KEY_RIGHT],
	SNEAK: [KEY_SHIFT],
	SPRINT: [KEY_SPACE],
	ERASE: [KEY_E],
	PLANT_CLUE: [KEY_Q],
	CYCLE_CLUE: [KEY_TAB],
	SPOOK: [KEY_R],
	PAUSE: [KEY_ESCAPE],
}


## Adds the default bindings and returns how many actions now exist.
static func register_defaults() -> int:
	for action: StringName in BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode: Key in BINDINGS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)
	print_verbose("InputSetup: %d actions" % BINDINGS.size())
	return BINDINGS.size()
