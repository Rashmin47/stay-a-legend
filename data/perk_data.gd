class_name PerkData
extends Resource
## One perk card (PLAN.md §3.1 and §4.5). Applied by GameState.get_stat(); never by scenes.
## Create a new .tres per perk under content/perks/.

@export var id: StringName = &""
@export var name_key: StringName = &""
@export var desc_key: StringName = &""
@export var icon: Texture2D = null
## Stat key -> value. Multiplies the base value, unless the key ends in `_add`.
@export var modifiers: Dictionary[StringName, float] = {}
## Behaviour perks read with GameState.has_flag(): &"snow_cloak", &"fur_shedding"...
@export var flags: Array[StringName] = []
@export var max_stacks: int = 1
@export var unlocked_by_default: bool = true
