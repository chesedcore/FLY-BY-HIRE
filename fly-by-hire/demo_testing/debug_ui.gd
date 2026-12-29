class_name DebugUI extends CanvasLayer

@export var debug_target: Aircraft
@export var thrust_label: RichTextLabel
@export var speed_label: RichTextLabel
@export var brake_label: RichTextLabel
@export var yaw_label: RichTextLabel
@export var pitch_label: RichTextLabel
@export var angle_label: RichTextLabel
@export var username_label: RichTextLabel

func set_debug_target(target: Aircraft) -> void {
	debug_target = target
}

func _physics_process(_delta: float) -> void {
	username_label.text = "Username: " + Steam.getPersonaName()
	if not debug_target: return
	thrust_label.text = "Thrust: " + str(debug_target.current_forward_thrust)
	speed_label.text = "Speed: " + str(debug_target.get_real_velocity().length())
	show_brakes()
	yaw_label.text = "Yaw: " + str(debug_target.current_yaw_rate)
	pitch_label.text = "Pitch: " + str(debug_target.current_pitch_rate)
	angle_label.text = "Angle: " + str(rad_to_deg(asin(debug_target.local_forward().y)))
}

func show_brakes() -> void {
	if Input.is_action_pressed(&"brakes") {
		brake_label.text = "Brakes: " + str(debug_target.flight_model.ground_brake_power)
	} else {
		brake_label.text = "Brakes: 0"
	}
}
