class_name MorphineCanvas

const HAIRLINE_WIDTH: float = 1.0

class Piece:
	var outer := PackedVector2Array()
	var holes: Array[PackedVector2Array]
	var colour := Color.WHITE
	var antialiased: bool = false

var pieces: Array[Piece]

##for antialising
var feather_width: float = 1.0

var antialias_all: bool = false

var _xform := Transform2D.IDENTITY
var _aa := false
var _scratch := Tricut.MeshData.new()

##calls the `scene` with a MorphineCanvas and returns that shape. 
##`scene` is any func wanting a MorphineCanvas
static func record(scene: Callable) -> MorphineCanvas:
	var shape := new()
	scene.call(shape)
	return shape

##records a node tree. ColorRect, Polygon2D and Line2D children are drawn with their
##full editor transform! the root's own transform is ignored :>
static func record_node(root: CanvasItem, include_root := false) -> MorphineCanvas:
	var shape := new()
	var base := root.get_transform() if include_root else Transform2D.IDENTITY
	shape._record_children(root, base)
	shape.draw_set_transform_matrix(Transform2D.IDENTITY)
	return shape

##hardcoded to care about colorrect, polygon2d and line2d
func _record_children(node: Node, parent_xform: Transform2D) -> void:
	for child in node.get_children():
		if child is not CanvasItem: continue
		var item := child as CanvasItem
		if item == null or not item.visible: continue
		var xform := parent_xform * item.get_transform()
		draw_set_transform_matrix(xform)
		if item is ColorRect:
			var rect := item as ColorRect
			draw_rect(Rect2(Vector2.ZERO, rect.size), rect.color)
		elif item is Polygon2D:
			var poly := item as Polygon2D
			var offset := Transform2D(0.0, poly.offset)
			if poly.polygons.is_empty():
				draw_colored_polygon(offset * poly.polygon, poly.color)
			else:
				for indices: PackedInt32Array in poly.polygons:
					var pts := PackedVector2Array()
					for i in indices:
						pts.append(poly.polygon[i])
					draw_colored_polygon(offset * pts, poly.color)
		elif item is Line2D:
			var line := item as Line2D
			draw_polyline(line.points, line.default_color, line.width)
		elif item is MorphineRecognisable:
			item.record_into(self)
		_record_children(item, xform)

##applies to everything drawn AFTER this call, same as CanvasItem.draw_set_transform()
func draw_set_transform(position: Vector2, rotation: float = 0.0, scale := Vector2.ONE) -> void:
	_xform = Transform2D(rotation, scale, 0.0, position)

##same as CanvasItem.draw_set_transform_matrix()
func draw_set_transform_matrix(xform: Transform2D) -> void:
	_xform = xform

func draw_colored_polygon(points: PackedVector2Array, colour: Color, _uvs := PackedVector2Array(), texture: Texture2D = null) -> void:
	_warn_if_textured(texture)
	_aa = false
	_add_fill(points, colour)

##point colours are averaged into one flat colour :<
func draw_polygon(points: PackedVector2Array, colours: PackedColorArray, uvs := PackedVector2Array(), texture: Texture2D = null) -> void:
	draw_colored_polygon(points, _average(colours), uvs, texture)

## 1 point makes a dot, 2 makes a line, 3 is triangle and 4 is quad. colours are averaged
func draw_primitive(points: PackedVector2Array, colours: PackedColorArray, _uvs := PackedVector2Array(), texture: Texture2D = null) -> void:
	_warn_if_textured(texture)
	_aa = false
	var colour := _average(colours)
	match points.size():
		1: _add_fill(Shapes.circle(points[0], HAIRLINE_WIDTH * 0.5, 8), colour)
		2: _add_stroke(points, -1.0, colour, false)
		3, 4: _add_fill(points, colour)

func draw_circle(position: Vector2, radius: float, colour: Color, filled := true, width := -1.0, antialiased := false) -> void:
	draw_ellipse(position, radius, radius, colour, filled, width, antialiased)

func draw_ellipse(position: Vector2, major: float, minor: float, colour: Color, filled := true, width := -1.0, antialiased := false) -> void:
	_aa = antialiased
	var ring := Shapes.ellipse(position, Vector2(major, minor), _segments(maxf(major, minor)))
	if filled: _add_fill(ring, colour)
	else: _add_stroke(ring, width, colour, true)

func draw_rect(rect: Rect2, colour: Color, filled := true, width := -1.0, antialiased := false) -> void:
	_aa = antialiased
	var ring := Shapes.rect(rect.abs())
	if filled: _add_fill(ring, colour)
	else: _add_stroke(ring, width, colour, true, Geometry2D.JOIN_MITER)


func draw_line(from: Vector2, to: Vector2, colour: Color, width: float = -1.0, antialiased := false) -> void:
	_aa = antialiased
	_add_stroke(PackedVector2Array([from, to]), width, colour, false)

func draw_dashed_line(from: Vector2, to: Vector2, colour: Color, width: float = -1.0, dash: float = 2.0, aligned: bool = true, antialiased: bool = false) -> void:
	_aa = antialiased
	var total: float = from.distance_to(to)
	if total <= 0.0: return
	var d := maxf(dash, total / 4000.0)
	d = maxf(d, 0.001)
	var dir: Vector2 = (to - from) / total

	if aligned:
		var k := maxi(1, roundi((total / d + 1.0) * 0.5))
		var s := total / float(2 * k - 1)
		for i in k:
			var start := float(2 * i) * s
			_add_stroke(PackedVector2Array([from + dir * start, from + dir * (start + s)]), width, colour, false)
	else:
		var pos: float = 0.0
		while pos + d <= total + 0.0001:
			_add_stroke(PackedVector2Array([from + dir * pos, from + dir * (pos + d)]), width, colour, false)
			pos += 2.0 * d


func draw_polyline(points: PackedVector2Array, colour: Color, width := -1.0, antialiased := false) -> void:
	_aa = antialiased
	_add_stroke(points, width, colour, false)


func draw_polyline_colors(points: PackedVector2Array, colours: PackedColorArray, width := -1.0, antialiased := false) -> void:
	_aa = antialiased
	for i in points.size() - 1:
		var c0 := colours[i] if i < colours.size() else Color.WHITE
		var c1 := colours[i + 1] if i + 1 < colours.size() else c0
		_add_stroke(PackedVector2Array([points[i], points[i + 1]]), width, c0.lerp(c1, 0.5), false, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)

func draw_multiline(points: PackedVector2Array, colour: Color, width := -1.0, antialiased := false) -> void:
	_aa = antialiased
	for i in range(0, points.size() - 1, 2):
		_add_stroke(PackedVector2Array([points[i], points[i + 1]]), width, colour, false)

func draw_multiline_colors(points: PackedVector2Array, colours: PackedColorArray, width := -1.0, antialiased := false) -> void:
	_aa = antialiased
	for i in range(0, points.size() - 1, 2):
		@warning_ignore("integer_division")
		var c: Color = colours[i / 2] if i / 2 < colours.size() else Color.WHITE
		_add_stroke(PackedVector2Array([points[i], points[i + 1]]), width, c, false)


func draw_arc(center: Vector2, radius: float, start_angle: float, end_angle: float, point_count: int, colour: Color, width := -1.0, antialiased := false) -> void:
	draw_ellipse_arc(center, radius, radius, start_angle, end_angle, point_count, colour, width, antialiased)


func draw_ellipse_arc(center: Vector2, major: float, minor: float, start_angle: float, end_angle: float, point_count: int, colour: Color, width: float = -1.0, antialiased := false) -> void:
	_aa = antialiased
	var n: int = maxi(point_count, 2)
	var pts: PackedVector2Array = PackedVector2Array()

	if absf(end_angle - start_angle) >= TAU:
		for i in n:
			var angle := start_angle + TAU * float(i) / float(n)
			pts.append(center + Vector2(cos(angle) * major, sin(angle) * minor))
		_add_stroke(pts, width, colour, true)
	else:
		for i in n:
			var angle: float = lerpf(start_angle, end_angle, float(i) / float(n - 1))
			pts.append(center + Vector2(cos(angle) * major, sin(angle) * minor))
		_add_stroke(pts, width, colour, false)

##unmorphables!

##unmorphable
func draw_string(_font: Font, _pos: Vector2, _text: String, _alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, _width := -1, _font_size := 16, _modulate := Color.WHITE) -> void:
	_unsupported("draw_string")

##unmorphable
func draw_texture(_texture: Texture2D, _position: Vector2, _modulate := Color.WHITE) -> void:
	_unsupported("draw_texture")

##unmorphable
func draw_texture_rect(_texture: Texture2D, _rect: Rect2, _tile: bool, _modulate := Color.WHITE, _transpose := false) -> void:
	_unsupported("draw_texture_rect")

##unmorphable
func draw_style_box(_style_box: StyleBox, _rect: Rect2) -> void:
	_unsupported("draw_style_box")

##unmorphable
func draw_mesh(_mesh: Mesh, _texture: Texture2D, _transform: Transform2D = Transform2D.IDENTITY, _modulate := Color.WHITE) -> void:
	_unsupported("draw_mesh")


func piece_count() -> int:
	return pieces.size()


##draws the shape as-is without morphing.
##you could call this from _draw() with get_canvas_item()
func draw_to(canvas_item: RID) -> void:
	for piece in pieces:
		var feather := feather_width if (antialias_all or piece.antialiased) else 0.0
		Tricut.triangulate_with_holes(piece.outer, piece.holes, _scratch, feather)
		_scratch.draw_to(canvas_item, piece.colour)


func _add_fill(ring: PackedVector2Array, colour: Color) -> void:
	if ring.size() < 3: return
	var piece := Piece.new()
	piece.outer = _xform * ring
	piece.colour = colour
	piece.antialiased = _aa
	pieces.append(piece)


func _add_stroke(points: PackedVector2Array, width: float, colour: Color, closed: bool, join: Geometry2D.PolyJoinType = Geometry2D.JOIN_ROUND, end: Geometry2D.PolyEndType = Geometry2D.END_BUTT) -> void:
	if points.size() < 2: return
	var w: float = width if width > 0.0 else HAIRLINE_WIDTH
	var end_type: Geometry2D.PolyEndType = Geometry2D.END_JOINED if closed else end
	var polys: Array[PackedVector2Array] = Geometry2D.offset_polyline(points, w * 0.5, join, end_type)
	_add_polys(polys, colour)


##splits clipper output into outer rings and holes (clockwise), attaching holes to the
##outer ring that contains them. O(nk) :<
func _add_polys(polys: Array[PackedVector2Array], colour: Color) -> void:
	var made: Array[Piece]
	var holes: Array[PackedVector2Array]
	for p in polys:
		if p.size() < 3: continue
		if Geometry2D.is_polygon_clockwise(p):
			holes.append(p)
		else:
			var piece := Piece.new()
			piece.outer = p
			piece.colour = colour
			piece.antialiased = _aa
			made.append(piece)
	
	for h in holes:
		for piece in made:
			if Geometry2D.is_point_in_polygon(h[0], piece.outer):
				piece.holes.append(h)
				break
	
	for piece in made:
		piece.outer = _xform * piece.outer
		var moved: Array[PackedVector2Array]
		for h: PackedVector2Array in piece.holes:
			moved.append(_xform * h)
		piece.holes = moved
		pieces.append(piece)


static func _warn_if_textured(_texture: Texture2D) -> void:
	if not _texture: return
	push_warning("MorphineCanvas: textures are ignored (shapes are flat-coloured)")

static func _unsupported(method: String) -> void:
	push_warning("MorphineCanvas.%s() can't be morphed and was ignored." % method)

static func _segments(radius: float) -> int:
	return clampi(int(absf(radius) * 0.6) + 16, 16, 160)

static func _average(colours: PackedColorArray) -> Color:
	if colours.is_empty(): return Color.WHITE
	
	var sum: Color = Color(0.0, 0.0, 0.0, 0.0)
	for c in colours: sum += c
	return sum / float(colours.size())
