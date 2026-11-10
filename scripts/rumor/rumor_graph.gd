class_name RumorGraph
extends RefCounted
## Pure rumor-network logic (GD §7, PLAN.md §4.2). No nodes, no signals: RumorSystem owns
## one instance, feeds it events and ticks it on a timer. Fully unit-tested headless.
##
## - Belief per village, clamped to 0..BELIEF_MAX.
## - Spread is NON-conserving: across each link the lower village gains
##   spread_rate * (high - low) * dt and the higher one loses nothing (rumors multiply).
##   Gains are computed from a snapshot, so link order never matters.
## - Decay (ASSUMPTION A6): every village loses decay_per_s, scaled by clue_decay_mult
##   while any clue is active.
## - Legend = weighted average of belief.

const BELIEF_MAX: float = 100.0

## Fraction of the belief difference that crosses a link per second (BalanceData.spread_rate).
var spread_rate: float = 0.02
## Belief lost per second with no active clues (1 / BalanceData.legend_decay_every_s).
var decay_per_s: float = 0.125
## Decay multiplier while clues are active (ASSUMPTION A6).
var clue_decay_mult: float = 0.25

var _belief: Dictionary[StringName, float] = {}
var _weight: Dictionary[StringName, float] = {}
## Each link is [id_a, id_b], stored once.
var _links: Array[PackedStringArray] = []


func add_village(id: StringName, weight: float = 1.0, belief: float = 0.0) -> void:
	if _belief.has(id):
		push_error("RumorGraph: village '%s' added twice" % id)
		return
	_belief[id] = clampf(belief, 0.0, BELIEF_MAX)
	_weight[id] = maxf(weight, 0.0)


func link(id_a: StringName, id_b: StringName) -> void:
	if not (_belief.has(id_a) and _belief.has(id_b)) or id_a == id_b:
		push_error("RumorGraph: cannot link '%s' and '%s'" % [id_a, id_b])
		return
	if are_linked(id_a, id_b):
		return
	_links.append(PackedStringArray([id_a, id_b]))


func are_linked(id_a: StringName, id_b: StringName) -> bool:
	for pair: PackedStringArray in _links:
		if (pair[0] == id_a and pair[1] == id_b) or (pair[0] == id_b and pair[1] == id_a):
			return true
	return false


func has_village(id: StringName) -> bool:
	return _belief.has(id)


func village_ids() -> Array[StringName]:
	return _belief.keys()


func get_belief(id: StringName) -> float:
	return _belief.get(id, 0.0)


## Adds `amount` (negative to debunk). Returns the change actually applied after clamping.
func add_belief(id: StringName, amount: float) -> float:
	if not _belief.has(id):
		push_error("RumorGraph: unknown village '%s'" % id)
		return 0.0
	var old_value: float = _belief[id]
	_belief[id] = clampf(old_value + amount, 0.0, BELIEF_MAX)
	return _belief[id] - old_value


## Scales every village's belief (carry-over between days, ASSUMPTION A2).
func scale_all(factor: float) -> void:
	for id: StringName in _belief:
		_belief[id] = clampf(_belief[id] * factor, 0.0, BELIEF_MAX)


## Advances spread and decay by `dt` seconds.
## Returns the flows that happened: [{"from": id, "to": id, "amount": float}, ...].
func tick(dt: float, clues_active: bool) -> Array[Dictionary]:
	var flows: Array[Dictionary] = []
	var snapshot: Dictionary[StringName, float] = _belief.duplicate()
	var crossing: float = minf(spread_rate * dt, 1.0)
	for pair: PackedStringArray in _links:
		var id_a: StringName = pair[0]
		var id_b: StringName = pair[1]
		var diff: float = snapshot[id_a] - snapshot[id_b]
		if is_zero_approx(diff):
			continue
		var from_id: StringName = id_a if diff > 0.0 else id_b
		var to_id: StringName = id_b if diff > 0.0 else id_a
		var gain: float = absf(diff) * crossing
		_belief[to_id] += gain
		flows.append({"from": from_id, "to": to_id, "amount": gain})

	var decay: float = decay_per_s * dt * (clue_decay_mult if clues_active else 1.0)
	for id: StringName in _belief:
		_belief[id] = clampf(_belief[id] - decay, 0.0, BELIEF_MAX)
	return flows


## Weighted average belief, 0..BELIEF_MAX. 0 for an empty graph.
func legend() -> float:
	var total_weight: float = 0.0
	var weighted_sum: float = 0.0
	for id: StringName in _belief:
		total_weight += _weight[id]
		weighted_sum += _belief[id] * _weight[id]
	if is_zero_approx(total_weight):
		return 0.0
	return weighted_sum / total_weight
