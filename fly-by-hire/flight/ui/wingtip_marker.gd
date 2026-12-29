class_name WingtipIndicator extends Control

enum FollowSide {
	LEFT,
	RIGHT
}
@export var side_to_stick_to := FollowSide.LEFT
@export var num: RichTextLabel

var wingtip_marker_to_follow: Marker3D
var tracked_callable: Callable[] -> float

func _process(delta: float) -> void {
	self.custom_minimum_size.x = num.get_combined_minimum_size().x
	if wingtip_marker_to_follow: follow(delta)
	if tracked_callable: num.text = str(int(tracked_callable.call()))
}

func get_follow_pos() -> Vector2 {
	return wingtip_marker_to_follow.screen_position()
}

func is_to_the_right() -> bool {
	return side_to_stick_to == FollowSide.RIGHT
}

func get_effective_pivot() -> Vector2 {
	var pivot := self.global_position
	pivot.x += size.x if is_to_the_right() else 0.0
	return pivot
}

func set_effective_pivot(global_pos: Vector2) -> void {
	global_pos.x -= size.x if is_to_the_right() else 0.0
	global_position = global_pos
}

func follow(delta: float) -> void {
	set_effective_pivot(get_effective_pivot().lerp(get_follow_pos(), delta * 3.3))
}
