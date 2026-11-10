extends TestCase
## RumorGraph: spread, decay, weighted Legend, clamping (PLAN.md §4.2).


## Linear A-B-C graph with decay off unless a test turns it on.
func _line_graph() -> RumorGraph:
	var graph: RumorGraph = RumorGraph.new()
	graph.decay_per_s = 0.0
	graph.add_village(&"a")
	graph.add_village(&"b")
	graph.add_village(&"c")
	graph.link(&"a", &"b")
	graph.link(&"b", &"c")
	return graph


func _run(graph: RumorGraph, seconds: float, clues_active: bool, step: float = 0.5) -> void:
	var elapsed: float = 0.0
	while elapsed < seconds - 0.0001:
		graph.tick(step, clues_active)
		elapsed += step


func test_add_belief_clamps_and_reports_change() -> void:
	var graph: RumorGraph = _line_graph()
	assert_near(graph.add_belief(&"a", 150.0), 100.0)
	assert_near(graph.get_belief(&"a"), 100.0)
	assert_near(graph.add_belief(&"a", -130.0), -100.0)
	assert_near(graph.get_belief(&"a"), 0.0)


func test_spread_is_non_conserving() -> void:
	var graph: RumorGraph = _line_graph()
	graph.add_belief(&"a", 100.0)
	graph.tick(1.0, false)
	assert_near(graph.get_belief(&"a"), 100.0, 0.001, "source keeps its belief")
	assert_near(graph.get_belief(&"b"), 2.0, 0.001, "0.02 * 100 * 1 s")


func test_spread_uses_snapshot_so_c_waits_one_tick() -> void:
	var graph: RumorGraph = _line_graph()
	graph.add_belief(&"a", 100.0)
	var flows: Array[Dictionary] = graph.tick(1.0, false)
	assert_near(graph.get_belief(&"c"), 0.0, 0.001, "C only hears it after B has belief")
	assert_eq(flows.size(), 1)
	assert_eq(flows[0]["from"], &"a")
	assert_eq(flows[0]["to"], &"b")
	graph.tick(1.0, false)
	assert_true(graph.get_belief(&"c") > 0.0, "C warms up on the next tick")


func test_spread_warms_line_over_thirty_seconds() -> void:
	var graph: RumorGraph = _line_graph()
	graph.add_belief(&"a", 100.0)
	_run(graph, 30.0, false)
	var b: float = graph.get_belief(&"b")
	var c: float = graph.get_belief(&"c")
	assert_true(b > 30.0 and b < 60.0, "B noticeably warm after 30 s, got %f" % b)
	assert_true(c > 5.0 and c < b, "C warmer than 0 but behind B, got %f" % c)


func test_unlinked_villages_do_not_spread() -> void:
	var graph: RumorGraph = RumorGraph.new()
	graph.decay_per_s = 0.0
	graph.add_village(&"x")
	graph.add_village(&"y")
	graph.add_belief(&"x", 80.0)
	_run(graph, 10.0, false)
	assert_near(graph.get_belief(&"y"), 0.0)


func test_decay_without_clues_is_one_per_eight_seconds() -> void:
	var graph: RumorGraph = _line_graph()
	graph.decay_per_s = 1.0 / 8.0
	for id: StringName in graph.village_ids():
		graph.add_belief(id, 50.0)
	_run(graph, 8.0, false)
	assert_near(graph.legend(), 49.0, 0.001)


func test_decay_is_slower_with_clues() -> void:
	var graph: RumorGraph = _line_graph()
	graph.decay_per_s = 1.0 / 8.0
	for id: StringName in graph.village_ids():
		graph.add_belief(id, 50.0)
	_run(graph, 8.0, true)
	assert_near(graph.legend(), 49.75, 0.001, "quarter rate while clues are active")


func test_decay_never_goes_below_zero() -> void:
	var graph: RumorGraph = _line_graph()
	graph.decay_per_s = 10.0
	graph.add_belief(&"a", 5.0)
	_run(graph, 5.0, false)
	assert_near(graph.get_belief(&"a"), 0.0)


func test_legend_is_weighted_average() -> void:
	var graph: RumorGraph = RumorGraph.new()
	graph.add_village(&"big", 3.0, 80.0)
	graph.add_village(&"small", 1.0, 40.0)
	assert_near(graph.legend(), 70.0)


func test_legend_of_empty_graph_is_zero() -> void:
	assert_near(RumorGraph.new().legend(), 0.0)


func test_link_twice_is_ignored() -> void:
	var graph: RumorGraph = _line_graph()
	graph.link(&"b", &"a")
	graph.add_belief(&"a", 100.0)
	graph.tick(1.0, false)
	assert_near(graph.get_belief(&"b"), 2.0, 0.001, "duplicate link must not double spread")


func test_scale_all_for_day_carry_over() -> void:
	var graph: RumorGraph = _line_graph()
	graph.add_belief(&"a", 50.0)
	graph.scale_all(0.8)
	assert_near(graph.get_belief(&"a"), 40.0)
