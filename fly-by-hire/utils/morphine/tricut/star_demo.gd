extends Node2D


func _draw() -> void:
	var pts := PackedVector2Array()
	var center := Vector2(300, 300)
	var radius := 200.0
	for i in 5:
		var angle := deg_to_rad(-90.0 + i * 144.0)
		pts.append(center + Vector2(cos(angle), sin(angle)) * radius)

	var mesh := Tricut.triangulate(pts)

	var tris := mesh.triangles
	for i in tris.size():
		var color := Color.from_hsv(float(i) / maxf(tris.size(), 1.0), 0.6, 0.9)
		draw_colored_polygon(tris[i], color)

	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color.WHITE, 2.0)
