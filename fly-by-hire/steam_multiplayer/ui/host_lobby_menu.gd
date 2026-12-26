class_name SteamLobbyHostMenu extends PanelContainer

signal requested_host_lobby(params: Params)

@export var max_players_input: LineEdit
@export var visibility_option: OptionButton
@export var lobby_name_input: LineEdit

@export var host_button: Button
@export var close_button: Button

static func make(lobby_handler: LobbyHandler) -> SteamLobbyHostMenu {
	var this := load("res://steam_multiplayer/ui/host_lobby_menu.tscn").instantiate() as SteamLobbyHostMenu
	lobby_handler.add_child(this)
	this.requested_host_lobby.connect(|p| lobby_handler.created_lobby_params = p)
	return this
}

class Params {
	var max_players: int
	var selected_visibility: Steam.LobbyType
	var lobby_name: String
}

func _ready() -> void {
	host_button.pressed.connect(_on_host_pressed)
	close_button.pressed.connect(queue_free)
}

func try_get_params() -> Result[Params, String] {
	var max_players_text := max_players_input.text
	if not max_players_text.strip_edges().is_valid_int() {
		return Result.err("fuck you give me a proper int dumbass")
	}
	var max_players := int(max_players_text)
	if max_players < 1 or max_players > 250 {
		return Result.err("You can only have between 1 and 250 players, but received a request to have %d players" % max_players)
	}
	
	var vis := visibility_option.selected as Steam.LobbyType
	
	var lobby_name := lobby_name_input.text
	if lobby_name.length() > 30 {
		return Result.err("You can only have a lobby with 30 character names or below")
	}
	
	var params := Params.new()
	params.max_players = max_players
	params.lobby_name = lobby_name
	params.selected_visibility = vis
	
	return Result.ok(params)
}

func _on_host_pressed() -> void {
	var params_res := try_get_params()
	if params_res.is_err() {
		print_rich(params_res)
		return
	}
	var params := params_res.unwrap_unchecked()
	requested_host_lobby.emit(params)
	
	disable_buttons()
	
	#lobby creation has not finished yet, this only starts it
	Steam.createLobby(params.selected_visibility, params.max_players)
	
	SteamNetworkingSignalBus.hosted_lobby.connect(|_a, _b| {print("hosted!!")}, CONNECT_ONE_SHOT)
}


func disable_buttons() -> void {
	host_button.disabled = true
	close_button.disabled = true
}
