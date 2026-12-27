class_name SpawnMarker extends Marker3D

#todo: replace with a 'spawnable object' trait
var _occupying_body := Option.none::PhysicsBody3D()

func occupy(occupier: PhysicsBody3D) -> void {
	_occupying_body.insert(occupier)
}

func is_occupied() -> bool {
	return _occupying_body.is_some()
}

func is_occupied_by(occupier: PhysicsBody3D) -> bool {
	return _occupying_body.is_some_and(|o| o == occupier)
}

func take_occupier() -> PhysicsBody3D {
	return _occupying_body.take()
}
