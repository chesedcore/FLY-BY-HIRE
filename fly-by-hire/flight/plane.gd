class_name Airplane extends CharacterBody3D

enum State {
	GROUNDED,
	IN_FLIGHT,
}

var state := State.GROUNDED
@export var flight_model: FlightModel


var current_forward_thrust: float
var current_yaw_rate: float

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
	var delta := get_physics_process_delta_time()
	apply_thrust_and_drag(flight_model.ground_drag, delta)
	apply_ground_yaw(delta)
}


func apply_ground_yaw(delta: float) -> void {
	#no yaw if no forward motion
	var steering_coeff := clampf(forward_speed() / flight_model.ground_speed_until_full_yaw, 0.0, 1.0)
	var angle := -current_yaw_rate * steering_coeff * delta
	rotate_y(angle)
	velocity = velocity.rotated(Vector3.UP, angle)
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
	_handle_ground_yaw(delta)
}


func _handle_ground_yaw(delta: float) -> void {
	var yaw_axis := Input.get_axis(&"yaw_left", &"yaw_right")
	if is_zero_approx(yaw_axis) {
		current_yaw_rate = move_toward(current_yaw_rate, 0, delta * flight_model.ground_yaw_falloff)
		return
	}
	
	var yaw_diff_this_tick := yaw_axis * delta * flight_model.ground_yaw_accel
	current_yaw_rate = clampf(current_yaw_rate + yaw_diff_this_tick, -flight_model.max_ground_yaw_rate, flight_model.max_ground_yaw_rate)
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
