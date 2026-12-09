trait ExtAirplane

func local_forward() -> Vector3
func set_horizontal_velocity(target: Vector3) -> void

impl for CharacterBody3D {
	func local_forward() -> Vector3 {
		return -self.global_basis.z
	}
	
	func set_horizontal_velocity(target: Vector3) -> void {
		self.velocity = Vector3(target.x, self.velocity.y, target.z)
	}
}
