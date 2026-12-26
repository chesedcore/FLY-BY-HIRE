class_name LobbyHandler extends Control

const PREFIX_DESCRIPTOR = "FBH_TEST_LOBBY_NAME"
const USERNAME_KEY = "USERNAME_KEY"

signal lobby_joined(id: int)

var created_lobby_params: SteamLobbyHostMenu.Params

@export var host_button: Button
@export var join_button: Button
@export var exit_button: Button

func _ready() -> void {
	Steam.lobby_joined.connect(_on_lobby_joined)
	Steam.lobby_created.connect(_on_lobby_created)
	host_button.pressed.connect(|| SteamLobbyHostMenu.make(self))
	join_button.pressed.connect(|| SteamLobbyJoinMenu.make(self))
}

@warning_ignore("unused_parameter")
func _on_lobby_joined(lobby_id: int, permissions: int, locked: bool, response: int) -> void {
	print("you joined the lobby id: %d" % lobby_id)
}

func _on_lobby_created(connection_status: Steam.Result, lobby_id: int) -> void {
	if not connection_status == Steam.Result.RESULT_OK {
		printerr("Couldn't create a new lobby, error code: ", connection_status)
		return
	}
	
	print("Created lobby with the id ", lobby_id)
	lobby_joined.emit(lobby_id)
	
	if not Steam.setLobbyData(lobby_id, PREFIX_DESCRIPTOR, created_lobby_params.lobby_name) {
		printerr("Failed to set the lobby name: " + created_lobby_params.lobby_name)
		return
	}
	
	var username := Steam.getPersonaName()
	if not Steam.setLobbyData(lobby_id, USERNAME_KEY, username) {
		printerr("Failed to set the lobby host username: " + username)
		return
	}
	
	SteamNetworkingSignalBus.hosted_lobby.emit(lobby_id, created_lobby_params)
}
