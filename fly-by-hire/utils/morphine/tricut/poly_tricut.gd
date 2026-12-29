class_name Tricut

##triangles with twice-area below this are dropped as degen tris
const MIN_DOUBLE_AREA := 0.001


##result of a triangulation
class MeshData:
	var vertices := PackedVector2Array()
	var indices := PackedInt32Array()
	
	##vertices before this index are fully opaque
	var opaque_count := -1
	
	var _colours := PackedColorArray()
	var _cached_colour := Color.WHITE
	var _cached_opaque := -1
	
	func triangle_count() -> int:
		@warning_ignore("integer_division")
		return indices.size() / 3
	
	##draws the triangles directly onto a canvas item.
	##feather vertices are drawn transparent.
	func draw_to(canvas_item: RID, colour: Color) -> void:
		if indices.is_empty():
			return
		var count := vertices.size()
		var opaque := count if opaque_count < 0 else mini(opaque_count, count)
		
		if _colours.size() != count or _cached_colour != colour or _cached_opaque != opaque:
			_colours.resize(count)
			_colours.fill(colour)
			var clear_colour := Color(colour, 0.0)
			for i in range(opaque, count):
				_colours[i] = clear_colour
			_cached_colour = colour
			_cached_opaque = opaque
		
		RenderingServer.canvas_item_add_triangle_array(canvas_item, indices, vertices, _colours)
	
	##empties the mesh but keeps the colour cache
	func clear() -> void:
		vertices.clear()
		indices.clear()
		opaque_count = -1
	
	##builds an ArrayMesh for a MeshInstance2D or draw_mesh(). pass an existing mesh as
	##`target` to reuse it instead of allocating a new one. please prefer draw_to() 
	##for shapes that change every frame or another trails 1.0 incident 
	##could happen :fearful:
	func to_array_mesh(target: ArrayMesh = null) -> ArrayMesh:
		var array_mesh := target if target != null else ArrayMesh.new()
		array_mesh.clear_surfaces()
		if indices.is_empty():
			return array_mesh
		var arrays: Array #sadly this has to be untyped, because godot's API sucks ass
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_INDEX] = indices
		array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return array_mesh
	
	##one packedvec2arr of 3 points per triangle
	var triangles: Array[PackedVector2Array]:
		get:
			var out: Array[PackedVector2Array]
			for i in range(0, indices.size(), 3):
				out.append(PackedVector2Array([
					vertices[indices[i]],
					vertices[indices[i + 1]],
					vertices[indices[i + 2]],
				]))
			return out


##the main triangulation API.
##pass an existing MeshData as `reuse` to no-alloc refill it.
static func triangulate(points: PackedVector2Array, reuse: MeshData = null, feather := 0.0) -> MeshData:
	var no_holes: Array[PackedVector2Array]
	return triangulate_with_holes(points, no_holes, reuse, feather)

##like triangulate(), but also cuts `extra_holes` out of the shape. holes can have ANY
##winding. degen holes are ignored
static func triangulate_with_holes(points: PackedVector2Array, extra_holes: Array[PackedVector2Array], reuse: MeshData = null, feather := 0.0) -> MeshData:
	var mesh := reuse if reuse != null else MeshData.new()
	mesh.clear()
	if points.size() < 3: return mesh
	
	#resolve intersections
	var rings := Geometry2D.merge_polygons(points, PackedVector2Array())
	
	var outers: Array[PackedVector2Array]
	var holes: Array[PackedVector2Array]
	for r in rings:
		if r.size() < 3: continue
		if Geometry2D.is_polygon_clockwise(r): holes.append(r)
		else: outers.append(r)
	
	var extra_cuts: Array[PackedVector2Array]
	for h in extra_holes:
		if h.size() < 3 or absf(_double_area(h)) < MIN_DOUBLE_AREA: continue
		extra_cuts.append(h)
	
	#attach each intersection hole to the INNERMOST outer containing it 
	var piece_outers := outers
	var piece_holes: Array[Array] #feel free to switch this out for Array[Array[PackedVector2Array] in Reginleif :>
	
	for i in outers.size():
		piece_holes.append([])
	
	for h in holes:
		var best := -1
		var best_area := INF
		for i in outers.size():
			if Geometry2D.is_point_in_polygon(h[0], outers[i]):
				var area := absf(_double_area(outers[i]))
				if area < best_area:
					best_area = area
					best = i
		if best >= 0:
			piece_holes[best].append(h)
	
	#holes may cross an outer's boundary mid-morph, cut em out
	if not extra_cuts.is_empty():
		var cut_outers: Array[PackedVector2Array]
		var cut_holes: Array[Array]
		for i in piece_outers.size():
			var cuts_in: Array[PackedVector2Array]
			for h: PackedVector2Array in piece_holes[i]:
				cuts_in.append(h)
			cuts_in.append_array(extra_cuts)
			_subtract_holes(piece_outers[i], _union_holes(cuts_in), cut_outers, cut_holes)
		piece_outers = cut_outers
		piece_holes = cut_holes
	
	#actual triangulation happens here
	var used_outers: Array[PackedVector2Array]
	var used_holes: Array[PackedVector2Array]
	var queue_outers: Array[PackedVector2Array] = piece_outers.duplicate()
	var queue_holes: Array = piece_holes.duplicate()
	var queue_attempt: Array[int]
	queue_attempt.resize(queue_outers.size())
	queue_attempt.fill(0)
	var qi := 0 #"queue index"
	while qi < queue_outers.size():
		var outer := queue_outers[qi]
		var attempt := queue_attempt[qi]
		var my_holes: Array[PackedVector2Array]
		for h: PackedVector2Array in queue_holes[qi]:
			my_holes.append(h)
		qi += 1
		
		var ring := _bridge_holes(outer, my_holes)
		var tri := Geometry2D.triangulate_polygon(ring)
		
		#retry phase, yaaaay, gotta love my life
		if tri.is_empty():
			if attempt == 0:
				#retry 1, drop duplicate and collinear points
				var cleaned_holes: Array
				for h in my_holes:
					cleaned_holes.append(_clean_ring(h))
				queue_outers.append(_clean_ring(outer))
				queue_holes.append(cleaned_holes)
				queue_attempt.append(1)
			elif attempt == 1:
				#retry 2, let the clipper remove self touching spots
				var fixed_outers: Array[PackedVector2Array]
				var fixed_holes: Array[Array]
				if my_holes.is_empty():
					for r in Geometry2D.offset_polygon(outer, 0.02, Geometry2D.JOIN_MITER):
						if r.size() >= 3 and not Geometry2D.is_polygon_clockwise(r):
							fixed_outers.append(r)
							fixed_holes.append([])
				else:
					#last shots, puff the holes up a hair so the cut is a clean notch
					var grown: Array[PackedVector2Array]
					for h in my_holes:
						grown.append_array(Geometry2D.offset_polygon(h, 0.05, Geometry2D.JOIN_MITER))
					_subtract_holes(outer, _union_holes(grown), fixed_outers, fixed_holes)
				for k in fixed_outers.size():
					queue_outers.append(fixed_outers[k])
					queue_holes.append(fixed_holes[k])
					queue_attempt.append(2)
			
			continue
		
		var base := mesh.vertices.size()
		mesh.vertices.append_array(ring)
		
		#skip degen tris
		for t in range(0, tri.size(), 3):
			var a := ring[tri[t]]
			var b := ring[tri[t + 1]]
			var c := ring[tri[t + 2]]
			if absf((b - a).cross(c - a)) < MIN_DOUBLE_AREA:
				continue
			mesh.indices.append(base + tri[t])
			mesh.indices.append(base + tri[t + 1])
			mesh.indices.append(base + tri[t + 2])
		used_outers.append(outer)
		used_holes.append_array(my_holes)
	
	if feather > 0.0:
		_append_feather(mesh, used_outers, used_holes, feather)
	
	return mesh


##removes consecutive duplicate points and almost collinear points.
##!!!returns the input unchanged if the cleanup wouldn't form a tri
static func _clean_ring(ring: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in ring:
		if out.is_empty() or p.distance_squared_to(out[out.size() - 1]) > 0.0001:
			out.append(p)
	while out.size() > 1 and out[0].distance_squared_to(out[out.size() - 1]) <= 0.0001:
		out.remove_at(out.size() - 1)
	var m := out.size()
	var res := PackedVector2Array()
	for i in m:
		var prev := out[(i - 1 + m) % m]
		var cur := out[i]
		var next := out[(i + 1) % m]
		if absf((cur - prev).cross(next - cur)) > 0.0001:
			res.append(cur)
	return res if res.size() >= 3 else ring


##merges overlapping holes into disjoint CCW rings where cavities are ignored
static func _union_holes(holes: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array]
	for h in holes:
		var pending := h.duplicate()
		if Geometry2D.is_polygon_clockwise(pending):
			pending.reverse()
		var i := 0
		while i < out.size():
			var merged := Geometry2D.merge_polygons(pending, out[i])
			var rings: Array[PackedVector2Array]
			for r in merged:
				if r.size() >= 3 and not Geometry2D.is_polygon_clockwise(r):
					rings.append(r)
			if rings.size() == 1:
				pending = rings[0]
				out.remove_at(i)
				i = 0
			else:
				i += 1
		out.append(pending)
	return out


##outer minus every ring in `cuts` (disjoint)
static func _subtract_holes(outer: PackedVector2Array, cuts: Array[PackedVector2Array], out_outers: Array[PackedVector2Array], out_holes: Array[Array]) -> void:
	var outs: Array[PackedVector2Array] = [outer]
	var hls: Array = [[]]
	for cut in cuts:
		var next_outs: Array[PackedVector2Array]
		var next_hls: Array
		for k in outs.size():
			var res := Geometry2D.clip_polygons(outs[k], cut)
			var new_outs: Array[PackedVector2Array]
			var new_holes: Array[PackedVector2Array]
			for r in res:
				if r.size() < 3:
					continue
				if Geometry2D.is_polygon_clockwise(r):
					new_holes.append(r)
				else:
					new_outs.append(r)
			for o in new_outs:
				var mine: Array
				for h in new_holes:
					if Geometry2D.is_point_in_polygon(h[0], o):
						mine.append(h)
				for h: PackedVector2Array in hls[k]:
					if Geometry2D.is_point_in_polygon(h[0], o):
						mine.append(h)
				next_outs.append(o)
				next_hls.append(mine)
		outs = next_outs
		hls = next_hls
	for k in outs.size():
		out_outers.append(outs[k])
		out_holes.append(hls[k])


##adds the AA fringe
static func _append_feather(mesh: MeshData, outers: Array[PackedVector2Array], holes: Array[PackedVector2Array], width: float) -> void:
	var inner_pts := PackedVector2Array()
	var outer_pts := PackedVector2Array()
	var edges := PackedInt32Array() #pairs of ring indices
	
	for ring in outers:
		_feather_ring(ring, 1.0, width, inner_pts, outer_pts, edges)
	for ring in holes:
		_feather_ring(ring, -1.0, width, inner_pts, outer_pts, edges)
	if inner_pts.is_empty():
		return
	
	var inner_base := mesh.vertices.size()
	mesh.vertices.append_array(inner_pts)
	var outer_base := mesh.vertices.size()
	mesh.vertices.append_array(outer_pts)
	mesh.opaque_count = outer_base
	
	for e in range(0, edges.size(), 2):
		var a := edges[e]
		var b := edges[e + 1]
		mesh.indices.append(inner_base + a)
		mesh.indices.append(inner_base + b)
		mesh.indices.append(outer_base + b)
		mesh.indices.append(inner_base + a)
		mesh.indices.append(outer_base + b)
		mesh.indices.append(outer_base + a)

static func _feather_ring(ring: PackedVector2Array, side: float, width: float, inner_pts: PackedVector2Array, outer_pts: PackedVector2Array, edges: PackedInt32Array) -> void:
	var n := ring.size()
	var out_sign := side * (1.0 if _double_area(ring) > 0.0 else -1.0)
	
	var normals := PackedVector2Array()
	normals.resize(n)
	for i in n:
		var d := (ring[(i + 1) % n] - ring[i]).normalized()
		normals[i] = Vector2(d.y, -d.x) * out_sign
	
	var base := inner_pts.size()
	for i in n:
		var n0 := normals[(i - 1 + n) % n]
		var n1 := normals[i]
		#miter offset, with the miter length capped at 4x so sharp corners don't spike the fuck out
		#(let's not talk about my prototypes, ah.. hah...)
		#...i really need a break, man...
		var denom := maxf(1.0 + n0.dot(n1), 0.25)
		inner_pts.append(ring[i])
		outer_pts.append(ring[i] + (n0 + n1) / denom * width)
	for i in n:
		edges.append(base + i)
		edges.append(base + (i + 1) % n)


##merge holes into the outer ring by cutting a zero width "bridge" from the
##hole's rightmost vertex to a visible outer vertex.
static func _bridge_holes(outer: PackedVector2Array, holes: Array[PackedVector2Array]) -> PackedVector2Array:
	var ring := outer.duplicate()
	if holes.is_empty(): return ring
	
	holes = holes.duplicate()
	holes.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return _max_x(a) > _max_x(b))
	
	for hole in holes:
		var hi := 0 #"hole index"
		for i in hole.size():
			if hole[i].x > hole[hi].x:
				hi = i
		var hp := hole[hi]
		
		#pick the closest ring vertex whose connecting segment crosses nothing
		var best := -1
		var best_d := INF
		for i in ring.size():
			var d := hp.distance_squared_to(ring[i])
			if d < best_d and _segment_clear(hp, ring[i], ring, hole):
				best_d = d
				best = i
		if best == -1: continue #give up on life. cry.
		
		#ring[0..best], hole walks from hi around back to hi, ring[best..end]
		#accidental buffer semantics...?
		var merged := PackedVector2Array()
		for i in best+1:
			merged.append(ring[i])
		for k in hole.size()+1:
			merged.append(hole[(hi + k) % hole.size()])
		for i in range(best, ring.size()):
			merged.append(ring[i])
		ring = merged
	
	return ring


static func _double_area(poly: PackedVector2Array) -> float:
	var sum := 0.0
	var n := poly.size()
	for i in n:
		sum += poly[i].cross(poly[(i + 1) % n])
	return sum


static func _max_x(poly: PackedVector2Array) -> float:
	var m := -INF
	for p in poly:
		m = maxf(m, p.x)
	return m


static func _segment_clear(a: Vector2, b: Vector2, ring: PackedVector2Array, hole: PackedVector2Array) -> bool:
	for poly: PackedVector2Array in [ring, hole]:
		var n := poly.size()
		for i in n:
			var c := poly[i]
			var d := poly[(i + 1) % n]
			#ignore edges touching endpoints
			if c.is_equal_approx(a) or c.is_equal_approx(b) or d.is_equal_approx(a) or d.is_equal_approx(b):
				continue
			if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
				return false
	return true
