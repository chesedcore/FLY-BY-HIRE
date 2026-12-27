class_name Master extends Control
@export var content: Control

func get_attached_node() -> Node {
	return content.get_child(0)
}
