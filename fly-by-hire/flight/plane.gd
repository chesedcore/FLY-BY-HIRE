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
	return state == State.IN_FLIGHT
}

func is_grounded() -> bool {
	return state == State.GROUNDED
}

func _physics_process(delta: float) -> void {
	_handle_input()
	apply_movement_model()
	apply_gravity(delta)
	move_and_slide()
}

func apply_movement_model() -> void {
	match state {
		State.GROUNDED: _apply_ground_model()
		State.IN_FLIGHT: _apply_flight_model()
		_: assert(false, "unreachable!")
	}
}


func apply_gravity(delta: float) -> void {
	velocity.y -= flight_model.gravitational_pull * delta
}

func _apply_ground_model() -> void {
	apply_thrust_and_drag(flight_model.ground_drag, get_physics_process_delta_time())
}

func _apply_flight_model() -> void {
	assert(false, "unimplemented!")
}

func apply_thrust_and_drag(drag: float, delta: float) -> void {
	velocity += local_forward() * current_forward_thrust * delta
	velocity -= velocity * drag * delta
}

func _handle_input() -> void {
	match state {
		State.GROUNDED: _handle_ground_input()
		State.IN_FLIGHT: _handle_air_input()
		_: assert(false, "unreachable!")
	}
}

func _handle_ground_input() -> void {
	var delta := get_physics_process_delta_time()
	_handle_ground_thrust(delta)
	_handle_ground_brakes(delta)
}


func _handle_ground_thrust(delta: float) -> void {
	if Input.is_action_pressed(&"afterburners") and not Input.is_action_pressed(&"brakes") {
		accumulate_thrust_to_limit(delta)
	} else {
		decay_thrust_to_zero(delta, flight_model.ground_thrust_falloff)
	}
}

func _handle_ground_brakes(delta: float) -> void {
	if Input.is_action_pressed(&"brakes") {
		decay_thrust_to_zero(delta, flight_model.ground_brake_power)
		decay_speed_to_zero(delta, flight_model.ground_brake_power)
	}
}

func decay_thrust_to_zero(delta: float, decay_amount: float) -> void {
	var thrust_lost_this_tick := delta * decay_amount
	current_forward_thrust = maxf(
		current_forward_thrust - thrust_lost_this_tick,
		0
	)
}

func decay_speed_to_zero(delta: float, decay_amount: float) -> void {
	var speed_lost_this_tick := delta * decay_amount
	velocity = velocity.move_toward(Vector3.ZERO, speed_lost_this_tick)
}

func accumulate_thrust_to_limit(delta: float) -> void {
	var thrust_added_this_tick := delta * flight_model.ground_thrust_accel
	current_forward_thrust = minf(
		current_forward_thrust + thrust_added_this_tick, 
		flight_model.max_ground_thrust
	)
}

func _handle_air_input() -> void {
	assert(false, "unimplemented!")
}
