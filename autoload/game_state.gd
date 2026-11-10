extends Node
## Run state (autoload "GameState"). Sole writer of Proof. See PLAN.md §2 and §4.5.
## Typed `Resource` arrays will be narrowed to PerkData (T33) / RegionData (T28).

const PROOF_MAX: float = 100.0  # Design range (GD §2), not a tuning value.
const LEGEND_MAX: float = 100.0

## Global tuning numbers. Edit the .tres in the Inspector, never the defaults in code.
var balance: BalanceData = preload("res://content/balance/default_balance.tres")

var day: int = 1
var region_index: int = 0
var run_seed: int = 0
var proof: float = 0.0
## Mirror of RumorSystem's Legend; updated from EventBus.legend_changed.
var legend: float = 0.0
var run_over: bool = false
var active_perks: Array[Resource] = []
var unlocked_ids: PackedStringArray = []
## Per-day counters for the summary screen (T31).
var day_stats: Dictionary = {}

## Seconds since any visitor last had the Yeti in view (drives Proof decay, GD §2).
var _unseen_s: float = 0.0


func _ready() -> void:
	InputSetup.ensure_actions()
	EventBus.legend_changed.connect(_on_legend_changed)
	EventBus.photo_taken.connect(_on_photo_taken)
	EventBus.yeti_in_view.connect(_on_yeti_in_view)
	EventBus.visitor_noticed.connect(_on_visitor_noticed)
	var decay_timer: Timer = Timer.new()
	decay_timer.wait_time = 1.0
	decay_timer.autostart = true
	decay_timer.timeout.connect(advance_unseen.bind(1.0))
	add_child(decay_timer)
	start_run()


func start_run(seed_value: int = -1) -> void:
	day = 1
	region_index = 0
	run_seed = seed_value if seed_value >= 0 else randi()
	proof = 0.0
	legend = 0.0
	run_over = false
	active_perks.clear()
	day_stats = {}
	_unseen_s = 0.0


## Changes Proof by `amount` (negative to decay). Emits proof_changed;
## ends the run when Proof reaches PROOF_MAX.
func add_proof(amount: float, source: StringName) -> void:
	if run_over or is_zero_approx(amount):
		return
	var old_value: float = proof
	proof = clampf(proof + amount, 0.0, PROOF_MAX)
	var delta: float = proof - old_value
	if is_zero_approx(delta):
		return
	EventBus.proof_changed.emit(proof, delta, source)
	if proof >= PROOF_MAX:
		run_over = true
		EventBus.run_ended.emit(false, &"proof")


## Returns `base` modified by active perks. Stub until T32 (stat system).
func get_stat(_key: StringName, base: float) -> float:
	return base


## True if any active perk has `flag`. Stub until T32.
func has_flag(_flag: StringName) -> bool:
	return false


## Adds unseen time; every full proof_decay_every_s without a sighting removes 1 Proof.
func advance_unseen(seconds: float) -> void:
	_unseen_s += seconds
	if _unseen_s >= balance.proof_decay_every_s:
		_unseen_s -= balance.proof_decay_every_s
		add_proof(-1.0, &"decay")


func _on_yeti_in_view(_visitor: Node2D) -> void:
	_unseen_s = 0.0


func _on_photo_taken(visitor: Node2D, caught: bool, _pos: Vector2) -> void:
	_unseen_s = 0.0
	if not caught:
		return
	add_proof(balance.proof_per_sighting * _proof_power(visitor), &"photo")


## A visitor found real prints (T17, ASSUMPTION A5): small Proof.
func _on_visitor_noticed(visitor: Node2D, kind: StringName, _pos: Vector2) -> void:
	if kind == &"track":
		add_proof(balance.proof_per_track * _proof_power(visitor), &"tracks")


## Reads `data` generically: naming the Visitor class here would compile scene code into the autoload.
func _proof_power(visitor: Node2D) -> float:
	var visitor_data: VisitorData = visitor.get(&"data") as VisitorData if visitor != null else null
	return visitor_data.proof_power if visitor_data != null else 1.0


func _on_legend_changed(value: float) -> void:
	legend = clampf(value, 0.0, LEGEND_MAX)
