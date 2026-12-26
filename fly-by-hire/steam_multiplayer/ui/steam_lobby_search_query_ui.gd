class_name SteamLobbySearchQueryUI extends PanelContainer

var lobby_data: SteamLobbyData
@export var lobby_name_label: RichTextLabel
@export var lobby_id_label: RichTextLabel
@export var host_label: RichTextLabel
@export var join_button: Button

signal join_requested(lobby_id: int)

static func from_lobby_data(data: SteamLobbyData) -> SteamLobbySearchQueryUI {
	var this := load("res://steam_multiplayer/ui/search_result.tscn").instantiate() as SteamLobbySearchQueryUI
	this.lobby_data = data
	return this
}

func setup_from_own_data() -> void {
	assert(lobby_data, "This result doesn't have any lobby data in it!")
	lobby_name_label.text = lobby_data.lobby_name
	lobby_id_label.text = str(lobby_data.lobby_id)
	host_label.text = lobby_data.hosted_by_steam_username
}

func _ready() -> void {
	setup_from_own_data()
	join_button.pressed.connect(join_requested.emit.bind(lobby_data.lobby_id))
}
