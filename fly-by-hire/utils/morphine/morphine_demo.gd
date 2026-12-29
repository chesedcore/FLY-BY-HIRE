extends Node2D

const CENTER := Vector2(300.0, 300.0)

var morph: MorphineCore
var mesh := Tricut.MeshData.new()
var time := 0.0


func _ready() -> void:
	var star := PackedVector2Array()
	for i in 10:
		var angle := deg_to_rad(-90.0 + i * 36.0)
		var r := 200.0 if i % 2 == 0 else 90.0
		star.append(CENTER + Vector2(cos(angle), sin(angle)) * r)

	var circle := PackedVector2Array()
	for i in 64:
		var angle := TAU * float(i) / 64.0
		circle.append(CENTER + Vector2(cos(angle), sin(angle)) * 150.0)

	morph = MorphineCore.create(star, circle, 8.0)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	var t := 0.5 - 0.5 * cos(time * PI / 2.0)

	var ring := morph.at(t)
	Tricut.triangulate(ring, mesh)

	mesh.draw_to(get_canvas_item(), Color.CORNFLOWER_BLUE)

	var outline := ring.duplicate()
	outline.append(ring[0])
	draw_polyline(outline, Color.WHITE, 2.0)
