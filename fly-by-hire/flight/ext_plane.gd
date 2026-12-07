trait ExtAirplane

func local_forward() -> Vector3

impl for CharacterBody3D {
	func local_forward() -> Vector3 {
		return -self.global_basis.z
	}
}
