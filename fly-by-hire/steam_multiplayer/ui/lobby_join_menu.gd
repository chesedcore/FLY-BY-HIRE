class_name SteamLobbyJoinMenu extends Control

@export var result_container: VBoxContainer
@export var search_queries: LineEdit
@export var search_button: Button
@export var back_button: Button

static func make(handler: LobbyHandler) -> SteamLobbyJoinMenu {
	var this := load("res://steam_multiplayer/ui/lobby_join_menu.tscn").instantiate() as SteamLobbyJoinMenu
	handler.add_child(this)
	return this
}

func add_lobby_search_result(lobby_data: SteamLobbyData) -> void {
	var query_ui_element := SteamLobbySearchQueryUI.from_lobby_data(lobby_data)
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
}

func _on_join_requested(lobby_id: int) -> void {
	print("Tried to join lobby %d" % lobby_id)
	clear_lobby_search_results()
	search_button.disabled = true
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

func _on_search_results_received(results: Array) -> void {
	print(results)
}
