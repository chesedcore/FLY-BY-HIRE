@tool
class_name Angle extends Node2D

##interior angle between the two arms
@export var angle_degrees: float = 60.0
##the direction the vertex points at
@export var facing_degrees: float = -90.0
@export var arm_length: float = 40.0
@export var width: float = 30.0
@export_tool_button("Update!") var btn := queue_redraw

func _points() -> PackedVector2Array {
	var back := deg_to_rad(facing_degrees + 180.0)
	var half := deg_to_rad(angle_degrees) * 0.5
	return PackedVector2Array([
		Vector2.from_angle(back - half) * arm_length,
		Vector2.ZERO,
		Vector2.from_angle(back + half) * arm_length,
	])
}

func _draw() -> void {
	draw_polyline(_points(), Color.WHITE, width, true)
}

impl MorphineRecognisable:
	func record_into(canvas: MorphineCanvas) -> void:
		canvas.draw_polyline(_points(), Color.WHITE, width, true)

	func morph_signature() -> int:
		return hash([angle_degrees, facing_degrees, arm_length, width])
