extends Node

signal hosted_lobby(lobby_id: int, params: SteamLobbyHostMenu.Params)
signal joined_lobby_as_client(lobby_id: int, lobby_owner_id: int)
