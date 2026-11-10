class_name BalanceData
extends Resource
## Global tuning numbers (GD §9, PLAN.md §3.1). One instance:
## res://content/balance/default_balance.tres, reached via GameState.balance.

@export_group("Day")
@export var day_length_s: float = 360.0
@export_range(0.0, 1.0) var dusk_at: float = 0.6
@export_range(0.0, 1.0) var night_at: float = 0.85

@export_group("Yeti movement")
@export var walk_speed: float = 160.0
@export var sneak_speed: float = 80.0
@export var sprint_speed: float = 280.0
## Pixels per second squared, for both speeding up and slowing down.
@export var acceleration: float = 1400.0

@export_group("Stamina")
@export var stamina_max: float = 100.0
@export var sprint_cost_per_s: float = 20.0
@export var stamina_regen_per_s: float = 15.0
@export var cover_regen_mult: float = 1.5

@export_group("Tracks")
@export var stride_px: float = 28.0
@export_range(0.0, 1.0) var track_depth_sneak: float = 0.3
@export_range(0.0, 1.0) var track_depth_walk: float = 0.6
@export_range(0.0, 1.0) var track_depth_sprint: float = 1.0
@export var track_lifetime_s: float = 30.0
@export var erase_time_s: float = 1.5
@export var erase_radius_px: float = 72.0
## Visitors spot prints within this fraction of their vision range.
@export_range(0.0, 1.0) var track_sight_mult: float = 0.8
## Prints weaker than this (depth x fade) are ignored. 0.35: sneak prints (0.3) are never
## readable, walk prints for ~13 s, sprint prints for ~26 s.
@export_range(0.0, 1.0) var track_min_strength: float = 0.35
## Notice per second from a print of strength 1, before curiosity (0.5 + curiosity).
@export var track_exposure: float = 1.2
## A find reports the connected trail of prints up to this far away (one Proof per trail).
@export var track_report_radius_px: float = 200.0

@export_group("Detection")
@export var notice_time_s: float = 1.2
@export var notice_decay_per_s: float = 0.5
@export_range(0.0, 1.0) var investigate_at: float = 0.35
@export var photo_windup_s: float = 0.5
## How long the visitor holds the camera after the shutter, so the result reads.
@export var photo_hold_s: float = 0.5
## Notice left after a blurry (missed) photo.
@export_range(0.0, 1.0) var notice_after_photo: float = 0.5
## Investigate walks at most this far toward the last sighting (PLAN.md risk R4).
@export var investigate_max_px: float = 300.0
@export var investigate_give_up_s: float = 4.0
@export var close_detect_px: float = 48.0
## How often visitors look (PLAN.md §4.1: a timer, not every frame).
@export var scan_interval_s: float = 0.1
## Exposure per second of sight: `exposure_near` at point blank, `exposure_far` at max range.
@export var exposure_near: float = 1.6
@export var exposure_far: float = 0.6
@export var exposure_sneak_mult: float = 0.6
@export var exposure_sprint_mult: float = 1.4
## How quickly the cone turns to a new direction (0..1 per physics frame).
@export_range(0.0, 1.0) var cone_turn_rate: float = 0.12

@export_group("Proof and Legend")
@export var proof_per_sighting: float = 25.0
@export var proof_per_track: float = 4.0
@export var proof_decay_every_s: float = 10.0
@export var legend_decay_every_s: float = 8.0
@export var legend_target_day1: float = 30.0
@export var legend_target_step: float = 8.0

@export_group("Rumor")
@export var spread_rate: float = 0.02
@export var debunk_strength: float = 10.0
@export var overplant_threshold: int = 3
@export var overplant_falloff: float = 0.5

@export_group("Time of day")
@export var dusk_vision_mult: float = 0.75
@export var night_believability_mult: float = 1.25

@export_group("Spook and noise")
@export var spook_cost: float = 25.0
@export var spook_cooldown_s: float = 6.0
@export var spook_radius_px: float = 180.0
@export var sprint_noise_px: float = 160.0

@export_group("Carry-over between days")
@export_range(0.0, 1.0) var carry_belief: float = 0.8
@export_range(0.0, 1.0) var carry_proof: float = 0.5
