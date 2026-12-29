extends Node2D

const HOLD := 0.9
const TRANSITION := 1.8
const ORBIT_R := 210.0

var morph: MorphineNode2D
var time := 0.0


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.04, 0.04, 0.09))

	var scenes: Array[MorphineCanvas] = [
		MorphineCanvas.record(_sunburst),
		MorphineCanvas.record(_orbit),
		MorphineCanvas.record(_pentagram),
		MorphineCanvas.record(_heart),
	]
	morph = MorphineNode2D.new()
	morph.shapes = scenes
	add_child(morph)

	var tween := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in scenes.size():
		tween.tween_interval(HOLD)
		tween.tween_property(morph, "progress", float(i + 1), TRANSITION)
	tween.tween_callback(func() -> void: morph.progress = 0.0)

	_center()
	get_viewport().size_changed.connect(_center)


func _center() -> void:
	position = get_viewport_rect().size * 0.5


func _process(delta: float) -> void:
	time += delta
	rotation = time * 0.25
	var pulse := 1.0 + 0.035 * sin(time * 3.0)
	scale = Vector2(pulse, pulse)


func _rainbow(i: int, n: int) -> Color:
	return Color.from_hsv(float(i) / float(n), 0.75, 1.0)


func _sunburst(c: MorphineCanvas) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var n := 24
	for i in n:
		var dir := Vector2.from_angle(TAU * float(i) / float(n))
		pts.append(dir * 70.0)
		pts.append(dir * 230.0)
		cols.append(_rainbow(i, n))
	c.draw_multiline_colors(pts, cols, 9.0)


func _orbit(c: MorphineCanvas) -> void:
	c.draw_circle(Vector2.ZERO, 150.0, Color(0.85, 0.92, 1.0), false, 12.0)
	var n := 12
	for i in n:
		c.draw_circle(Vector2.from_angle(TAU * float(i) / float(n)) * ORBIT_R, 16.0, _rainbow(i, n))
	c.draw_circle(Vector2.ZERO, 44.0, Color.GOLD)


func _pentagram(c: MorphineCanvas) -> void:
	c.draw_set_transform(Vector2.ZERO, PI * 0.25)
	c.draw_rect(Rect2(-130.0, -130.0, 260.0, 260.0), Color.CYAN, false, 9.0)
	c.draw_set_transform(Vector2.ZERO)
	var pts := PackedVector2Array()
	for i in 5:
		pts.append(Vector2.from_angle(deg_to_rad(-90.0 + float(i) * 144.0)) * 210.0)
	c.draw_colored_polygon(pts, Color.GOLD)


func _heart(c: MorphineCanvas) -> void:
	c.draw_colored_polygon(Shapes.heart(Vector2(0.0, -10.0), 360.0), Color.HOT_PINK)
	var n := 24
	for i in n:
		var a0 := TAU * float(i) / float(n)
		c.draw_arc(Vector2.ZERO, 235.0, a0, a0 + TAU / float(n * 2), 6, _rainbow(i, n), 8.0)
