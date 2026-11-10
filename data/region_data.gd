class_name RegionData
extends Resource
## One region's run configuration (PLAN.md §3.1). GameState / DayController read this;
## scenes never hard-code a region.

@export var id: StringName = &""
@export var name_key: StringName = &""
## How many days this region lasts (MVP run: 3 days in Langtang, PLAN.md A1).
@export var days: int = 1
## The region scene to instance (scenes/regions/*.tscn).
@export var scene: PackedScene = null
## Spawn schedule for one day; the spawner repeats it every day.
@export var waves: Array[WaveData] = []
## Added to the global Legend target for this region (BalanceData.legend_target_day1).
@export var legend_target_offset: float = 0.0
## Tint curve from dawn to night, sampled by a CanvasModulate (PLAN.md §4.4).
@export var day_tint: Gradient = null
@export var weather: StringName = &"snow"
@export var music_id: StringName = &""
