class_name VisitorData
extends Resource
## One visitor type (PLAN.md §3.1, GD §6). Behaviour lives in visitor.gd; this only tunes it.
## Create a new .tres per visitor type under content/visitors/.

@export var id: StringName = &""
@export var name_key: StringName = &""
## Placeholder accent (ART_STYLE.md §4: one strong color each).
@export var accent: Color = Palette.SNOW_WHITE
## 2x art, feet at bottom center (assets/ASSETS.md).
@export var idle_texture: Texture2D
@export_group("Movement and sight")
@export var speed: float = 90.0
@export var vision_range: float = 220.0
@export var vision_angle_deg: float = 70.0
@export_group("Character")
## 0 to 1: how strongly the visitor is drawn to clues and tracks.
@export_range(0.0, 1.0) var curiosity: float = 0.5
## Multiplies Legend gained when it delivers a story at a village.
@export var rumor_power: float = 1.0
## Multiplies Proof gained when it catches the Yeti or inspects a clue.
@export var proof_power: float = 1.0
## 0 to 1: lowers the belief it spreads and lets scientists debunk.
@export_range(0.0, 1.0) var skepticism: float = 0.2
## ASSUMPTION: how fast this type fills its notice bar (1 = the base notice time).
@export var notice_time_mult: float = 1.0
## ASSUMPTION: 0 to 1 chance to flee when spooked instead of turning around.
@export_range(0.0, 1.0) var startle: float = 0.5
@export_group("Behaviour flags")
@export var inspects_clues: bool = false
@export var follows_tracks: bool = false
@export var wanders_off_trail: bool = false
@export var films_constantly: bool = false
@export var ignores_cover: bool = false
