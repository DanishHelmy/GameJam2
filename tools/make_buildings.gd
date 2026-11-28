extends SceneTree
## New buildings from the latest sketch sheet (assets/houses.jpeg), drawn from scratch in the SAME style
## as the original cottages in make_objects.gd: shingled roof band, plank walls, warm windows, chimney.
##   police (tall, POLICE sign), clinic (CLINIC sign + cross), twins (two gables joined), mayor_big (tower).
## Run: godot --headless --path . --script res://tools/make_buildings.gd

const OUT := "res://assets/art/"
const OUTLINE := Color("3b2a3f")
const FONT := {
	"P": ["110", "101", "110", "100", "100"], "O": ["010", "101", "101", "101", "010"],
	"L": ["100", "100", "100", "100", "111"], "I": ["111", "010", "010", "010", "111"],
	"C": ["011", "100", "100", "100", "011"], "E": ["111", "100", "110", "100", "111"],
	"N": ["101", "111", "111", "111", "101"], "R": ["110", "101", "110", "101", "101"],
	"Y": ["101", "101", "010", "010", "010"], "A": ["010", "101", "111", "101", "101"],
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
	print(name, " ", img.get_width(), "x", img.get_height())


func shingles(img: Image, x: int, y: int, w: int, h: int, roof: Color) -> void:
	for yy in h:
		var row := roof.lightened(0.12) if yy < 2 else (roof if (yy / 4) % 2 == 0 else roof.darkened(0.12))
		rect(img, x, y + yy, w, 1, row)
	rect(img, x, y + h - 2, w, 2, roof.darkened(0.3))                # eave shadow


func plank_wall(img: Image, x: int, y: int, w: int, h: int, wall: Color) -> void:
	rect(img, x, y, w, h, wall)
	rect(img, x, y, w, 3, wall.darkened(0.25))
	rect(img, x, y + h - 3, w, 3, wall.darkened(0.2))
	for xx in range(x + 3, x + w - 1, 6):
		rect(img, xx, y + 3, 1, h - 6, wall.darkened(0.08))


func window(img: Image, x: int, y: int, w: int, h: int, trim: Color) -> void:
	rect(img, x - 1, y - 1, w + 2, h + 2, trim)
	rect(img, x, y, w, h, Color("ffd97a"))
	rect(img, x, y, w, 2, Color("fff2b8"))
	rect(img, x + w / 2, y, 1, h, trim)
	rect(img, x, y + h / 2, w, 1, trim)
	rect(img, x - 1, y + h + 1, w + 2, 2, Color("7d5129"))


func door(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	rect(img, x, y, w, h, col)
	rect(img, x, y, w, 2, col.lightened(0.2))
	rect(img, x + w / 2, y + 2, 1, h - 2, col.darkened(0.3))
	px(img, x + w - 3, y + h / 2, Color("f4d35e"))


func chimney(img: Image, x: int, y: int, h: int) -> void:
	rect(img, x, y, 6, h, Color("8d8d9c"))
	rect(img, x - 1, y, 8, 2, Color("a9a9ba"))


func shop_sign(img: Image, x: int, y: int, text: String, bg: Color, fg: Color) -> void:
	var w := text.length() * 4 + 3
	rect(img, x, y, w, 9, bg)
	rect(img, x, y, w, 1, bg.lightened(0.3))
	rect(img, x, y + 8, w, 1, bg.darkened(0.3))
	for i in text.length():
		var rows: Array = FONT[text[i]]
		for r in rows.size():
			var line: String = rows[r]
			for c in 3:
				if line[c] == "1":
					px(img, x + 2 + i * 4 + c, y + 2 + r, fg)


## Tall, narrow two-storey station: slate roof with a little lamp, a POLICE sign over the double door.
func police() -> Image:
	var w := 50
	var h := 82
	var img := newimg(w, h)
	shingles(img, 3, 4, w - 6, 20, Color("5a6a90"))
	rect(img, 22, 0, 6, 5, Color("e6cf5a"))                             # lamp on the roof
	rect(img, 23, 1, 4, 3, Color("fff3a0"))
	chimney(img, 36, 6, 14)
	plank_wall(img, 4, 20, w - 8, h - 22, Color("c9ccd8"))
	rect(img, 4, 20, w - 8, 3, Color("8d92a8"))
	for wx in [10, 32]:                                                # upper windows with balconies
		window(img, wx, 28, 9, 13, Color("fff4e0"))
		rect(img, wx - 2, 44, 13, 2, Color("6a6a7c"))
	shop_sign(img, 9, 52, "POLICE", Color("2f3f7a"), Color("fff4e0"))
	door(img, 12, 64, 10, 16, Color("5a3b2a"))
	door(img, 24, 64, 10, 16, Color("5a3b2a"))
	window(img, 38, 66, 7, 8, Color("fff4e0"))
	rect(img, 4, h - 4, w - 8, 3, Color("8d879c"))
	return img


## Low shop with a CLINIC sign and a red cross on the roof, a round-topped door and two big windows.
func clinic() -> Image:
	var w := 66
	var h := 66
	var img := newimg(w, h)
	shingles(img, 2, 14, w - 4, 16, Color("7aa59a"))
	rect(img, 29, 0, 8, 14, Color("fff4f0"))                            # cross on the roof
	rect(img, 31, 2, 4, 10, Color("d6403f"))
	rect(img, 27, 5, 12, 4, Color("d6403f"))
	plank_wall(img, 4, 28, w - 8, h - 30, Color("f2ece0"))
	shop_sign(img, 15, 32, "CLINIC", Color("d6403f"), Color("fff4f0"))
	window(img, 8, 46, 11, 12, Color("fff4e0"))
	window(img, 47, 46, 11, 12, Color("fff4e0"))
	door(img, 27, 44, 12, 20, Color("6aa0b8"))
	rect(img, 29, 46, 8, 4, Color("fff2b8"))
	rect(img, 4, h - 4, w - 8, 3, Color("8d879c"))
	return img


## Two steep gables joined by a low middle: one family, two front doors.
func twins() -> Image:
	var w := 82
	var h := 66
	var img := newimg(w, h)
	var roof := Color("b8743c")
	for gx in [2, 46]:
		for y in 22:                                                     # a triangular gable
			var half := int(y * 0.85) + 2
			rect(img, gx + 17 - half, y + 6, half * 2, 1, roof if (y / 4) % 2 == 0 else roof.darkened(0.12))
	shingles(img, 22, 26, 38, 8, Color("a8643a"))                         # low roof between them
	chimney(img, 38, 12, 14)
	rect(img, 2, 28, 34, h - 30, Color("e8c9a0"))
	rect(img, 46, 28, 34, h - 30, Color("e8c9a0"))
	plank_wall(img, 4, 34, w - 8, h - 36, Color("e8c9a0"))
	window(img, 8, 40, 10, 12, Color("fff4e0"))
	window(img, 62, 40, 10, 12, Color("fff4e0"))
	door(img, 22, 46, 11, 18, Color("7b4f2a"))
	door(img, 49, 46, 11, 18, Color("5a3b2a"))
	window(img, 36, 44, 7, 10, Color("fff4e0"))
	rect(img, 4, h - 4, w - 8, 3, Color("8d879c"))
	return img


## The mayor's house, upgraded: a peaked front gable and a little tower with a round window.
func mayor_big() -> Image:
	var w := 66
	var h := 78
	var img := newimg(w, h)
	var roof := Color("4f6fb8")
	for y in 24:                                                         # tall front gable
		var half := int(y * 0.7) + 2
		rect(img, 24 - half, y + 8, half * 2, 1, roof if (y / 4) % 2 == 0 else roof.darkened(0.12))
	rect(img, 44, 26, 16, 18, Color("ead9a0"))                            # tower body, sitting on the main roof
	for y in 12:                                                         # tower cap, resting right on the body
		var half := int(y * 0.7) + 1
		rect(img, 52 - half, y + 14, half * 2, 1, roof.lightened(0.1) if (y / 4) % 2 == 0 else roof)
	rect(img, 49, 31, 6, 6, Color("fff2b8"))                              # tower window
	rect(img, 51, 31, 1, 6, Color("3b2a3f"))
	shingles(img, 3, 30, w - 6, 14, roof)
	chimney(img, 8, 20, 14)
	plank_wall(img, 4, 42, w - 8, h - 44, Color("f0e2b8"))
	window(img, 9, 50, 10, 13, Color("fff4e0"))
	window(img, 46, 50, 10, 13, Color("fff4e0"))
	door(img, 25, 52, 14, 24, Color("7b4f2a"))
	rect(img, 27, 54, 10, 5, Color("fff2b8"))                            # fanlight
	rect(img, 4, h - 4, w - 8, 3, Color("8d879c"))
	return img


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	save(police(), "bld_police")
	save(clinic(), "bld_clinic")
	save(twins(), "bld_twins")
	save(mayor_big(), "bld_mayor")
	quit()
