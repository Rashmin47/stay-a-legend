class_name Cover
extends Area2D
## A hiding spot (PLAN.md §2, layer Cover). Standing in the area hides the Yeti from visitors;
## the Occluder child is solid, so the rock itself both blocks movement and blocks sight.

## The zone only reacts to the Yeti; overlapping zones are counted by the Yeti itself.
func _ready() -> void:
	collision_layer = 16  # Cover
	collision_mask = 2  # Yeti
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body is Yeti:
		(body as Yeti).enter_cover()


func _on_body_exited(body: Node2D) -> void:
	if body is Yeti:
		(body as Yeti).exit_cover()
