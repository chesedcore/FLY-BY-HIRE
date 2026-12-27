class_name Master extends Control
@export var content: Control

func get_attached_node() -> Node {
	return content.get_child(0)
}

func replace_content_with(node: Node) -> void {
	var attached_node := get_attached_node()
	if attached_node {
		content.remove_child(attached_node)
		attached_node.queue_free()
	}
	content.add_child(node)
}

func enter_game_world(world: DemoWorld) -> void {
	Game.set_state(Game.Gamestate.IN_GAME)
	replace_content_with(world)
}


func _ready() -> void {
	Game.master = self
}
