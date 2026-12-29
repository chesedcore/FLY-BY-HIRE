class_name Aircraft extends CharacterBody3D

enum State {
	GROUNDED,
	IN_FLIGHT,
}

var state := State.GROUNDED

@export var flight_model: FlightModel
@export var data: AircraftData
@export var camera_3d: ChaseCamera

@export_subgroup("Markers")
@export var wingtip_r: Marker3D
@export var wingtip_l: Marker3D

var current_forward_thrust: float
var current_yaw_rate: float
var current_pitch_rate: float
var current_roll_rate: float

var flight_airspeed: float #m/s
var flight_direction := Vector3.FORWARD
var fall_speed: float
var is_air_braking: bool

func _ready() -> void {
	assert(flight_model, "No flight model inserted!!")
	camera_3d.current = is_multiplayer_authority()
}

func is_flying() -> bool {
	return state == State.IN_FLIGHT
}

func is_grounded() -> bool {
	return state == State.GROUNDED
}

func _physics_process(delta: float) -> void {
	if not is_multiplayer_authority(): return #someone else's aircraft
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
	#the flight model handles its own vertical forces
	if is_flying(): return
	velocity.y -= flight_model.gravitational_pull * delta
}

func _apply_ground_model() -> void {
	var delta := get_physics_process_delta_time()
	apply_ground_pitch(delta)
	apply_ground_yaw(delta)
	apply_thrust_and_drag(flight_model.ground_drag, delta)
	try_detect_takeoff()
}

func try_detect_takeoff() -> void {
	if forward_speed() < flight_model.min_speed_until_takeoff: return
	if is_on_floor(): return
	enter_flight()
}

func enter_flight() -> void {
	state = State.IN_FLIGHT
	flight_airspeed = velocity.length()
	flight_direction = velocity.normalized() if flight_airspeed > 0.1 else local_forward()
	fall_speed = 0.0
}

func apply_ground_pitch(delta: float) -> void {
	if forward_speed() < flight_model.min_speed_until_takeoff: return
	var pitch_this_tick := current_pitch_rate * delta
	rotate_object_local(Vector3.RIGHT, pitch_this_tick)
	velocity = velocity.rotated(local_right(), pitch_this_tick)
}

func apply_ground_yaw(delta: float) -> void {
	#no yaw if no forward motion
	var steering_coeff := clampf(forward_speed() / flight_model.ground_speed_until_full_yaw, 0.0, 1.0)
	var angle := -current_yaw_rate * steering_coeff * delta
	rotate_object_local(Vector3.UP, angle)
	velocity = velocity.rotated(local_up(), angle)
}

func _apply_flight_model() -> void {
	var delta := get_physics_process_delta_time()
	apply_air_rotation(delta)
	follow_nose(delta)
	update_airspeed(delta)
	update_stall_sink(delta)
	velocity = flight_direction * flight_airspeed + Vector3.DOWN * fall_speed
	try_detect_landing()
}

func apply_air_rotation(delta: float) -> void {
	rotate_object_local(Vector3.RIGHT, current_pitch_rate * delta)
	rotate_object_local(Vector3.FORWARD, current_roll_rate * delta)
	rotate_object_local(Vector3.UP, -current_yaw_rate * delta)
	rotate_object_local(Vector3.RIGHT, -flight_model.stall_nose_drop_rate * stall_severity() * delta)
	global_basis = global_basis.orthonormalized()
}

func follow_nose(delta: float) -> void {
	var weight := 1.0 - exp(-flight_model.flight_direction_responsiveness_follow_rate * delta)
	flight_direction = flight_direction.slerp(local_forward(), weight).normalized()
}

func update_airspeed(delta: float) -> void {
	var thrust := current_forward_thrust
	var drag := flight_airspeed * flight_model.air_drag
	var turn_cost := (absf(current_pitch_rate) + absf(current_yaw_rate)) * flight_model.air_induced_drag
	var climb_cost := flight_model.gravitational_pull * flight_model.climb_speed_tradeoff_factor * flight_direction.y
	var brake := flight_model.air_brake_power if is_air_braking else 0.0
	flight_airspeed = maxf(flight_airspeed + (thrust - drag - turn_cost - climb_cost - brake) * delta, 0.0)
}


func stall_severity() -> float {
	return 1.0 - clampf(flight_airspeed / flight_model.stall_speed, 0.0, 1.0)
}

func update_stall_sink(delta: float) -> void {
	var severity := stall_severity()
	if severity > 0.0 {
		fall_speed += flight_model.gravitational_pull * severity * delta
	} else {
		fall_speed = move_toward(fall_speed, 0.0, flight_model.stall_recovery_rate * delta)
	}
}

func try_detect_landing() -> void {
	if not is_on_floor(): return
	if flight_airspeed > flight_model.landing_max_speed: return
	state = State.GROUNDED
	current_pitch_rate = 0.0
	current_roll_rate = 0.0
	
	var heading := local_forward()
	heading.y = 0.0
	if heading.length_squared() > 0.001 {
		global_basis = Basis.looking_at(heading.normalized(), Vector3.UP)
	}
	velocity.y = 0.0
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
	_handle_ground_pitch(delta)
}


func _handle_ground_pitch(_delta: float) -> void {
	if Input.is_action_pressed(&"ascend") and Input.is_action_pressed(&"descend") {
		current_pitch_rate = 0
	} else {
		var ascend_axis  := Input.get_action_strength(&"ascend") * flight_model.takeoff_ascend_power
		var descend_axis := Input.get_action_strength(&"descend")* flight_model.takeoff_descend_power
		current_pitch_rate = ascend_axis - descend_axis
	}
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
	var delta := get_physics_process_delta_time()
	_handle_air_thrust(delta)
	_handle_air_rotation(delta)
}

func _handle_air_thrust(delta: float) -> void {
	is_air_braking = Input.is_action_pressed(&"brakes")
	var target := flight_model.air_idle_thrust
	if is_air_braking {
		target = 0.0
	} elif Input.is_action_pressed(&"afterburners") {
		target = flight_model.max_air_thrust
	}
	var rate := flight_model.air_thrust_accel if target > current_forward_thrust else flight_model.air_thrust_falloff
	current_forward_thrust = move_toward(current_forward_thrust, target, rate * delta)
}

func _handle_air_rotation(delta: float) -> void {
	var authority := air_control_authority()
	var pitch_target := Input.get_axis(&"descend", &"ascend") * flight_model.max_air_pitch_rate * authority
	var roll_target := Input.get_axis(&"roll_left", &"roll_right") * flight_model.max_air_roll_rate * authority
	var yaw_target := Input.get_axis(&"yaw_left", &"yaw_right") * flight_model.max_air_yaw_rate * authority
	current_pitch_rate = move_toward(current_pitch_rate, pitch_target, flight_model.air_pitch_accel * delta)
	current_roll_rate = move_toward(current_roll_rate, roll_target, flight_model.air_roll_accel * delta)
	current_yaw_rate = move_toward(current_yaw_rate, yaw_target, flight_model.air_yaw_accel * delta)
}

func air_control_authority() -> float {
	var speed_t := clampf(inverse_lerp(flight_model.turn_scale_low_speed, flight_model.turn_scale_high_speed, flight_airspeed), 0.0, 1.0)
	var speed_scale := lerpf(1.0, flight_model.high_speed_turn_scale, speed_t)
	var stall_scale := lerpf(1.0, flight_model.stall_control_unfuckedness_factor, stall_severity())
	return speed_scale * stall_scale
}

func get_speed_kmph() -> float {
	return Utils.mps_to_kmph(get_real_velocity().length())
}

func get_altitude() -> float {
	return global_position.y
}
