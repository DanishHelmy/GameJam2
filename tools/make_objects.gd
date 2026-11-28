extends SceneTree
## Generates original pixel-art objects (top-down 3/4 view, bright Sunnyside-like palette).
## Run: godot --headless --path . --script res://tools/make_objects.gd

const OUT := "res://assets/art/"
const OUTLINE := Color("3b2a3f")


func newimg(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


func px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


func rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			px(img, xx, yy, c)


func disc(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
				px(img, x, y, c)


## Adds a 1px dark outline around every opaque shape, Sunnyside-style.
func outline(img: Image) -> Image:
	var out := newimg(img.get_width(), img.get_height())
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				out.set_pixel(x, y, img.get_pixel(x, y))
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a == 0.0:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < img.get_width() and ny < img.get_height() and img.get_pixel(nx, ny).a > 0.0:
						out.set_pixel(x, y, OUTLINE)
						break
	return out


func save(img: Image, name: String) -> void:
	outline(img).save_png(OUT + name + ".png")


## A small cottage: w x h tiles of 16px wall + roof. Front faces the viewer.
func house(name: String, wall: Color, roof: Color, trim: Color, door: Color, tiles_w: int) -> void:
	var w := tiles_w * 16 + 2
	var h := 62
	var img := newimg(w, h)
	var roof_h := 28
	var wall_y := roof_h - 4
	# Roof: layered shingle rows, with a lighter ridge.
	for y in roof_h:
		var inset := int((roof_h - 1 - y) * 0.0)
		var row := roof.lightened(0.12) if y < 3 else (roof if (y / 4) % 2 == 0 else roof.darkened(0.12))
		rect(img, 1 + inset, y, w - 2 - inset * 2, 1, row)
	rect(img, 1, roof_h - 2, w - 2, 2, roof.darkened(0.3))      # eave shadow
	# Chimney.
	rect(img, w - 14, 2, 6, 9, Color("8d8d9c"))
	rect(img, w - 15, 1, 8, 2, Color("a9a9ba"))
	# Walls.
	rect(img, 2, wall_y, w - 4, h - wall_y - 1, wall)
	rect(img, 2, wall_y, w - 4, 3, wall.darkened(0.25))       # shadow under the eave
	rect(img, 2, h - 4, w - 4, 3, wall.darkened(0.2))         # foundation
	for x in range(2, w - 2, 6):
		rect(img, x, wall_y + 3, 1, h - wall_y - 7, wall.darkened(0.08))   # plank lines
	# Door.
	var dx := 6
	rect(img, dx, h - 22, 12, 18, door)
	rect(img, dx, h - 22, 12, 2, door.lightened(0.2))
	rect(img, dx + 1, h - 20, 4, 8, door.darkened(0.12))
	rect(img, dx + 7, h - 20, 4, 8, door.darkened(0.12))
	px(img, dx + 8, h - 13, Color("f4d35e"))
	# Windows with warm glow, cross bars, and flower box.
	var win_xs: Array = []
	if tiles_w >= 3:
		win_xs.append(w - 18)
	if tiles_w >= 4:
		win_xs.append(w - 36)
	for wx in win_xs:
		rect(img, wx - 1, wall_y + 7, 12, 14, trim)
		rect(img, wx, wall_y + 8, 10, 12, Color("ffd97a"))
		rect(img, wx, wall_y + 8, 10, 2, Color("fff2b8"))
		rect(img, wx + 4, wall_y + 8, 1, 12, trim)
		rect(img, wx, wall_y + 13, 10, 1, trim)
		rect(img, wx - 1, wall_y + 21, 12, 3, Color("7d5129"))
		for fx in [0, 3, 6, 9]:
			px(img, wx + fx, wall_y + 20, Color("ff6b8b") if fx % 6 == 0 else Color("ffd166"))
	save(img, name)


func tree() -> void:
	for v in 2:
		var img := newimg(34, 46)
		rect(img, 15, 30, 5, 14, Color("7b4f2a"))
		rect(img, 15, 30, 2, 14, Color("94643a"))
		var greens := [Color("2f8f46"), Color("3fae56"), Color("56c96a")]
		disc(img, 17, 22, 13, greens[0])
		disc(img, 14, 17, 10, greens[1])
		disc(img, 12, 13, 5, greens[2])
		disc(img, 22, 22, 6, greens[1])
		if v == 1:
			for a in [Vector2i(10, 20), Vector2i(21, 14), Vector2i(24, 25)]:
				px(img, a.x, a.y, Color("ff5d6c"))
				px(img, a.x + 1, a.y, Color("ff5d6c"))
		save(img, "tree_%d" % v)
	var dead := newimg(34, 46)
	rect(dead, 15, 14, 4, 30, Color("5a4a5e"))
	rect(dead, 15, 14, 1, 30, Color("75657a"))
	for b in [Vector2i(8, 12), Vector2i(19, 8), Vector2i(10, 20), Vector2i(20, 18)]:
		rect(dead, b.x, b.y, 8, 2, Color("5a4a5e"))
	save(dead, "tree_dead")


func fountain() -> void:
	var img := newimg(64, 56)
	disc(img, 32, 36, 26, Color("a6adbf"))
	disc(img, 32, 36, 22, Color("7c8398"))
	disc(img, 32, 34, 19, Color("4aa8f0"))
	disc(img, 30, 32, 9, Color("8fd0ff"))
	rect(img, 29, 12, 6, 22, Color("a6adbf"))
	rect(img, 29, 12, 2, 22, Color("cdd3e2"))
	disc(img, 32, 10, 5, Color("cdd3e2"))
	for s in [Vector2i(24, 8), Vector2i(40, 8), Vector2i(20, 14), Vector2i(44, 14)]:
		px(img, s.x, s.y, Color("d8f0ff"))
		px(img, s.x, s.y + 1, Color("8fd0ff"))
	save(img, "fountain")


func clocktower() -> void:
	var img := newimg(48, 130)
	rect(img, 6, 40, 36, 88, Color("b9b4c4"))
	for y in range(40, 128, 8):
		rect(img, 6, y, 36, 1, Color("8f8aa0"))
		for x in range(6 + ((y / 8) % 2) * 6, 42, 12):
			rect(img, x, y, 1, 8, Color("8f8aa0"))
	rect(img, 6, 40, 4, 88, Color("cdc8d8"))
	rect(img, 38, 40, 4, 88, Color("9a95aa"))
	rect(img, 14, 100, 20, 28, Color("5a3b2a"))                  # sealed door
	for y in range(104, 126, 6):
		rect(img, 14, y, 20, 1, Color("3a251a"))
	rect(img, 3, 36, 42, 6, Color("8f8aa0"))
	rect(img, 8, 14, 32, 26, Color("a39eb4"))
	disc(img, 24, 26, 10, Color("fff3d6"))
	disc(img, 24, 26, 8, Color("f4e4b8"))
	rect(img, 24, 19, 1, 8, Color("3b2a3f"))
	rect(img, 24, 26, 5, 1, Color("3b2a3f"))
	for y in 14:
		rect(img, 6 + int(y * 0.5) * 0 + (13 - y) / 2, y, 36 - ((13 - y) / 2) * 2, 1, Color("3d4f8f") if y % 4 < 2 else Color("34447d"))
	rect(img, 22, 0, 4, 4, Color("f4d35e"))
	save(img, "clocktower")


func props() -> void:
	# Gravestones.
	for v in 3:
		var g := newimg(14, 18)
		rect(g, 2, 6, 10, 11, Color("b9b4c4"))
		rect(g, 3, 3, 8, 3, Color("b9b4c4"))
		rect(g, 4, 2, 6, 1, Color("b9b4c4"))
		rect(g, 2, 6, 2, 11, Color("d6d2e0"))
		if v == 0:
			rect(g, 6, 5, 2, 7, Color("8f8aa0"))
			rect(g, 4, 7, 6, 2, Color("8f8aa0"))
		else:
			rect(g, 4, 8 + v, 6, 1, Color("8f8aa0"))
			rect(g, 4, 11 + v, 6, 1, Color("8f8aa0"))
		save(g, "grave_%d" % v)
	# Street lamp.
	var l := newimg(12, 40)
	rect(l, 5, 12, 2, 26, Color("4a4a5e"))
	rect(l, 3, 36, 6, 3, Color("4a4a5e"))
	rect(l, 2, 3, 8, 9, Color("4a4a5e"))
	rect(l, 3, 4, 6, 7, Color("ffd97a"))
	rect(l, 4, 5, 3, 3, Color("fff6d0"))
	rect(l, 3, 1, 6, 2, Color("4a4a5e"))
	save(l, "lamp")
	# Bush, crate, barrel, fence post, bench.
	var b := newimg(22, 16)
	disc(b, 11, 9, 7, Color("2f8f46"))
	disc(b, 7, 9, 5, Color("3fae56"))
	disc(b, 15, 9, 5, Color("3fae56"))
	px(b, 6, 6, Color("56c96a"))
	save(b, "bush")
	var c := newimg(16, 16)
	rect(c, 1, 3, 14, 12, Color("c48b52"))
	rect(c, 1, 3, 14, 2, Color("e0a86a"))
	rect(c, 1, 8, 14, 1, Color("7d5129"))
	rect(c, 7, 3, 2, 12, Color("7d5129"))
	save(c, "crate")
	var bar := newimg(14, 18)
	rect(bar, 2, 2, 10, 15, Color("9c6a3a"))
	rect(bar, 1, 5, 12, 1, Color("4a4a5e"))
	rect(bar, 1, 12, 12, 1, Color("4a4a5e"))
	rect(bar, 2, 2, 10, 2, Color("b88150"))
	save(bar, "barrel")
	var bench := newimg(26, 14)
	rect(bench, 1, 2, 24, 4, Color("b07a45"))
	rect(bench, 1, 7, 24, 3, Color("c48b52"))
	rect(bench, 2, 10, 3, 4, Color("7d5129"))
	rect(bench, 21, 10, 3, 4, Color("7d5129"))
	save(bench, "bench")
	# Stall with striped awning (market).
	var s := newimg(40, 36)
	for x in 40:
		rect(s, x, 2, 1, 10, Color("ff6b6b") if (x / 5) % 2 == 0 else Color("fff4e0"))
	rect(s, 1, 12, 38, 2, Color("b94a4a"))
	rect(s, 3, 14, 3, 20, Color("7d5129"))
	rect(s, 34, 14, 3, 20, Color("7d5129"))
	rect(s, 3, 24, 34, 4, Color("c48b52"))
	for fx in range(6, 34, 6):
		disc(s, fx, 22, 2, Color("ff8a3d") if fx % 12 == 0 else Color("7be06a"))
	save(s, "stall")
	# Boat at the pier.
	var bt := newimg(40, 18)
	rect(bt, 2, 8, 36, 8, Color("a8643a"))
	rect(bt, 4, 14, 32, 2, Color("7d4526"))
	rect(bt, 0, 6, 4, 4, Color("a8643a"))
	rect(bt, 36, 6, 4, 4, Color("a8643a"))
	rect(bt, 6, 8, 28, 2, Color("c98652"))
	save(bt, "boat")


func dumpster() -> void:
	var img := newimg(40, 28)
	rect(img, 2, 8, 36, 18, Color("3f7a52"))                     # green body
	rect(img, 2, 8, 36, 2, Color("5aa070"))
	for xx in range(6, 36, 7):
		rect(img, xx, 11, 1, 14, Color("2f5e3f"))                # ribs
	rect(img, 0, 5, 40, 4, Color("2f5e3f"))                      # lid, propped open
	rect(img, 0, 5, 40, 1, Color("4d8a62"))
	rect(img, 3, 25, 4, 3, Color("2a2a38"))                      # wheels
	rect(img, 33, 25, 4, 3, Color("2a2a38"))
	rect(img, 14, 14, 12, 7, Color("e8e0c0"))                    # a scrap of paper
	px(img, 18, 13, Color("c04040"))
	px(img, 28, 12, Color("c0b050"))
	save(img, "dumpster")


func dog_treat() -> void:
	var img := newimg(14, 10)
	rect(img, 2, 3, 10, 4, Color("c8884a"))                      # a bone-shaped biscuit
	disc(img, 2, 3, 2, Color("e0a868"))
	disc(img, 2, 7, 2, Color("e0a868"))
	disc(img, 12, 3, 2, Color("e0a868"))
	disc(img, 12, 7, 2, Color("e0a868"))
	rect(img, 3, 4, 8, 1, Color("e0a868"))
	save(img, "dog_treat")


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	house("house_a", Color("e8c9a0"), Color("c8503c"), Color("fff4e0"), Color("7b4f2a"), 4)
	house("house_b", Color("b6d4e8"), Color("4f6fb8"), Color("fff4e0"), Color("5a3b2a"), 3)
	house("house_c", Color("d9e8b0"), Color("8a5a9c"), Color("fff4e0"), Color("7b4f2a"), 4)
	house("house_d", Color("f0b8b0"), Color("5a8f5a"), Color("fff4e0"), Color("6a3b2a"), 3)
	house("house_e", Color("ead9a0"), Color("b8743c"), Color("fff4e0"), Color("5a3b2a"), 4)
	tree()
	dumpster()
	dog_treat()
	fountain()
	clocktower()
	props()
	print("objects done")
	quit()
