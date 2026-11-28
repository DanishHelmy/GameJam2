extends SceneTree
## Turns the hand-drawn character sheet (assets/Characters.jpeg, drawn sideways) into pixel sprites that keep
## the artist's linework, colours and faces. Pipeline per character:
##   rotate the sheet upright -> crop -> drop the white paper -> keep only the biggest connected shape
##   (removes the handwritten labels) -> shrink to pixel size -> snap colours to a small palette ->
##   thick dark outline.
## Output: assets/art/shape_<name>.png (one image per character, facing the viewer).
## Run: godot --headless --path . --script res://tools/make_shapes.gd

const SRC := "res://assets/Characters.jpeg"
const OUT := "res://assets/art/"
const INK := Color("1d1424")
const TARGET_H := 48            # sprite height in art pixels (drawn 3x in game, so ~120 px tall)

# name -> crop rectangle on the UPRIGHT sheet (1280 x 720)
const CROPS := {
	"constable": Rect2i(535, 25, 215, 190),
	"baker": Rect2i(405, 225, 190, 165),
	"blacksmith": Rect2i(740, 185, 270, 168),
	"tailor": Rect2i(570, 372, 138, 128),
	"fisherman": Rect2i(190, 420, 170, 170),
	"fifi": Rect2i(372, 540, 165, 170),
	"gigi": Rect2i(548, 540, 130, 170),
	"mayor": Rect2i(735, 470, 170, 165),
	"investigator": Rect2i(940, 418, 180, 150),
}

var sheet: Image


func is_paper(c: Color) -> bool:
	return c.r > 0.84 and c.g > 0.84 and c.b > 0.84


func dilate(m: PackedByteArray, w: int, h: int, r: int) -> PackedByteArray:
	var o := PackedByteArray()
	o.resize(w * h)
	for y in h:
		for x in w:
			if m[y * w + x] == 1:
				for dy in range(-r, r + 1):
					for dx in range(-r, r + 1):
						var nx := x + dx
						var ny := y + dy
						if nx >= 0 and ny >= 0 and nx < w and ny < h:
							o[ny * w + nx] = 1
	return o


## Crop, remove paper, keep only the biggest connected drawing. Returns an RGBA image tightly cropped.
func cutout(rect: Rect2i) -> Image:
	var src := sheet.get_region(rect)
	src.convert(Image.FORMAT_RGBA8)
	var w := src.get_width()
	var h := src.get_height()
	var ink := PackedByteArray()
	ink.resize(w * h)
	for y in h:
		for x in w:
			ink[y * w + x] = 0 if is_paper(src.get_pixel(x, y)) else 1
	# join the body and its limbs (they are separate strokes) before picking the biggest piece
	var joined := dilate(ink, w, h, 5)
	var lab := PackedInt32Array()
	lab.resize(w * h)
	var best := 0
	var best_n := 0
	var next := 1
	for s in w * h:
		if joined[s] == 1 and lab[s] == 0:
			var st: Array = [s]
			lab[s] = next
			var n := 0
			while not st.is_empty():
				var p: int = st.pop_back()
				n += 1
				var px := p % w
				var py := p / w
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = px + d.x
					var ny: int = py + d.y
					if nx >= 0 and ny >= 0 and nx < w and ny < h and joined[ny * w + nx] == 1 and lab[ny * w + nx] == 0:
						lab[ny * w + nx] = next
						st.append(ny * w + nx)
			if n > best_n:
				best_n = n
				best = next
			next += 1
	var x0 := w
	var y0 := h
	var x1 := 0
	var y1 := 0
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in h:
		for x in w:
			if ink[y * w + x] == 1 and lab[y * w + x] == best:
				out.set_pixel(x, y, src.get_pixel(x, y))
				x0 = mini(x0, x)
				y0 = mini(y0, y)
				x1 = maxi(x1, x)
				y1 = maxi(y1, y)
	# fill white inside the body (the paper inside a shape such as the cards) so it is not see-through
	var closed := dilate(ink, w, h, 1)
	var outside := PackedByteArray()
	outside.resize(w * h)
	var stack: Array = []
	for x in w:
		for y in [0, h - 1]:
			if closed[y * w + x] == 0 and outside[y * w + x] == 0:
				outside[y * w + x] = 1
				stack.append(y * w + x)
	for y in h:
		for x in [0, w - 1]:
			if closed[y * w + x] == 0 and outside[y * w + x] == 0:
				outside[y * w + x] = 1
				stack.append(y * w + x)
	while not stack.is_empty():
		var p2: int = stack.pop_back()
		var px2 := p2 % w
		var py2 := p2 / w
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx2: int = px2 + d.x
			var ny2: int = py2 + d.y
			if nx2 >= 0 and ny2 >= 0 and nx2 < w and ny2 < h and closed[ny2 * w + nx2] == 0 and outside[ny2 * w + nx2] == 0:
				outside[ny2 * w + nx2] = 1
				stack.append(ny2 * w + nx2)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if out.get_pixel(x, y).a == 0.0 and outside[y * w + x] == 0 and lab[y * w + x] == best:
				out.set_pixel(x, y, Color(1, 1, 1, 1))
	return out.get_region(Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1))


## Shrink with nearest-neighbour-ish area averaging, then keep the artist's colours but snap them so the
## result is crisp. Dark strokes become the shared outline colour.
func pixelate(img: Image, target_h: int) -> Image:
	var tw := maxi(1, int(round(float(img.get_width()) * target_h / img.get_height())))
	var big: Image = img.duplicate()
	big.resize(tw, target_h, Image.INTERPOLATE_LANCZOS)
	var out := Image.create(tw, target_h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in target_h:
		for x in tw:
			var c: Color = big.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var lum: float = c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			var chroma: float = maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))
			if lum < 0.22 and chroma < 0.16:
				out.set_pixel(x, y, INK)                              # near-black, colourless = the artist's pen line
			else:
				# snap each channel to 5 levels so shading bands read as clean pixel colours
				out.set_pixel(x, y, Color(snappedf(c.r, 0.2), snappedf(c.g, 0.2), snappedf(c.b, 0.2), 1.0))
	return out


func add_outline(img: Image) -> Image:
	var w := img.get_width() + 2
	var h := img.get_height() + 2
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				out.set_pixel(x + 1, y + 1, img.get_pixel(x, y))
	for y in h:
		for x in w:
			if out.get_pixel(x, y).a == 0.0:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < w and ny < h and out.get_pixel(nx, ny).a > 0.0 and out.get_pixel(nx, ny) != INK:
						out.set_pixel(x, y, INK)
						break
	return out


## Dr. Aris is not on the hand-drawn sheet, so this is a stand-in in the same style: a pink pill capsule with
## a calm face, stick arms and legs. Replace with her drawing when she makes one.
func make_doctor() -> void:
	var w := 34
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var pink := Color("ff9fb8")
	var white := Color("fff4f6")
	for y in range(6, 36):                                           # capsule body (rounded rectangle)
		for x in range(8, 26):
			var inside := true
			var cy := 0.0
			if y < 14:
				cy = 14.0
			elif y > 28:
				cy = 28.0
			if cy != 0.0:
				var dx := x + 0.5 - 17.0
				var dy := y + 0.5 - cy
				inside = dx * dx + dy * dy <= 9.0 * 9.0
			if inside:
				img.set_pixel(x, y, pink if y < 21 else white)
	for x in range(8, 26):
		img.set_pixel(x, 21, Color("e87898"))                       # seam between the two halves
	var skin := Color("f2c9a0")
	for y in range(13, 24):                                          # face
		for x in range(11, 23):
			if (x - 16.5) * (x - 16.5) / 36.0 + (y - 18.0) * (y - 18.0) / 30.0 <= 1.0:
				img.set_pixel(x, y, skin)
	img.set_pixel(14, 17, INK); img.set_pixel(14, 18, INK)           # eyes
	img.set_pixel(19, 17, INK); img.set_pixel(19, 18, INK)
	img.set_pixel(16, 21, Color("c4605a")); img.set_pixel(17, 21, Color("c4605a"))   # small smile
	for y in range(36, 46):                                          # stick legs
		img.set_pixel(13, y, INK); img.set_pixel(21, y, INK)
	for x in [12, 13, 14, 20, 21, 22]:
		img.set_pixel(x, 45, INK)
	for i in 6:                                                      # stick arms
		img.set_pixel(7 - i / 2, 22 + i, INK)
		img.set_pixel(26 + i / 2, 22 + i, INK)
	add_outline(img).save_png(OUT + "shape_doctor.png")
	print("doctor (stand-in) ", img.get_size())


func _init() -> void:
	sheet = Image.load_from_file(SRC)
	sheet.rotate_90(COUNTERCLOCKWISE)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var names: Array = CROPS.keys()
	for n in names:
		var cut := cutout(CROPS[n])
		var px := add_outline(pixelate(cut, TARGET_H))
		px.save_png(OUT + "shape_" + n + ".png")
		print(n, " cut ", cut.get_size(), " -> sprite ", px.get_size())
	make_doctor()
	names.append("doctor")
	# contact sheet for checking
	var cs := Image.create(names.size() * 64, 52, false, Image.FORMAT_RGBA8)
	cs.fill(Color("5cb85c"))
	for i in names.size():
		var im := Image.load_from_file(OUT + "shape_" + names[i] + ".png")
		cs.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i * 64 + 4, 4))
	cs.resize(cs.get_width() * 3, cs.get_height() * 3, Image.INTERPOLATE_NEAREST)
	cs.save_png("C:/Users/Asus/AppData/Local/Temp/shapes_check.png")
	quit()
