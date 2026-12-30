class_name DemoWorld extends Node3D
const Self = DemoWorld

var host_steam_id: int
var self_steam_id: int

@export var multiplayer_spawner: MultiplayerSpawner
@export var allied_spawn_marker_container: SpawnContainer
@export var debug_ui: DebugUI
@export var ui: UI

static func as_host() -> Self {
	var this := load("res://demo_testing/demo_ground.tscn").instantiate() as Self
	this.self_steam_id = Steam.getSteamID()
	this.host_steam_id = this.self_steam_id
	return this
}

static func as_client(p_host_steam_id: int) -> Self {
	var this := load("res://demo_testing/demo_ground.tscn").instantiate() as Self
	this.self_steam_id = Steam.getSteamID()
	this.host_steam_id = p_host_steam_id
	return this
}

func is_host() -> bool {
	return host_steam_id == self_steam_id
}

func _ready() -> void {
	print("joined as host" if is_host() else "joined as client")
	
	setup_multiplayer()
	if is_host(): _spawn_allied_aircraft(1)
	if is_host(): _spawn_dummy()
}

func _spawn_dummy() -> void {
	_spawn_allied_aircraft(67)
}

func setup_multiplayer() -> void {
	multiplayer_spawner.spawn_function = _build_allied_aircraft_from_data
	
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.connection_failed.connect(|| printerr("Couldn't reach the host!"))
	
	var peer := SteamMultiplayerPeer.new()
	var error := peer.create_host() if is_host() else peer.create_client(host_steam_id)
	
	if not error == OK {
		printerr("Couldn't set up the peer: ", error_string(error))
		return
	}
	
	multiplayer.multiplayer_peer = peer
	print("waiting as host" if is_host() else "calling the host...")
}

func _on_peer_connected(id: int) -> void {
	print_rich("[color=white]connected to peer %d" % id)
	if is_host(): _spawn_allied_aircraft(id)
}

func _build_allied_aircraft_from_data(params: Dictionary) -> Node {
	var auth_id: int = params.auth_id
	var spawn_position: Vector3 = params.position
	var plane := &"Sk-47".into_aircraft().unwrap()
	plane.position = spawn_position
	plane.set_multiplayer_authority(auth_id)
	if auth_id == multiplayer.get_unique_id() { 
		setup_ui(plane)
	} else: ui.start_tracking_ally(plane)
	return plane
}

func _spawn_allied_aircraft(id: int) -> void {
	var found_marker := allied_spawn_marker_container.get_first_unoccupied_spawn_marker().unwrap()
	#thanks godot
	var aircraft := multiplayer_spawner.spawn({ &"auth_id": id, &"position": found_marker.position })
	found_marker.occupy(aircraft)
}

func setup_ui(plane: Aircraft) -> void {
	if debug_ui: debug_ui.set_debug_target(plane)
	ui.setup_with_player_aircraft(plane)
}
