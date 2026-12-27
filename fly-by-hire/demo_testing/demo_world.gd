class_name DemoWorld extends Node3D
const Self = DemoWorld

var host_steam_id: int
var self_steam_id: int

static func as_host() -> Self {
	var this := load("res://demo_testing/demo_ground.tscn").instantiate() as DemoWorld
	this.self_steam_id = Steam.getSteamID()
	this.host_steam_id = this.self_steam_id
	return this
}

static func as_client(p_host_steam_id: int) -> Self {
	var this := load("res://demo_testing/demo_ground.tscn").instantiate() as DemoWorld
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
}


func setup_multiplayer() -> void {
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
}
