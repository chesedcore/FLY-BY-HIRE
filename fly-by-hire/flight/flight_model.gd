class_name FlightModel extends Resource

@export_subgroup("Environmental Affectance")
@export var gravitational_pull := 9.8

@export_category("Ground Physics")
@export_subgroup("Thrust")
@export var max_ground_thrust := 20.0
@export var ground_thrust_accel := 2.0
@export var ground_thrust_falloff := 1.0

@export_subgroup("Brakes")
@export var ground_brake_power := 5.0
@export var brake_falloff := 5.0

@export_subgroup("Drag")
@export var ground_drag := 0.4
