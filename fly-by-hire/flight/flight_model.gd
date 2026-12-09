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
