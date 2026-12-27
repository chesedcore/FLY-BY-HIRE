extends Node

var master: Master

enum Gamestate {
	MULTIPLAYER_MENU,
	IN_GAME,
}
var state := Gamestate.MULTIPLAYER_MENU

func get_game_world() -> DemoWorld {
	assert(state == Gamestate.IN_GAME, "Not currently in the in-game state!!")
	return master.get_attached_node() as DemoWorld
}
