class_name IFFMarker extends Node2D

var _target: Aircraft

func _process(_delta: float) -> void {
	if not is_instance_valid(_target) {
		queue_free()
	}
	
	if not _target.is_inside_tree(): return
	
	var camera := _target.get_viewport().get_camera_3d()
	visible = camera and not camera.is_position_behind(_target.global_position)
	
	if visible: position = _target.screen_position()
}

static func which_tracks(aircraft: Aircraft) -> IFFMarker {
	var this := load("res://flight/ui/iff.tscn").instantiate() as IFFMarker
	this._target = aircraft
	return this
}
