class_name ChaseCamera extends Camera3D

@export var target: Aircraft

@export_subgroup("Framing")
@export var offset := Vector3(0.0, 2.2, 6.5)
@export var tilt_degrees := -8.0

@export_subgroup("Smoothing")
@export var aim_follow_rate := 8.0
@export var roll_follow_rate := 5.0
@export var effect_follow_rate := 3.0

@export_subgroup("Speed")
@export var fov_low_speed := 80.0
@export var fov_high_speed := 320.0
@export var base_fov := 70.0
@export var max_fov := 88.0

@export_subgroup("Throttle")
@export var boost_pullback := 1.8
@export var boost_fov_kick := 5.0
@export var brake_push_in := 1.2

@export_subgroup("Shake")
@export var boost_shake_degrees := 0.15
@export var stall_shake_degrees := 0.8
@export var shake_frequency := 18.0

@export_subgroup("Free Look")
@export var look_max_yaw_degrees := 160.0
@export var look_max_pitch_degrees := 70.0
@export var look_deadzone := 0.15
@export var look_follow_rate := 7.0

var _lead: Quaternion
var _view: Quaternion
var _lag := Quaternion.IDENTITY
var _prev_lag := Quaternion.IDENTITY
var _look := Vector2.ZERO
var _speed: float
var _boost: float
var _brake: float
var _shake_time: float
var _noise := FastNoiseLite.new()

func _ready() -> void {
	assert(target, "No target inserted!!")
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_noise.frequency = 1.0
	snap()
}

func snap() -> void {
	_view = target.global_basis.get_rotation_quaternion()
	_lead = _view
	_lag = Quaternion.IDENTITY
	_prev_lag = _view
	_speed = target.velocity.length()
	_boost = 0.0
	_brake = 0.0
	_look = Vector2.ZERO
	_place(target.global_position, 0.0)
}

func _physics_process(delta: float) -> void {
	var rotation_now := target.global_basis.get_rotation_quaternion()
	_prev_lag = _lag
	_update_rotation(rotation_now, delta)
	_lag = rotation_now.inverse() * _view
}

func _process(delta: float) -> void {
	var plane := target.get_global_transform_interpolated()
	_update_effects(delta)
	_update_look(delta)
	_place(plane.origin, delta)
}

func _weight(rate: float, delta: float) -> float {
	return 1.0 - exp(-rate * delta)
}

func _update_rotation(goal: Quaternion, delta: float) -> void {
	var aim_weight := _weight(aim_follow_rate * 2.0, delta)
	var roll_weight := _weight(roll_follow_rate * 2.0, delta)
	_lead = _follow(_lead, goal, aim_weight, roll_weight)
	_view = _follow(_view, _lead, aim_weight, roll_weight)
}

func _follow(from: Quaternion, to: Quaternion, aim_weight: float, roll_weight: float) -> Quaternion {
	var to_forward := to * Vector3.FORWARD
	var swing := Quaternion(from * Vector3.FORWARD, to_forward)
	var aimed := Quaternion.IDENTITY.slerp(swing, aim_weight) * from
	var aimed_forward := (aimed * Vector3.FORWARD).normalized()
	var aligned := Quaternion(aimed_forward, to_forward) * aimed
	var roll_error := (aligned * Vector3.UP).signed_angle_to(to * Vector3.UP, to_forward)
	return (Quaternion(aimed_forward, roll_error * roll_weight) * aimed).normalized()
}

func _update_effects(delta: float) -> void {
	var weight := _weight(effect_follow_rate, delta)
	var model := target.flight_model
	var boost_goal := 0.0
	var brake_goal := 0.0
	if target.is_flying() {
		var thrust := target.current_forward_thrust
		boost_goal = clampf(inverse_lerp(model.air_idle_thrust, model.max_air_thrust, thrust), 0.0, 1.0)
		brake_goal = clampf(inverse_lerp(model.air_idle_thrust, 0.0, thrust), 0.0, 1.0)
	}
	_boost = lerpf(_boost, boost_goal, weight)
	_brake = lerpf(_brake, brake_goal, weight)
	_speed = lerpf(_speed, target.velocity.length(), weight)
}

func _update_look(delta: float) -> void {
	var stick := Vector2.ZERO
	var pads := Input.get_connected_joypads()
	if not pads.is_empty() {
		stick = Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_X), Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_Y))
	}
	if stick.length() < look_deadzone {
		stick = Vector2.ZERO
	} else {
		stick = stick.normalized() * clampf(inverse_lerp(look_deadzone, 1.0, stick.length()), 0.0, 1.0)
	}
	_look = _look.lerp(stick, _weight(look_follow_rate, delta))
}

func _place(anchor: Vector3, delta: float) -> void {
	var plane_rotation := target.get_global_transform_interpolated().basis.get_rotation_quaternion()
	var lag := _prev_lag.slerp(_lag, Engine.get_physics_interpolation_fraction())
	var orbit := Basis(plane_rotation * lag)
	orbit *= Basis(Vector3.UP, -_look.x * deg_to_rad(look_max_yaw_degrees))
	orbit *= Basis(Vector3.RIGHT, -_look.y * deg_to_rad(look_max_pitch_degrees))
	
	var distance := offset.z + _boost * boost_pullback - _brake * brake_push_in
	var eye := anchor + orbit * Vector3(offset.x, offset.y, distance)
	var facing := orbit * Basis(Vector3.RIGHT, deg_to_rad(tilt_degrees)) * _shake(delta)
	global_transform = Transform3D(facing, eye)
	
	var speed_t := smoothstep(fov_low_speed, fov_high_speed, _speed)
	fov = lerpf(base_fov, max_fov, speed_t) + _boost * boost_fov_kick
}

func _shake(delta: float) -> Basis {
	_shake_time += delta * shake_frequency
	var stall := target.stall_severity() if target.is_flying() else 0.0
	var strength := deg_to_rad(_boost * boost_shake_degrees + stall * stall_shake_degrees)
	return Basis.from_euler(Vector3(
		_noise.get_noise_2d(_shake_time, 0.0),
		_noise.get_noise_2d(_shake_time, 37.0),
		_noise.get_noise_2d(_shake_time, 91.0)
	) * strength)
}
