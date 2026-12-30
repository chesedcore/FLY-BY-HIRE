@tool
class_name MorphableArcContainer extends CascadeV4

@export var arcs: Array[MorphineNode2D]
@export var rotation_speed: float = 90

func _process(delta: float) -> void {
	if Engine.is_editor_hint(): return
	rotate_arcs(delta)
}


func rotate_arcs(delta: float) -> void {
	arcs.map(|n: MorphineNode2D| n.rotation_degrees += rotation_speed * delta)
}
