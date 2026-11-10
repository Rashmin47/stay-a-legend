extends Control
## HUD: Proof bar (top left), stamina bar and move mode (PLAN.md §2, ART_STYLE §7).
## Listens to EventBus only; it never reads the Yeti directly.

const BAR_SIZE: Vector2 = Vector2(240.0, 18.0)
## Distance from the bottom-left corner to the bar.
const BAR_MARGIN: Vector2 = Vector2(28.0, 28.0)
const BAR_RADIUS: int = 9
const BORDER_WIDTH: int = 2
const ICON_GAP: float = 14.0
const ICON_SIZE: float = 20.0
const CLUE_ICON_RADIUS: float = 14.0
const CLUE_ICON_LIFT: float = 44.0
const HOWL_ARCS: int = 3
## Proof bar, top left. Red fill (ART_STYLE §7), slides to new values, flashes on gain.
const PROOF_BAR_SIZE: Vector2 = Vector2(280.0, 20.0)
const PROOF_SLIDE_S: float = 0.3
const PROOF_FLASH_S: float = 0.5
const PROOF_FLASH_GROW: float = 4.0
const MODE_KEYS: Dictionary[int, StringName] = {
	0: &"mode_walk",
	1: &"mode_sneak",
	2: &"mode_sprint",
}

@onready var _mode_label: Label = $ModeLabel
@onready var _clue_label: Label = $ClueLabel

var _stamina: float = 1.0
var _stamina_max: float = 1.0
var _mode: int = 0
var _clue: ClueData = null
var _panel: StyleBoxFlat = null
var _fill: StyleBoxFlat = null
var _proof_fill: StyleBoxFlat = null
## Displayed Proof (0..100); tweens toward GameState.proof.
var _proof_shown: float = 0.0
var _proof_flash: float = 0.0
var _proof_tween: Tween


func _ready() -> void:
	_panel = StyleBoxFlat.new()
	_panel.bg_color = Color(Palette.NIGHT_BLUE, 0.85)
	_panel.border_color = Palette.MOUNTAIN_GOLD
	_panel.set_border_width_all(BORDER_WIDTH)
	_panel.set_corner_radius_all(BAR_RADIUS)
	_fill = StyleBoxFlat.new()
	_fill.bg_color = Palette.GLACIER_BLUE
	_fill.set_corner_radius_all(BAR_RADIUS)
	_proof_fill = StyleBoxFlat.new()
	_proof_fill.bg_color = Palette.PRAYER_FLAG_RED
	_proof_fill.set_corner_radius_all(BAR_RADIUS)
	_proof_shown = GameState.proof
	process_mode = Node.PROCESS_MODE_ALWAYS  # Bars finish animating when the game pauses.
	EventBus.proof_changed.connect(_on_proof_changed)
	EventBus.stamina_changed.connect(_on_stamina_changed)
	EventBus.move_mode_changed.connect(_on_move_mode_changed)
	EventBus.clue_selected.connect(_on_clue_selected)
	resized.connect(queue_redraw)
	_set_mode_text()


func _draw() -> void:
	var bar: Rect2 = Rect2(Vector2(BAR_MARGIN.x, size.y - BAR_MARGIN.y - BAR_SIZE.y), BAR_SIZE)
	draw_style_box(_panel, bar)
	var ratio: float = clampf(_stamina / maxf(_stamina_max, 0.001), 0.0, 1.0)
	if ratio > 0.0:
		draw_style_box(_fill, Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)))
	_draw_icon(bar)
	if _clue != null:
		_draw_clue_icon()
	_draw_proof_bar()


func _draw_proof_bar() -> void:
	var bar: Rect2 = Rect2(Vector2(BAR_MARGIN.x + ICON_SIZE + ICON_GAP, BAR_MARGIN.y), PROOF_BAR_SIZE)
	if _proof_flash > 0.0:
		var glow: StyleBoxFlat = _panel.duplicate() as StyleBoxFlat
		glow.bg_color = Color(Palette.PRAYER_FLAG_RED, 0.5 * _proof_flash)
		glow.border_color = Color(Palette.PRAYER_FLAG_RED, _proof_flash)
		draw_style_box(glow, bar.grow(PROOF_FLASH_GROW * _proof_flash))
	draw_style_box(_panel, bar)
	var ratio: float = clampf(_proof_shown / GameState.PROOF_MAX, 0.0, 1.0)
	if ratio > 0.0:
		draw_style_box(_proof_fill, Rect2(bar.position, Vector2(maxf(bar.size.x * ratio, BAR_RADIUS * 2.0), bar.size.y)))
	_draw_camera_icon(Vector2(BAR_MARGIN.x + ICON_SIZE * 0.5, bar.get_center().y))


## A small camera, so the red bar reads as "photo evidence" without words or color alone.
func _draw_camera_icon(center: Vector2) -> void:
	var body: Rect2 = Rect2(center - Vector2(ICON_SIZE * 0.5, ICON_SIZE * 0.3), Vector2(ICON_SIZE, ICON_SIZE * 0.65))
	draw_rect(Rect2(body.position + Vector2(ICON_SIZE * 0.15, -ICON_SIZE * 0.15), Vector2(ICON_SIZE * 0.3, ICON_SIZE * 0.15)), Palette.PRAYER_FLAG_RED)
	draw_rect(body, Palette.PRAYER_FLAG_RED)
	draw_circle(body.get_center(), ICON_SIZE * 0.22, Palette.SNOW_WHITE)
	draw_circle(body.get_center(), ICON_SIZE * 0.12, Palette.NIGHT_BLUE)


func _on_proof_changed(value: float, delta: float, _source: StringName) -> void:
	if _proof_tween != null and _proof_tween.is_valid():
		_proof_tween.kill()
	_proof_tween = create_tween().set_parallel(true)
	_proof_tween.tween_method(_set_proof_shown, _proof_shown, value, PROOF_SLIDE_S)
	if delta > 0.0:
		_proof_tween.tween_method(_set_proof_flash, 1.0, 0.0, PROOF_FLASH_S)


func _set_proof_shown(value: float) -> void:
	_proof_shown = value
	queue_redraw()


func _set_proof_flash(value: float) -> void:
	_proof_flash = value
	queue_redraw()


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


func _on_clue_selected(data: ClueData) -> void:
	_clue = data
	_clue_label.text = tr(data.name_key)
	queue_redraw()


func _set_mode_text() -> void:
	_mode_label.text = tr(MODE_KEYS.get(_mode, &"mode_walk"))


## Placeholder clue icon above the stamina bar: a blob, a print or sound arcs (T22).
func _draw_clue_icon() -> void:
	var center: Vector2 = Vector2(BAR_MARGIN.x + CLUE_ICON_RADIUS,
			size.y - BAR_MARGIN.y - BAR_SIZE.y - CLUE_ICON_LIFT)
	var color: Color = _clue_color()
	if _clue.id == &"howl":
		for i: int in HOWL_ARCS:
			var radius: float = CLUE_ICON_RADIUS * (0.4 + i * 0.3)
			draw_arc(center, radius, -PI * 0.4, PI * 0.4, 12,
					Color(color, 1.0 - i * 0.22), 2.5, true)
	elif _clue.id == &"footprint":
		draw_colored_polygon(_ellipse(center, CLUE_ICON_RADIUS * 0.6, CLUE_ICON_RADIUS), color)
	else:
		draw_circle(center, CLUE_ICON_RADIUS * 0.8, color)
	draw_arc(center, CLUE_ICON_RADIUS + 3.0, 0.0, TAU, 28,
			Color(Palette.NIGHT_BLUE, 0.55), 2.0, true)


func _clue_color() -> Color:
	if _clue == null:
		return Palette.GLACIER_BLUE
	match _clue.id:
		&"fur":
			return Palette.SNOW_WHITE
		&"footprint":
			return Palette.ICE_SHADOW
		&"howl":
			return Palette.MOUNTAIN_GOLD
	return Palette.GLACIER_BLUE


static func _ellipse(center: Vector2, radius_x: float, radius_y: float, count: int = 14) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in count:
		var angle: float = TAU * i / count
		points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points
