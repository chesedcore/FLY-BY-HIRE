class_name MorphineCore

##these rings MUST match in size!!!
var from_ring := PackedVector2Array()
var to_ring   := PackedVector2Array()


static func create(a: PackedVector2Array, b: PackedVector2Array, max_segment_length: float = 10.0) -> MorphineCore:
	var morph := new()
	if a.size() < 3 or b.size() < 3: return morph
	
	var max_len := maxf(max_segment_length, 0.001)
	var ra := _resample(_to_ccw(a), max_len)
	var rb := _resample(_to_ccw(b), max_len)
	
	var target := maxi(ra.size(), rb.size())
	ra = _split_to(ra, target)
	rb = _split_to(rb, target)
	
	morph.from_ring = ra
	morph.to_ring = _best_rotation(ra, rb)
	return morph

##gets the state of the shape at the time t, where t is normalised [0..=1]
func at(t: float) -> PackedVector2Array:
	var n := from_ring.size()
	var out := PackedVector2Array()
	out.resize(n)
	for i in n:
		out[i] = from_ring[i].lerp(to_ring[i], t)
	return out

##"to counterclockwise". if clockwise, reverses the ring's winding order
static func _to_ccw(ring: PackedVector2Array) -> PackedVector2Array:
	var out := ring.duplicate()
	if Geometry2D.is_polygon_clockwise(out): out.reverse()
	return out


##inserts points along long edges so no existing edges exceed max_len
static func _resample(ring: PackedVector2Array, max_len: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := ring.size()
	for i in n:
		var p := ring[i]
		var q := ring[(i + 1) % n]
		var parts := maxi(1, ceili(p.distance_to(q) / max_len))
		for k in parts:
			out.append(p.lerp(q, float(k) / float(parts)))
	return out


##keep bisecting the longest edge until the ring has `target` amount of points
static func _split_to(ring: PackedVector2Array, target: int) -> PackedVector2Array:
	var out := ring.duplicate()
	while out.size() < target:
		var n := out.size()
		var longest := 0
		var longest_d := -1.0
		for i in n:
			var d := out[i].distance_squared_to(out[(i + 1) % n])
			if d > longest_d:
				longest_d = d
				longest = i
		var mid := out[longest].lerp(out[(longest + 1) % n], 0.5)
		out.insert(longest + 1, mid)
	return out


##if a's points were rotated to match b,
##rotate b's start index so points travel the least distance overall
static func _best_rotation(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var n := a.size()
	var best_off := 0
	var best_cost := INF
	for off in n:
		var cost := 0.0
		for i in n:
			cost += a[i].distance_squared_to(b[(i + off) % n])
			if cost >= best_cost: break
		if cost < best_cost:
			best_cost = cost
			best_off = off

	var out := PackedVector2Array()
	out.resize(n)
	for i in n:
		out[i] = b[(i + best_off) % n]
	return out
