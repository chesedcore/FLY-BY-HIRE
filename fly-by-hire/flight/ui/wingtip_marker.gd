class_name WingtipIndicator extends Node2D

enum FollowSide {
	LEFT,
	RIGHT
}
@export var side_to_stick_to := FollowSide.LEFT
@export var num: RichTextLabel
@export var label: RichTextLabel

var wingtip_marker_to_follow: Marker3D
var tracked_callable: Callable[] -> float

const FASTER_FOLLOW_SPEED = 4.3
const SLOWER_FOLLOW_SPEED = 3.3

func _process(delta: float) -> void {
	if wingtip_marker_to_follow: follow(delta)
	if tracked_callable: num.text = str(int(tracked_callable.call()))
}

func get_follow_pos() -> Vector2 {
	return wingtip_marker_to_follow.screen_position()
}

func is_to_the_right() -> bool {
	return side_to_stick_to == FollowSide.RIGHT
}

func get_effective_pivot(for_label: RichTextLabel) -> Vector2 {
	var pivot := for_label.global_position
	pivot.x += for_label.size.x if is_to_the_right() else 0.0
	pivot.y -= (for_label.size.y) if for_label == label else 0.0
	return pivot
}

func set_effective_pivot(global_pos: Vector2, for_label: RichTextLabel) -> void {
	global_pos.x -= for_label.size.x if is_to_the_right() else 0.0
	global_pos.y += (for_label.size.y) if for_label == label else 0.0
	for_label.global_position = global_pos
}

func ease_label_towards(target_pos: Vector2, for_label: RichTextLabel, other: RichTextLabel, delta: float) -> void {
	var follow_step := delta * determine_follow_speed(for_label, other, target_pos)
	var next_eased := get_effective_pivot(for_label).lerp(target_pos, follow_step)
	set_effective_pivot(next_eased, for_label)
}

func follow(delta: float) -> void {
	ease_label_towards(get_follow_pos(), num, label, delta)
	ease_label_towards(get_follow_pos(), label, num, delta)
}

func determine_follow_speed(for_label: RichTextLabel, other: RichTextLabel, target: Vector2) -> float {
	var distance_sq_primary := for_label.global_position.distance_squared_to(target)
	var distance_sq_other := other.global_position.distance_squared_to(target)
	return FASTER_FOLLOW_SPEED if distance_sq_primary < distance_sq_other else SLOWER_FOLLOW_SPEED
}
