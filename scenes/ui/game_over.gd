extends Control
## Game over panel (GD §11). Shows when the run ends, pauses the world, restarts on
## Enter, R or the button. Built in code; panel style per ART_STYLE §7.

const PANEL_SIZE: Vector2 = Vector2(460.0, 240.0)
const PANEL_RADIUS: int = 12
const BORDER_WIDTH: int = 2
const DIM_ALPHA: float = 0.6
const POP_SCALE: float = 0.85
const POP_TIME_S: float = 0.25

@onready var _dim: ColorRect = $Dim
@onready var _panel: PanelContainer = $Center/Panel
@onready var _title: Label = $Center/Panel/Box/Title
@onready var _body: Label = $Center/Panel/Box/Body
@onready var _retry: Button = $Center/Panel/Box/Retry


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_dim.color = Color(Palette.NIGHT_BLUE, DIM_ALPHA)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(Palette.NIGHT_BLUE, 0.85)
	style.border_color = Palette.MOUNTAIN_GOLD
	style.set_border_width_all(BORDER_WIDTH)
	style.set_corner_radius_all(PANEL_RADIUS)
	style.set_content_margin_all(24.0)
	_panel.add_theme_stylebox_override(&"panel", style)
	_panel.custom_minimum_size = PANEL_SIZE
	_title.add_theme_color_override(&"font_color", Palette.PRAYER_FLAG_RED)
	_body.add_theme_color_override(&"font_color", Palette.SNOW_WHITE)
	_retry.pressed.connect(_restart)
	EventBus.run_ended.connect(_on_run_ended)


func _on_run_ended(won: bool, _reason: StringName) -> void:
	if won:
		return  # Run-complete screen arrives with the day loop (T34).
	_title.text = tr(&"game_over_title")
	_body.text = tr(&"game_over_body")
	_retry.text = tr(&"game_over_retry")
	visible = true
	get_tree().paused = true
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2(POP_SCALE, POP_SCALE)
	var tween: Tween = create_tween()
	tween.tween_property(_panel, "scale", Vector2.ONE, POP_TIME_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_retry.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key: InputEventKey = event as InputEventKey
	if event.is_action_pressed(&"ui_accept") or (key != null and key.pressed and key.physical_keycode == KEY_R):
		get_viewport().set_input_as_handled()
		_restart()


func _restart() -> void:
	GameState.start_run()
	get_tree().paused = false
	get_tree().reload_current_scene()
