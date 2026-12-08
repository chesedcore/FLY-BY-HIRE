class_name Airplane extends CharacterBody3D

enum State {
	GROUNDED,
	IN_FLIGHT,
}

var state := State.GROUNDED
@export var flight_model: FlightModel

var current_forward_thrust: float

func _ready() -> void {
	assert(flight_model, "No flight model inserted!!")
}

func is_flying() -> bool {
	return state == State.GROUNDED
}

func is_grounded() -> bool {
	return state == State.IN_FLIGHT
}

func _physics_process(_delta: float) -> void {
	apply_movement_model()
	apply_gravity()
	move_and_slide()
}

func apply_movement_model() -> void {
	match state {
		State.GROUNDED: _apply_ground_model()
		State.IN_FLIGHT: _apply_flight_model()
		_: assert(false, "unreachable!")
	}
}


func apply_gravity() -> void {
	velocity.y -= flight_model.gravitational_pull
}

func _apply_ground_model() -> void {
	velocity = local_forward() * current_forward_thrust
}

func _apply_flight_model() -> void {
	
}
