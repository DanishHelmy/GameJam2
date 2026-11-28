extends Node2D
## Title screen: a sunny pixel town backdrop with a heavy shadow creeping in, START / QUIT.
## W/S or Up/Down to choose, Space or Enter (or a click) to confirm.

const ART := "res://assets/art/"
const ITEMS := ["START", "QUIT"]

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
			get_tree().change_scene_to_file("res://scenes/town.tscn")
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


func _draw() -> void:
	var font := Game.ui_font
	var vw := 1152.0
	var vh := 648.0
	# Sky: warm and sunny at the top fading to a dusky purple at the horizon, like the story turns.
	for y in range(0, 420, 6):
		var k := float(y) / 420.0
		draw_rect(Rect2(0, y, vw, 6), Color(0.45, 0.72, 0.95).lerp(Color(0.62, 0.45, 0.72), k * k))
	for s in stars:                                              # stars peek through as it darkens
		var a: float = 0.35 + 0.35 * sin(t * 2.0 + float(s["ph"]))
		draw_rect(Rect2(s["p"], Vector2(s["s"], s["s"])), Color(1, 1, 0.9, a * clampf((float(s["p"].y) - 140.0) / 160.0, 0.0, 1.0)))
	# Sun sinking behind the town.
	var sun := Vector2(840, 330 + 8.0 * sin(t * 0.5))
	draw_circle(sun, 70.0, Color(1.0, 0.85, 0.5, 0.25))
	draw_circle(sun, 48.0, Color(1.0, 0.9, 0.55))
	# Hills and ground.
	draw_rect(Rect2(0, 400, vw, vh - 400), Color(0.36, 0.72, 0.38))
	draw_rect(Rect2(0, 400, vw, 8), Color(0.45, 0.8, 0.45))
	for i in 12:
		var hx := i * 110.0 - 30.0
		draw_circle(Vector2(hx, 410), 46.0 + (i % 3) * 12.0, Color(0.31, 0.62, 0.34))
	draw_rect(Rect2(500, 408, 152, vh - 408), Color(0.85, 0.7, 0.48))   # path down the middle
	# The town: a row of houses along the horizon, bobbing very slightly like they are breathing.
	var row := [["house_a", 70.0], ["house_d", 190.0], ["house_c", 300.0], ["house_e", 690.0], ["house_b", 800.0], ["house_c", 950.0], ["house_a", 1040.0]]
	for r in row:
		var tx := _t(r[0])
		var sz := Vector2(tx.get_width(), tx.get_height()) * 3.0
		var bob := sin(t * 1.3 + float(r[1]) * 0.01) * 1.5
		draw_texture_rect(tx, Rect2(Vector2(float(r[1]), 470.0 - sz.y + bob), sz), false)
	# Creeping shadow from the edges.
	var creep := 0.18 + 0.05 * sin(t * 0.8)
	draw_rect(Rect2(0, 0, 150, vh), Color(0.08, 0.04, 0.16, creep))
	draw_rect(Rect2(vw - 150, 0, 150, vh), Color(0.08, 0.04, 0.16, creep))
	# Title card.
	draw_rect(Rect2(0, 60, vw, 150), Color(0.08, 0.05, 0.14, 0.55))
	var title := "NIGHT IN STILLWATER"
	draw_string(font, Vector2(0, 142) + Vector2(4, 5), title, HORIZONTAL_ALIGNMENT_CENTER, vw, 64, Color(0, 0, 0, 0.7))
	draw_string(font, Vector2(0, 142), title, HORIZONTAL_ALIGNMENT_CENTER, vw, 64, Color(1.0, 0.92, 0.6))
	draw_string(font, Vector2(0, 184), "Everyone is smiling. Somebody knows where your brother is.", HORIZONTAL_ALIGNMENT_CENTER, vw, 20, Color(0.9, 0.85, 0.95))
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
	draw_string(font, Vector2(0, 560), "WASD / Arrows: move     Space: interact     Mouse: choose", HORIZONTAL_ALIGNMENT_CENTER, vw, 16, Color(0.2, 0.15, 0.28))
	draw_string(font, Vector2(0, 584), "Question everyone in town. Then face them all at the clocktower.", HORIZONTAL_ALIGNMENT_CENTER, vw, 16, Color(0.2, 0.15, 0.28))
	if go_t >= 0.0:
		draw_rect(Rect2(0, 0, vw, vh), Color(0, 0, 0, clampf(go_t / 0.6, 0.0, 1.0)))
