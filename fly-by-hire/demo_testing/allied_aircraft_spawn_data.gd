class_name AircraftSpawnData 

var auth_id: int
var position: Vector3

static func from(id: int, pos: Vector3) -> AircraftSpawnData {
	var this := new()
	this.auth_id = id
	this.position = pos
	return this
}
