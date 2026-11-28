extends Node2D
## Opening cutscene, shown after START: your missing brother's photograph, the boat ride across the black water,
## and arriving at the pier. Text types out Undertale-style. Space / Enter / click: next. Esc: skip to the town.

const ART := "res://assets/art/"
const TYPE_SPEED := 34.0
const BOX := Rect2(150, 452, 852, 140)
const PANELS := [
	{"scene": "photo", "lines": [
		"Four years ago, your brother vanished from the town of Stillwater.",
		"No note. No goodbye. Only this photograph, left on your doorstep.",
		"Everyone told you to forget him. You never could.",
	]},
	{"scene": "boat", "lines": [
		"So tonight, you take a small boat across the black water.",
		"The sea is calm. Too calm. Ahead, a few lights float on the dark.",
	]},
	{"scene": "arrive", "lines": [
		"The boat bumps against an old wooden pier.",
		"Every window in Stillwater is glowing. Every single one.",
		"You step onto the planks. Somebody here knows where he is.",
	]},
]
const BOAT_X := 470.0              # where the boat ends up beside the pier
const PIER_X := 590.0              # left edge of the pier deck
const DECK_Y := 396.0

var t := 0.0
var st := 0.0                      # time in the current panel
var p := 0
var li := 0
var shown := 0.0
var hop_t := -1.0                  # >= 0 while you jump from the boat onto the pier
var go_t := -1.0                   # >= 0 while fading out into the town
var tex := {}
var stars: Array = []
var rng := RandomNumberGenerator.new()


func _t(n: String) -> Texture2D:
	if not tex.has(n):
		tex[n] = load(ART + n + ".png")
	return tex[n]


func _ready() -> void:
	Sfx.stop_music()
	rng.seed = 21
	for i in 90:
		stars.append({"p": Vector2(rng.randf_range(0, 1152), rng.randf_range(0, 300)), "ph": rng.randf_range(0, TAU), "s": rng.randf_range(1.5, 3.0)})


func _line() -> String:
	return PANELS[p]["lines"][li]


func _process(delta: float) -> void:
	t += delta
	st += delta
	if go_t >= 0.0:
		go_t += delta
		if go_t > 0.8:
			get_tree().change_scene_to_file("res://scenes/town.tscn")
			return
	else:
		shown = minf(float(_line().length()), shown + delta * TYPE_SPEED)
		if int(shown) < _line().length():
			Sfx.typing()
	if PANELS[p]["scene"] == "arrive" and li >= 2 and hop_t < 0.0:
		hop_t = 0.0
	if hop_t >= 0.0:
		hop_t += delta
	queue_redraw()


func _input(event: InputEvent) -> void:
	if go_t >= 0.0 or t < 0.3:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_advance()
		elif event.keycode == KEY_ESCAPE:
			go_t = 0.0
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()


func _advance() -> void:
	var full := _line()
	if int(shown) < full.length():
		shown = float(full.length())                 # first press finishes the line
	elif li < PANELS[p]["lines"].size() - 1:
		li += 1
		shown = 0.0
	elif p < PANELS.size() - 1:
		p += 1
		li = 0
		shown = 0.0
		st = 0.0
		hop_t = -1.0
	else:
		go_t = 0.0


# ---------------------------------------------------------------- scenes

func _sky(horizon: float) -> void:
	for y in range(0, int(horizon) + 6, 6):
		var k := float(y) / horizon
		draw_rect(Rect2(0, y, 1152, 6), Color(0.02, 0.03, 0.10).lerp(Color(0.16, 0.12, 0.30), k * k))
	for s in stars:
		var a: float = 0.4 + 0.4 * sin(t * 2.0 + float(s["ph"]))
		draw_rect(Rect2(s["p"], Vector2(s["s"], s["s"])), Color(1, 1, 0.9, a))
	var moon := Vector2(900, 110)
	draw_circle(moon, 62.0, Color(0.75, 0.8, 1.0, 0.14))
	draw_circle(moon, 36.0, Color(0.93, 0.94, 0.85))
	draw_circle(moon + Vector2(-10, -6), 7.0, Color(0.8, 0.82, 0.74))
	draw_circle(moon + Vector2(12, 10), 5.0, Color(0.8, 0.82, 0.74))
	draw_circle(moon + Vector2(8, -14), 4.0, Color(0.8, 0.82, 0.74))


func _water(horizon: float) -> void:
	draw_rect(Rect2(0, horizon, 1152, 648 - horizon), Color(0.05, 0.10, 0.22))
	for r in 14:                                       # rows of drifting wave dashes, bigger and faster toward the viewer
		var y := horizon + 8.0 + float(r * r) * 1.9
		var spd := 14.0 + float(r) * 7.0
		for i in 22:
			var x := fposmod(float(i) * 64.0 + t * spd + float(r) * 41.0, 1300.0) - 100.0
			draw_rect(Rect2(x, y, 22.0 + float(r) * 2.5, 2.0 + float(r) * 0.25), Color(0.25, 0.42, 0.7, 0.35 + 0.02 * r))
	for r in 12:                                       # the moon's reflection, broken into shimmering strips
		var w := 70.0 - float(r) * 3.5 + sin(t * 2.0 + float(r)) * 8.0
		draw_rect(Rect2(900.0 - w / 2.0, horizon + 10.0 + float(r) * 12.0, w, 3.0), Color(0.85, 0.9, 1.0, 0.30))


## A row of dark houses along the horizon with glowing windows. `sf` is the scale: small = far away.
func _town(ground_y: float, sf: float) -> void:
	var row := ["house_a", "house_d", "house_c", "house_b", "house_e", "house_d", "house_a", "house_c", "house_b", "house_e"]
	var slot := 1152.0 / float(row.size())
	for i in row.size():
		var tx := _t(row[i])
		var sz := Vector2(tx.get_width(), tx.get_height()) * 3.0 * sf
		var r := Rect2(Vector2(slot * (float(i) + 0.5) - sz.x / 2.0, ground_y - sz.y), sz)
		draw_texture_rect(tx, r, false, Color(0.30, 0.32, 0.52))
		var gc := r.position + sz * Vector2(0.5, 0.55)
		draw_circle(gc, 40.0 * sf + 6.0, Color(1.0, 0.78, 0.4, 0.14))
		draw_circle(gc, 18.0 * sf + 3.0, Color(1.0, 0.78, 0.4, 0.55))
	var ct := _t("clocktower")                         # the clocktower, rising above the rooftops
	var csz := Vector2(ct.get_width(), ct.get_height()) * 3.0 * sf
	draw_texture_rect(ct, Rect2(Vector2(576.0 - csz.x / 2.0, ground_y - csz.y), csz), false, Color(0.26, 0.28, 0.46))


func _player_sprite(feet: Vector2, scale: float) -> void:
	var tx := _t("shape_investigator")
	var sz := Vector2(tx.get_width(), tx.get_height()) * scale
	draw_texture_rect(tx, Rect2(feet - Vector2(sz.x / 2.0, sz.y), sz), false)


func _boat(centre: Vector2, rot: float) -> void:
	var tx := _t("boat")
	var sz := Vector2(tx.get_width(), tx.get_height()) * 6.0
	draw_set_transform(centre, rot, Vector2.ONE)
	draw_texture_rect(tx, Rect2(-sz / 2.0, sz), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_photo() -> void:
	draw_rect(Rect2(0, 0, 1152, 648), Color(0.04, 0.03, 0.08))
	for i in 6:                                         # a soft lamp glow behind the photograph
		draw_circle(Vector2(576, 230), 330.0 - i * 44.0, Color(0.9, 0.6, 0.3, 0.025))
	var tx := _t("brother_photo")
	var sz := Vector2(tx.get_width(), tx.get_height()) * 5.0
	var appear := clampf((st - 0.3) / 1.4, 0.0, 1.0)
	var centre := Vector2(576, 240.0 + (1.0 - appear) * 40.0)
	var rot := -0.05 + sin(t * 0.8) * 0.006
	draw_set_transform(centre + Vector2(8, 10), rot, Vector2.ONE)
	draw_rect(Rect2(-sz / 2.0, sz), Color(0, 0, 0, 0.45 * appear))                  # drop shadow
	draw_set_transform(centre, rot, Vector2.ONE)
	draw_texture_rect(tx, Rect2(-sz / 2.0, sz), false, Color(1, 1, 1, appear))
	var font := Game.ui_font
	draw_string(font, Vector2(-sz.x / 2.0, sz.y / 2.0 - 22.0), "Summer. Me and Rufus.", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 17, Color(0.30, 0.20, 0.14, appear))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_boat() -> void:
	var horizon := 270.0
	_sky(horizon)
	var approach := clampf(st / 18.0, 0.0, 1.0)
	_town(horizon, lerpf(0.28, 0.5, approach))
	_water(horizon)
	var bob := sin(t * 1.7) * 5.0
	var centre := Vector2(576, 372.0 + bob)
	for k in 3:                                        # ripples spreading round the hull
		var rk := fposmod(t * 0.6 + float(k) / 3.0, 1.0)
		draw_arc(centre + Vector2(0, 50), 130.0 + 110.0 * rk, 0.1, PI - 0.1, 24, Color(0.6, 0.75, 1.0, 0.35 * (1.0 - rk)), 2.0)
	var rot := sin(t * 1.4) * 0.035
	_player_sprite(centre + Vector2(0, 8 + sin(t * 1.4) * 2.0), 3.0)
	_boat(centre, rot)
	draw_circle(centre + Vector2(98, -8), 26.0, Color(1.0, 0.8, 0.45, 0.10))         # the bow lantern's glow
	draw_circle(centre + Vector2(98, -8), 10.0, Color(1.0, 0.85, 0.5, 0.45))


func _draw_arrive() -> void:
	var horizon := 330.0
	_sky(horizon)
	_town(horizon, 1.0)
	_water(horizon)
	# The pier: a plank deck with posts running into the water.
	for post in [PIER_X + 30.0, PIER_X + 190.0, PIER_X + 350.0, PIER_X + 510.0]:
		draw_rect(Rect2(post, DECK_Y + 30.0, 16, 60), Color(0.30, 0.19, 0.10))
		draw_rect(Rect2(post, DECK_Y + 30.0, 5, 60), Color(0.42, 0.28, 0.15))
	draw_rect(Rect2(PIER_X, DECK_Y, 1152.0 - PIER_X, 34), Color(0.69, 0.48, 0.27))
	draw_rect(Rect2(PIER_X, DECK_Y, 1152.0 - PIER_X, 5), Color(0.80, 0.58, 0.34))
	for x in range(int(PIER_X), 1152, 36):
		draw_rect(Rect2(x, DECK_Y + 5, 2, 29), Color(0.49, 0.32, 0.16))
	draw_circle(Vector2(PIER_X + 40, DECK_Y - 70), 70.0, Color(1.0, 0.8, 0.45, 0.10))   # a lamp on the pier
	draw_rect(Rect2(PIER_X + 36, DECK_Y - 70, 8, 70), Color(0.18, 0.35, 0.30))
	draw_rect(Rect2(PIER_X + 30, DECK_Y - 90, 20, 22), Color(1.0, 0.85, 0.5))
	# The boat glides in and stops against the pier with a small bump.
	var e := 1.0 - pow(1.0 - clampf(st / 3.2, 0.0, 1.0), 3.0)
	var bx := lerpf(-260.0, BOAT_X, e)
	if st > 3.2 and st < 3.7:
		bx -= sin((st - 3.2) / 0.5 * PI) * 7.0
	var settle := 1.0 - clampf((st - 3.0) / 2.0, 0.0, 0.85)
	var bob := sin(t * 1.7) * 5.0 * settle
	var centre := Vector2(bx, 388.0 + bob)
	var rot := sin(t * 1.4) * 0.035 * settle
	for k in 2:
		var rk := fposmod(t * 0.5 + float(k) * 0.5, 1.0)
		draw_arc(centre + Vector2(0, 50), 120.0 + 90.0 * rk, 0.1, PI - 0.1, 24, Color(0.6, 0.75, 1.0, 0.3 * (1.0 - rk)), 2.0)
	var seated := centre + Vector2(0, 8)
	var stand := Vector2(PIER_X + 150.0, DECK_Y + 24.0)
	var feet := seated
	if hop_t >= 0.0:                                   # on the last line you hop from the boat onto the pier
		var k := clampf(hop_t / 0.9, 0.0, 1.0)
		feet = seated.lerp(stand, k) + Vector2(0, -sin(k * PI) * 70.0)
	if hop_t < 0.0:
		_player_sprite(feet, 3.0)
		_boat(centre, rot)
	else:
		_boat(centre, rot)
		_player_sprite(feet, 3.0)
	draw_circle(centre + Vector2(98, -8), 26.0, Color(1.0, 0.8, 0.45, 0.10))
	draw_circle(centre + Vector2(98, -8), 10.0, Color(1.0, 0.85, 0.5, 0.45))


func _draw() -> void:
	var font := Game.ui_font
	var vw := 1152.0
	var vh := 648.0
	match PANELS[p]["scene"]:
		"photo": _draw_photo()
		"boat": _draw_boat()
		"arrive": _draw_arrive()
	# The text box: Undertale style, white frame, black fill, typewriter text.
	draw_rect(Rect2(0, BOX.position.y - 18.0, vw, vh), Color(0, 0, 0, 0.55))
	draw_rect(BOX, Color.WHITE)
	draw_rect(BOX.grow(-5), Color.BLACK)
	var full := _line()
	draw_multiline_string(font, BOX.position + Vector2(30, 50), "* " + full.substr(0, int(shown)), HORIZONTAL_ALIGNMENT_LEFT, BOX.size.x - 60, 28, 3, Color.WHITE)
	if int(shown) >= full.length() and go_t < 0.0 and fmod(t, 1.0) < 0.6:
		draw_string(font, BOX.end - Vector2(48, 18), "v", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	draw_string(font, Vector2(0, 628), "Space: continue     Esc: skip", HORIZONTAL_ALIGNMENT_CENTER, vw, 18, Color(1, 1, 1, 0.5))
	# Fade in at the start of every panel, fade out into the town at the end.
	var fade := 1.0 - clampf(st / 0.7, 0.0, 1.0)
	if go_t >= 0.0:
		fade = maxf(fade, clampf(go_t / 0.7, 0.0, 1.0))
	if fade > 0.0:
		draw_rect(Rect2(0, 0, vw, vh), Color(0, 0, 0, fade))
