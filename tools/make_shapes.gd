extends SceneTree
## Hand-drawn-style shape characters, REDRAWN as clean pixel art (not traced from the sheet). They follow the
## artist's designs in assets/Characters.jpeg: star constable with a whistle, donut baker with a chef hat and
## rolling pin, dark triangle blacksmith (eyepatch, beard, hammer), pink wool tailor with scissors, fish
## fisherman with a rod, the two playing-card twins, dollar-bill mayor, red-book investigator with a magnifier,
## plus a capsule doctor (not on the sheet).
## 44 x 40 px each, feet on the bottom edge, drawn 2x in game. Output: assets/art/shape_<name>.png
## (The old traced-from-the-sheet version is tools/make_shapes_cutout.gd -> cut_<name>.png.)
## Run: godot --headless --path . --script res://tools/make_shapes.gd

const OUT := "res://assets/art/"
const INK := Color("1d1424")
const W := 44
const H := 40
const SKIN := Color("f6c9a2")
const BLUSH := Color("f29a8a")
const HEART := ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
const SPADE := ["0001000", "0011100", "0111110", "1111111", "1111111", "0001000", "0011100"]
const TWO := ["111", "001", "111", "100", "111"]
const DOLLAR := ["011", "100", "111", "001", "110"]


# ------------------------------------------------------------------ drawing helpers

func newimg() -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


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


func line(img: Image, x0: float, y0: float, x1: float, y1: float, c: Color, t: int = 1) -> void:
	var n := int(maxf(absf(x1 - x0), absf(y1 - y0)))
	for i in n + 1:
		var k := float(i) / maxf(1.0, float(n))
		var x := int(round(lerpf(x0, x1, k)))
		var y := int(round(lerpf(y0, y1, k)))
		rect(img, x - (t - 1) / 2, y - (t - 1) / 2, t, t, c)


func poly(img: Image, pts: Array, c: Color) -> void:
	for y in img.get_height():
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
				px(img, x, y, c)


func pattern(img: Image, x: int, y: int, rows: Array, c: Color, flip: bool = false) -> void:
	for r in rows.size():
		var s: String = rows[(rows.size() - 1 - r) if flip else r]
		for i in s.length():
			if s[i] == "1":
				px(img, x + i, y + r, c)


## A stick limb ending in a round hand or foot, like the artist's drawings.
var walk := 0            # 0..3 walk phase used by limb(); 0 = standing still, drawn exactly as before
var walk_on := false     # true while building the walk-cycle frames

## A stick limb ending in a round hand or foot. While building walk frames, legs step (alternating forward /
## lifted) and arms swing opposite to the legs. Which limb it is comes from where it starts: hips are low (y >= 28).
func limb(img: Image, x0: float, y0: float, x1: float, y1: float) -> void:
	if walk_on:
		var is_leg := y0 >= 28.0
		var left := x0 < 22.0                       # the character's left side on screen
		# phase 1 = left leg forward, phase 3 = right leg forward, phases 0 and 2 = passing (feet together)
		var fwd := 0.0
		if walk == 1: fwd = 1.0
		elif walk == 3: fwd = -1.0
		var side := -1.0 if left else 1.0
		if is_leg:
			var lift := 5.0 if ((walk == 1 and left) or (walk == 3 and not left)) else 0.0
			x1 += fwd * side * -5.0                # a long stride
			y1 -= lift                             # the stepping foot comes well off the ground
		else:
			x1 += fwd * side * 5.0                 # arms swing the opposite way to the legs, wide
			y1 += fwd * side * -4.0
	line(img, x0, y0, x1, y1, INK, 2)
	rect(img, int(x1) - 1, int(y1) - 1, 3, 3, INK)


## Round face with an expression. expr: happy angry wink closed squint calm grin
var force_expr := ""            # when set, every face is drawn with this expression (used for the worried set)


func face(img: Image, cx: int, cy: int, expr: String, skin: Color = SKIN) -> void:
	if force_expr != "":
		expr = force_expr
	ell(img, cx, cy, 8.0, 7.0, INK)
	ell(img, cx, cy, 7.0, 6.0, skin)
	px(img, cx - 5, cy + 2, BLUSH)
	px(img, cx + 5, cy + 2, BLUSH)
	var l := cx - 3
	var r := cx + 3
	match expr:
		"happy", "grin":
			rect(img, l, cy - 1, 1, 2, INK)
			rect(img, r, cy - 1, 1, 2, INK)
			px(img, cx - 2, cy + 3, INK)
			rect(img, cx - 1, cy + 4, 3, 1, INK)
			px(img, cx + 2, cy + 3, INK)
		"angry":
			rect(img, l, cy, 1, 2, INK)
			rect(img, r, cy, 1, 2, INK)
			line(img, l - 2, cy - 3, l + 1, cy - 1, INK, 1)                  # brows slanting down toward the nose
			line(img, r + 2, cy - 3, r - 1, cy - 1, INK, 1)
			px(img, cx - 2, cy + 4, INK)
			rect(img, cx - 1, cy + 3, 3, 1, INK)
			px(img, cx + 2, cy + 4, INK)
		"wink":
			rect(img, l, cy - 1, 1, 2, INK)
			px(img, r - 1, cy, INK)
			px(img, r, cy - 1, INK)
			px(img, r + 1, cy, INK)
			px(img, cx - 2, cy + 3, INK)
			rect(img, cx - 1, cy + 4, 3, 1, INK)
			px(img, cx + 2, cy + 3, INK)
		"closed":
			for ex in [l, r]:
				px(img, ex - 1, cy, INK)
				px(img, ex, cy - 1, INK)
				px(img, ex + 1, cy, INK)
			px(img, cx - 2, cy + 3, INK)
			rect(img, cx - 1, cy + 4, 3, 1, INK)
			px(img, cx + 2, cy + 3, INK)
		"squint":
			rect(img, l - 1, cy, 3, 1, INK)
			rect(img, r - 1, cy, 3, 1, INK)
			px(img, cx - 3, cy + 3, INK)
			rect(img, cx - 2, cy + 4, 5, 1, INK)
			px(img, cx + 3, cy + 3, INK)
		"calm":
			rect(img, l, cy - 1, 1, 2, INK)
			rect(img, r, cy - 1, 1, 2, INK)
			px(img, cx - 1, cy + 3, INK)
			px(img, cx, cy + 4, INK)
			px(img, cx + 1, cy + 3, INK)
		"worried":
			rect(img, l, cy - 1, 2, 3, INK)                                   # wide, round eyes
			rect(img, r - 1, cy - 1, 2, 3, INK)
			px(img, l, cy - 1, Color.WHITE)
			px(img, r - 1, cy - 1, Color.WHITE)
			line(img, l - 3, cy - 3, l + 1, cy - 5, INK, 1)                   # brows raised and slanting UP toward the middle
			line(img, r + 3, cy - 3, r - 1, cy - 5, INK, 1)
			px(img, cx - 2, cy + 5, INK)                                      # a small, wobbly frown
			px(img, cx - 1, cy + 4, INK)
			px(img, cx, cy + 5, INK)
			px(img, cx + 1, cy + 4, INK)
			px(img, cx + 2, cy + 5, INK)
			px(img, cx + 6, cy - 4, Color("8fd0ff"))                          # a drop of sweat on the forehead
			px(img, cx + 6, cy - 3, Color("8fd0ff"))
			px(img, cx + 5, cy - 3, Color("cdeefa"))


func outline(img: Image) -> Image:
	var out := img.duplicate()
	for y in H:
		for x in W:
			if img.get_pixel(x, y).a == 0.0:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and ny >= 0 and nx < W and ny < H and img.get_pixel(nx, ny).a > 0.0 and img.get_pixel(nx, ny) != INK:
						out.set_pixel(x, y, INK)
						break
	return out


func save(img: Image, name: String) -> void:
	if force_expr == "worried":
		outline(img).save_png(OUT + "worried_" + name + ".png")
		return
	if walk_on:
		frames_of[name] = frames_of.get(name, []) + [outline(img)]          # collect this phase for the walk sheet
		return
	outline(img).save_png(OUT + "shape_" + name + ".png")
	print(name, " ", W, "x", H)


var frames_of := {}


# ------------------------------------------------------------------ characters

## Yellow star with a grumpy face and a whistle on a lanyard.
func constable() -> void:
	var img := newimg()
	limb(img, 11, 31, 10, 38)
	limb(img, 33, 31, 34, 38)
	limb(img, 8, 15, 2, 19)
	limb(img, 37, 15, 41, 20)
	var pts: Array = []
	for i in 10:
		var ang := -PI / 2.0 + i * PI / 5.0
		var rr := 18.0 if i % 2 == 0 else 8.0
		pts.append(Vector2(22.0 + cos(ang) * rr, 19.5 + sin(ang) * rr))
	poly(img, pts, Color("ffe21a"))
	line(img, 15, 9, 19, 5, Color("fff6a0"), 2)                          # shine on the top-left arm
	line(img, 30, 30, 34, 34, Color("e0b800"), 2)                        # shade on the lower right
	face(img, 22, 20, "angry")
	rect(img, 19, 23, 7, 1, Color("5a3a28"))                            # moustache
	line(img, 38, 21, 36, 14, Color("9a9aa8"), 1)                       # lanyard
	rect(img, 38, 20, 5, 3, Color("c8c8d4"))                            # whistle
	rect(img, 38, 20, 5, 1, Color("e8e8f0"))
	save(img, "constable")


## Orange iced donut, the face in the hole, freckles, a chef hat and a rolling pin.
func baker() -> void:
	var img := newimg()
	limb(img, 17, 31, 16, 38)
	limb(img, 28, 31, 29, 38)
	limb(img, 8, 22, 3, 27)
	for y in H:
		for x in W:
			var dx := x + 0.5 - 22.0
			var dy := y + 0.5 - 19.0
			var d := sqrt(dx * dx + dy * dy)
			if d <= 14.0:
				px(img, x, y, Color("c8803c") if dy < 5.0 else Color("a8662a"))
			var rr := 11.5 + 1.3 * sin(atan2(dy, dx) * 6.0)
			if d <= rr:
				px(img, x, y, Color("ffa51c") if dy < 3.0 else Color("f08a10"))
	var cols := [Color("ff4a5a"), Color("4acf6a"), Color("4aa0ff"), Color("fff4a0"), Color("ff8ad0")]
	for i in 16:                                                        # sprinkles
		var ang := i * 0.41 + 0.3
		var rr2 := 9.8 + float(i % 3) * 0.9
		px(img, int(22.0 + cos(ang) * rr2), int(19.0 + sin(ang) * rr2), cols[i % cols.size()])
	face(img, 22, 20, "grin")
	for f in [Vector2i(17, 21), Vector2i(18, 23), Vector2i(26, 21), Vector2i(27, 23)]:
		px(img, f.x, f.y, Color("b86a3a"))                              # freckles
	disc_hat(img)
	line(img, 36, 26, 41, 20, Color("f0e0b8"), 4)                      # rolling pin
	rect(img, 41, 19, 2, 2, INK)
	rect(img, 35, 26, 2, 2, INK)
	save(img, "baker")


func disc_hat(img: Image) -> void:
	rect(img, 17, 3, 12, 8, Color("fafafc"))
	ell(img, 18.5, 4.0, 3.5, 3.0, Color("fafafc"))
	ell(img, 22.5, 2.5, 3.5, 3.0, Color("fafafc"))
	ell(img, 26.5, 4.0, 3.5, 3.0, Color("fafafc"))
	rect(img, 17, 10, 12, 2, Color("dcdce6"))
	for x in [19, 22, 25]:
		line(img, x, 4, x, 9, Color("d0d0dc"), 1)


## Dark slate triangle: a stern face with an eyepatch, a beard, spiky hair, lightning marks and a hammer.
func blacksmith() -> void:
	var img := newimg()
	limb(img, 15, 30, 14, 38)
	limb(img, 29, 30, 30, 38)
	limb(img, 8, 23, 2, 26)
	limb(img, 35, 24, 40, 26)
	poly(img, [Vector2(22, 1), Vector2(41, 31), Vector2(3, 31)], Color("3d4755"))
	poly(img, [Vector2(22, 1), Vector2(31, 16), Vector2(24, 12)], Color("56637a"))      # side highlight
	var zig := Color("8fa0b8")
	line(img, 19, 7, 22, 10, zig, 1)
	line(img, 22, 10, 20, 12, zig, 1)
	line(img, 20, 12, 23, 15, zig, 1)
	line(img, 9, 27, 12, 24, zig, 1)
	line(img, 34, 27, 32, 25, zig, 1)
	face(img, 22, 21, "calm", Color("f0b98a"))
	poly(img, [Vector2(14, 17), Vector2(16, 12), Vector2(19, 15), Vector2(22, 10), Vector2(25, 15), Vector2(28, 12), Vector2(30, 17), Vector2(14, 17)], Color("2a2a34"))
	rect(img, 17, 19, 5, 4, INK)                                        # eyepatch
	line(img, 17, 19, 14, 16, INK, 1)
	line(img, 22, 19, 29, 17, INK, 1)
	line(img, 24, 18, 28, 19, INK, 1)                                  # stern brow
	poly(img, [Vector2(15, 24), Vector2(29, 24), Vector2(26, 30), Vector2(22, 31), Vector2(18, 30)], Color("5a3a28"))   # beard
	rect(img, 19, 24, 6, 1, Color("7a5238"))
	line(img, 40, 27, 40, 12, Color("8a5a30"), 2)                     # hammer handle
	rect(img, 36, 9, 8, 5, Color("8a8f9c"))
	rect(img, 36, 9, 8, 1, Color("c0c4d0"))
	rect(img, 36, 13, 8, 1, Color("5a5f6c"))
	save(img, "blacksmith")


## Pink fluffy wool cloud with a winking face and a pair of scissors.
func tailor() -> void:
	var img := newimg()
	limb(img, 17, 29, 16, 38)
	limb(img, 27, 29, 28, 38)
	limb(img, 8, 20, 3, 25)
	var pink := Color("ff5fb4")
	for blob in [[22.0, 18.0, 10.0], [13.0, 19.0, 7.0], [31.0, 19.0, 7.0], [17.0, 11.0, 7.0], [27.0, 11.0, 7.0], [16.0, 26.0, 6.0], [28.0, 26.0, 6.0]]:
		ell(img, blob[0], blob[1], blob[2], blob[2], pink)
	for blob in [[17.0, 10.0, 5.0], [10.0, 17.0, 4.0]]:
		ell(img, blob[0], blob[1], blob[2], blob[2], Color("ff8fcc"))        # lighter wool on the upper left
	for blob in [[28.0, 27.0, 5.0], [33.0, 21.0, 4.0]]:
		ell(img, blob[0], blob[1], blob[2], blob[2], Color("e0409a"))        # shade on the lower right
	for c in [Vector2i(12, 14), Vector2i(20, 6), Vector2i(31, 13), Vector2i(14, 28), Vector2i(30, 29)]:
		line(img, c.x, c.y, c.x + 2, c.y + 1, Color("ffd0ec"), 1)           # curl highlights
	face(img, 22, 19, "wink")
	line(img, 36, 29, 41, 20, Color("c8c8d8"), 1)                       # scissor blades
	line(img, 38, 30, 42, 22, Color("a8a8bc"), 1)
	for r in [Vector2i(35, 30), Vector2i(38, 32)]:
		ell(img, r.x, r.y, 2.4, 2.4, INK)
		ell(img, r.x, r.y, 1.2, 1.2, Color(0, 0, 0, 0))
	save(img, "tailor")


## Blue fish standing upright: dark-skinned face in the head, fins, scales, and a fishing rod.
func fisherman() -> void:
	var img := newimg()
	limb(img, 17, 33, 15, 38)
	limb(img, 26, 33, 28, 38)
	limb(img, 10, 22, 4, 26)
	limb(img, 33, 22, 36, 26)
	poly(img, [Vector2(15, 6), Vector2(22, 0), Vector2(28, 6)], Color("2c72b0"))      # dorsal fin
	poly(img, [Vector2(10, 18), Vector2(4, 24), Vector2(11, 26)], Color("2c72b0"))    # side fins
	poly(img, [Vector2(32, 18), Vector2(38, 24), Vector2(31, 26)], Color("2c72b0"))
	ell(img, 21.0, 19.0, 11.0, 15.0, Color("3f94d4"))
	ell(img, 21.0, 27.0, 8.0, 7.0, Color("8fc8ee"))                       # pale belly
	for y in range(22, 34, 4):
		for x in range(12 + (y / 4) % 2 * 2, 31, 5):
			px(img, x, y, Color("2c72b0"))
			px(img, x + 1, y + 1, Color("2c72b0"))
			px(img, x + 2, y, Color("2c72b0"))
	face(img, 21, 14, "calm", Color("a8683e"))
	px(img, 25, 15, Color("7a4a28"))
	line(img, 34, 24, 42, 4, Color("8a5a30"), 1)                       # fishing rod
	line(img, 42, 4, 42, 17, Color("e8e8f0"), 1)                       # line
	px(img, 41, 18, Color("c8c8d4"))
	px(img, 42, 18, Color("c8c8d4"))
	save(img, "fisherman")


## A playing card. rank is drawn in the corners; the face sits between the big pips.
func card(name: String, suit_red: bool, expr: String, hair: Color, long_hair: bool) -> void:
	var img := newimg()
	var is_fifi := name == "fifi"
	limb(img, 16, 31, 15, 38)
	limb(img, 28, 31, 29, 38)
	if is_fifi:
		limb(img, 12, 17, 7, 13)
		limb(img, 31, 20, 36, 22)                                         # reaching toward her twin
	else:
		limb(img, 31, 17, 36, 13)
		limb(img, 12, 20, 7, 22)
	rect(img, 12, 2, 20, 30, Color("fffdf5"))
	rect(img, 12, 2, 20, 1, Color("e8e4d4"))
	rect(img, 12, 31, 20, 1, Color("e8e4d4"))
	var col := Color("e03a4a") if suit_red else INK
	pattern(img, 13, 4, TWO, col)
	pattern(img, 28, 26, TWO, col, true)
	if suit_red:
		pattern(img, 19, 5, HEART, col)
		pattern(img, 19, 26, HEART, col, true)
	else:
		pattern(img, 19, 4, SPADE, col)
		pattern(img, 19, 25, SPADE, col, true)
	ell(img, 22.0, 17.0, 9.5, 9.0, hair)                                 # hair behind the face
	if long_hair:
		rect(img, 12, 16, 3, 9, hair)
		rect(img, 29, 16, 3, 9, hair)
	else:
		ell(img, 14.0, 20.0, 3.0, 4.0, hair)                           # curly side puffs
		ell(img, 30.0, 20.0, 3.0, 4.0, hair)
	face(img, 22, 17, expr)
	ell(img, 22.0, 9.5, 8.0, 3.2, hair)                                  # fringe over the forehead
	save(img, name)


## Green dollar bill: oval portrait frame, a squinting grin, a flat cap and $ marks.
func mayor() -> void:
	var img := newimg()
	limb(img, 16, 32, 15, 38)
	limb(img, 28, 32, 29, 38)
	limb(img, 11, 18, 5, 14)
	limb(img, 32, 18, 38, 22)
	rect(img, 11, 2, 22, 31, Color("3fa04a"))
	rect(img, 13, 4, 18, 27, Color("56b862"))
	rect(img, 12, 3, 20, 1, Color("8fe09a"))
	ell(img, 22.0, 17.0, 9.0, 11.0, Color("2f7a3a"))
	pattern(img, 14, 5, DOLLAR, Color("2f7a3a"))
	pattern(img, 27, 26, DOLLAR, Color("2f7a3a"))
	face(img, 22, 17, "squint")
	ell(img, 22.0, 11.0, 7.5, 3.0, Color("2f7a3a"))                       # flat cap
	rect(img, 14, 12, 16, 2, Color("1f5a2a"))
	save(img, "mayor")


## Red notebook with a gold emblem, a curious smile, brown bob hair and a magnifying glass.
func investigator() -> void:
	var img := newimg()
	limb(img, 16, 32, 15, 38)
	limb(img, 29, 32, 30, 38)
	limb(img, 10, 18, 5, 14)
	limb(img, 34, 19, 38, 24)
	rect(img, 10, 3, 24, 30, Color("8f2530"))
	rect(img, 10, 3, 4, 30, Color("5e1520"))                              # spine
	rect(img, 30, 4, 4, 28, Color("f0e4c8"))                              # page edges
	for y in range(5, 31, 3):
		rect(img, 31, y, 3, 1, Color("d0c4a8"))
	rect(img, 10, 30, 24, 3, Color("f0e4c8"))
	rect(img, 13, 3, 17, 27, Color("a8303c"))
	rect(img, 25, 24, 5, 5, Color("e8c050"))
	rect(img, 26, 25, 3, 3, Color("a8303c"))
	var hair := Color("6a3a22")
	ell(img, 22.0, 16.0, 9.5, 9.0, hair)
	rect(img, 12, 16, 3, 7, hair)
	rect(img, 29, 16, 3, 7, hair)
	face(img, 22, 17, "happy")
	ell(img, 22.0, 9.5, 8.0, 3.2, hair)
	ell(img, 40.0, 19.0, 4.0, 4.0, INK)                                   # magnifying glass
	ell(img, 40.0, 19.0, 3.0, 3.0, Color("bfe6f6"))
	px(img, 39, 18, Color("ffffff"))
	line(img, 38, 23, 38, 24, INK, 2)
	save(img, "investigator")


## Pink-and-white capsule with axolotl gills; calm and clinical. Not on the sheet: a stand-in in her style.
func doctor() -> void:
	var img := newimg()
	limb(img, 16, 32, 15, 38)
	limb(img, 28, 32, 29, 38)
	limb(img, 9, 20, 4, 24)
	limb(img, 35, 20, 40, 24)
	for gy in [10, 14, 18]:                                               # axolotl gill frills
		line(img, 11, gy, 5, gy - 3, Color("ff6f95"), 2)
		line(img, 33, gy, 39, gy - 3, Color("ff6f95"), 2)
	for y in range(2, 33):
		for x in range(11, 33):
			var in_body := true
			if y < 11:
				var dx := x + 0.5 - 22.0
				var dy := y + 0.5 - 11.0
				in_body = dx * dx + dy * dy <= 11.0 * 11.0
			elif y > 24:
				var dx2 := x + 0.5 - 22.0
				var dy2 := y + 0.5 - 24.0
				in_body = dx2 * dx2 + dy2 * dy2 <= 11.0 * 11.0
			if in_body:
				px(img, x, y, Color("ff8fb0") if y < 17 else Color("f8f8ff"))
	rect(img, 11, 17, 22, 1, Color("e87898"))
	rect(img, 29, 23, 4, 1, Color("5ac878"))                             # small green cross
	rect(img, 30, 21, 2, 5, Color("5ac878"))
	face(img, 22, 14, "calm")
	save(img, "doctor")


func draw_all() -> void:
	constable()
	baker()
	blacksmith()
	tailor()
	fisherman()
	card("fifi", true, "closed", Color("7a4a2a"), false)
	card("gigi", false, "happy", Color("2a1f30"), true)
	mayor()
	investigator()
	doctor()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	draw_all()                                    # the standing pose: shape_<name>.png (unchanged)
	# The walk cycle: 4 phases, each drawn with the limbs stepped and swung. Phases: legs-together, left forward,
	# legs-together, right forward. Saved as one wide sheet, walk_<name>.png (4 frames of 44 x 40).
	walk_on = true
	for ph in [0, 1, 2, 3]:
		walk = ph
		draw_all()
	walk_on = false
	force_expr = "worried"                        # the same characters, every one with a worried face
	draw_all()
	force_expr = ""
	for n in frames_of:
		var sheet := Image.create(W * 4, H, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0, 0, 0, 0))
		for i in 4:
			sheet.blit_rect(frames_of[n][i], Rect2i(0, 0, W, H), Vector2i(i * W, 0))
		sheet.save_png(OUT + "walk_" + n + ".png")
	print("walk sheets: ", frames_of.size())
	var names := ["constable", "baker", "blacksmith", "tailor", "fisherman", "fifi", "gigi", "mayor", "investigator", "doctor"]
	var cs := Image.create(names.size() * 48, 44, false, Image.FORMAT_RGBA8)
	cs.fill(Color("5cb85c"))
	for i in names.size():
		var im := Image.load_from_file(OUT + "shape_" + names[i] + ".png")
		cs.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i * 48 + 2, 2))
	cs.resize(cs.get_width() * 3, cs.get_height() * 3, Image.INTERPOLATE_NEAREST)
	cs.save_png("C:/Users/Asus/AppData/Local/Temp/shapes_check.png")
	quit()
