class_name ClueData
extends Resource
## One plantable clue (PLAN.md §3.1, GD §5). Blurrier = less Proof risk but less Legend.
## Create a new .tres per clue under content/clues/.

@export var id: StringName = &""
@export var name_key: StringName = &""
@export var icon: Texture2D = null
## 0 = razor sharp, 1 = unrecognisable.
@export_range(0.0, 1.0) var blur: float = 0.5
## How much a carrier believes it (multiplies Legend on delivery).
@export_range(0.0, 1.0) var believability: float = 0.5
## Proof added when a visitor inspects it at full clarity (before its proof_power).
@export var proof_risk: float = 0.0
@export var legend_gain: float = 0.0
@export var lifetime_s: float = 30.0
@export var stamina_cost: float = 10.0
@export var cooldown_s: float = 8.0
## Heard instead of seen (howl). 0 = sight only.
@export var heard_radius_px: float = 0.0
