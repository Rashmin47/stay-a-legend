extends Control
## Developer overlay (T19). F3 toggles it. Shows the meters, every visitor's notice and state,
## and the last five Proof sources so you can always tell why Proof moved.
## Developer text, so it stays in English and is not translated.

const TOGGLE_KEY: Key = KEY_F3
const MAX_SOURCES: int = 5
const REFRESH_S: float = 0.2
const VISITOR_GROUP: StringName = &"visitors"

## Newest first, formatted as "source +12.5 -> 37.5".
var _sources: Array[String] = []

@onready var _text: Label = $Backdrop/Text


func _ready() -> void:
	visible = false
	EventBus.proof_changed.connect(_on_proof_changed)
	var timer: Timer = Timer.new()
	timer.wait_time = REFRESH_S
	timer.autostart = true
	timer.timeout.connect(_refresh)
	add_child(timer)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.physical_keycode != TOGGLE_KEY:
		return
	visible = not visible
	_refresh()
	get_viewport().set_input_as_handled()


func _refresh() -> void:
	if not visible:
		return
	var lines: PackedStringArray = []
	lines.append("day %d   proof %.1f   legend %.1f" % [GameState.day, GameState.proof, GameState.legend])
	lines.append("")
	lines.append("visitors")
	var visitors: Array[Node] = get_tree().get_nodes_in_group(VISITOR_GROUP)
	if visitors.is_empty():
		lines.append("  (none)")
	for visitor: Node in visitors:
		lines.append("  " + _visitor_line(visitor))
	lines.append("")
	lines.append("proof sources")
	if _sources.is_empty():
		lines.append("  (none)")
	for source: String in _sources:
		lines.append("  " + source)
	_text.text = "\n".join(lines)


## Reads visitor fields defensively: the AI tasks fill them in one at a time.
func _visitor_line(visitor: Node) -> String:
	var id: String = visitor.name
	var data: Resource = visitor.get("data") as Resource
	if data != null and data.get("id") != null:
		id = str(data.get("id"))
	var notice: Variant = visitor.get("notice")
	var state: Variant = visitor.get("state")
	var notice_text: String = "-"
	if notice is float:
		notice_text = "%.0f%%" % (float(notice) * 100.0)
	var state_text: String = "-" if state == null else str(state)
	return "%s   notice %s   state %s" % [id, notice_text, state_text]


func _on_proof_changed(value: float, delta: float, source: StringName) -> void:
	_sources.push_front("%s   %+.1f   -> %.1f" % [source, delta, value])
	if _sources.size() > MAX_SOURCES:
		_sources.resize(MAX_SOURCES)
