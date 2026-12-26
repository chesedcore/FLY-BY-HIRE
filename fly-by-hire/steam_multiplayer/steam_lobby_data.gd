class_name SteamLobbyData

var hosted_by_steam_username: String
var lobby_id: int
var lobby_name: String

static func from(username: String, id: int, name: String) -> SteamLobbyData {
	var this := new()
	this.hosted_by_steam_username = username
	this.lobby_id = id
	this.lobby_name = name
	return this
}
