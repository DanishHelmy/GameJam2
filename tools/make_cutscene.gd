extends SceneTree
## Generates the art for the opening cutscene: brother_photo.png, a faded snapshot of your brother and Rufus (56x64).
## Run: godot --headless --path . --script res://tools/make_cutscene.gd

const OUT := "res://assets/art/"
const W := 56
const H := 64
const INK := Color("2a1f33")


func px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < W and y < H:
		img.set_pixel(x, y, c)


func rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			px(img, xx, yy, c)


func disc(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r + r / 2:
				px(img, x, y, c)


func ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, c: Color) -> void:
	for y in range(cy - ry, cy + ry + 1):
		for x in range(cx - rx, cx + rx + 1):
			var dx := float(x - cx) / float(rx)
			var dy := float(y - cy) / float(ry)
			if dx * dx + dy * dy <= 1.0:
				px(img, x, y, c)


func _init() -> void:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	rect(img, 0, 0, W, H, Color("f1e6cc"))                       # the cream paper of the snapshot
	rect(img, 0, 0, W, 1, Color("d8caa8"))
	rect(img, 0, H - 1, W, 1, Color("d8caa8"))
	rect(img, 0, 0, 1, H, Color("d8caa8"))
	rect(img, W - 1, 0, 1, H, Color("d8caa8"))
	# The picture itself: x 4..51, y 4..47.
	var x0 := 4
	var y0 := 4
	for y in range(0, 44):                                       # a summer afternoon sky
		rect(img, x0, y0 + y, 48, 1, Color("8fc8f0").lerp(Color("e8f2f8"), float(y) / 28.0))
	disc(img, 41, 12, 4, Color("fff2b0"))                        # the sun
	rect(img, x0, 33, 48, 15, Color("5cae5c"))                   # grass
	for hx in [6, 18, 33, 46]:
		disc(img, hx, 33, 5, Color("4a9a52"))                    # hills behind
	rect(img, x0, 36, 48, 12, Color("5cae5c"))
	for fx in [8, 14, 30, 44, 49]:
		px(img, fx, 42, Color("ffe066"))                         # a few flowers
		px(img, fx + 3, 45, Color("ff8fa3"))
	# Rufus, young and happy, sitting at his side.
	var fur := Color("c9854a")
	ellipse(img, 38, 41, 7, 5, fur)                              # body
	disc(img, 43, 32, 5, fur)                                    # head
	ellipse(img, 47, 34, 3, 2, Color("e8c498"))                  # muzzle
	px(img, 49, 33, INK)                                         # nose
	rect(img, 39, 27, 3, 5, Color("7a4a24"))                     # floppy ear
	px(img, 43, 31, INK)                                         # eye
	rect(img, 46, 36, 2, 2, Color("ff6f95"))                     # tongue out
	rect(img, 33, 44, 3, 4, fur)                                 # paws
	rect(img, 40, 44, 3, 4, fur)
	rect(img, 31, 38, 2, 5, fur)                                 # wagging tail
	# Your brother, grinning, an arm round the dog.
	var skin := Color("f2c9a0")
	rect(img, 14, 31, 16, 17, Color("d83a3a"))                   # the red coat
	rect(img, 14, 31, 3, 17, Color("e86a6a"))
	rect(img, 20, 31, 4, 3, Color("f2f2f8"))                     # collar
	rect(img, 29, 35, 8, 4, Color("d83a3a"))                     # arm round Rufus
	rect(img, 36, 36, 3, 3, skin)
	rect(img, 17, 28, 6, 4, skin)                                # neck
	disc(img, 21, 21, 8, skin)                                   # head
	rect(img, 13, 12, 17, 6, Color("5a3a22"))                    # brown hair
	rect(img, 13, 16, 3, 7, Color("5a3a22"))
	rect(img, 27, 16, 3, 5, Color("5a3a22"))
	rect(img, 17, 18, 4, 2, Color("5a3a22"))
	rect(img, 18, 21, 2, 3, Color("fbfbff"))                     # eyes
	rect(img, 24, 21, 2, 3, Color("fbfbff"))
	px(img, 19, 22, INK)
	px(img, 25, 22, INK)
	for p in [Vector2i(18, 27), Vector2i(19, 28), Vector2i(20, 28), Vector2i(21, 28), Vector2i(22, 28), Vector2i(23, 28), Vector2i(24, 27)]:
		px(img, p.x, p.y, INK)                                   # a big smile
	px(img, 17, 26, Color("ff9a9a"))
	px(img, 25, 26, Color("ff9a9a"))
	# Age: warm it toward sepia, with a pale crease and scuffs across the picture.
	for y in range(y0, 48):
		for x in range(x0, 52):
			var c := img.get_pixel(x, y)
			var sepia := Color(c.r * 0.55 + c.g * 0.35 + 0.18, c.r * 0.38 + c.g * 0.42 + 0.13, c.r * 0.2 + c.g * 0.25 + 0.06)
			var m := c.lerp(sepia, 0.45)
			if abs((x - x0) - (y - y0) * 1.0 - 14) <= 0 and (x + y) % 3 != 0:
				m = m.lightened(0.28)                            # the diagonal crease
			if (x * 7 + y * 13) % 41 == 0:
				m = m.lightened(0.22)                            # scuffs
			img.set_pixel(x, y, m)
	rect(img, x0 - 1, y0 - 1, 50, 1, Color("c8b890"))            # a thin picture border
	rect(img, x0 - 1, 48, 50, 1, Color("c8b890"))
	# A strip of tape at each top corner.
	rect(img, 1, 1, 8, 3, Color("e8d890"))
	rect(img, W - 9, 1, 8, 3, Color("e8d890"))
	img.save_png(OUT + "brother_photo.png")
	print("cutscene art done")
	quit()
