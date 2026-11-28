extends SceneTree
## Generates original 16x16 pixel-art ground tiles into res://assets/art/.
## Run: godot --headless --path . --script res://tools/make_tiles.gd

const OUT := "res://assets/art/"

var rng := RandomNumberGenerator.new()


func px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


func rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			px(img, xx, yy, c)


func base(c: Color) -> Image:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return img


func speckle(img: Image, c: Color, n: int) -> void:
	for i in n:
		px(img, rng.randi() % 16, rng.randi() % 16, c)


func save(img: Image, name: String) -> void:
	img.save_png(OUT + name + ".png")


func _init() -> void:
	rng.seed = 1234
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))

	# Bright grass: two plain variants, then three flower variants (pink, yellow, white and violet).
	var flower_sets := {
		2: [Color("ff8fa3"), Color("ff6b8a")],
		3: [Color("ffe066"), Color("ffc94a")],
		4: [Color("ffffff"), Color("c9a6ff")],
	}
	for v in 5:
		var g := base(Color("5cb85c"))
		speckle(g, Color("6fcf6a"), 26)
		speckle(g, Color("4aa04e"), 18)
		for i in 3:
			var x := rng.randi() % 14
			var y := rng.randi() % 14
			px(g, x, y + 1, Color("3e8e45"))
			px(g, x, y, Color("86e07c"))
		if v >= 2:
			var cols: Array = flower_sets[v]
			for f in [Vector2i(3 + rng.randi() % 3, 3 + rng.randi() % 3), Vector2i(10 + rng.randi() % 3, 4 + rng.randi() % 3), Vector2i(5 + rng.randi() % 3, 10 + rng.randi() % 3), Vector2i(12 + rng.randi() % 2, 11 + rng.randi() % 3)]:
				var petal: Color = cols[rng.randi() % cols.size()]
				px(g, f.x, f.y, Color("fff4c2"))                  # centre
				px(g, f.x - 1, f.y, petal)
				px(g, f.x + 1, f.y, petal)
				px(g, f.x, f.y - 1, petal)
				px(g, f.x, f.y + 1, petal)
				px(g, f.x, f.y + 2, Color("3e8e45"))              # a tiny stem
		save(g, "grass_%d" % v)

	# Dirt path.
	for v in 2:
		var d := base(Color("d9b27c"))
		speckle(d, Color("e8c795"), 22)
		speckle(d, Color("c29a62"), 20)
		for i in 3:
			var x := rng.randi() % 14
			var y := rng.randi() % 14
			rect(d, x, y, 2, 1, Color("a9824e"))
		save(d, "path_%d" % v)

	# Cobblestones (square plaza).
	var c := base(Color("8f98a8"))
	for row in 4:
		var off := 4 if row % 2 == 1 else 0
		for col in 4:
			var x := (col * 8 + off) % 16
			rect(c, x, row * 4, 7, 3, Color("b4bccb") if (row + col) % 2 == 0 else Color("a3acbc"))
			rect(c, x, row * 4, 7, 1, Color("cdd4e0"))
	save(c, "cobble")

	# Graveyard ground: muted, dim grass.
	var m := base(Color("5d8f6a"))
	speckle(m, Color("6fa07c"), 22)
	speckle(m, Color("4b7a58"), 20)
	save(m, "grave_ground")

	# Water, two frames for a slow shimmer.
	for f in 2:
		var w := base(Color("3a8fd9"))
		speckle(w, Color("4fa6ee"), 16)
		for i in 3:
			var x := (rng.randi() % 10) + f * 2
			var y := rng.randi() % 14
			rect(w, x, y, 3, 1, Color("a9dcff"))
		save(w, "water_%d" % f)

	# Pier planks.
	var p := base(Color("b07a45"))
	for y in [0, 4, 8, 12]:
		rect(p, 0, y, 16, 1, Color("7d5129"))
	for y in 4:
		rect(p, 0, y * 4 + 1, 16, 3, Color("c48b52") if y % 2 == 0 else Color("b8814a"))
		px(p, 3 + y * 3, y * 4 + 2, Color("7d5129"))
	save(p, "planks")

	# Beach / shore sand where grass meets water.
	var s := base(Color("f0dca0"))
	speckle(s, Color("fff0c2"), 16)
	speckle(s, Color("d9c284"), 14)
	save(s, "sand")

	# Cobblestone road (darker and more irregular than the plaza), like the roads in the layout picture.
	for v in 2:
		var r := base(Color("5d6272"))
		var y := 0
		while y < 16:
			var rh := 4 + (rng.randi() % 2)
			var x := -(rng.randi() % 4)
			while x < 16:
				var rw := 5 + (rng.randi() % 3)
				var top := Color("8b91a3") if (rng.randi() % 3) != 0 else Color("7d8396")
				rect(r, x + 1, y + 1, rw - 1, rh - 1, top)
				rect(r, x + 1, y + 1, rw - 1, 1, Color("a4aabb"))        # lit top edge of each stone
				x += rw
			y += rh
		speckle(r, Color("4a4e5c"), 10)
		save(r, "road_%d" % v)

	# Dirt patch (worn earth in front of buildings, like the brown patches in the picture).
	for v in 2:
		var d := base(Color("7a5c3e"))
		speckle(d, Color("8d6d4a"), 26)
		speckle(d, Color("674c33"), 22)
		for i in 3:
			rect(d, rng.randi() % 13, rng.randi() % 15, 3, 1, Color("5a412a"))
		save(d, "dirt_%d" % v)

	print("tiles done")
	quit()
