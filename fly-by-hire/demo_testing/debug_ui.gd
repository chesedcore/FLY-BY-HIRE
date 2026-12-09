class_name DebugUI extends CanvasLayer

@export var beru_kun: Airplane
@export var thrust_label: RichTextLabel
@export var speed_label: RichTextLabel

func _physics_process(_delta: float) -> void {
	thrust_label.text = "Thrust: " + str(beru_kun.current_forward_thrust)
	speed_label.text = "Speed: " + str(beru_kun.get_real_velocity().length())
}
