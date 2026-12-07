class_name Airplane extends CharacterBody3D

@export var flight_model: FlightModel

var current_forward_thrust: float

func _ready() -> void {
	assert(flight_model, "No flight model inserted!!")
}

func _physics_process(_delta: float) -> void {
	
	apply_flight_model()
	apply_gravity()
	move_and_slide()
}


func apply_flight_model() -> void {
	velocity += local_forward() * flight_model.ground_thrust
}


func apply_gravity() -> void {
	velocity.y -= flight_model.gravitational_pull
}
