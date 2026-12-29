class_name MorphineTransition

##how an unpaired piece fades while it grows from / shrinks to its center.
enum Fade { NONE, IN, OUT }

##fade in finishes by this fraction of the transition.
##fade out starts at 1 - this var
const FADE_SPAN = 0.4

##max consecutive frames a piece that fails to triangulate keeps showing its last good mesh
const MAX_HELD_FRAMES = 10

class PieceMorph:
	var outer: MorphineCore
	var holes: Array[MorphineCore]
	var colour_from := Color.WHITE
	var colour_to := Color.WHITE
	var fade := Fade.NONE
	var antialiased := false
	var mesh := Tricut.MeshData.new()
	var hole_buffer: Array[PackedVector2Array]
	##last successfully triangulated mesh, shown for a few frames if triangulation fails
	var good_vertices := PackedVector2Array()
	var good_indices := PackedInt32Array()
	var good_opaque := -1
	var missed_frames := 0


var piece_morphs: Array[PieceMorph]

##set to 0 to prevent AA.
var feather_width := 1.0

##feather every piece, ignoring AA flags
var antialias_all := false


static func create(a: MorphineCanvas, b: MorphineCanvas, max_segment_length := 10.0, fade_unmatched := true) -> MorphineTransition:
	var morph := MorphineTransition.new()

	var ca := PackedVector2Array()
	for p in a.pieces:
		ca.append(_centroid(p.outer))
	var cb := PackedVector2Array()
	for p in b.pieces:
		cb.append(_centroid(p.outer))

	for pair in _pair(ca, cb):
		var pa: MorphineCanvas.Piece = a.pieces[pair.x] if pair.x >= 0 else null
		var pb: MorphineCanvas.Piece = b.pieces[pair.y] if pair.y >= 0 else null
		var pm := PieceMorph.new()

		var ring_a := pa.outer if pa != null else PackedVector2Array()
		var ring_b := pb.outer if pb != null else PackedVector2Array()
		pm.outer = _ring_morph(ring_a, ring_b, max_segment_length)

		var holes_a: Array[PackedVector2Array]
		if pa != null: holes_a = pa.holes
		var holes_b: Array[PackedVector2Array]
		if pb != null: holes_b = pb.holes
		pm.holes = _hole_morphs(holes_a, holes_b, max_segment_length)
		pm.antialiased = (pa != null and pa.antialiased) or (pb != null and pb.antialiased)

		if pa != null and pb != null:
			pm.colour_from = pa.colour
			pm.colour_to = pb.colour
		elif pa != null:
			pm.colour_from = pa.colour
			pm.colour_to = pa.colour
			pm.fade = Fade.OUT if fade_unmatched else Fade.NONE
		else:
			pm.colour_from = pb.colour
			pm.colour_to = pb.colour
			pm.fade = Fade.IN if fade_unmatched else Fade.NONE

		morph.piece_morphs.append(pm)

	return morph


func piece_count() -> int:
	return piece_morphs.size()

##see MorphineCore's at()
func draw_to(canvas_item: RID, t: float) -> void:
	for pm in piece_morphs:
		var outer := pm.outer.at(t)
		pm.hole_buffer.clear()
		for h in pm.holes:
			pm.hole_buffer.append(h.at(t))
		var feather := feather_width if (antialias_all or pm.antialiased) else 0.0
		Tricut.triangulate_with_holes(outer, pm.hole_buffer, pm.mesh, feather)
		if pm.mesh.indices.is_empty():
			#translation failed, hold, hold, hold!
			if not pm.good_indices.is_empty() and t > 0.0 and t < 1.0 and pm.missed_frames < MAX_HELD_FRAMES:
				pm.missed_frames += 1
				pm.mesh.vertices = pm.good_vertices
				pm.mesh.indices = pm.good_indices
				pm.mesh.opaque_count = pm.good_opaque
		else:
			pm.missed_frames = 0
			pm.good_vertices = pm.mesh.vertices
			pm.good_indices = pm.mesh.indices
			pm.good_opaque = pm.mesh.opaque_count
		var colour := pm.colour_from.lerp(pm.colour_to, t)
		match pm.fade:
			Fade.IN:
				colour.a *= smoothstep(0.0, FADE_SPAN, t)
			Fade.OUT:
				colour.a *= 1.0 - smoothstep(1.0 - FADE_SPAN, 1.0, t)
		pm.mesh.draw_to(canvas_item, colour)


##produces a morphinecore between two rings. A missing side becomes a point at the other
##ring's centroid, so the ring growsfrom/shrinks to its own center
static func _ring_morph(ring_a: PackedVector2Array, ring_b: PackedVector2Array, max_len: float) -> MorphineCore:
	var ra := ring_a
	var rb := ring_b
	if ra.is_empty():
		ra = _point_ring(_centroid(rb))
	if rb.is_empty():
		rb = _point_ring(_centroid(ra))
	return MorphineCore.create(ra, rb, max_len)


static func _hole_morphs(holes_a: Array[PackedVector2Array], holes_b: Array[PackedVector2Array], max_len: float) -> Array[MorphineCore]:
	var ca := PackedVector2Array()
	for h in holes_a:
		ca.append(_centroid(h))
	var cb := PackedVector2Array()
	for h in holes_b:
		cb.append(_centroid(h))

	var out: Array[MorphineCore] = []
	for pair in _pair(ca, cb):
		var ha := holes_a[pair.x] if pair.x >= 0 else PackedVector2Array()
		var hb := holes_b[pair.y] if pair.y >= 0 else PackedVector2Array()
		out.append(_ring_morph(ha, hb, max_len))
	return out


##uses greedy distance-from-center pairing
static func _pair(ca: PackedVector2Array, cb: PackedVector2Array) -> Array[Vector2i]:
	var cands: Array[Vector3] = []
	for i in ca.size():
		for j in cb.size():
			cands.append(Vector3(ca[i].distance_squared_to(cb[j]), float(i), float(j)))
	
	##tiebreak!
	cands.sort_custom(func(p: Vector3, q: Vector3) -> bool:
		var dp := snappedf(p.x, 0.01)
		var dq := snappedf(q.x, 0.01)
		if dp != dq:
			return dp < dq
		if p.y != q.y:
			return p.y < q.y
		return p.z < q.z
	)

	var used_a := PackedByteArray()
	used_a.resize(ca.size())
	var used_b := PackedByteArray()
	used_b.resize(cb.size())

	var out: Array[Vector2i]
	for c in cands:
		var i := int(c.y)
		var j := int(c.z)
		if used_a[i] == 1 or used_b[j] == 1: continue
		used_a[i] = 1
		used_b[j] = 1
		out.append(Vector2i(i, j))

	for i in ca.size():
		if used_a[i] == 0:
			out.append(Vector2i(i, -1))
	for j in cb.size():
		if used_b[j] == 0:
			out.append(Vector2i(-1, j))
	return out


static func _centroid(ring: PackedVector2Array) -> Vector2:
	if ring.is_empty():
		return Vector2.ZERO
	var sum := Vector2.ZERO
	for p in ring:
		sum += p
	return sum / float(ring.size())


static func _point_ring(p: Vector2) -> PackedVector2Array:
	return PackedVector2Array([p, p, p])
