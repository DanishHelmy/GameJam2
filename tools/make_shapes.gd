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
const THREE := ["111", "001", "011", "001", "111"]
const QUEEN := ["111", "101", "101", "111", "011"]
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
			var col := (s.length() - 1 - i) if flip else i                 # flip = rotate 180 degrees (rows AND columns)
			if s[i] == "1":
				px(img, x + col, y + r, c)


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


func face(img: Image, cx: int, cy: int, expr: String, skin: Color = SKIN, glasses: String = "") -> void:
	if force_expr != "":
		expr = force_expr
	ell(img, cx, cy, 8.0, 7.0, INK)
	ell(img, cx, cy, 7.0, 6.0, skin)
	px(img, cx - 5, cy + 2, BLUSH)
	px(img, cx + 5, cy + 2, BLUSH)
	var l := cx - 3
	var r := cx + 3
	if glasses == "round":
		for gx in [l, r]:
			ell(img, gx, cy, 3.5, 3.5, Color("2f6fb8"))
			ell(img, gx, cy, 2.5, 2.5, Color("e6f6ff"))
	elif glasses == "square":
		for gx in [l, r]:
			rect(img, gx - 2, cy - 2, 5, 5, INK)
			rect(img, gx - 1, cy - 1, 3, 3, Color("fbfbff"))
		rect(img, l + 2, cy - 1, 2, 1, INK)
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
		"evil":
			rect(img, l - 1, cy, 3, 1, INK)                                   # narrowed eyes
			rect(img, r - 1, cy, 3, 1, INK)
			px(img, l, cy - 1, INK)
			px(img, r, cy - 1, INK)
			line(img, l - 3, cy - 4, l + 1, cy - 2, INK, 1)                   # brows angled down toward the nose
			line(img, r + 3, cy - 4, r - 1, cy - 2, INK, 1)
			px(img, cx - 3, cy + 3, INK)                                      # a wide, lopsided grin
			rect(img, cx - 2, cy + 4, 6, 1, INK)
			px(img, cx + 4, cy + 3, INK)
			px(img, cx + 5, cy + 2, INK)
			px(img, cx - 1, cy + 5, Color.WHITE)                              # a little fang
			px(img, cx + 2, cy + 5, Color.WHITE)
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
	if force_expr == "evil":
		outline(img).save_png(OUT + "grin_" + name + ".png")
		return
	if walk_on:
		frames_of[name] = frames_of.get(name, []) + [outline(img)]          # collect this phase for the walk sheet
		return
	outline(img).save_png(OUT + "shape_" + name + ".png")
	print(name, " ", W, "x", H)


var frames_of := {}


# ------------------------------------------------------------------ characters

## Yellow star with a grumpy face, a navy police cap with a gold badge, and a baton.
func constable() -> void:
	var img := newimg()
	var pts: Array = []
	for i in 10:
		var ang := -PI / 2.0 + i * PI / 5.0
		var rr := 18.0 if i % 2 == 0 else 8.0
		pts.append(Vector2(22.0 + cos(ang) * rr, 19.5 + sin(ang) * rr))
	poly(img, pts, Color("ffe21a"))
	line(img, 15, 9, 19, 5, Color("fff6a0"), 2)
	face(img, 22, 21, "angry")
	rect(img, 19, 24, 7, 1, Color("5a3a28"))
	ell(img, 22.0, 11.0, 8.5, 4.4, Color("26356a"))
	rect(img, 12, 13, 20, 2, Color("141d38"))
	rect(img, 14, 15, 16, 1, Color("0e1428"))
	rect(img, 20, 8, 4, 4, Color("ffd23a"))
	px(img, 21, 9, Color("fff3a0"))
	# legs come out of the star's lower points, arms from its side points; all drawn over the star
	limb(img, 12, 32, 10, 39)
	limb(img, 32, 32, 34, 39)
	limb(img, 6, 14, 1, 25)                         # left arm hangs with a round hand
	# right arm reaches out and grips a bright police baton (the arm stays still so the grip never drifts)
	line(img, 37, 15, 39, 20, INK, 2)
	rect(img, 37, 4, 5, 20, Color("0c0f1c"))        # the baton: outlined, light enough to read at night
	rect(img, 38, 5, 3, 18, Color("8fa2ff"))
	rect(img, 38, 5, 1, 18, Color("d6deff"))
	rect(img, 38, 8, 3, 2, Color("ffffff"))         # reflective bands
	rect(img, 38, 13, 3, 2, Color("ffffff"))
	rect(img, 36, 18, 7, 3, Color("0c0f1c"))        # the hand gripping it
	rect(img, 37, 19, 5, 1, Color("c9ccd8"))
	ell(img, 39.0, 20.0, 2.6, 2.6, Color("ffd9b0"))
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
				px(img, x, y, Color("ffd23a") if dy < 3.0 else Color("f2b320"))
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


## Dark slate triangle: stern face, eyepatch, beard, a small gold crown, lightning cracks, a hammer in each hand.
func blacksmith() -> void:
	var img := newimg()
	limb(img, 15, 30, 14, 38)
	limb(img, 29, 30, 30, 38)
	limb(img, 8, 23, 3, 26)
	limb(img, 35, 24, 40, 26)
	poly(img, [Vector2(22, 1), Vector2(41, 31), Vector2(3, 31)], Color("3d4755"))
	poly(img, [Vector2(22, 1), Vector2(31, 16), Vector2(24, 12)], Color("56637a"))
	var zig := Color("8fa0b8")
	line(img, 19, 7, 22, 10, zig, 1)
	line(img, 22, 10, 20, 12, zig, 1)
	line(img, 20, 12, 23, 15, zig, 1)
	line(img, 9, 27, 12, 24, zig, 1)
	line(img, 34, 27, 32, 25, zig, 1)
	face(img, 22, 21, "calm", Color("f0b98a"))
	poly(img, [Vector2(14, 17), Vector2(16, 12), Vector2(19, 15), Vector2(22, 10), Vector2(25, 15), Vector2(28, 12), Vector2(30, 17), Vector2(14, 17)], Color("2a2a34"))
	poly(img, [Vector2(18, 13), Vector2(18, 9), Vector2(20, 11.5), Vector2(22, 8), Vector2(24, 11.5), Vector2(26, 9), Vector2(26, 13)], Color("ffd23a"))
	px(img, 22, 10, Color("e03a4a"))
	rect(img, 17, 19, 5, 4, INK)
	line(img, 17, 19, 14, 16, INK, 1)
	line(img, 22, 19, 29, 17, INK, 1)
	line(img, 24, 18, 28, 19, INK, 1)
	poly(img, [Vector2(15, 24), Vector2(29, 24), Vector2(26, 30), Vector2(22, 31), Vector2(18, 30)], Color("5a3a28"))
	rect(img, 19, 24, 6, 1, Color("7a5238"))
	for hx in [4, 40]:
		line(img, hx, 27, hx, 12, Color("8a5a30"), 2)
		rect(img, hx - 3, 9, 7, 5, Color("8a8f9c"))
		rect(img, hx - 3, 9, 7, 1, Color("c0c4d0"))
		rect(img, hx - 3, 13, 7, 1, Color("5a5f6c"))
	save(img, "blacksmith")


## Pink yarn ball with a winking face and a pair of scissors in each hand.
func tailor() -> void:
	var img := newimg()
	limb(img, 17, 33, 16, 38)
	limb(img, 27, 33, 28, 38)
	limb(img, 12, 19, 4, 27)
	limb(img, 32, 19, 39, 27)
	var wood := Color("c98a4b")
	var wood_hi := Color("e8b070")
	var wood_lo := Color("8f5a2c")
	var pink := Color("ff5fb4")
	# the wool wound on the middle of the spool
	rect(img, 12, 8, 20, 25, pink)
	for yy in range(10, 33, 4):                                  # diagonal strands of yarn
		line(img, 12, yy, 31, yy - 4, Color("e0409a"), 1)
		line(img, 12, yy + 2, 31, yy - 2, Color("ff8fcc"), 1)
	# top and bottom wooden flanges
	rect(img, 8, 3, 28, 6, wood)
	rect(img, 8, 3, 28, 2, wood_hi)
	rect(img, 8, 7, 28, 2, wood_lo)
	rect(img, 8, 32, 28, 6, wood)
	rect(img, 8, 32, 28, 2, wood_hi)
	rect(img, 8, 36, 28, 2, wood_lo)
	# a loose thread end trailing from the wool
	line(img, 31, 28, 35, 31, Color("ff8fcc"), 1)
	line(img, 35, 31, 34, 35, Color("ff8fcc"), 1)
	face(img, 22, 20, "wink")
	for px0 in [4, 39]:                                          # a pair of scissors in each hand
		line(img, px0, 27, px0 - 3, 19, Color("c8c8d8"), 1)
		line(img, px0, 27, px0 + 3, 19, Color("a8a8bc"), 1)
		for rx in [px0 - 2, px0 + 2]:
			ell(img, rx, 30, 2.2, 2.2, INK)
			ell(img, rx, 30, 1.1, 1.1, Color(0, 0, 0, 0))
	save(img, "tailor")


## Blue fish standing upright: a bearded dark-skinned face in the head, fins, scales, and a fishing rod with a hook.
func fisherman() -> void:
	var img := newimg()
	limb(img, 17, 33, 15, 38)
	limb(img, 26, 33, 28, 38)
	limb(img, 10, 22, 4, 26)
	limb(img, 33, 22, 36, 26)
	poly(img, [Vector2(15, 6), Vector2(22, 0), Vector2(28, 6)], Color("2c72b0"))
	poly(img, [Vector2(10, 18), Vector2(4, 24), Vector2(11, 26)], Color("2c72b0"))
	poly(img, [Vector2(32, 18), Vector2(38, 24), Vector2(31, 26)], Color("2c72b0"))
	ell(img, 21.0, 19.0, 11.0, 15.0, Color("3f94d4"))
	ell(img, 21.0, 27.0, 8.0, 7.0, Color("8fc8ee"))
	for y in range(22, 34, 4):
		for x in range(12 + (y / 4) % 2 * 2, 31, 5):
			px(img, x, y, Color("2c72b0"))
			px(img, x + 1, y + 1, Color("2c72b0"))
			px(img, x + 2, y, Color("2c72b0"))
	ell(img, 21.0, 19.0, 8.5, 7.5, Color("3a2418"))
	face(img, 21, 14, "calm", Color("a8683e"))
	px(img, 25, 15, Color("7a4a28"))
	line(img, 34, 24, 42, 4, Color("8a5a30"), 1)
	line(img, 42, 4, 42, 17, Color("e8e8f0"), 1)
	px(img, 42, 18, Color("c8c8d4"))
	px(img, 42, 19, Color("c8c8d4"))
	px(img, 41, 20, Color("c8c8d4"))
	px(img, 40, 19, Color("c8c8d4"))
	save(img, "fisherman")


## A playing card. rank is drawn in the corners; the face sits between the big pips.
func card(name: String, suit_red: bool, expr: String, hair: Color, long_hair: bool, rank: Array = TWO) -> void:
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
	pattern(img, 13, 4, rank, col)
	pattern(img, 28, 26, rank, col, true)
	if suit_red:
		pattern(img, 19, 4, HEART, col)
		pattern(img, 19, 26, HEART, col, true)
	else:
		pattern(img, 19, 3, SPADE, col)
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
	poly(img, [Vector2(17, 9), Vector2(17, 4), Vector2(19.5, 7), Vector2(22, 3), Vector2(24.5, 7), Vector2(27, 4), Vector2(27, 9)], Color("ffd23a"))
	px(img, 22, 6, Color("e03a4a"))
	save(img, name)


## Green dollar bill: oval portrait frame, a dark-green bowler hat, $ marks and a cane.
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
	face(img, 22, 18, "squint")
	ell(img, 22.0, 9.5, 6.5, 4.6, Color("1f4f2a"))
	rect(img, 14, 11, 16, 2, Color("173d20"))
	rect(img, 16, 10, 12, 1, Color("2f7a3a"))
	px(img, 19, 7, Color("3f8f4c"))
	line(img, 5, 15, 5, 36, Color("7a5238"), 1)
	px(img, 6, 13, Color("7a5238"))
	px(img, 7, 13, Color("7a5238"))
	px(img, 8, 14, Color("7a5238"))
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
	face(img, 22, 17, "happy", SKIN, "round")
	ell(img, 22.0, 9.5, 8.0, 3.2, hair)
	ell(img, 40.0, 19.0, 4.0, 4.0, INK)                                   # magnifying glass
	ell(img, 40.0, 19.0, 3.0, 3.0, Color("bfe6f6"))
	px(img, 39, 18, Color("ffffff"))
	line(img, 38, 23, 38, 24, INK, 2)
	save(img, "investigator")


## Red-and-white capsule with a brown face, square glasses, a dark fringe and a flask (from Doctor.jpeg).
func doctor() -> void:
	var img := newimg()
	limb(img, 16, 32, 15, 38)
	limb(img, 28, 32, 29, 38)
	limb(img, 11, 21, 5, 24)
	limb(img, 33, 21, 38, 23)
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
				var top := y < 18
				var c := Color("e8281f") if top else Color("fafaff")
				if top and x < 17 and y < 12:
					c = Color("ff6a55")
				if not top and x > 28:
					c = Color("d8d8ec")
				px(img, x, y, c)
	face(img, 22, 19, "calm", Color("b07040"), "square")
	ell(img, 22.0, 12.6, 7.0, 2.0, Color("3a2418"))
	rect(img, 38, 12, 3, 4, Color("dff3ff"))
	poly(img, [Vector2(38, 16), Vector2(41, 16), Vector2(44, 23), Vector2(35, 23)], Color("dff3ff"))
	poly(img, [Vector2(37, 20), Vector2(42, 20), Vector2(44, 23), Vector2(35, 23)], Color("7ae0a0"))
	save(img, "doctor")


func draw_all() -> void:
	constable()
	baker()
	blacksmith()
	tailor()
	fisherman()
	card("fifi", true, "closed", Color("7a4a2a"), false, TWO)
	card("gigi", false, "happy", Color("2a1f30"), true, TWO)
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
	force_expr = "evil"                           # and with an evil grin (used when they land a hit on you)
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
