##used to make a node become recognisable by MorphineNode2D for morphing.
trait MorphineRecognisable

##draw yourself into the canvas using the usual draw_* calls
func record_into(canvas: MorphineCanvas) -> void

##hash of everything that changes the shape
##see the hash() func for hwo to use it
func morph_signature() -> int
