class_name Shapes

static func circle(center: Vector2, radius: float, segments := 64) -> PackedVector2Array:
	return ellipse(center, Vector2(radius, radius), segments)

static func ellipse(center: Vector2, radii: Vector2, segments := 64) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(segments, 3)
	for i in n:
		var angle := TAU * float(i) / float(n)
		out.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	return out

static func rect(area: Rect2) -> PackedVector2Array:
	return PackedVector2Array([
		area.position,
		Vector2(area.end.x, area.position.y),
		area.end,
		Vector2(area.position.x, area.end.y),
	])

static func rounded_rect(area: Rect2, radius: float, corner_segments := 8) -> PackedVector2Array:
	var r := clampf(radius, 0.0, minf(area.size.x, area.size.y) * 0.5)
	if r <= 0.0:
		return rect(area)

	var corners: Array[Vector2] = [
		area.position + Vector2(r, r),                          #top-left
		Vector2(area.end.x - r, area.position.y + r),           #top-right
		area.end - Vector2(r, r),                               #bottom-right
		Vector2(area.position.x + r, area.end.y - r),           #bottom-left
	]
	var out := PackedVector2Array()
	var segs := maxi(corner_segments, 1)
	for c in 4:
		var start := PI + c * (PI * 0.5)
		for i in segs + 1:
			var angle := start + (PI * 0.5) * float(i) / float(segs)
			out.append(corners[c] + Vector2(cos(angle), sin(angle)) * r)
	return out


static func regular_polygon(center: Vector2, radius: float, sides: int, rotation := -PI * 0.5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(sides, 3)
	for i in n:
		var angle := rotation + TAU * float(i) / float(n)
		out.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return out


static func star(center: Vector2, outer_radius: float, inner_radius: float, points := 5, rotation := -PI * 0.5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(points, 3) * 2
	for i in n:
		var r := outer_radius if i % 2 == 0 else inner_radius
		var angle := rotation + TAU * float(i) / float(n)
		out.append(center + Vector2(cos(angle), sin(angle)) * r)
	return out


static func heart(center: Vector2, size: float, segments := 64) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(segments, 8)
	var scale_f := size / 32.0
	for i in n:
		var t := TAU * float(i) / float(n)
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		out.append(center + Vector2(x, y) * scale_f)
	return out


static func pie(center: Vector2, radius: float, start_angle: float, end_angle: float, segments := 48) -> PackedVector2Array:
	if absf(end_angle - start_angle) >= TAU:
		return circle(center, radius, segments)
	var out := PackedVector2Array([center])
	var n := maxi(segments, 2)
	for i in n + 1:
		var angle := lerpf(start_angle, end_angle, float(i) / float(n))
		out.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return out


static func triangle(center: Vector2, radius: float, rotation := -PI * 0.5) -> PackedVector2Array:
	return regular_polygon(center, radius, 3, rotation)


##`size` is the full width and height
static func diamond(center: Vector2, size: Vector2, rotation := 0.0) -> PackedVector2Array:
	var h := size * 0.5
	var ring := PackedVector2Array([
		Vector2(0.0, -h.y), Vector2(h.x, 0.0), Vector2(0.0, h.y), Vector2(-h.x, 0.0),
	])
	return _place(ring, center, rotation)

static func capsule(a: Vector2, b: Vector2, radius: float, cap_segments := 12) -> PackedVector2Array:
	if a.is_equal_approx(b):
		return circle(a, radius, cap_segments * 2)
	var base := (b - a).angle()
	var segs := maxi(cap_segments, 2)
	var out := PackedVector2Array()
	for i in segs + 1:
		out.append(b + Vector2.from_angle(base - PI * 0.5 + PI * float(i) / float(segs)) * radius)
	for i in segs + 1:
		out.append(a + Vector2.from_angle(base + PI * 0.5 + PI * float(i) / float(segs)) * radius)
	return out


##|x/a|^n + |y/b|^n = 1. 
##exponent 2 is an ellipse, ~4 a squircle, large values approach a
##rectangle, below 1 is a star
static func superellipse(center: Vector2, radii: Vector2, exponent := 4.0, segments := 96) -> PackedVector2Array:
	var e := 2.0 / maxf(exponent, 0.1)
	var n := maxi(segments, 8)
	var out := PackedVector2Array()
	for i in n:
		var t := TAU * float(i) / float(n)
		var c := cos(t)
		var s := sin(t)
		out.append(center + Vector2(signf(c) * pow(absf(c), e) * radii.x, signf(s) * pow(absf(s), e) * radii.y))
	return out


##has trapezoid teeth. tooth_ratio is a fraction of each pitch the tooth base occupies
static func gear(center: Vector2, outer_radius: float, inner_radius: float, teeth := 12, tooth_ratio := 0.5, rotation := 0.0) -> PackedVector2Array:
	var n := maxi(teeth, 3)
	var pitch := TAU / float(n)
	var base_w := pitch * clampf(tooth_ratio, 0.05, 0.95)
	var top_w := base_w * 0.55
	var out := PackedVector2Array()
	for i in n:
		var a := float(i) * pitch
		out.append(Vector2.from_angle(a - base_w * 0.5) * inner_radius)
		out.append(Vector2.from_angle(a - top_w * 0.5) * outer_radius)
		out.append(Vector2.from_angle(a + top_w * 0.5) * outer_radius)
		out.append(Vector2.from_angle(a + base_w * 0.5) * inner_radius)
	return _place(out, center, rotation)


static func cross(center: Vector2, size: float, thickness: float, rotation := 0.0) -> PackedVector2Array:
	var h := size * 0.5
	var t := minf(thickness, size) * 0.5
	var ring := PackedVector2Array([
		Vector2(-t, -h), Vector2(t, -h), Vector2(t, -t), Vector2(h, -t),
		Vector2(h, t), Vector2(t, t), Vector2(t, h), Vector2(-t, h),
		Vector2(-t, t), Vector2(-h, t), Vector2(-h, -t), Vector2(-t, -t),
	])
	return _place(ring, center, rotation)


##the tip lands exactly on `to`
static func arrow(from: Vector2, to: Vector2, shaft_width: float, head_width: float, head_length: float) -> PackedVector2Array:
	var delta := to - from
	var length := delta.length()
	if length <= 0.0:
		return PackedVector2Array()
	var dir := delta / length
	var side := dir.orthogonal()
	var neck := to - dir * minf(head_length, length)
	var sw := shaft_width * 0.5
	var hw := head_width * 0.5
	return PackedVector2Array([
		from + side * sw, neck + side * sw, neck + side * hw, to,
		neck - side * hw, neck - side * sw, from - side * sw,
	])


##"^" shaped chevron pointing up. size is width here
static func chevron(center: Vector2, size: float, thickness := -1.0, rotation := 0.0) -> PackedVector2Array:
	var h := size * 0.5
	var t := thickness if thickness > 0.0 else size * 0.25
	t = minf(t, h)
	var ring := PackedVector2Array([
		Vector2(0.0, -h), Vector2(h, 0.0), Vector2(h, t),
		Vector2(0.0, -h + t), Vector2(-h, t), Vector2(-h, 0.0),
	])
	return _place(ring, center, rotation)


static func arc_band(center: Vector2, inner_radius: float, outer_radius: float, start_angle: float, end_angle: float, segments := 48) -> PackedVector2Array:
	if absf(end_angle - start_angle) >= TAU:
		return circle(center, outer_radius, segments)
	var n := maxi(segments, 2)
	var out := PackedVector2Array()
	for i in n + 1:
		out.append(center + Vector2.from_angle(lerpf(start_angle, end_angle, float(i) / float(n))) * outer_radius)
	for i in n + 1:
		out.append(center + Vector2.from_angle(lerpf(end_angle, start_angle, float(i) / float(n))) * inner_radius)
	return out


##a disc with an equal disc bitten out of it
static func crescent(center: Vector2, radius: float, thickness := 0.45, rotation := 0.0, segments := 64) -> PackedVector2Array:
	var d := clampf(thickness, 0.02, 1.0) * 2.0 * radius
	var parts := Geometry2D.clip_polygons(circle(Vector2.ZERO, radius, segments), circle(Vector2(d, 0.0), radius, segments))
	if parts.is_empty():
		return PackedVector2Array()
	return _place(_largest(parts), center, rotation)


##points up, round down. `size` is height here
static func teardrop(center: Vector2, size: float, segments := 64) -> PackedVector2Array:
	var s := size * 0.5
	var n := maxi(segments, 8)
	var out := PackedVector2Array()
	for i in n:
		var t := TAU * float(i) / float(n)
		out.append(center + Vector2(sin(t) * sin(t * 0.5), -cos(t)) * s)
	return out


##wobbly circle!
##small radii give organic blobs, large amounts with many lobes give flowers.
##animate `phase` for a wobble
static func blob(center: Vector2, radius: float, lobes := 5, amount := 0.15, phase := 0.0, segments := 96) -> PackedVector2Array:
	var n := maxi(segments, 8)
	var out := PackedVector2Array()
	for i in n:
		var t := TAU * float(i) / float(n)
		var r := radius * (1.0 + amount * cos(float(lobes) * t + phase))
		out.append(center + Vector2.from_angle(t) * r)
	return out


##`size` is the full width and height of the bolt's bounding box
static func lightning_bolt(center: Vector2, size: Vector2, rotation := 0.0) -> PackedVector2Array:
	var unit := PackedVector2Array([
		Vector2(0.10, -0.50), Vector2(-0.30, 0.08), Vector2(-0.04, 0.08),
		Vector2(-0.14, 0.50), Vector2(0.30, -0.12), Vector2(0.04, -0.12),
	])
	var out := PackedVector2Array()
	for p in unit:
		out.append(p * size)
	return _place(out, center, rotation)


##flat top, curved sides meeting at a point at the bottom
static func shield(center: Vector2, size: Vector2, rotation := 0.0, curve_segments := 12) -> PackedVector2Array:
	var h := size * 0.5
	var out := PackedVector2Array([Vector2(-h.x, -h.y), Vector2(h.x, -h.y)])
	out.append_array(bezier_quadratic(Vector2(h.x, h.y * 0.1), Vector2(h.x, h.y * 0.7), Vector2(0.0, h.y), curve_segments))
	var left := bezier_quadratic(Vector2(0.0, h.y), Vector2(-h.x, h.y * 0.7), Vector2(-h.x, h.y * 0.1), curve_segments)
	left.remove_at(0)
	out.append_array(left)
	return _place(out, center, rotation)


static func check_mark(center: Vector2, size: float, thickness: float, rotation := 0.0) -> PackedVector2Array:
	var line := PackedVector2Array()
	for p in PackedVector2Array([Vector2(-0.45, 0.0), Vector2(-0.15, 0.3), Vector2(0.45, -0.3)]):
		line.append(p * size)
	var parts := Geometry2D.offset_polyline(line, thickness * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
	if parts.is_empty():
		return PackedVector2Array()
	return _place(_largest(parts), center, rotation)


##points along a quadratic bezier
static func bezier_quadratic(p0: Vector2, p1: Vector2, p2: Vector2, segments := 16) -> PackedVector2Array:
	var n := maxi(segments, 1)
	var out := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / float(n)
		out.append(p0.lerp(p1, t).lerp(p1.lerp(p2, t), t))
	return out


##points along a cubic bezier
static func bezier_cubic(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, segments := 24) -> PackedVector2Array:
	var n := maxi(segments, 1)
	var out := PackedVector2Array()
	for i in n + 1:
		out.append(p0.bezier_interpolate(p1, p2, p3, float(i) / float(n)))
	return out


##smooth closed curve through `points` by catmull rom.
static func smooth_closed(points: PackedVector2Array, samples_per_edge := 8) -> PackedVector2Array:
	var n := points.size()
	if n < 3:
		return points
	var samples := maxi(samples_per_edge, 1)
	var out := PackedVector2Array()
	for i in n:
		var p0 := points[(i - 1 + n) % n]
		var p1 := points[i]
		var p2 := points[(i + 1) % n]
		var p3 := points[(i + 2) % n]
		for s in samples:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(s) / float(samples)))
	return out


static func _place(ring: PackedVector2Array, center: Vector2, rotation: float) -> PackedVector2Array:
	return Transform2D(rotation, center) * ring


static func _largest(polys: Array[PackedVector2Array]) -> PackedVector2Array:
	var best := PackedVector2Array()
	var best_area := -1.0
	for p in polys:
		var area := 0.0
		for i in p.size():
			area += p[i].cross(p[(i + 1) % p.size()])
		area = absf(area)
		if area > best_area:
			best_area = area
			best = p
	return best
