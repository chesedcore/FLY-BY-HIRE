extends Node2D

var morph: MorphineNode2D
var at_badge := false

func _ready() -> void:
	var scenes: Array[MorphineCanvas] = [MorphineCanvas.record(_star), MorphineCanvas.record(_badge)]

	morph = MorphineNode2D.new()
	morph.shapes = scenes
	morph.loop = false
	morph.position = get_viewport_rect().size * 0.5
	add_child(morph)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		at_badge = not at_badge
		morph.tween_to(1.0 if at_badge else 0.0, 1.2)


func _star(c: MorphineCanvas) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var r := 180.0 if i % 2 == 0 else 80.0
		pts.append(Vector2.from_angle(deg_to_rad(-90.0 + i * 36.0)) * r)
	c.draw_colored_polygon(pts, Color.GOLD)


func _badge(c: MorphineCanvas) -> void:
	c.draw_circle(Vector2.ZERO, 150.0, Color.CORNFLOWER_BLUE)
	c.draw_circle(Vector2.ZERO, 105.0, Color.WHITE, false, 14.0, true)
	c.draw_circle(Vector2.ZERO, 40.0, Color.HOT_PINK)
