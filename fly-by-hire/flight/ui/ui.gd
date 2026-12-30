class_name UI extends Control

var target_plane: Aircraft

@export var alt_wingtip: WingtipIndicator
@export var spd_wingtip: WingtipIndicator
@export var iff_container: Control

func setup_with_player_aircraft(aircraft: Aircraft) -> void {
	target_plane = aircraft
	
	alt_wingtip.wingtip_marker_to_follow = target_plane.wingtip_r
	alt_wingtip.tracked_callable = aircraft.get_altitude
	
	spd_wingtip.wingtip_marker_to_follow = target_plane.wingtip_l
	spd_wingtip.tracked_callable = aircraft.get_speed_kmph
}

func _process(_delta: float) -> void {
	queue_redraw()
}

func _draw() -> void {
	if not target_plane: return
	draw_circle(target_plane.wingtip_l.screen_position(), 6.0, Color.RED)
	draw_circle(target_plane.wingtip_r.screen_position(), 6.0, Color.GREEN)
}

func start_tracking_ally(ally: Aircraft) -> void {
	iff_container.add_child(IFFMarker.which_tracks(ally))
}
