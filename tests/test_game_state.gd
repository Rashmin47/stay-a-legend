extends TestCase
## GameState.add_proof: clamping, run end at 100, no change after the run is over.

const GameStateScript: GDScript = preload("res://autoload/game_state.gd")


func _new_state() -> Node:
	var state: Node = GameStateScript.new()
	state.start_run(1)
	return state


func test_add_proof_clamps_and_ends_run() -> void:
	var state: Node = _new_state()
	state.add_proof(30.0, &"test")
	assert_near(state.proof, 30.0)
	assert_true(not state.run_over, "run continues below 100")
	state.add_proof(200.0, &"test")
	assert_near(state.proof, 100.0)
	assert_true(state.run_over, "run ends at 100")
	state.add_proof(-50.0, &"test")
	assert_near(state.proof, 100.0, 0.001, "no change after run over")
	state.free()


func test_proof_never_negative() -> void:
	var state: Node = _new_state()
	state.add_proof(-10.0, &"decay")
	assert_near(state.proof, 0.0)
	state.free()


func test_proof_decays_one_per_ten_unseen_seconds() -> void:
	var state: Node = _new_state()
	state.add_proof(20.0, &"test")
	for i: int in 9:
		state.advance_unseen(1.0)
	assert_near(state.proof, 20.0, 0.001, "no decay before 10 s")
	state.advance_unseen(1.0)
	assert_near(state.proof, 19.0, 0.001, "-1 after 10 unseen seconds")
	state.free()


func test_being_seen_resets_decay_clock() -> void:
	var state: Node = _new_state()
	state.add_proof(20.0, &"test")
	for i: int in 8:
		state.advance_unseen(1.0)
	state._on_yeti_in_view(null)
	for i: int in 8:
		state.advance_unseen(1.0)
	assert_near(state.proof, 20.0, 0.001, "sighting restarted the 10 s clock")
	state.free()


func test_caught_photo_adds_proof_scaled_by_power() -> void:
	var state: Node = _new_state()
	var visitor: Node2D = Node2D.new()
	state._on_photo_taken(visitor, true, Vector2.ZERO)
	assert_near(state.proof, 25.0, 0.001, "no data: power 1")
	state._on_photo_taken(visitor, false, Vector2.ZERO)
	assert_near(state.proof, 25.0, 0.001, "blurry photo adds nothing")
	visitor.free()
	state.free()


func test_found_tracks_add_small_proof_other_kinds_none() -> void:
	var state: Node = _new_state()
	state._on_visitor_noticed(null, &"track", Vector2.ZERO)
	assert_near(state.proof, 4.0, 0.001, "proof_per_track at power 1")
	state._on_visitor_noticed(null, &"yeti", Vector2.ZERO)
	assert_near(state.proof, 4.0, 0.001, "noticing the Yeti itself adds nothing until a photo")
	state.free()
