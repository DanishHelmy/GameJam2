extends Node2D
## Title screen: a looping day-to-night cycle. The townspeople stand smiling in the street in daylight, then, as the
## sky darkens, they vanish one by one in puffs of dark smoke. At the end of the night the sun comes up and they are back.
## START / QUIT.
## W/S or Up/Down to choose, Space or Enter (or a click) to confirm.

const ART := "res://assets/art/"
const ITEMS := ["START", "QUIT"]
const HOUSE_LINE := 470.0       # the y every house stands on, so they form one straight row
const CYCLE := 20.0            # seconds for one full day -> night -> dawn loop
const DUSK_START := 3.0        # the sky starts to darken
const NIGHT_FULL := 12.5       # fully dark
const DAWN_START := 17.0       # the sky starts to brighten again
const RETURN_START := 18.0     # the townspeople fade back in
# Who is standing in the street, where (x of their feet), and the second of the cycle they vanish (suddenly).
const FOLK := [
	{"n": "tailor", "x": 100.0, "vanish": 4.6}, {"n": "baker", "x": 235.0, "vanish": 6.3},
	{"n": "constable", "x": 370.0, "vanish": 8.1}, {"n": "doctor", "x": 505.0, "vanish": 5.4},
	{"n": "mayor", "x": 645.0, "vanish": 7.2}, {"n": "fifi", "x": 780.0, "vanish": 9.4},
	{"n": "gigi", "x": 915.0, "vanish": 10.3}, {"n": "blacksmith", "x": 1050.0, "vanish": 11.6},
]

var t := 0.0
var idx := 0
var keys_down := {}
var tex := {}
var stars: Array = []
var rng := RandomNumberGenerator.new()
var go_t := -1.0         # >= 0 while fading out into the game


func _t(n: String) -> Texture2D:
	if not tex.has(n):
		tex[n] = load(ART + n + ".png")
	return tex[n]


func _ready() -> void:
	Sfx.music("menu")
	rng.seed = 12
	for i in 60:
		stars.append({"p": Vector2(rng.randf_range(0, 1152), rng.randf_range(0, 300)), "ph": rng.randf_range(0, TAU), "s": rng.randf_range(1.5, 3.0)})


func _process(delta: float) -> void:
	t += delta
	if go_t >= 0.0:
		go_t += delta
		if go_t > 0.7:
			Game.reset_run()
			get_tree().change_scene_to_file("res://scenes/intro.tscn")       # the opening cutscene, then the town
			return
		queue_redraw()
		return
	var up := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var down := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var ok := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER)
	if (up and not keys_down.get("u", false)) or (down and not keys_down.get("d", false)):
		idx = 1 - idx
		Sfx.play("select")
	if t > 0.4 and ok and not keys_down.get("ok", false):
		_choose()
	keys_down["u"] = up
	keys_down["d"] = down
	keys_down["ok"] = ok
	queue_redraw()


func _input(event: InputEvent) -> void:
	if go_t >= 0.0:
		return
	if event is InputEventMouseMotion:
		for i in ITEMS.size():
			if _button(i).has_point(event.position):
				idx = i
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in ITEMS.size():
			if _button(i).has_point(event.position):
				idx = i
				_choose()


func _choose() -> void:
	Sfx.play("select")
	if ITEMS[idx] == "QUIT":
		get_tree().quit()
	else:
		go_t = 0.0


func _button(i: int) -> Rect2:
	return Rect2(436, 352 + i * 74, 280, 58)


func draw_ellipse_shadow(foot: Vector2, half_w: float, a: float) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var ang := TAU * float(i) / 20.0
		pts.append(foot + Vector2(cos(ang) * half_w, sin(ang) * half_w * 0.28))
	draw_colored_polygon(pts, Color(0, 0, 0, a))


func _draw() -> void:
	var font := Game.ui_font
	var vw := 1152.0
	var vh := 648.0
	var cyc := fmod(t, CYCLE)
	# n: 0 = bright day, 1 = deep night.
	var n := smoothstep(DUSK_START, NIGHT_FULL, cyc) * (1.0 - smoothstep(DAWN_START, CYCLE, cyc))
	var day_top := Color(0.45, 0.72, 0.95)
	var day_low := Color(0.98, 0.84, 0.62)
	var night_top := Color(0.03, 0.04, 0.13)
	var night_low := Color(0.22, 0.13, 0.34)
	var dusk_low := Color(0.95, 0.5, 0.4)                          # the horizon glows orange-red on the way down
	var glow := sin(n * PI)                                        # peaks halfway through dusk
	for y in range(0, 420, 6):
		var k := float(y) / 420.0
		var top := day_top.lerp(night_top, n)
		var low := day_low.lerp(night_low, n).lerp(dusk_low, glow * 0.7)
		draw_rect(Rect2(0, y, vw, 6), top.lerp(low, k * k))
	for st in stars:                                               # stars come out as it gets dark
		var sa: float = (0.35 + 0.35 * sin(t * 2.0 + float(st["ph"]))) * n * clampf((float(st["p"].y) - 20.0) / 140.0, 0.3, 1.0)
		draw_rect(Rect2(st["p"], Vector2(st["s"], st["s"])), Color(1, 1, 0.9, sa))
	# The sun sinks behind the hills; the moon rises on the other side.
	var sun := Vector2(840, 300 + 220.0 * smoothstep(0.0, 0.75, n))
	draw_circle(sun, 78.0, Color(1.0, 0.85, 0.5, 0.25 * (1.0 - n)))
	draw_circle(sun, 48.0, Color(1.0, 0.9, 0.55).lerp(Color(1.0, 0.55, 0.3), glow))
	var moon := Vector2(300, 470.0 - 360.0 * smoothstep(0.35, 1.0, n))
	draw_circle(moon, 60.0, Color(0.75, 0.8, 1.0, 0.18 * n))
	draw_circle(moon, 38.0, Color(0.93, 0.94, 0.85))
	draw_circle(moon + Vector2(-10, -6), 7.0, Color(0.8, 0.82, 0.74))
	draw_circle(moon + Vector2(12, 10), 5.0, Color(0.8, 0.82, 0.74))
	draw_circle(moon + Vector2(8, -14), 4.0, Color(0.8, 0.82, 0.74))
	# Hills and ground darken with the sky.
	var ground_day := Color(0.36, 0.72, 0.38)
	var ground_night := Color(0.07, 0.16, 0.17)
	var hill_day := Color(0.31, 0.62, 0.34)
	var hill_night := Color(0.06, 0.13, 0.15)
	draw_rect(Rect2(0, 400, vw, vh - 400), ground_day.lerp(ground_night, n))
	draw_rect(Rect2(0, 400, vw, 8), Color(0.45, 0.8, 0.45).lerp(Color(0.1, 0.22, 0.22), n))
	for i in 12:
		var hx := i * 110.0 - 30.0
		draw_circle(Vector2(hx, 410), 46.0 + (i % 3) * 12.0, hill_day.lerp(hill_night, n))
	draw_rect(Rect2(500, 470, 152, vh - 470), Color(0.85, 0.7, 0.48).lerp(Color(0.2, 0.18, 0.22), n))   # path down the middle
	# The town: a row of houses along the horizon. At night they dim and every window glows.
	var row := ["house_a", "house_d", "house_c", "house_b", "house_e", "house_d", "house_a", "house_c", "house_b", "house_e"]
	var house_tint := Color.WHITE.lerp(Color(0.38, 0.42, 0.62), n)
	var slot := vw / float(row.size())                        # even spacing: the houses sit in one straight line
	for i in row.size():
		var tx := _t(row[i])
		var sz := Vector2(tx.get_width(), tx.get_height()) * 2.0
		var hrect := Rect2(Vector2(slot * (float(i) + 0.5) - sz.x / 2.0, HOUSE_LINE - sz.y), sz)
		draw_texture_rect(tx, hrect, false, house_tint)
		var gc := hrect.position + sz * Vector2(0.5, 0.55)
		draw_circle(gc, 52.0, Color(1.0, 0.78, 0.4, 0.10 * n))
		draw_circle(gc, 30.0, Color(1.0, 0.78, 0.4, 0.13 * n))
	# The townspeople: smiling by day, uneasy at dusk, then suddenly gone in a puff of dark smoke.
	var puffs: Array = []
	for i in FOLK.size():
		var f: Dictionary = FOLK[i]
		var vt: float = f["vanish"]
		var alpha := 1.0
		if cyc >= vt:
			alpha = clampf((cyc - RETURN_START) / (CYCLE - RETURN_START), 0.0, 1.0) if cyc >= RETURN_START else 0.0
		var foot := Vector2(float(f["x"]), 560.0)
		if alpha > 0.0:
			var mood := "worried_" if n > 0.2 and cyc < vt else "grin_"      # the same townspeople you meet in the game
			var ftx := _t(mood + str(f["n"]))
			var fsz := Vector2(ftx.get_width(), ftx.get_height()) * 2.6
			var sway := sin(t * 2.0 + float(i)) * 2.0
			var tint := Color.WHITE.lerp(Color(0.5, 0.52, 0.75), n)
			tint.a = alpha
			draw_ellipse_shadow(foot, fsz.x * 0.4, 0.35 * alpha)
			draw_texture_rect(ftx, Rect2(foot + Vector2(-fsz.x / 2.0, -fsz.y + sway), fsz), false, tint)
		var since := cyc - vt
		if since >= 0.0 and since < 1.0:
			puffs.append({"pos": foot + Vector2(0, -40), "k": since})
	for pf in puffs:
		var pk: float = pf["k"]
		var pos: Vector2 = pf["pos"]
		var fade := 1.0 - pk
		draw_circle(pos, 14.0 + 70.0 * pk, Color(0.1, 0.04, 0.18, 0.75 * fade))
		draw_circle(pos + Vector2(-18, 8), 10.0 + 44.0 * pk, Color(0.16, 0.07, 0.26, 0.6 * fade))
		draw_circle(pos + Vector2(20, -6), 10.0 + 50.0 * pk, Color(0.16, 0.07, 0.26, 0.6 * fade))
		if pk < 0.25:
			draw_circle(pos, 36.0 + 160.0 * pk, Color(1, 1, 1, 0.55 * (1.0 - pk / 0.25)))     # a brief flash as they go
		for j in 6:
			var ang := float(j) / 6.0 * TAU + 0.5
			draw_rect(Rect2(pos + Vector2(cos(ang), sin(ang) - 0.4) * (20.0 + 90.0 * pk), Vector2(5, 5)), Color(0.8, 0.6, 1.0, fade))
	# Creeping shadow from the edges, heavier as night falls.
	var creep := 0.12 + 0.05 * sin(t * 0.8) + 0.25 * n
	draw_rect(Rect2(0, 0, 150, vh), Color(0.08, 0.04, 0.16, creep))
	draw_rect(Rect2(vw - 150, 0, 150, vh), Color(0.08, 0.04, 0.16, creep))
	# Title card.
	draw_rect(Rect2(0, 60, vw, 150), Color(0.08, 0.05, 0.14, 0.55))
	var title := "NIGHT IN STILLWATER"
	draw_string(font, Vector2(0, 142) + Vector2(4, 5), title, HORIZONTAL_ALIGNMENT_CENTER, vw, 64, Color(0, 0, 0, 0.7))
	draw_string(font, Vector2(0, 142), title, HORIZONTAL_ALIGNMENT_CENTER, vw, 64, Color(1.0, 0.92, 0.6))
	var line := "Everyone is smiling. Somebody knows where your brother is." if n < 0.45 else "Then, one by one, they were gone."
	draw_string(font, Vector2(0, 184), line, HORIZONTAL_ALIGNMENT_CENTER, vw, 20, Color(0.9, 0.85, 0.95))
	# Menu.
	for i in ITEMS.size():
		var b := _button(i)
		var sel := i == idx
		draw_rect(b.grow(4), Color("1b1220"))
		draw_rect(b, Color(1.0, 0.9, 0.3) if sel else Color(0.96, 0.92, 0.84))
		draw_rect(b.grow(-5), Color(0.16, 0.1, 0.22) if sel else Color(0.3, 0.22, 0.36))
		var label: String = ITEMS[i]
		draw_string(font, b.position + Vector2(0, 40), label, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 30, Color(1.0, 0.92, 0.5) if sel else Color.WHITE)
		if sel:                                                  # a little magnifying glass points at the choice
			var p := b.position + Vector2(-34 + sin(t * 6.0) * 4.0, 29)
			draw_circle(p, 11.0, Color("3b2a3f"))
			draw_circle(p, 9.0, Color(0.7, 0.9, 1.0, 0.7))
			draw_arc(p, 9.0, 0.0, TAU, 20, Color(1.0, 0.85, 0.3), 2.5)
			draw_line(p + Vector2(6, 6), p + Vector2(15, 15), Color(0.75, 0.5, 0.25), 4.0)
	draw_rect(Rect2(0, 542, vw, 56), Color(0.04, 0.02, 0.08, 0.5))
	draw_string(font, Vector2(0, 566), "WASD / Arrows: move     Space: interact     Mouse: choose", HORIZONTAL_ALIGNMENT_CENTER, vw, 16, Color(0.92, 0.9, 1.0))
	draw_string(font, Vector2(0, 588), "Question everyone in town. Then face them all at the clocktower.", HORIZONTAL_ALIGNMENT_CENTER, vw, 16, Color(0.92, 0.9, 1.0))

	# James Bond gunbarrel-style circular iris transition at the end of night (14.2s to 16.8s) before day returns:
	# A circular iris centers on the investigator holding the magnifying glass up to their eye.
	if cyc >= 14.2 and cyc < 17.0:
		var it := cyc - 14.2
		var iris_r := 115.0
		if it < 0.6:
			iris_r = lerpf(800.0, 115.0, it / 0.6)
		elif it > 2.2:
			iris_r = lerpf(115.0, 800.0, (it - 2.2) / 0.6)
		var ic := Vector2(vw / 2.0, 360.0)
		# Draw the black mask with a circular cutout (64-polygon outer-to-inner ring)
		var mask_pts := PackedVector2Array()
		# outer rectangle (clockwise)
		mask_pts.append(Vector2(0, 0))
		mask_pts.append(Vector2(vw, 0))
		mask_pts.append(Vector2(vw, vh))
		mask_pts.append(Vector2(0, vh))
		# inner circle (counter-clockwise)
		for s in range(48, -1, -1):
			var a := TAU * float(s) / 48.0
			mask_pts.append(ic + Vector2(cos(a), sin(a)) * iris_r)
		draw_colored_polygon(mask_pts, Color(0.02, 0.01, 0.04, 0.96))
		draw_arc(ic, iris_r, 0.0, TAU, 48, Color(1, 1, 1, 0.8), 3.0)
		draw_arc(ic, iris_r + 5.0, 0.0, TAU, 48, Color(0.8, 0.3, 0.3, 0.5), 2.0)
		# Inside the spotlight circle: draw the investigator holding the magnifying glass up to their eye
		var inv_tx := _t("shape_investigator")
		if inv_tx != null:
			var isz := Vector2(inv_tx.get_width(), inv_tx.get_height()) * 3.6
			var ipos := ic + Vector2(-isz.x / 2.0, -isz.y / 2.0 + 8.0)
			draw_texture_rect(inv_tx, Rect2(ipos, isz), false)
			# Magnifying glass raised right up to the eye
			var eye_p := ic + Vector2(-10.0, -8.0)
			draw_circle(eye_p, 19.0, Color("1b1220"))
			draw_circle(eye_p, 16.0, Color(0.4, 0.85, 1.0, 0.65))
			draw_arc(eye_p, 16.0, 0.0, TAU, 28, Color(1.0, 0.9, 0.3), 3.0)
			draw_line(eye_p + Vector2(11, 11), eye_p + Vector2(25, 25), Color(0.75, 0.5, 0.25), 5.0)

	if go_t >= 0.0:
		draw_rect(Rect2(0, 0, vw, vh), Color(0, 0, 0, clampf(go_t / 0.6, 0.0, 1.0)))
