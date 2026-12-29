# morphine how to
Hello gamers, this is me, the ever famous Jan "Wings of Theve" Cope, and today I shall introduce you to hard drugs. cue Morphine!

Morphine is a small toolkit that TRIES TO smoothly morph one 2D drawing into another. you draw each "scene" with the same `draw_*` calls you already use in `_draw()` (circles, rectangles, lines, arcs, polygons, tofu's ass, y'know the drill) then the library blends between those scenes. you can also animate a single number, `progress` for manual scrubbing!

No braces for Reginleif stuff because I also want this for vanilla godot lmao

---

## for the impatient (tofu)

Attach this script to a `Node2D` and run the scene:

```gdscript
extends Node2D

var morph: MorphineNode2D
var at_badge: bool = false

func _ready() -> void:
	#steppo one, scene record
	var scenes: Array[MorphineCanvas] = [MorphineCanvas.record(_star), MorphineCanvas.record(_badge)]

	#step two, register those scenes
	morph = MorphineNode2D.new()
	morph.shapes = scenes
	morph.loop = false
	morph.position = get_viewport_rect().size * 0.5
	add_child(morph)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"): #hit enter
		at_badge = not at_badge
		#step 3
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
```

## what the fuck do the files do monar

the toolkit is built on like 9 billion abstractions, baaaah...

| file | class | what the fuck |
|---|---|---|
| `poly_tricut.gd` | `Tricut` | This is the **triangulator!** basically, a thing that turns an arbitrary polygon (even a self intersecting one) into drawable triangles. The `MeshData` it returns can draw itself straight to a canvas item! |
| `morphine_base.gd` | `MorphineCore` | THis is the **core morphing engine** for one closed outline. it matches two rings to the same point count, aligns their start points, and gives you an `at(t)` to get the blended outline for any point in time t (normalised) |
| `shapes.gd` | `Shapes` | A **shape library.** Just a bunch of prebuilts to make your life easier! Yaay! I totally didn't do this to make MY own life easier lmao  |
| `morphine_draw.gd` | `MorphineCanvas` | A **drawing recorder!** Or basically a canvas that remembers what you want to draw on it. It hass the same method names as `CanvasItem` draw funcs (`draw_circle`, `draw_line`, blah blah). Calling them STORES geometry instead of drawing it outright!!!! This is done so a scene can become a morphable object. |
| `draw_morph.gd` | `MorphineTransition` | An engine for **full scene** morphing. Pairs up the pieces of two `MorphineCanvas`s, morphs each pair with `MorphineCore`, blends colours, and draws the result using `Tricut`. |
| `morphnode2d.gd` | `MorphineNode2D` | **The node you'd actually probably use!** Holds a list of `MorphineCanvas`s and draws the blend at `progress`. Use it for most things! |

## shit you need to knoow

### 'Scenes' and `MorphineCanvas`

A 'scene' is any function that takes a `MorphineCanvas` and draws on it:

```gdscript
func _my_scene(c: MorphineCanvas) -> void:
	c.draw_circle(Vector2.ZERO, 120.0, Color.WHITE, false, 10.0)
	c.draw_dashed_line(Vector2(-200, 150), Vector2(200, 150), Color.ORANGE, 6.0, 20.0)

var shape: MorphineCanvas = MorphineCanvas.record(_my_scene)
```
I don't think it's a bad name. Come on!!! it's just like scenes and nodes!! D:<

Either way... `MorphineCanvas.record(callable)` creates a `MorphineCanvas`, calls your function with it (thereby recording it onto the MorphineCanvas), and returns it!

You should consider recording scenes once before usage and not every frame!! Looking at your ass gael

Because I modelled the entire API after the CanvasItem `_draw_*` funcs, code written for `_draw()` can usually be pasted into a scene function!! Replace the implicit `self` calls with `c.`!

### `progress`

`MorphineNode2D.progress` is the animation value. Each whole index is one scene:

- `0.0` is `shapes[0]`
- `1.0` is `shapes[1]`
- `1.5` is a HALFWAY MORPH between `shapes[1]` and `shapes[2]`

You can loop using, well, `loop`, duh.

When `loop = true` (default) the last shape morphs back into the first. (`progress` is modulo'd by `shapes.size()`)

When `loop = false`, `progress` is clamped to `0 .. shapes.size()` (as a half open range). Use this for A to B toggles! If you go outside this range, well fuck.

### straight up animating it

`progress` is an ordinary property, so you can drive it any way you like!

```gdscript
morph.tween_to(1.0, 1.2) #defaults to sine trans
morph.tween_to(2.0, 0.8, Tween.TRANS_BACK, Tween.EASE_OUT) #custom easing
morph.progress = 0.3 #you can scrub it directly too!
```

You can also animate `progress` with your own `Tween` or an `AnimationPlayer` track. `tween_to()` replaces any earlier tween it started (and you don't need to write reset tween boilerplate)

## `MorphineNode2D`

Here's stuff you may need to know.
`shapes: Array[MorphineCanvas]` are the scenes to morph between. **Assign a new array** to rebuild! If you modify the array in place, call `rebuild()` instead.

`progress: float` if you're confused about this, please see above.

`loop: bool` (default `true`) is whether the last shape morphs back into the first.

`segment_length: float` (default `10.0`) is the spacing between resampled outline points. Smaller segments have much smoother morphs but are slower to build... raise it for simple shapes or to speed up setup.

`antialiased: bool` (default `true`) feathers every piece's edge. TURN THIS SHIT OFF if you use MSAA 2D in Project Settings!!!!

`tween_to(target, duration, trans, ease)` tweens `progress`, and returns the `Tween` (so you can stop it manually if you wanted)

`rebuild()` forces the morphs to be recomputed on the next draw.

p.s
The scenes are drawn around whatever coordinates you used. Drawing around `Vector2.ZERO` and then **positioning the node** in the editor makes your life easier!

## you should mess around with the Shapes library

`Shapes` functions return outline points (`PackedVector2Array`) rather than drawing! Feed them to `draw_colored_polygon()` for a filled shape, to `draw_polyline()` for an outline (append the first point again to close it), or to `MorphineCore.create()` / `Tricut.triangulate()` directly :>

```gdscript
func _scene(c: MorphineCanvas) -> void:
	c.draw_colored_polygon(Shapes.star(Vector2.ZERO, 200.0, 90.0, 5), Color.GOLD)
	c.draw_colored_polygon(Shapes.heart(Vector2(0, -10), 360.0), Color.HOT_PINK)
```

There exist curve helpers `bezier_quadratic`, `bezier_cubic`, `smooth_closed` (turns a handful of control points into a smooth closed outline) for your convenience!

Some cool ones to know:
`superellipse(center, radii, exponent)` is a "dial" func. Exp2 is an ellipse, about 4 is a squircle, large values approach a rectangle, below 1 pinches into a four-pointed star. Great for morphing through! I think...
`blob(center, radius, lobes, amount, phase)` is weird organic blobs and flowers? animate `phase` for a wobble.
`gear(center, outer_radius, inner_radius, teeth, tooth_ratio, rotation)` makes trapezoid-toothed gears

## you can use the lower layers directly

You don't have to use `MorphineNode2D`!! Pick the level you need. Though if it's for perf reasons the heaviest hitter is `Tricut.triangulate()` and I don't think there's any avoiding that one...

### `MorphineTransition` (your own `_draw()`)

```gdscript
var morph := MorphineTransition.create(shape_a, shape_b, 10.0)

func _draw() -> void:
	morph.draw_to(get_canvas_item(), t)   #t is a normalised time in 0..=1
```

p.s you can mess with `feather_width` (default `1.0`, set to `0` to disable) and `antialias_all` if you wanted.

### `MorphineCore`

```gdscript
var morph := MorphineCore.create(star_points, circle_points, 8.0)
var ring: PackedVector2Array = morph.at(0.5)
```
see `morphine_demo.gd` for a demo combined with `Tricut`.

Both input rings need at least 3 points and "in between" rings often self intersect, so please triangulate them with `Tricut` first rather than throw those into `draw_colored_polygon` directly, okaaay?

### `Tricut`

```gdscript
var mesh: Tricut.MeshData = Tricut.triangulate(points)
mesh = Tricut.triangulate_with_holes(outer, [hole1, hole2]) #to cut holes out
mesh.draw_to(get_canvas_item(), Color.RED)
```

Advice!
**Reuse a `MeshData`** across frames by passing it as the `reuse` argument. It keeps its colour buffer cached!
`feather > 0` adds an antialiasing fringe of that width.
`mesh.to_array_mesh()` builds an `ArrayMesh` for a `MeshInstance2D`. `mesh.triangles` gives per-triangle point arrays. Prefer `draw_to()` for things that change every frame!


## Quick ref

```gdscript
#record
var a := MorphineCanvas.record(_scene_a)

#display
var node := MorphineNode2D.new()
node.shapes = [a, b, c]
node.loop = false #or true or whatever    
node.segment_length = 10.0
add_child(node)

#animate manually
node.tween_to(1.0, 1.2)       #to scene B
node.tween_to(2.0, 1.2)       #on to scene C
node.progress = 0.5           #or scrub manually
```
