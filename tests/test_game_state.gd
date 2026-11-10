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
