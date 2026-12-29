trait ExtNode3D

func screen_position() -> Vector2

impl for Node3D {
	func screen_position() -> Vector2 {
		return self.get_viewport()
					.get_camera_3d()
					.unproject_position(self.global_transform.origin)
	}
}
