class_name UI extends Control

var target_plane: Aircraft

@export var alt_wingtip: WingtipMarker
@export var spd_wingtip: WingtipMarker

func setup_with_player_aircraft(aircraft: Aircraft) -> void {
	target_plane = aircraft
	alt_wingtip.wingtip_marker_to_follow = target_plane.wingtip_r
	spd_wingtip.wingtip_marker_to_follow = target_plane.wingtip_l
}
