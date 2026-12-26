class_name SteamLobbyJoinMenu extends Control

@export var result_container: VBoxContainer
@export var search_queries: LineEdit
@export var search_button: Button
@export var back_button: Button
@export var results: RichTextLabel

static func make(handler: LobbyHandler) -> SteamLobbyJoinMenu {
	var this := load("res://steam_multiplayer/ui/lobby_join_menu.tscn").instantiate() as SteamLobbyJoinMenu
	handler.add_child(this)
	return this
}

func add_lobby_search_result(lobby_data: SteamLobbyData) -> void {
	var query_ui_element := SteamLobbySearchResultUI.from_lobby_data(lobby_data)
	query_ui_element.join_requested.connect(_on_join_requested, CONNECT_ONE_SHOT)
	result_container.add_child(query_ui_element)
}
	
func clear_lobby_search_results() -> void {
	result_container.get_children().map(|n: Node| n.queue_free())
}

func _ready() -> void {
	search_button.pressed.connect(_on_search_pressed)
	Steam.lobby_match_list.connect(_on_search_results_received)
	back_button.pressed.connect(queue_free)
	results.text = ""
}

func _on_join_requested(lobby_id: int) -> void {
	clear_lobby_search_results()
	search_button.disabled = true
	back_button.disabled = true
	_try_join_lobby(lobby_id)
}

func _try_join_lobby(lobby_id: int) -> void {
	print("Tried to join lobby %d" % lobby_id)
	Steam.joinLobby(lobby_id)
}

func _on_search_pressed() -> void {
	Steam.addRequestLobbyListStringFilter(
		LobbyHandler.PREFIX_DESCRIPTOR,
		search_queries.text,
		Steam.LOBBY_COMPARISON_EQUAL
	)
	Steam.addRequestLobbyListDistanceFilter(Steam.LOBBY_DISTANCE_FILTER_WORLDWIDE)
	Steam.requestLobbyList()
}

func _on_search_results_received(search_results: Array) -> void {
	clear_lobby_search_results()
	if search_results.is_empty() {
		results.text = "No search results found..."
	} else {
		results.text = "%d search result(s) found!" % search_results.size()
	}
	
	var lobby_data_arr: Array[SteamLobbyData]
	lobby_data_arr.assign(search_results.map(get_lobby_data_from_lobby_id))
	lobby_data_arr.map(add_lobby_search_result)
}

func get_lobby_data_from_lobby_id(lobby_id: int) -> SteamLobbyData {
	var host_username := Steam.getLobbyData(lobby_id, LobbyHandler.USERNAME_KEY)
	var lobby_name := Steam.getLobbyData(lobby_id, LobbyHandler.PREFIX_DESCRIPTOR)
	return SteamLobbyData.from(host_username, lobby_id, lobby_name)
}
