class_name Clue
extends Area2D
## One planted clue (T22, PLAN.md §4.3). Fades over its lifetime and then expires.
## Placeholder art: Palette shapes until clue icons exist (ART_STYLE §7).
## Visitors find it through the "clues" group, not through physics.

const GROUP: StringName = &"clues"
const FADE_START: float = 0.6  # fraction of the lifetime that stays fully visible
const PLANT_POP_S: float = 0.25
const SHAPE_RADIUS: float = 14.0
const HOWL_ARCS: int = 3

var data: ClueData = null

var _visual: Polygon2D = null


## Called before the node enters the tree.
func setup(clue_data: ClueData) -> void:
	data = clue_data


func _ready() -> void:
	add_to_group(GROUP)
	_build_visual()
	EventBus.active_clues_changed.emit(get_tree().get_nodes_in_group(GROUP).size())
	_play_plant_pop()
	_start_lifetime()


func _build_visual() -> void:
	_visual = Polygon2D.new()
	_visual.color = _color_for(data)
	_visual.polygon = _shape_for(data)
	add_child(_visual)


func _play_plant_pop() -> void:
	scale = Vector2(0.6, 0.6)
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.08, 1.08), PLANT_POP_S * 0.6) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, PLANT_POP_S * 0.4)


func _start_lifetime() -> void:
	var lifetime: float = maxf(data.lifetime_s if data != null else 1.0, 0.1)
	var tween: Tween = create_tween()
	tween.tween_interval(lifetime * FADE_START)
	tween.tween_property(self, "modulate:a", 0.0, lifetime * (1.0 - FADE_START))
	tween.tween_callback(_expire)


func _expire() -> void:
	EventBus.clue_expired.emit(data, global_position)
	EventBus.active_clues_changed.emit(maxi(get_tree().get_nodes_in_group(GROUP).size() - 1, 0))
	queue_free()


func _color_for(clue: ClueData) -> Color:
	if clue == null:
		return Palette.GLACIER_BLUE
	match clue.id:
		&"fur":
			return Palette.SNOW_WHITE
		&"footprint":
			return Palette.ICE_SHADOW
		&"howl":
			return Palette.MOUNTAIN_GOLD
	return Palette.GLACIER_BLUE


## A blob for fur, a print for footprints, sound arcs for the howl.
func _shape_for(clue: ClueData) -> PackedVector2Array:
	var id: StringName = clue.id if clue != null else &""
	if id == &"howl":
		return PackedVector2Array()
	if id == &"footprint":
		return _ellipse(Vector2(0.0, -2.0), SHAPE_RADIUS * 0.62, SHAPE_RADIUS, 12)
	return _ellipse(Vector2(0.0, -SHAPE_RADIUS * 0.5), SHAPE_RADIUS, SHAPE_RADIUS * 0.7, 10)


func _draw() -> void:
	if data != null and data.id == &"howl":
		draw_arc(Vector2(0.0, -8.0), SHAPE_RADIUS * 0.6, PI * 0.15, PI * 0.85, 12,
				Palette.MOUNTAIN_GOLD, 3.0, true)
		for i: int in HOWL_ARCS:
			var radius: float = SHAPE_RADIUS * (0.9 + i * 0.45)
			draw_arc(Vector2(0.0, -8.0), radius, PI * 0.2, PI * 0.8, 14,
					Color(Palette.MOUNTAIN_GOLD, 0.7 - i * 0.18), 2.5, true)


static func _ellipse(center: Vector2, radius_x: float, radius_y: float, count: int) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in count:
		var angle: float = TAU * i / count
		points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points
