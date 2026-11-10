extends Node
## Global event hub (autoload "EventBus"). Signals only, no state. See PLAN.md §3.2.
## Gameplay nodes emit facts here; GameState / RumorSystem / AudioManager / UI listen.
## Params typed `Resource` will be narrowed when their classes exist:
## ClueData (T21), RegionData (T28), PerkData (T33).

@warning_ignore_start("unused_signal")

# --- Yeti ---
signal move_mode_changed(mode: int)
signal stamina_changed(value: float, max_value: float)
signal hide_changed(hidden: bool)
signal footprint_placed(pos: Vector2, depth: float)
signal tracks_erased(count: int, pos: Vector2)
signal noise_made(pos: Vector2, radius: float)
signal spook_used(pos: Vector2, radius: float)

# --- Clues (data: ClueData) ---
signal clue_selected(data: ClueData)
signal clue_planted(data: ClueData, pos: Vector2)
signal clue_expired(data: ClueData, pos: Vector2)
signal clue_inspected(data: ClueData, visitor: Node2D, proof: float)
signal active_clues_changed(count: int)

# --- Visitors ---
signal visitor_spawned(visitor: Node2D)
signal visitor_left(visitor: Node2D)
signal visitor_state_changed(visitor: Node2D, state: int)
## Emitted on every scan while this visitor can see the Yeti (Proof decay pauses).
signal yeti_in_view(visitor: Node2D)
## kind: &"yeti", &"track", &"clue" or &"noise"
signal visitor_noticed(visitor: Node2D, kind: StringName, pos: Vector2)
signal photo_taken(visitor: Node2D, caught: bool, pos: Vector2)
signal rumor_delivered(village_id: StringName, amount: float)

# --- Meters ---
signal proof_changed(value: float, delta: float, source: StringName)
signal legend_changed(value: float)
signal belief_changed(village_id: StringName, belief: float)
signal rumor_flow(from_id: StringName, to_id: StringName, amount: float)

# --- Day / run (region: RegionData, perk: PerkData) ---
signal day_started(day: int, region: Resource)
signal day_progress(t: float)
signal day_phase_changed(phase: int)
signal day_ended(won: bool, summary: Dictionary)
signal run_ended(won: bool, reason: StringName)
signal perk_chosen(perk: Resource)

# --- UI / FX ---
signal shake_requested(strength: float, duration: float)
signal tutorial_step(step: int, text_key: StringName)
signal pause_toggled(paused: bool)
signal settings_changed()

@warning_ignore_restore("unused_signal")
