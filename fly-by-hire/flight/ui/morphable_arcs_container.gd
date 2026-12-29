class_name MorphableArcContainer extends Node2D

@export var arcs: Array[MorphineNode2D]

func _process(delta: float) -> void {
	rotate_arcs(delta)
}


func rotate_arcs(delta: float) -> void {
	arcs.map(|n: MorphineNode2D| n.rotation_degrees += 45 * delta)
}
