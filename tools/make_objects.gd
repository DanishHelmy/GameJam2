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


## A bushy tree: a wide, lumpy canopy built from many overlapping leaf clumps (dark underneath, light on top), on a short trunk.
func tree() -> void:
	for v in 2:
		var img := newimg(44, 50)
		rect(img, 19, 34, 6, 15, Color("7b4f2a"))                 # trunk
		rect(img, 19, 34, 2, 15, Color("94643a"))
		rect(img, 16, 46, 12, 3, Color("7b4f2a"))                 # trunk flare
		var dark := Color("1f7a3a")
		var mid := Color("2f8f46")
		var light := Color("3fae56")
		var bright := Color("5fd070")
		var clumps := [Vector2i(22, 26), Vector2i(12, 28), Vector2i(32, 28), Vector2i(16, 20), Vector2i(28, 20), Vector2i(22, 14), Vector2i(9, 22), Vector2i(35, 22), Vector2i(22, 22)]
		var radii := [11, 8, 8, 9, 9, 9, 6, 6, 9]
		for i in clumps.size():                                    # shadowed base layer
			disc(img, clumps[i].x, clumps[i].y + 2, radii[i], dark)
		for i in clumps.size():                                    # main body
			disc(img, clumps[i].x, clumps[i].y, radii[i], mid)
		for i in clumps.size():                                    # sunlit tops, offset up and left
			if i != 8:
				disc(img, clumps[i].x - 2, clumps[i].y - 3, maxi(radii[i] - 4, 3), light)
		for h in [Vector2i(17, 15), Vector2i(26, 12), Vector2i(12, 22), Vector2i(31, 20)]:
			disc(img, h.x, h.y, 2, bright)
		for l in [Vector2i(14, 30), Vector2i(24, 31), Vector2i(31, 31), Vector2i(20, 24), Vector2i(27, 25)]:
			rect(img, l.x, l.y, 4, 1, dark)                          # leaf-cluster shadow lines
		if v == 1:                                                  # the blossom variant
			for a in [Vector2i(12, 20), Vector2i(26, 13), Vector2i(31, 25), Vector2i(19, 28), Vector2i(22, 19), Vector2i(8, 26)]:
				rect(img, a.x, a.y, 2, 2, Color("ff5d6c"))
				px(img, a.x, a.y, Color("ffc0c8"))
		save(img, "tree_%d" % v)
	var dead := newimg(34, 46)
	rect(dead, 15, 14, 4, 30, Color("5a4a5e"))
	rect(dead, 15, 14, 1, 30, Color("75657a"))
	for b in [Vector2i(8, 12), Vector2i(19, 8), Vector2i(10, 20), Vector2i(20, 18)]:
		rect(dead, b.x, b.y, 8, 2, Color("5a4a5e"))
	save(dead, "tree_dead")


func ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, c: Color) -> void:
	for y in range(cy - ry, cy + ry + 1):
		for x in range(cx - rx, cx + rx + 1):
			var dx := float(x - cx) / float(rx)
			var dy := float(y - cy) / float(ry)
			if dx * dx + dy * dy <= 1.0:
				px(img, x, y, c)


## Round three-tier fountain, seen from a slight angle: wide stone basin, a pedestal, a small upper bowl and a jet of water.
func fountain() -> void:
	var img := newimg(32, 40)
	var stone := Color("b4bccb")
	var stone_dark := Color("7c8398")
	var water := Color("4aa8f0")
	var foam := Color("bfe6ff")
	ellipse(img, 16, 30, 16, 9, stone_dark)           # front wall of the basin
	ellipse(img, 16, 27, 16, 9, stone)                # rim
	ellipse(img, 16, 27, 13, 7, stone_dark)           # inner lip
	ellipse(img, 16, 28, 12, 6, water)                # water
	ellipse(img, 12, 29, 4, 2, Color("8fd0ff"))       # ripples
	ellipse(img, 21, 27, 3, 1, Color("8fd0ff"))
	rect(img, 14, 14, 4, 13, stone)                   # pedestal
	rect(img, 14, 14, 1, 13, Color("e2e7f0"))
	rect(img, 17, 14, 1, 13, stone_dark)
	ellipse(img, 16, 16, 8, 4, stone_dark)            # upper bowl: wall, rim, water
	ellipse(img, 16, 15, 8, 4, stone)
	ellipse(img, 16, 15, 6, 3, water)
	rect(img, 15, 5, 2, 10, foam)                     # the jet
	ellipse(img, 16, 4, 2, 2, foam)
	for d in [Vector2i(12, 6), Vector2i(20, 6), Vector2i(10, 10), Vector2i(22, 10), Vector2i(13, 3), Vector2i(19, 3)]:
		px(img, d.x, d.y, foam)                       # spray
		px(img, d.x, d.y + 1, Color("8fd0ff"))
	save(img, "fountain_round")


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
	# Old-fashioned gas lamp: green cast-iron post on a stepped base, glass lantern with a pointed cap and finial.
	var iron := Color("2f5a4c")
	var iron_hi := Color("4a8a72")
	var l := newimg(16, 46)
	rect(l, 4, 42, 8, 3, iron)                        # stepped base
	rect(l, 5, 39, 6, 3, iron_hi)
	rect(l, 7, 14, 2, 25, iron)                       # post
	rect(l, 7, 14, 1, 25, iron_hi)
	rect(l, 6, 30, 4, 2, iron_hi)                     # collar rings on the post
	rect(l, 6, 20, 4, 2, iron_hi)
	rect(l, 4, 12, 8, 2, iron)                        # lantern floor
	rect(l, 4, 3, 1, 9, iron)                         # lantern frame, left
	rect(l, 11, 3, 1, 9, iron)                        # lantern frame, right
	rect(l, 5, 3, 6, 9, Color("ffd97a"))              # glass
	rect(l, 6, 5, 4, 4, Color("fff6d0"))              # bright flame
	rect(l, 3, 2, 10, 1, iron)                        # cap brim
	rect(l, 5, 1, 6, 1, iron)
	rect(l, 7, 0, 2, 1, iron_hi)                      # finial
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
	# Boat at the pier.
	var bt := newimg(40, 18)
	rect(bt, 2, 8, 36, 8, Color("a8643a"))
	rect(bt, 4, 14, 32, 2, Color("7d4526"))
	rect(bt, 0, 6, 4, 4, Color("a8643a"))
	rect(bt, 36, 6, 4, 4, Color("a8643a"))
	rect(bt, 6, 8, 28, 2, Color("c98652"))
	save(bt, "boat")
	# Lullaby moss garden patch: deep glowing purple-teal moss with pale spores
	var mg := newimg(36, 26)
	ellipse(mg, 18, 14, 16, 9, Color("204448"))
	ellipse(mg, 18, 13, 14, 7, Color("3b6b66"))
	ellipse(mg, 18, 11, 11, 5, Color("5d9486"))
	for fx in [8, 14, 20, 26, 12, 22]:
		disc(mg, fx, 10 + (fx % 4), 2, Color("b288e0"))
		px(mg, fx, 9 + (fx % 4), Color("f0e2ff"))
	save(mg, "moss_garden")


## A filled rectangle with rounded corners (radius r pixels).
func rrect(img: Image, x: int, y: int, w: int, h: int, r: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			var cx := clampi(xx, x + r, x + w - 1 - r)
			var cy := clampi(yy, y + r, y + h - 1 - r)
			if (xx - cx) * (xx - cx) + (yy - cy) * (yy - cy) <= r * r + r:
				px(img, xx, yy, c)


func dumpster() -> void:
	var img := newimg(40, 28)
	rrect(img, 2, 8, 36, 18, 4, Color("3f7a52"))                 # green body, rounded corners
	rrect(img, 3, 9, 34, 3, 1, Color("5aa070"))                  # lit top edge
	for xx in range(7, 35, 7):
		rect(img, xx, 12, 1, 12, Color("2f5e3f"))                # ribs
	rrect(img, 0, 4, 40, 5, 2, Color("2f5e3f"))                  # lid, propped open, rounded ends
	rrect(img, 1, 4, 38, 2, 1, Color("4d8a62"))
	disc(img, 6, 26, 2, Color("2a2a38"))                         # round wheels
	disc(img, 34, 26, 2, Color("2a2a38"))
	rrect(img, 14, 14, 12, 7, 2, Color("e8e0c0"))                # a scrap of paper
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
