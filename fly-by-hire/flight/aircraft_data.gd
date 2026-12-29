class_name AircraftData extends Resource

#@export_subgroup("Info")
@export var name: StringName
@export_multiline var description: String

static func make_aircraft(from_name: StringName) -> Aircraft {
	match from_name {
		&"Sk-47": return load("res://res/aircraft_data/sk47/sk47.tres").instantiate()
		_: assert(false); return
	}
}
