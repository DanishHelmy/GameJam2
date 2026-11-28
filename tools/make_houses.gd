extends SceneTree
## Pixel houses in the style of assets/artsyle.jpg: roof-dominant 3/4 view, a light ridge strip down the
## middle, tiled roof planes (left darker, right lighter), a small facade with a gable at the bottom,
## muted palette and a thin plum outline. Building identities follow assets/houses.jpeg.
## Run: godot --headless --path . --script res://tools/make_houses.gd

const OUT := "res://assets/art/"
const LINE := Color("3d2a42")
const GLASS := Color("62b8de")
const GLASS_HI := Color("cdeefa")
const CREAM := Color("f4ead2")
const DOOR := Color("6a3f2e")
const BRICK := Color("a45f4c")
const FONT := {
	"B": ["110", "101", "110", "101", "110"], "A": ["010", "101", "111", "101", "101"],
	"K": ["101", "101", "110", "101", "101"], "E": ["111", "100", "110", "100", "111"],
	"R": ["110", "101", "110", "101", "101"], "Y": ["101", "101", "010", "010", "010"],
}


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


func ln(img: Image, x0: float, y0: float, x1: float, y1: float, c: Color) -> void:
	var n := int(maxf(absf(x1 - x0), absf(y1 - y0)))
	for i in n + 1:
		var t := float(i) / maxf(1.0, float(n))
		px(img, int(round(lerpf(x0, x1, t))), int(round(lerpf(y0, y1, t))), c)


func poly_mask(w: int, h: int, pts: Array) -> PackedByteArray:
	var m := PackedByteArray()
	m.resize(w * h)
	for y in h:
		var yc := y + 0.5
		var xs: Array = []
		for i in pts.size():
			var p: Vector2 = pts[i]
			var q: Vector2 = pts[(i + 1) % pts.size()]
			if (p.y <= yc and q.y > yc) or (q.y <= yc and p.y > yc):
				xs.append(p.x + (yc - p.y) * (q.x - p.x) / (q.y - p.y))
		xs.sort()
		for k in range(0, xs.size() - 1, 2):
			for x in range(int(ceil(xs[k] - 0.5)), int(floor(xs[k + 1] - 0.5)) + 1):
				if x >= 0 and x < w:
					m[y * w + x] = 1
	return m


## Roof tile texture: darker row lines, staggered ticks and a few light specks.
func tile(base: Color, x: int, y: int) -> Color:
	var row := y / 4
	if y % 4 == 3:
		return base.darkened(0.28)
	if (x + (row % 2) * 3) % 6 == 0:
		return base.darkened(0.14)
	if (x * 7 + y * 5) % 13 == 0:
		return base.lightened(0.10)
	return base


## The big roof seen from the front-above: two tiled planes, a ridge strip, V-shaped lower edge.
func roof_gable(img: Image, W: int, er: int, gh: int, a: int, rs: int, left: Color, right: Color, ridge: Color) -> void:
	var w := img.get_width()
	var m := poly_mask(w, img.get_height(), [Vector2(a, 0), Vector2(W - a, 0), Vector2(W, er), Vector2(W / 2.0, er - gh), Vector2(0, er)])
	for y in er + 1:
		for x in W:
			if m[y * w + x] == 1:
				var d := absf(x + 0.5 - W / 2.0)
				var c: Color
				if d <= rs / 2.0:
					c = ridge if y % 3 != 2 else ridge.darkened(0.18)
				elif x < W / 2:
					c = tile(left, x, y)
				else:
					c = tile(right, x, y)
				px(img, x, y, c)
	ln(img, 0, er, W / 2.0, er - gh, left.darkened(0.45))           # shaded lower edge of each plane
	ln(img, W, er, W / 2.0, er - gh, right.darkened(0.45))


func facade(img: Image, W: int, H: int, er: int, gh: int, ov: int, wall: Color, gable: Color, trim: Color) -> void:
	var w := img.get_width()
	var body := poly_mask(w, img.get_height(), [Vector2(ov, er), Vector2(W / 2.0, er - gh), Vector2(W - ov, er), Vector2(W - ov, H), Vector2(ov, H)])
	for y in H:
		for x in W:
			if body[y * w + x] == 1:
				var c := wall if y >= er else gable
				if (x + y) % 9 == 0:
					c = c.darkened(0.05)
				px(img, x, y, c)
	rect(img, ov, er, W - 2 * ov, 1, trim)
	rect(img, ov, H - 3, W - 2 * ov, 3, Color("8d8296"))
	rect(img, ov, H - 3, W - 2 * ov, 1, Color("a99fb0"))


func win(img: Image, x: int, y: int, w: int, h: int) -> void:
	rect(img, x, y, w, h, CREAM)
	rect(img, x + 1, y + 1, w - 2, h - 2, GLASS)
	rect(img, x + 1, y + 1, w - 2, 1, GLASS_HI)
	rect(img, x + w / 2, y + 1, 1, h - 2, CREAM)
	rect(img, x - 1, y + h, w + 2, 1, CREAM.darkened(0.3))


func door(img: Image, x: int, y: int, w: int, h: int, col: Color, glass: bool = false) -> void:
	rect(img, x, y, w, h, col.darkened(0.5))
	rect(img, x + 1, y + 1, w - 2, h - 1, col)
	px(img, x + w - 3, y + h / 2, Color("f4d35e"))
	if glass:
		rect(img, x + 2, y + 2, w - 4, 4, GLASS)


func chimney(img: Image, x: int, y: int, w: int, h: int) -> void:
	rect(img, x - 1, y - 1, w + 2, h + 1, LINE)
	rect(img, x, y, w, h, BRICK)
	for yy in range(y + 3, y + h, 3):
		rect(img, x, yy, w, 1, BRICK.darkened(0.25))
	rect(img, x, y, w, 2, Color("c9a79a"))


func smoke(img: Image, x: int, y: int) -> void:
	var c := Color("e6e2ee")
	disc(img, x, y, 2, c)
	disc(img, x + 2, y - 4, 2, c)
	disc(img, x, y - 8, 3, c)


func letters(img: Image, text: String, x: int, y: int, col: Color) -> void:
	for i in text.length():
		var rows: Array = FONT[text[i]]
		for r in rows.size():
			var s: String = rows[r]
			for c in 3:
				if s[c] == "1":
					px(img, x + i * 4 + c, y + r, col)


## Thin plum outline around the whole silhouette.
func outline(img: Image) -> Image:
	var w := img.get_width() + 2
	var h := img.get_height() + 2
	var out := newimg(w, h)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				out.set_pixel(x + 1, y + 1, c)
	for y in h:
		for x in w:
			if out.get_pixel(x, y).a == 0.0:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < w and ny < h and out.get_pixel(nx, ny).a > 0.0 and out.get_pixel(nx, ny) != LINE:
						out.set_pixel(x, y, LINE)
						break
	return out


func save(img: Image, name: String) -> void:
	var o := outline(img)
	o.save_png(OUT + name + ".png")
	print(name, " ", o.get_width(), "x", o.get_height())


# ------------------------------------------------------------------ buildings

func bakery() -> Image:
	var W := 56
	var H := 60
	var er := 32
	var img := newimg(W, H)
	roof_gable(img, W, er, 12, 20, 6, Color("c24a38"), Color("ea8a40"), Color("ecd9b4"))
	facade(img, W, H, er, 12, 3, CREAM, Color("e9d3ac"), Color("c9a878"))
	rect(img, 13, 34, 30, 9, Color("fff1d6"))                         # BAKERY sign
	rect(img, 13, 34, 30, 1, Color("a86a4a"))
	rect(img, 13, 42, 30, 1, Color("a86a4a"))
	letters(img, "BAKERY", 16, 36, Color("a83a3a"))
	for x in range(4, 52):                                            # striped awning with scalloped edge
		rect(img, x, 43, 1, 4, Color("d6503f") if (x / 4) % 2 == 0 else CREAM)
		rect(img, x, 47, 1, 1 if x % 4 < 2 else 2, Color("d6503f") if (x / 4) % 2 == 0 else CREAM)
	rect(img, 7, 49, 23, 7, CREAM)                                    # shop window with loaves
	rect(img, 8, 50, 21, 5, GLASS)
	rect(img, 8, 50, 21, 1, GLASS_HI)
	rect(img, 15, 50, 1, 5, CREAM)
	rect(img, 22, 50, 1, 5, CREAM)
	for lx in [10, 12, 18, 20, 25, 27]:
		px(img, lx, 54, Color("e0a050"))
	door(img, 35, 47, 10, 10, DOOR, true)
	return img


func mayor() -> Image:
	var W := 56
	var H := 66
	var er := 34
	var img := newimg(W, H)
	roof_gable(img, W, er, 14, 20, 6, Color("46639f"), Color("6f95d6"), Color("d8e0ee"))
	chimney(img, 38, 4, 6, 11)
	facade(img, W, H, er, 14, 3, Color("f0e2b8"), Color("dccb9a"), Color("c7b27c"))
	disc(img, 28, er - 6, 4, CREAM)                                   # round gable window
	disc(img, 28, er - 6, 3, GLASS)
	px(img, 27, er - 7, GLASS_HI)
	rect(img, 28, er - 9, 1, 7, CREAM)
	rect(img, 25, er - 6, 7, 1, CREAM)
	win(img, 8, er + 6, 7, 9)
	win(img, 41, er + 6, 7, 9)
	var porch := poly_mask(W, H, [Vector2(28, er + 3), Vector2(41, er + 12), Vector2(15, er + 12)])   # porch gable
	for y in H:
		for x in W:
			if porch[y * W + x] == 1:
				px(img, x, y, tile(Color("5a78b8") if x < 28 else Color("86abe4"), x, y))
	rect(img, 17, er + 12, 22, H - er - 15, Color("e0d8c6"))
	rect(img, 17, er + 12, 22, 1, Color("c7b27c"))
	rect(img, 17, er + 12, 2, H - er - 15, Color("a99fb0"))
	rect(img, 37, er + 12, 2, H - er - 15, Color("a99fb0"))
	door(img, 24, er + 16, 8, H - er - 19, Color("7b4f3a"), true)
	rect(img, 22, H - 3, 12, 2, Color("c9c3d6"))
	return img


func tailor() -> Image:
	var W := 44
	var H := 58
	var er := 32
	var img := newimg(W, H)
	roof_gable(img, W, er, 12, 16, 5, Color("7a4f92"), Color("a878c0"), Color("e0d0e8"))
	chimney(img, 10, 2, 5, 10)
	facade(img, W, H, er, 12, 2, Color("f2c8d8"), Color("e2adc2"), Color("c98ca6"))
	win(img, 19, er - 8, 6, 6)                                        # dormer-style gable window
	rect(img, 18, er - 2, 8, 2, Color("8a5a3a"))                      # flower box
	for fx in [19, 21, 23, 25]:
		px(img, fx, er - 3, Color("ff7f9f") if fx % 4 == 1 else Color("ffd166"))
	win(img, 6, er + 7, 8, 9)
	door(img, 28, er + 6, 9, 18, Color("7d4f6a"), true)
	return img


func blacksmith() -> Image:
	var W := 76
	var H := 50
	var er := 22
	var img := newimg(W, H)
	var m := poly_mask(W, H, [Vector2(8, 0), Vector2(W - 8, 0), Vector2(W, er), Vector2(0, er)])   # wide hip roof
	for y in er + 1:
		for x in W:
			if m[y * W + x] == 1:
				px(img, x, y, tile(Color("5f5478") if y > 3 else Color("8478a0"), x, y))
	rect(img, 8, 0, W - 16, 3, Color("a89cc0"))
	chimney(img, 58, 2, 7, 12)
	rect(img, 2, er, W - 4, H - er, Color("cfc3b4"))                  # stone facade
	for yy in range(er, H - 3, 4):
		rect(img, 2, yy, W - 4, 1, Color("b3a794"))
	rect(img, 2, H - 3, W - 4, 3, Color("8d8296"))
	rect(img, 2, er, W - 4, 2, Color("8a6a5a"))
	var dormer := poly_mask(W, H, [Vector2(38, 5), Vector2(49, er - 1), Vector2(27, er - 1)])        # central dormer
	for y in H:
		for x in W:
			if dormer[y * W + x] == 1:
				px(img, x, y, CREAM)
	disc(img, 38, 15, 3, GLASS)
	px(img, 37, 14, GLASS_HI)
	win(img, 8, er + 6, 9, 10)
	win(img, 59, er + 6, 9, 10)
	rect(img, 29, er + 4, 18, H - er - 7, Color("5a3a2a"))            # forge doors with a warm glow
	rect(img, 30, er + 5, 8, H - er - 8, Color("7b4f3a"))
	rect(img, 39, er + 5, 7, H - er - 8, Color("7b4f3a"))
	rect(img, 34, er + 14, 10, 3, Color("ff9a3c"))
	rect(img, 62, H - 9, 8, 3, Color("6a6a7c"))                       # anvil
	rect(img, 64, H - 6, 4, 3, Color("55556a"))
	var big := newimg(W, H + 12)
	big.blit_rect(img, Rect2i(0, 0, W, H), Vector2i(0, 12))
	smoke(big, 61, 8)
	return big


func home(left: Color, right: Color, wall: Color, gable: Color) -> Image:
	var W := 40
	var H := 56
	var er := 32
	var img := newimg(W, H)
	roof_gable(img, W, er, 11, 14, 5, left, right, Color("ebe0c8"))
	chimney(img, 28, 4, 5, 11)
	facade(img, W, H, er, 11, 2, wall, gable, gable.darkened(0.2))
	win(img, 17, er - 7, 5, 5)
	win(img, 6, er + 6, 7, 8)
	door(img, 26, er + 6, 8, H - er - 9, Color("7d4a35"))
	return img


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	save(blacksmith(), "home_blacksmith")
	save(mayor(), "home_mayor")
	save(bakery(), "home_bakery")
	save(tailor(), "home_tailor")
	save(home(Color("b8443a"), Color("e07a48"), Color("f2e4c8"), Color("e6d0a8")), "home_a")
	var b := home(Color("46639f"), Color("6f95d6"), Color("eef0f2"), Color("d6dde6"))
	b.flip_x()
	save(b, "home_b")
	save(home(Color("4a8a5a"), Color("7cb868"), Color("f0e8cc"), Color("e0d4aa")), "home_c")
	quit()
