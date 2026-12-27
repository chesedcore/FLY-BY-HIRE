extends Node

var master: Master

enum Gamestate {
	MULTIPLAYER_MENU,
	IN_GAME,
}
var state := Gamestate.MULTIPLAYER_MENU

func set_state(p_state: Gamestate) -> void {
	state = p_state
}

func get_game_world() -> DemoWorld {
	assert(state == Gamestate.IN_GAME, "Not currently in the in-game state!!")
	return master.get_attached_node() as DemoWorld
}
