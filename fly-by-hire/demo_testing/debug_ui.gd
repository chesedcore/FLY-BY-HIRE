class_name DebugUI extends CanvasLayer

@export var beru_kun: Airplane
@export var thrust_label: RichTextLabel
@export var speed_label: RichTextLabel
@export var brake_label: RichTextLabel
@export var yaw_label: RichTextLabel
@export var pitch_label: RichTextLabel
@export var angle_label: RichTextLabel
@export var username_label: RichTextLabel

func _physics_process(_delta: float) -> void {
	thrust_label.text = "Thrust: " + str(beru_kun.current_forward_thrust)
	speed_label.text = "Speed: " + str(beru_kun.get_real_velocity().length())
	show_brakes()
	yaw_label.text = "Yaw: " + str(beru_kun.current_yaw_rate)
	pitch_label.text = "Pitch: " + str(beru_kun.current_pitch_rate)
	angle_label.text = "Angle: " + str(rad_to_deg(asin(beru_kun.local_forward().y)))
	username_label.text = "Username: " + Steam.getPersonaName()
}

func show_brakes() -> void {
	if Input.is_action_pressed(&"brakes") {
		brake_label.text = "Brakes: " + str(beru_kun.flight_model.ground_brake_power)
	} else {
		brake_label.text = "Brakes: 0"
	}
}
