@tool
class_name MorphineNode2D extends Node2D

##distance between resampled ring points. smaller segments make smoother morphs, but are slower to build.
@export_range(1.0, 100.0, 0.5, "or_greater") var segment_length := 10.0:
	set(value):
		segment_length = value
		_dirty = true
		queue_redraw()

##last shape morphs back into the first if true.
@export var loop := true:
	set(value):
		loop = value
		_dirty = true
		queue_redraw()

##feather every piece's edge. !!!WARNING!!! Turn off if you use MSAA 2D instead!!!
@export var antialiased := true:
	set(value):
		antialiased = value
		queue_redraw()

##also record each scene root's own position, rotation and scale.
@export var record_root_offset := false:
	set(value):
		record_root_offset = value
		if is_node_ready():
			build_from_children()

@export var progress := 0.0:
	set(value):
		progress = value
		queue_redraw()

@export_group("Tween")
@export var trans_type: Tween.TransitionType = Tween.TRANS_SINE
@export var ease_type: Tween.EaseType = Tween.EASE_IN_OUT
@export_group("")

@export_group("Preview")
@export_range(0.1, 10.0, 0.1, "or_greater") var preview_seconds_per_scene := 1.0
##with `loop` on, the preview repeats forever until stopped.
@export_tool_button("preview animation") var preview_btn := preview_animation
@export_tool_button("stop preview") var stop_btn := stop_animation
@export_group("")

##assign a new array to rebuild, but if you append in place, remember to call rebuild() afterwards!!
var shapes: Array[MorphineCanvas]:
	set(value):
		shapes = value
		_dirty = true
		queue_redraw()

var _morphs: Array[MorphineTransition]
var _dirty := true
var _tween: Tween
var _last_signature := 0


func _ready() -> void:
	var sources := _sources()
	if sources.is_empty():
		return
	build_from_children()
	if not Engine.is_editor_hint():
		for source in sources:
			source.hide()


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint():
		return
	var sources := _sources()
	if sources.is_empty():
		return
	var sig := 0
	for source in sources:
		sig = hash([sig, source.get_instance_id(), _signature_of(source)])
		if record_root_offset:
			sig = hash([sig, source.get_transform()])
	if sig != _last_signature:
		_last_signature = sig
		build_from_children()


##records every child scene root into shapes, in tree order.
func build_from_children() -> void:
	var out: Array[MorphineCanvas]
	for source in _sources():
		out.append(MorphineCanvas.record_node(source, record_root_offset))
	shapes = out


##rebuilds the morphs on the next draw. only needed after changing `shapes` in place.
func rebuild() -> void:
	_dirty = true
	queue_redraw()


##plays through every scene. repeats forever if `loop` is on, otherwise plays once.
func preview_animation() -> void:
	if not _sources().is_empty():
		build_from_children()
	var n := shapes.size()
	var steps := n if loop else n - 1
	if steps < 1:
		return
	_play(steps, preview_seconds_per_scene, loop)


##stops any running tween, leaving progress where it is.
func stop_animation() -> void:
	if _tween:
		_tween.kill()
		_tween = null


func spin_forever(seconds_per_scene := 1.0) -> void:
	var n := shapes.size()
	var steps := n if loop else n - 1
	if steps < 1:
		return
	_play(steps, seconds_per_scene, true)


##tweens `progress` to `target`, kills any tween that had already started.
##leave the overrides at -1 to use the exported trans_type and ease_type.
func tween_to(target: float, duration: float, trans_override: int = -1, ease_override: int = -1) -> Tween:
	if _tween: _tween.kill()
	var t: Tween.TransitionType = trans_type if trans_override < 0 else trans_override as Tween.TransitionType
	var e: Tween.EaseType = ease_type if ease_override < 0 else ease_override as Tween.EaseType
	_tween = create_tween().set_trans(t).set_ease(e)
	_tween.tween_property(self, "progress", target, duration)
	return _tween


func _play(steps: int, seconds_per_step: float, repeat: bool) -> void:
	if _tween: _tween.kill()
	progress = 0.0
	_tween = create_tween().set_trans(trans_type).set_ease(ease_type)
	if repeat:
		_tween.set_loops()
	for i in steps:
		_tween.tween_property(self, "progress", float(i + 1), seconds_per_step).from(float(i))


func _draw() -> void:
	if _dirty:
		_rebuild()
	var count := _morphs.size()
	if count == 0:
		return

	var p := fposmod(progress, float(count)) if loop else clampf(progress, 0.0, float(count))
	var index := mini(int(floorf(p)), count - 1)
	var morph := _morphs[index]
	morph.antialias_all = antialiased
	morph.draw_to(get_canvas_item(), p - float(index))


func _rebuild() -> void:
	_dirty = false
	_morphs.clear()
	var n := shapes.size()
	if n == 0:
		return
	var pairs := n if (loop or n == 1) else n - 1
	for i in pairs:
		_morphs.append(MorphineTransition.create(shapes[i], shapes[(i + 1) % n], segment_length))


func _sources() -> Array[CanvasItem]:
	var out: Array[CanvasItem]
	for child in get_children():
		var item := child as CanvasItem
		if item != null:
			out.append(item)
	return out


func _signature_of(node: Node) -> int:
	var sig := 0
	for child in node.get_children():
		var item := child as CanvasItem
		if item == null:
			continue
		sig = hash([sig, item.get_transform(), item.visible])
		if item is ColorRect:
			var rect := item as ColorRect
			sig = hash([sig, rect.size, rect.color])
		elif item is Polygon2D:
			var poly := item as Polygon2D
			sig = hash([sig, poly.polygon, poly.polygons, poly.color, poly.offset])
		elif item is Line2D:
			var line := item as Line2D
			sig = hash([sig, line.points, line.width, line.default_color])
		elif item is MorphineRecognisable:
			sig = hash([sig, item.morph_signature()])
		sig = hash([sig, _signature_of(item)])
	return sig
