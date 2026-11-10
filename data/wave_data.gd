class_name WaveData
extends Resource
## One scheduled group of visitors (PLAN.md §3.1 and §4.4). VisitorSpawner reads these
## per day and spawns at the matching entrance marker.

## Seconds from the start of the day.
@export var time_s: float = 0.0
@export var visitor: VisitorData = null
@export var count: int = 1
## Seconds between two visitors of the same wave.
@export var spacing_s: float = 6.0
## Index of the Marker2D under the region's Entrances holder.
@export var entrance: int = 0
