class_name FlightModel extends Resource

@export_subgroup("Environmental Affectance")
@export var gravitational_pull := 9.8

@export_category("Ground Physics")
@export_subgroup("Thrust")
@export var max_ground_thrust := 40.0
@export var ground_thrust_accel := 5.0
@export var ground_thrust_falloff := 4.0

@export_subgroup("Brakes")
@export var ground_brake_power := 5.0

@export_subgroup("Drag")
@export var ground_drag := 0.4

@export_subgroup("Yaw")
@export var max_ground_yaw_rate := 0.3 #radians
@export var ground_yaw_accel := 0.9
@export var ground_yaw_falloff := 1.0
@export var ground_speed_until_full_yaw := 10.0

@export_category("Takeoff")
@export var min_speed_until_takeoff := 77.777 #m/s
@export var takeoff_ascend_power := 0.6 #radians
@export var takeoff_descend_power := 0.3 #radians

@export_category("Air Physics")
@export_subgroup("Thrust")
@export var max_air_thrust := 30.0 #m/s^2
@export var air_idle_thrust := 20.0
@export var air_thrust_accel := 15.0
@export var air_thrust_falloff := 15.0

@export_subgroup("Drag")
@export var air_drag := 0.1
@export var air_brake_power := 30.0 #m/s^2 (decel)
@export var air_induced_drag := 5.0

@export_subgroup("Energy")
@export var climb_speed_tradeoff_factor := 1.0

@export_subgroup("Rotation")
@export var max_air_pitch_rate := 1.2 #rad/s
@export var max_air_roll_rate := 2.5
@export var max_air_yaw_rate := 0.4
@export var air_pitch_accel := 10.0 #rad/s^2
@export var air_roll_accel := 12.0
@export var air_yaw_accel := 3.0
@export var flight_direction_responsiveness_follow_rate := 12.0

@export_subgroup("Speed Scaling")
@export var turn_scale_low_speed := 100.0 #m/s
@export var turn_scale_high_speed := 300.0
@export var high_speed_turn_scale := 0.55

@export_subgroup("Stall")
@export var stall_speed := 70.0
@export var stall_nose_drop_rate := 0.8 #rad/s
@export var stall_control_unfuckedness_factor := 0.3
@export var stall_recovery_rate := 40.0 #m/s^2

@export_subgroup("Landing")
@export var landing_max_speed := 130.0
