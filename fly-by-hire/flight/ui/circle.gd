@tool 
class_name Circle extends Node2D

@export var radius: float = 50.0
@export var start_angle_offset_degrees: float = 0.0
@export var span_angle_degrees: float = 120.0
@export var resolution: int = 100
@export var width: float = 30.0
@export_tool_button("Update!") var btn := queue_redraw

func _draw() -> void {
	_draw_circle()
}

func _draw_circle() -> void {
	draw_arc(
		Vector2.ZERO,
		radius,
		deg_to_rad(start_angle_offset_degrees),
		deg_to_rad(span_angle_degrees + start_angle_offset_degrees),
		resolution,
		Color.WHITE,
		width,
		true,
	)
}


impl MorphineRecognisable {
	func record_into(canvas: MorphineCanvas) -> void {
		canvas.draw_arc(
			Vector2.ZERO,
			radius,
			deg_to_rad(start_angle_offset_degrees),
			deg_to_rad(span_angle_degrees + start_angle_offset_degrees),
			resolution,
			Color.WHITE,
			width,
			true,
		)
	}
	
	func morph_signature() -> int {
		return hash([radius, start_angle_offset_degrees, span_angle_degrees, resolution, width])
	}
}
