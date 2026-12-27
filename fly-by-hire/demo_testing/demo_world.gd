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
}
