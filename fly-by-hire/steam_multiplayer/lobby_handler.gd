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
	SteamNetworkingSignalBus.joined_lobby_as_client.connect(_on_joined_lobby_as_client)
}

@warning_ignore("unused_parameter")
func _on_lobby_joined(lobby_id: int, permissions: int, locked: bool, response: Steam.ChatRoomEnterResponse) -> void {
	if not response == Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_SUCCESS {
		printerr("Couldn't join the lobby! Error code: %d" % response)
		return
	}
	
	print("you joined the lobby id: %d" % lobby_id)
	
	#if host, get out (host is handled in _on_lobby_created)
	var lobby_owner_steam_id := Steam.getLobbyOwner(lobby_id)
	if lobby_owner_steam_id == Steam.getSteamID(): return
	
	SteamNetworkingSignalBus.joined_lobby_as_client.emit(lobby_id, lobby_owner_steam_id)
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
	Game.master.enter_game_world(DemoWorld.as_host())
}

func _on_joined_lobby_as_client(_lobby_id: int, lobby_owner_id: int) -> void {
	Game.master.enter_game_world(DemoWorld.as_client(lobby_owner_id))
}
