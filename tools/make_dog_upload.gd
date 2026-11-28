extends SceneTree
## FIRST dog variation: built from the uploaded dog (assets/dog.jpg -> assets/art/dog_sit.png via
## tools/extract_dog.gd). Same palette and look: cream chest and muzzle, brown back with orange highlights,
## a grey floppy ear, thick black outline. Faces LEFT, like the upload.
## Writes assets/art/dog_sheet_upload.png (7 x 2 frames of 40 x 32).
## Frames: 0 sit (the uploaded sprite) | 1 stand | 2-5 walk | 6-9 rummage | 10-11 run | 12-13 tail wag
## The chubby from-scratch variation lives in tools/make_dog_chubby.gd (-> dog_sheet_chubby.png).
## Run: godot --headless --path . --script res://tools/make_dog.gd

const OUT := "res://assets/art/dog_sheet_upload.png"
const W := 40
const H := 32
const COLS := 7
const PAL := {
	"K": Color("120c14"), "D": Color("7a4a30"), "B": Color("b07a48"), "O": Color("e8a848"),
	"C": Color("f6f2d8"), "S": Color("c8c8b0"), "G": Color("5a6068"), "H": Color("8a9088"),
}


func put(img: Image, x: int, y: int, k: String) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, PAL[k])


func fill(img: Image, x: int, y: int, w: int, h: int, k: String) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			put(img, xx, yy, k)


## The head, drawn facing left on its own little canvas so it can be turned to point down (rummaging).
func head_img() -> Image:
	var h := Image.create(13, 13, false, Image.FORMAT_RGBA8)
	h.fill(Color(0, 0, 0, 0))
	fill(h, 2, 1, 8, 8, "B")                       # skull
	fill(h, 3, 0, 5, 1, "O")                       # orange crown
	fill(h, 4, 1, 2, 1, "O")
	fill(h, 2, 5, 1, 3, "D")
	fill(h, 0, 5, 5, 3, "C")                       # muzzle (cream), pointing left
	fill(h, 0, 7, 5, 1, "S")
	put(h, 0, 5, "K")                              # nose
	put(h, 0, 6, "K")
	put(h, 5, 3, "K")                              # eye
	put(h, 5, 4, "K")
	fill(h, 8, 0, 4, 7, "G")                       # floppy grey ear
	fill(h, 8, 0, 1, 6, "H")
	fill(h, 9, 6, 2, 2, "G")
	return h


func draw_dog(img: Image, ox: int, oy: int, o: Dictionary) -> void:
	var bob: int = o.get("bob", 0)
	var tail: int = o.get("tail", 0)
	var lean: int = o.get("lean", 0)
	var hx: int = o.get("hx", 0)
	var hy: int = o.get("hy", 0)
	var fl: Array = o.get("fl", [0, 0])
	var bl: Array = o.get("bl", [0, 0])
	var stretch: int = o.get("stretch", 0)
	var down: bool = o.get("down", false)
	var tmp := Image.create(36, 28, false, Image.FORMAT_RGBA8)
	tmp.fill(Color(0, 0, 0, 0))
	var by := bob
	# tail
	var tp: Array = [[28, 10], [29, 9], [30, 8], [31, 8]]
	if tail < 0:
		tp = [[28, 10], [29, 8], [30, 6], [31, 5], [31, 4]]
	elif tail > 0:
		tp = [[28, 10], [29, 11], [30, 12], [31, 13]]
	for i in tp.size():
		var p: Array = tp[i]
		put(tmp, p[0] + stretch, p[1] + by, "D" if i % 2 == 0 else "B")
		put(tmp, p[0] + stretch, p[1] + by + 1, "D")
	# back legs: brown thigh, cream shin, light paw
	for i in 2:
		var x: int = 22 + i * 3 + stretch
		var lift: int = bl[i]
		for y in range(16 + by, 26 - lift):
			var k := "B" if y < 20 + by else ("C" if y < 24 - lift else "S")
			fill(tmp, x, y, 3, 1, k)
		fill(tmp, x - 1, 25 - lift, 5, 1, "S")
	# body
	fill(tmp, 11, 9 + by, 17 + stretch, 9, "B")
	fill(tmp, 11, 9 + by, 17 + stretch, 2, "D")                     # dark back line
	fill(tmp, 12, 16 + by, 15 + stretch, 2, "S")                    # cream belly
	for q in [[16, 12], [17, 12], [22, 11], [23, 11], [24, 12], [25, 13]]:
		put(tmp, q[0] + (stretch if q[0] > 20 else 0), q[1] + by, "O")
	put(tmp, 27 + stretch, 9 + by, "K")                             # round the rump
	put(tmp, 27 + stretch, 17 + by, "K")
	# chest
	fill(tmp, 8, 10 + by + lean, 6, 8, "C")
	fill(tmp, 8, 16 + by + lean, 6, 2, "S")
	# front legs
	for i in 2:
		var x2: int = 9 + i * 3 - (1 if stretch > 0 else 0)
		var lift2: int = fl[i]
		for y in range(18 + by + lean, 26 - lift2):
			fill(tmp, x2, y, 3, 1, "C" if y < 24 - lift2 else "S")
		fill(tmp, x2 - 1, 25 - lift2, 5, 1, "S")
	# neck
	fill(tmp, 9, 8 + by + lean, 4, 4, "B")
	# head (turned to point down when rummaging)
	var head := head_img()
	if down:
		head.rotate_90(COUNTERCLOCKWISE)
	var hpos := Vector2i(1 + hx, 3 + by + hy + lean) if not down else Vector2i(2 + hx, 9 + by + hy + lean)
	tmp.blit_rect(head, Rect2i(0, 0, head.get_width(), head.get_height()), hpos)
	# thick black outline, drawn on a padded canvas so no frame touches its cell edge
	var padded := Image.create(W, H, false, Image.FORMAT_RGBA8)
	padded.fill(Color(0, 0, 0, 0))
	padded.blit_rect(tmp, Rect2i(0, 0, 36, 28), Vector2i(3, 2))
	var out := padded.duplicate()
	for y in H:
		for x in W:
			if padded.get_pixel(x, y).a == 0.0:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < W and ny < H and padded.get_pixel(nx, ny).a > 0.0:
						out.set_pixel(x, y, PAL["K"])
						break
	img.blit_rect(out, Rect2i(0, 0, W, H), Vector2i(ox, oy))


func _init() -> void:
	var sheet := Image.create(W * COLS, H * 2, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 0, 0))
	var frames: Array = []
	frames.append({})                                                    # 0 sit: replaced by the upload below
	frames.append({})                                                    # 1 stand
	# walk: legs swap, body dips on the passing frames
	frames.append({"fl": [0, 3], "bl": [3, 0], "bob": 0})
	frames.append({"fl": [0, 0], "bl": [0, 0], "bob": 1})
	frames.append({"fl": [3, 0], "bl": [0, 3], "bob": 0})
	frames.append({"fl": [0, 0], "bl": [0, 0], "bob": 1})
	# rummage: front down, head pointing down into the bin, rump up, tail wagging
	frames.append({"down": true, "lean": 3, "hy": 1, "tail": -1, "fl": [0, 0]})
	frames.append({"down": true, "lean": 3, "hy": 3, "tail": 0, "fl": [0, 0]})
	frames.append({"down": true, "lean": 3, "hy": 1, "tail": -1, "fl": [0, 1]})
	frames.append({"down": true, "lean": 3, "hy": 3, "tail": 1, "fl": [1, 0]})
	# run: body stretched, legs flung out
	frames.append({"stretch": 3, "fl": [4, 0], "bl": [0, 4], "bob": 0, "hx": -1})
	frames.append({"stretch": 3, "fl": [0, 4], "bl": [4, 0], "bob": 1, "hx": -1})
	# tail wag
	frames.append({"tail": -1})
	frames.append({"tail": 1})
	for i in frames.size():
		if i == 0:
			continue
		draw_dog(sheet, (i % COLS) * W, (i / COLS) * H, frames[i])
	var sit := Image.load_from_file("res://assets/art/dog_sit.png")
	if sit != null:
		sheet.blit_rect(sit, Rect2i(0, 0, sit.get_width(), sit.get_height()), Vector2i(3, H - sit.get_height() - 2))
	sheet.save_png(OUT)
	var big := sheet.duplicate()
	big.resize(big.get_width() * 5, big.get_height() * 5, Image.INTERPOLATE_NEAREST)
	big.save_png("C:/Users/Asus/AppData/Local/Temp/dog_sheet_big.png")
	print("dog sheet ", sheet.get_size(), " frames ", frames.size())
	quit()
