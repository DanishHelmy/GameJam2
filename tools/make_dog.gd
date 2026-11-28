extends SceneTree
## An ORIGINAL pixel dog, drawn from scratch in code (not based on any upload): a chubby tan-and-white
## pup with a round head, floppy brown ears, a stubby curled tail and a thick dark outline.
## Writes assets/art/dog_sheet.png (the upload-based variation is tools/make_dog_upload.gd)
## (was): 7 x 2 frames of 36 x 28, facing LEFT.
## Frames: 0 sit | 1 stand | 2-5 walk | 6-9 rummage | 10-11 run | 12-13 tail wag
## Run: godot --headless --path . --script res://tools/make_dog.gd

const OUT := "res://assets/art/dog_sheet.png"
const W := 40
const H := 32
const COLS := 7
const INK := Color("2a1a22")
const TAN := Color("d99a52")
const TAN_D := Color("b87a3a")
const TAN_L := Color("ecb870")
const CREAM := Color("fbf1d8")
const CREAM_D := Color("e4d4b0")
const EAR := Color("8a5230")
const NOSE := Color("2a1a22")
const TONGUE := Color("ee7a8a")


func px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


func rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			px(img, xx, yy, c)


func ell(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				px(img, x, y, c)


func outline(src: Image) -> Image:
	var out := src.duplicate()
	for y in src.get_height():
		for x in src.get_width():
			if src.get_pixel(x, y).a == 0.0:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < src.get_width() and ny < src.get_height() and src.get_pixel(nx, ny).a > 0.0:
						out.set_pixel(x, y, INK)
						break
	return out


## One frame. o keys: bob, tail (-1 up / 0 / 1 down), fl, bl (leg lift for [near, far]), stretch,
## head ("up" | "down"), lean, hx, hy, tongue, sit.
func draw_dog(img: Image, ox: int, oy: int, o: Dictionary) -> void:
	var t := Image.create(36, 28, false, Image.FORMAT_RGBA8)
	t.fill(Color(0, 0, 0, 0))
	var bob: int = o.get("bob", 0)
	var tail: int = o.get("tail", 0)
	var fl: Array = o.get("fl", [0, 0])
	var bl: Array = o.get("bl", [0, 0])
	var stretch: int = o.get("stretch", 0)
	var down: bool = o.get("head", "up") == "down"
	var lean: int = o.get("lean", 0)
	var hx: int = o.get("hx", 0)
	var hy: int = o.get("hy", 0)
	var sit: bool = o.get("sit", false)

	# ---- tail: a stubby curl
	var tx := 28 + stretch
	var ty := 12 + bob + (3 if sit else 0)
	if tail < 0:
		ell(t, tx + 2, ty - 5, 2.0, 3.5, TAN_D)
		ell(t, tx + 2, ty - 7, 1.6, 1.6, CREAM)
	elif tail > 0:
		ell(t, tx + 2, ty + 3, 2.0, 3.0, TAN_D)
	else:
		ell(t, tx + 2, ty - 2, 2.2, 3.0, TAN_D)
		ell(t, tx + 2, ty - 4, 1.4, 1.4, CREAM)

	# ---- back legs (round haunch + short leg + paw)
	var rump_y := 16 + bob + (4 if sit else 0)
	ell(t, 24 + stretch, rump_y, 6.5, 6.0, TAN)
	ell(t, 25 + stretch, rump_y + 2, 4.5, 3.5, TAN_D)
	if not sit:
		for i in 2:
			var bx: int = 20 + i * 5 + stretch
			var lift: int = bl[i]
			rect(t, bx, 21 + bob, 3, 5 - lift, CREAM if i == 0 else CREAM_D)
			rect(t, bx - 1, 25 - lift, 5, 2, CREAM if i == 0 else CREAM_D)
	else:
		rect(t, 20, 24, 8, 3, CREAM)

	# ---- body: a plump oval
	ell(t, 17 + stretch / 2.0, 15 + bob + lean * 0.5, 9.5 + stretch / 2.0, 6.5, TAN)
	ell(t, 16 + stretch / 2.0, 19 + bob, 7.5 + stretch / 2.0, 3.2, CREAM)           # white belly
	ell(t, 19 + stretch / 2.0, 11 + bob, 5.0, 2.0, TAN_L)                              # back highlight
	rect(t, 17, 13 + bob, 2, 2, TAN_D)                                                 # a patch

	# ---- front legs
	if not sit:
		for i in 2:
			var fx: int = 8 + i * 4 - (1 if stretch > 0 else 0)
			var lift2: int = fl[i]
			rect(t, fx, 19 + bob + lean, 3, 6 - lift2, CREAM if i == 0 else CREAM_D)
			rect(t, fx - 1, 25 - lift2, 5, 2, CREAM if i == 0 else CREAM_D)
	else:
		rect(t, 8, 18, 3, 8, CREAM)
		rect(t, 7, 25, 5, 2, CREAM)
		rect(t, 12, 18, 3, 8, CREAM_D)
		rect(t, 11, 25, 5, 2, CREAM_D)

	# ---- head
	var hx0 := 2 + hx
	var hy0 := 3 + bob + hy + lean
	if sit:
		hy0 -= 2
	if down:
		hx0 = -1 + hx
		hy0 = 15 + bob + hy + lean
	var cx := hx0 + 6.0
	var cy := hy0 + 5.0
	ell(t, cx, cy, 6.2, 5.6, TAN)                                   # round skull
	ell(t, cx - 1.5, cy + 2.2, 4.2, 3.0, CREAM)                     # cream muzzle toward the left
	ell(t, cx + 2.5, cy - 3.0, 2.6, 2.0, TAN_L)                     # forehead highlight
	rect(t, int(cx) - 6, int(cy) + 1, 2, 2, NOSE)                   # nose
	rect(t, int(cx) - 6, int(cy) + 1, 1, 1, Color("5a4a52"))
	# ears: floppy and brown, hanging behind the head
	if down:
		ell(t, cx + 4.5, cy - 4.0, 2.6, 4.0, EAR)
	else:
		ell(t, cx + 3.8, cy + 0.8, 2.8, 4.8, EAR)
		ell(t, cx + 3.2, cy - 1.0, 1.4, 2.0, Color("a8683e"))
	# eye
	px(t, int(cx) - 2, int(cy) - 1, INK)
	px(t, int(cx) - 2, int(cy), INK)
	px(t, int(cx) - 3, int(cy) - 1, Color("ffffff"))
	if o.get("tongue", false):
		px(t, int(cx) - 5, int(cy) + 4, TONGUE)
		px(t, int(cx) - 4, int(cy) + 4, TONGUE)
		px(t, int(cx) - 4, int(cy) + 5, TONGUE)
	# neck joins head to body
	if not down:
		ell(t, cx + 3.5, cy + 4.5, 3.2, 3.0, TAN)
	else:
		ell(t, cx + 4.5, cy - 3.0, 3.4, 4.2, TAN)                       # neck sloping down to the bin
		ell(t, cx + 5.5, cy - 6.0, 3.0, 3.0, TAN)

	var padded := Image.create(W, H, false, Image.FORMAT_RGBA8)
	padded.fill(Color(0, 0, 0, 0))
	padded.blit_rect(t, Rect2i(0, 0, 36, 28), Vector2i(3, 2))
	img.blit_rect(outline(padded), Rect2i(0, 0, W, H), Vector2i(ox, oy))


func _init() -> void:
	var sheet := Image.create(W * COLS, H * 2, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 0, 0))
	var frames: Array = [
		{"sit": true, "tongue": true},                                              # 0 sit
		{"tail": 0},                                                                # 1 stand
		{"fl": [0, 3], "bl": [3, 0], "bob": 0},                                     # 2-5 walk
		{"fl": [0, 0], "bl": [0, 0], "bob": 1},
		{"fl": [3, 0], "bl": [0, 3], "bob": 0},
		{"fl": [0, 0], "bl": [0, 0], "bob": 1},
		{"head": "down", "lean": 2, "hy": 0, "tail": -1},                           # 6-9 rummage
		{"head": "down", "lean": 2, "hy": 2, "tail": 0},
		{"head": "down", "lean": 2, "hy": 0, "tail": -1, "fl": [0, 1]},
		{"head": "down", "lean": 2, "hy": 2, "tail": 1, "fl": [1, 0]},
		{"stretch": 3, "fl": [4, 0], "bl": [0, 4], "bob": 0, "hx": -1, "tongue": true},   # 10-11 run
		{"stretch": 3, "fl": [0, 4], "bl": [4, 0], "bob": 1, "hx": -1, "tongue": true},
		{"tail": -1, "tongue": true},                                               # 12-13 wag
		{"tail": 1, "tongue": true},
	]
	for i in frames.size():
		draw_dog(sheet, (i % COLS) * W, (i / COLS) * H, frames[i])
	sheet.save_png(OUT)
	var big := sheet.duplicate()
	big.resize(big.get_width() * 5, big.get_height() * 5, Image.INTERPOLATE_NEAREST)
	big.save_png("C:/Users/Asus/AppData/Local/Temp/dog_sheet_big.png")
	print("dog sheet ", sheet.get_size(), " frames ", frames.size())
	quit()
