extends Control
## HUD v1: stamina bar and the current move mode (PLAN.md §2, ART_STYLE §7).
## Listens to EventBus only; it never reads the Yeti directly.

const BAR_SIZE: Vector2 = Vector2(240.0, 18.0)
## Distance from the bottom-left corner to the bar.
const BAR_MARGIN: Vector2 = Vector2(28.0, 28.0)
const BAR_RADIUS: int = 9
const BORDER_WIDTH: int = 2
const ICON_GAP: float = 14.0
const ICON_SIZE: float = 20.0
const MODE_KEYS: Dictionary[int, StringName] = {
	0: &"mode_walk",
	1: &"mode_sneak",
	2: &"mode_sprint",
}

@onready var _mode_label: Label = $ModeLabel

var _stamina: float = 1.0
var _stamina_max: float = 1.0
var _mode: int = 0
var _panel: StyleBoxFlat = null
var _fill: StyleBoxFlat = null


func _ready() -> void:
	_panel = StyleBoxFlat.new()
	_panel.bg_color = Color(Palette.NIGHT_BLUE, 0.85)
	_panel.border_color = Palette.MOUNTAIN_GOLD
	_panel.set_border_width_all(BORDER_WIDTH)
	_panel.set_corner_radius_all(BAR_RADIUS)
	_fill = StyleBoxFlat.new()
	_fill.bg_color = Palette.GLACIER_BLUE
	_fill.set_corner_radius_all(BAR_RADIUS)
	EventBus.stamina_changed.connect(_on_stamina_changed)
	EventBus.move_mode_changed.connect(_on_move_mode_changed)
	resized.connect(queue_redraw)
	_set_mode_text()


func _draw() -> void:
	var bar: Rect2 = Rect2(Vector2(BAR_MARGIN.x, size.y - BAR_MARGIN.y - BAR_SIZE.y), BAR_SIZE)
	draw_style_box(_panel, bar)
	var ratio: float = clampf(_stamina / maxf(_stamina_max, 0.001), 0.0, 1.0)
	if ratio > 0.0:
		draw_style_box(_fill, Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)))
	_draw_icon(bar)


## A small paper mountain, so the bar reads as stamina without words.
func _draw_icon(bar: Rect2) -> void:
	var center: Vector2 = bar.position - Vector2(ICON_GAP + ICON_SIZE * 0.5, -bar.size.y * 0.5)
	var half: float = ICON_SIZE * 0.5
	var peak: Vector2 = center + Vector2(0.0, -half)
	var left: Vector2 = center + Vector2(-half, half)
	var right: Vector2 = center + Vector2(half, half)
	draw_colored_polygon(PackedVector2Array([peak, right, left]), Palette.GLACIER_BLUE)
	var cap: float = half * 0.45
	draw_colored_polygon(PackedVector2Array(
			[peak, peak + Vector2(cap, cap), peak + Vector2(-cap, cap)]), Palette.SNOW_WHITE)


func _on_stamina_changed(value: float, max_value: float) -> void:
	_stamina = value
	_stamina_max = max_value
	queue_redraw()


func _on_move_mode_changed(mode: int) -> void:
	_mode = mode
	_set_mode_text()


func _set_mode_text() -> void:
	_mode_label.text = tr(MODE_KEYS.get(_mode, &"mode_walk"))
