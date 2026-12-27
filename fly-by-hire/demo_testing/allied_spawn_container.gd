class_name SpawnContainer extends Node3D

func iter_spawn_markers() -> Array[SpawnMarker] {
	var markers: Array[SpawnMarker]
	markers.assign(get_children())
	return markers
}

func get_first_unoccupied_spawn_marker() -> Option[SpawnMarker] {
	for marker in iter_spawn_markers() {
		if marker.is_occupied(): continue
		return Option.some(marker)
	}
	return Option.none()
}
