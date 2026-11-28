extends Node2D
## Ending screen. Game.boss_result is "won" or "lost"; Game.end_stats holds the numbers.
## Story text types out Undertale-style, then PLAY AGAIN / TITLE appear. W/S + Space/Enter, or the mouse.

const ART := "res://assets/art/"

const WIN_LINES := [
	"The clocktower bell rings out, and keeps ringing.",
	"One by one, the sleepers wake. The humming stops.",
	"Behind them, thinner than you remember, stands your brother.",
	"\"You took your time,\" he says. He is smiling. He is crying.",
	"Stillwater is quiet. For the first time in four years, it is honest.",
]
const LOSE_LINES := [
	"Midnight strikes, and the humming grows louder.",
	"The smiles never slip. Not once.",
	"The town forgets your name before dawn.",
	"Somewhere below the clocktower, a tired voice is still waiting for you.",
]

var won := false
var lines: Array = []
var line_i := 0
var shown := 0.0
var t := 0.0
var done := false
var idx := 0
var keys_down := {}
var tex := {}
var stars: Array = []
var rng := RandomNumberGenerator.new()
const ITEMS := ["PLAY AGAIN", "TITLE"]


func _t(n: String) -> Texture2D:
	if not tex.has(n):
		tex[n] = load(ART + n + ".png")
	return tex[n]


func _ready() -> void:
	Sfx.stop_music()
	won = Game.boss_result == "won"
	lines = WIN_LINES if won else LOSE_LINES
	rng.seed = 5
	for i in 70:
		stars.append({"p": Vector2(rng.randf_range(0, 1152), rng.randf_range(0, 400)), "ph": rng.randf_range(0, TAU), "s": rng.randf_range(1.5, 3.0)})


func _process(delta: float) -> void:
	t += delta
	var full: String = lines[line_i]
	if not done:
		shown = minf(float(full.length()), shown + delta * 34.0)
		if int(shown) < full.length():
			Sfx.typing()
	var ok := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER)
	var up := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var down := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	if t > 0.5 and ok and not keys_down.get("ok", false):
		if done:
			_choose()
		elif int(shown) < full.length():
			shown = float(full.length())        # first press finishes the line
		elif line_i < lines.size() - 1:
			line_i += 1
			shown = 0.0
		else:
			done = true
	if done and ((up and not keys_down.get("u", false)) or (down and not keys_down.get("d", false))):
		idx = 1 - idx
	keys_down["ok"] = ok
	keys_down["u"] = up
	keys_down["d"] = down
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not done:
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
	Game.reset_run()
	if ITEMS[idx] == "TITLE":
		get_tree().change_scene_to_file("res://scenes/title.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/town.tscn")


func _button(i: int) -> Rect2:
	return Rect2(300 + i * 310, 540, 262, 52)


func _draw() -> void:
	var font := Game.ui_font
	var vw := 1152.0
	var vh := 648.0
	# Backdrop: dawn over the town when you win, a sinking purple night when you lose.
	var top := Color(0.99, 0.82, 0.55) if won else Color(0.07, 0.05, 0.16)
	var bot := Color(0.55, 0.82, 0.95) if won else Color(0.22, 0.12, 0.30)
	for y in range(0, 430, 6):
		draw_rect(Rect2(0, y, vw, 6), top.lerp(bot, float(y) / 430.0))
	if not won:
		for s in stars:
			var a: float = 0.4 + 0.4 * sin(t * 1.5 + float(s["ph"]))
			draw_rect(Rect2(s["p"], Vector2(s["s"], s["s"])), Color(1, 1, 0.9, a))
	else:
		var sun := Vector2(576, 330 - minf(t * 14.0, 70.0))
		draw_circle(sun, 84.0, Color(1.0, 0.95, 0.7, 0.35))
		draw_circle(sun, 56.0, Color(1.0, 0.97, 0.75))
	draw_rect(Rect2(0, 430, vw, vh - 430), Color(0.34, 0.68, 0.36) if won else Color(0.1, 0.18, 0.2))
	var row := [["house_a", 40.0], ["house_d", 170.0], ["house_c", 300.0], ["house_e", 700.0], ["house_b", 810.0], ["house_c", 980.0]]
	for r in row:
		var tx := _t(r[0])
		var sz := Vector2(tx.get_width(), tx.get_height()) * 3.0
		var tint := Color.WHITE if won else Color(0.38, 0.34, 0.5)
		draw_texture_rect(tx, Rect2(Vector2(float(r[1]), 500.0 - sz.y), sz), false, tint)
	# When won: draw the visual cutscene of you, your brother, and the freed sleepers waking under the dawn sky
	if won:
		# Draw the 8 freed sleepers standing across the lawn, waking and blinking
		for i in 8:
			var sx := 120.0 + i * 120.0
			var sbob := sin(t * 2.5 + i * 0.8) * 2.0
			var step := clampf((t - 0.4 - i * 0.15) / 1.0, 0.0, 1.0)
			var sy := lerpf(490.0, 460.0, step) + sbob
			# Draw sleeper body (warm robes)
			draw_circle(Vector2(sx, sy), 14.0, Color(0, 0, 0, 0.25))
			draw_rect(Rect2(sx - 10, sy - 26, 20, 26), Color(0.35, 0.45, 0.65).lerp(Color(0.85, 0.75, 0.55), step))
			draw_circle(Vector2(sx, sy - 34), 10.0, Color(0.95, 0.85, 0.72))
			if step > 0.5:
				draw_circle(Vector2(sx - 3, sy - 35), 1.5, Color.BLACK)  # eyes open!
				draw_circle(Vector2(sx + 3, sy - 35), 1.5, Color.BLACK)
				draw_arc(Vector2(sx, sy - 32), 4.0, 0.2, PI - 0.2, 8, Color("3b2a3f"), 1.5) # smile

		# Brother standing front-and-centre beside the investigator (thinner, in his red coat)
		var bx := 576.0
		var by := 490.0
		var bro_tx := _t("brother_photo")
		# Draw investigator on the left, brother on the right
		var inv_tx := _t("shape_investigator")
		if inv_tx != null:
			var isz := Vector2(inv_tx.get_width(), inv_tx.get_height()) * 2.6
			draw_texture_rect(inv_tx, Rect2(Vector2(bx - 70.0 - isz.x / 2.0, by - isz.y), isz), false)
		# Brother: red coat, smiling
		draw_rect(Rect2(bx + 40, by - 56, 24, 40), Color("d83a3a"))
		draw_circle(Vector2(bx + 52, by - 68), 13.0, Color("f2c9a0"))
		draw_rect(Rect2(bx + 42, by - 80, 20, 10), Color("5a3a22")) # hair
		draw_circle(Vector2(bx + 48, by - 69), 2.0, Color.BLACK)     # eyes
		draw_circle(Vector2(bx + 56, by - 69), 2.0, Color.BLACK)
		draw_arc(Vector2(bx + 52, by - 64), 5.0, 0.2, PI - 0.2, 10, Color.BLACK, 2.0) # tearful smile
		# A little sparkling reunion heart above them
		draw_circle(Vector2(bx, by - 86 + sin(t * 3.0) * 4.0), 7.0, Color(1.0, 0.45, 0.55, 0.85))

	# Headline.
	var head := "THE SLEEPERS WAKE" if won else "THE TOWN KEEPS ITS SLEEPERS"
	draw_rect(Rect2(0, 28, vw, 90), Color(0.05, 0.03, 0.1, 0.5))
	draw_string(font, Vector2(0, 92) + Vector2(3, 4), head, HORIZONTAL_ALIGNMENT_CENTER, vw, 52, Color(0, 0, 0, 0.7))
	draw_string(font, Vector2(0, 92), head, HORIZONTAL_ALIGNMENT_CENTER, vw, 52, Color(1.0, 0.92, 0.55) if won else Color(1.0, 0.45, 0.5))
	# Story box (Undertale style: white frame, black fill, typewriter text).
	var box := Rect2(150, 170, 852, 150)
	draw_rect(box, Color.WHITE)
	draw_rect(box.grow(-5), Color.BLACK)
	var full: String = lines[line_i]
	draw_multiline_string(font, box.position + Vector2(30, 52), "* " + full.substr(0, int(shown)), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 60, 28, 3, Color.WHITE)
	if int(shown) >= full.length() and not done and fmod(t, 1.0) < 0.6:
		draw_string(font, box.end - Vector2(48, 18), "v", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	# Results.
	if done:
		var stats: Dictionary = Game.end_stats
		var y := 360.0
		draw_rect(Rect2(300, y - 28, 552, 120), Color(0.05, 0.03, 0.1, 0.6))
		draw_string(font, Vector2(0, y), "Sleepers freed:  %d / 8" % int(stats.get("freed", 0)), HORIZONTAL_ALIGNMENT_CENTER, vw, 26, Color.WHITE)
		draw_string(font, Vector2(0, y + 34), "Townspeople questioned:  %d / %d" % [int(stats.get("cracked", 0)), Game.ORDER.size()], HORIZONTAL_ALIGNMENT_CENTER, vw, 26, Color.WHITE)
		var dog := "Rufus stayed faithfully at your side throughout the night." if bool(stats.get("dog", false)) else "You never found the dog."
		draw_string(font, Vector2(0, y + 68), dog, HORIZONTAL_ALIGNMENT_CENTER, vw, 22, Color(0.7, 0.9, 1.0))
		for i in ITEMS.size():
			var b := _button(i)
			var sel := i == idx
			draw_rect(b.grow(4), Color("1b1220"))
			draw_rect(b, Color(1.0, 0.9, 0.3) if sel else Color(0.96, 0.92, 0.84))
			draw_rect(b.grow(-5), Color(0.16, 0.1, 0.22) if sel else Color(0.3, 0.22, 0.36))
			draw_string(font, b.position + Vector2(0, 36), ITEMS[i], HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 28, Color(1.0, 0.92, 0.5) if sel else Color.WHITE)
	else:
		draw_string(font, Vector2(0, 628), "Space: continue", HORIZONTAL_ALIGNMENT_CENTER, vw, 18, Color(1, 1, 1, 0.55))
