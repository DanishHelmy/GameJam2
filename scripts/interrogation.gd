extends Node2D
## Undertale-style interrogation. You are a magnifying glass inside the Soul Box.
## The NPC talks while telegraphing attacks (see attacks.gd). Space pulses the glass
## to validate a Truth Node. Fill the Truth Meter before your HP or the clock runs out.

const Atk := preload("res://scripts/attacks.gd")
const Barks := preload("res://scripts/barks.gd")
const Burst := preload("res://scripts/burst.gd")

const BOX := Rect2(376, 232, 400, 290)
const GLASS_RADIUS := 8.0
const SPEED := 215.0
const MAX_HP := 4
const INVULN_TIME := 1.1
const SHIELD_RECHARGE := 5.0
const NODE_LIFE := 4.5
const NODE_GAP := 11.1            # a quiet beat between Truth Nodes: this is what makes a fight last
const MIN_FIGHT := 60.0          # the fight can not be won sooner than this, however well you play
const LINGER_TIME := 0.9
const TIME_LIMIT := 140.0
const PULSE_TIME := 0.3
const PULSE_COOLDOWN := 0.35
const BASE_SPAWN := 1.05
const TELE_MULT := {"probe": 1.0, "charm": 1.3, "confront": 0.7}
const MAX_ATTACKS := 6

var npc := ""
var who := ""
var mode: Dictionary
var mode_id := ""
var speakers: Array = []
var kinds: Array = []
var t := 0.0
var hp := MAX_HP
var invuln := 0.0
var shield_ready := false
var shield_timer := 0.0
var soul := Vector2.ZERO
var attacks: Array = []
var spawn_timer := 1.2
var meter := 0.0
var node_pos := Vector2.ZERO
var node_age := 0.0
var node_active := false
var node_gap := 1.0
var linger := 0.0
var pulse := -1.0
var pulse_cd := 0.0
var flash := 0.0
var shake := 0.0
var line := ""
var line_t := 0.0
var line_i := 0
var spoke_marks := [false, false]
var bursts: Array = []
var box_glow := 0.0
var state := "playing"       # playing / won / lost
var end_t := 0.0
var rng := RandomNumberGenerator.new()
var space_was_down := true


func _ready() -> void:
	Sfx.stop_music()
	var theme := Sfx.fighter_theme(Game.pending_npc)
	if theme != "":
		Sfx.music(theme)            # every fighter with a track plays it
	npc = Game.pending_npc if Game.NPCS.has(Game.pending_npc) else "Dr. Aris"     # fallback when run standalone
	Game.pending_npc = npc
	mode_id = Game.pending_mode if Game.MODES.has(Game.pending_mode) else "probe"
	mode = Game.MODES[mode_id]
	who = Game.NPCS[npc]["who"]
	rng.seed = hash(npc) + Game.attempts.get(npc, 0) * 101 + 7
	soul = BOX.size / 2.0
	shield_ready = Game.pet_found
	if npc == "Fifi" or npc == "Gigi":
		speakers = ["Fifi", "Gigi"]            # the twins are one fight
		kinds = ["rocks"]
	else:
		speakers = [npc]
		kinds = Barks.kinds_for(npc)
	_next_line()


## NPCs get angrier the further into the evening it is.
func _tier() -> int:
	var n := Game.story_amount()
	return 1 if n < 0.34 else (2 if n < 0.67 else 3)


func _next_line() -> void:
	var all: Array = []
	if speakers.size() == 2:
		var a: Array = Barks.lines_for("Fifi", 2)
		var b: Array = Barks.lines_for("Gigi", 2)
		for i in a.size():
			all.append(a[i])
			all.append(b[i])
	else:
		all = Barks.lines_for(npc, _tier())
	line = all[line_i % all.size()]
	line_i += 1
	line_t = 0.0


func _say_now(text: String) -> void:
	line = text
	line_t = 0.0


func _process(delta: float) -> void:
	var space := Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var space_pressed := space and not space_was_down
	space_was_down = space
	flash = maxf(0.0, flash - delta)
	shake = maxf(0.0, shake - delta)
	box_glow = maxf(0.0, box_glow - delta * 3.0)
	for bu in bursts:
		Burst.update(bu, delta)
	bursts = bursts.filter(func(bu): return not bu["dead"])
	if state != "playing":
		end_t += delta
		if end_t > 0.5 and space_pressed:
			Game.result = {"npc": npc, "mode": mode_id, "success": state == "won"}
			get_tree().change_scene_to_file("res://scenes/town.tscn")
			return
		queue_redraw()
		return
	t += delta
	line_t += delta
	invuln = maxf(0.0, invuln - delta)
	pulse_cd = maxf(0.0, pulse_cd - delta)
	if line_t > 4.2:
		_next_line()
	if Game.pet_found and not shield_ready:
		shield_timer -= delta
		if shield_timer <= 0.0:
			shield_ready = true

	var dir := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
			- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
			- float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	soul += dir.normalized() * SPEED * delta
	soul = soul.clamp(Vector2(GLASS_RADIUS, GLASS_RADIUS), BOX.size - Vector2(GLASS_RADIUS, GLASS_RADIUS))

	if space_pressed and pulse_cd <= 0.0:
		pulse = 0.0
		pulse_cd = PULSE_COOLDOWN + PULSE_TIME
	if pulse >= 0.0:
		pulse += delta
		if pulse > PULSE_TIME:
			pulse = -1.0

	# Attacks: spawn, update, collide.
	spawn_timer -= delta
	if spawn_timer <= 0.0 and attacks.size() < MAX_ATTACKS:
		var k: String = kinds[rng.randi() % kinds.size()]
		# Harder = more fish: HARD starts with one extra, and every half of the clock adds another.
		var extra: int = (1 if mode_id == "confront" else 0) + (0 if mode_id == "charm" else int(t / TIME_LIMIT * 2.0))
		if k == "fish" and _fish_alive():
			spawn_timer = 0.25          # one fish attack at a time: wait until the last one is gone
		else:
			attacks.append_array(Atk.make(k, rng, soul, mode["speed"], TELE_MULT[mode_id], extra))
			Sfx.play("shoot")
			var ramp := 1.0 + clampf(t / TIME_LIMIT, 0.0, 1.0) * 0.5
			spawn_timer = BASE_SPAWN / (mode["density"] * ramp) * rng.randf_range(0.8, 1.25)
			if k == "baton":            # the next baton comes later, so each swing gets its own moment
				spawn_timer = maxf(spawn_timer, 3.0 / mode["density"])
	for a in attacks:
		Atk.update(a, delta, rng)
	attacks = attacks.filter(func(a): return not a.get("dead", false))
	if invuln <= 0.0:
		for a in attacks:
			if Atk.hits(a, soul, GLASS_RADIUS):
				invuln = INVULN_TIME
				shake = 0.25
				Sfx.play("hit")
				if shield_ready:            # the dog takes the hit for you
					shield_ready = false
					shield_timer = SHIELD_RECHARGE
				else:
					hp -= 1
					flash = 0.2
					if hp <= 0:
						state = "lost"
						Sfx.play("die")
						_say_now("...")
				break

	_update_node(delta)
	_check_cracks()
	if state == "playing" and meter >= 100.0 and t >= MIN_FIGHT:
		state = "won"
		_say_now(Barks.crack_for(npc)[2])
	elif state == "playing" and t >= TIME_LIMIT:
		state = "lost"
		Sfx.play("die")
		_say_now("Time's up. We're done here.")
	queue_redraw()


func _fish_alive() -> bool:
	for a in attacks:
		if a["kind"] == "fish":
			return true
	return false


func _check_cracks() -> void:
	var cr := Barks.crack_for(npc)
	if meter >= 66.0 and not spoke_marks[1]:
		spoke_marks[1] = true
		_say_now(cr[1])
	elif meter >= 33.0 and not spoke_marks[0]:
		spoke_marks[0] = true
		_say_now(cr[0])


func _update_node(delta: float) -> void:
	if not node_active:
		node_gap -= delta
		if node_gap <= 0.0:
			node_active = true
			node_age = 0.0
			linger = 0.0
			node_pos = Vector2(rng.randf_range(30, BOX.size.x - 30), rng.randf_range(30, BOX.size.y - 30))
			if node_pos.distance_to(soul) < 70.0:       # never spawn right on the glass
				node_pos = BOX.size - node_pos
		return
	node_age += delta
	var rad: float = mode["radius"]
	var got := false
	if mode["linger"]:
		var inside := soul.distance_to(node_pos) <= rad + GLASS_RADIUS
		linger = linger + delta if inside else maxf(0.0, linger - delta * 0.5)
		got = linger >= LINGER_TIME
	elif pulse >= 0.0:
		var pr := 22.0 + 30.0 * (pulse / PULSE_TIME)
		got = soul.distance_to(node_pos) <= pr + rad * 0.6
		if mode_id == "charm":                       # EASY: a big forgiving node, any touch of the pulse counts
			got = soul.distance_to(node_pos) <= rad + GLASS_RADIUS + 14.0
	if got:
		meter = minf(100.0, meter + mode["gain"])
		bursts.append(Burst.make(BOX.position + node_pos, "+TRUTH", Color(0.3, 1.0, 0.45), rng))
		Sfx.play("collect")
		box_glow = 1.0
		shake = maxf(shake, 0.12)
		node_active = false
		node_gap = NODE_GAP
	elif node_age >= NODE_LIFE:      # the memory fades: it costs a little progress
		meter = maxf(0.0, meter - 8.0)
		node_active = false
		node_gap = NODE_GAP


# ---------------------------------------------------------------- drawing

func _draw_glass(p: Vector2) -> void:
	var blink := invuln > 0.0 and int(t * 20.0) % 2 == 0
	if blink:
		return
	draw_line(p + Vector2(6, 6), p + Vector2(19, 19), Color("3b2a3f"), 7.0)
	draw_line(p + Vector2(6, 6), p + Vector2(19, 19), Color(0.75, 0.5, 0.25), 4.0)
	draw_circle(p, 11.0, Color("3b2a3f"))
	draw_circle(p, 9.0, Color(0.7, 0.9, 1.0, 0.55))
	draw_arc(p, 9.0, 0.0, TAU, 20, Color(1.0, 0.85, 0.3), 2.5)
	draw_arc(p, 5.0, PI * 1.1, PI * 1.5, 6, Color(1, 1, 1, 0.9), 2.0)
	if shield_ready:
		draw_arc(p, 20.0, 0.0, TAU, 32, Color(0.5, 0.9, 1.0, 0.9), 2.0)


func _draw_speaker(font: Font, name: String, cx: float, col: Color, talking: bool) -> void:
	var bob := sin(t * 3.0 + cx) * 3.0
	var talk_hop := absf(sin(t * 14.0)) * 4.0 if talking else 0.0
	var worry := clampf(meter / 100.0, 0.0, 1.0)         # they get more worried as the Truth Meter rises
	var kind := "worried" if (worry > 0.33 or mode_id == "confront") else "shape"
	var tx: Texture2D = Game.sprite(name, kind)
	var feet_y := 168.0 + bob
	if tx != null:
		var h := 124.0
		var sz := Vector2(float(tx.get_width()) * h / float(tx.get_height()), h)
		draw_circle(Vector2(cx, feet_y - sz.y * 0.5), sz.y * 0.62, Color(0.55, 0.6, 0.8, 0.22))     # soft halo
		draw_circle(Vector2(cx, feet_y - sz.y * 0.5), sz.y * 0.46, Color(0.7, 0.75, 0.95, 0.18))
		draw_circle(Vector2(cx, feet_y - 2.0), sz.x * 0.38, Color(0, 0, 0, 0.35))
		var shake := Vector2(sin(t * 40.0), 0.0) * 2.0 * maxf(0.0, worry - 0.5) * 2.0      # they tremble near the end
		draw_texture_rect(tx, Rect2(Vector2(cx - sz.x / 2.0, feet_y - sz.y - talk_hop) + shake, sz), false)
	else:
		draw_circle(Vector2(cx, 120.0), 42.0, col)                                      # fallback if a sprite is missing
	# The twins share a title but each has their own name; everyone else uses the display table.
	var twin := name == "Fifi" or name == "Gigi"
	var label := name if twin else (Game.display_name(name) if Game.NPCS.has(name) else name)
	var title := "The Poodle Twins" if twin else (Game.display_title(name) if Game.NPCS.has(name) else "")
	Game.draw_bold(self, Vector2(cx - 90, 192.0), label, 180.0, 20)
	draw_string(font, Vector2(cx - 90, 210.0), title, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 13, Color(1, 1, 1, 0.75))


func _draw() -> void:
	var font := Game.ui_font
	var shk := Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4)) if shake > 0.0 else Vector2.ZERO
	draw_set_transform(shk, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, Vector2(1152, 648)), Color(0.03, 0.02, 0.06))
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(1152, 648)), Color(1, 0.1, 0.2, flash * 1.2))

	# Speakers and speech bubble.
	var n := speakers.size()
	var who_speaks := 0
	if n == 2:
		who_speaks = (line_i - 1) % 2
	for i in n:
		var s: String = speakers[i]
		var cx := 576.0 if n == 1 else (440.0 + i * 272.0)
		_draw_speaker(font, s, cx, Game.NPCS[s]["color"] if Game.NPCS.has(s) else Color(0.6, 0.8, 0.9), i == who_speaks and state == "playing" and line_t < 2.5)
	var shown := mini(line.length(), int(line_t * 38.0))
	var bw := 360.0
	var bx := 576.0 + (130.0 if n == 1 else 190.0)
	var bub := Rect2(bx, 40, bw, 96)
	draw_rect(bub, Color.WHITE)
	draw_rect(bub.grow(-4), Color.BLACK)
	draw_colored_polygon(PackedVector2Array([Vector2(bx, 80), Vector2(bx - 26, 96), Vector2(bx, 104)]), Color.WHITE)
	draw_multiline_string(font, Vector2(bx + 14, 68), "* " + line.substr(0, shown), HORIZONTAL_ALIGNMENT_LEFT, bw - 28, 18, 3, Color.WHITE)

	# Soul Box.
	draw_rect(BOX, Color(0, 0, 0))
	if node_active:
		var p := BOX.position + node_pos
		var rad: float = mode["radius"]
		var wob := 0.5 + 0.5 * sin(t * 6.0)
		draw_circle(p, rad + 6.0 + 4.0 * wob, Color(0.2, 1.0, 0.3, 0.22))
		draw_circle(p, rad, Color(0.2, 1.0, 0.3, 0.9))
		draw_arc(p, rad, 0.0, TAU, 24, Color.WHITE, 1.5)
		if mode["linger"]:
			draw_arc(p, rad + 3.0, -PI / 2.0, -PI / 2.0 + TAU * (linger / LINGER_TIME), 24, Color.WHITE, 3.0)
		draw_arc(p, rad + 12.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - node_age / NODE_LIFE), 24, Color(0.2, 1.0, 0.3, 0.5), 2.0)
	for a in attacks:
		Atk.draw(a, self, BOX.position, font)
	if pulse >= 0.0:
		var pr := 22.0 + 30.0 * (pulse / PULSE_TIME)
		draw_arc(BOX.position + soul, pr, 0.0, TAU, 32, Color(1, 1, 0.6, 1.0 - pulse / PULSE_TIME), 3.0)
	_draw_glass(BOX.position + soul)
	for bu in bursts:
		Burst.draw(bu, self, font)
	draw_rect(BOX, Color.WHITE.lerp(Color(0.3, 1.0, 0.45), box_glow), false, 4.0 + 4.0 * box_glow)

	# HUD under the box (Undertale-style status bar).
	var y := BOX.end.y + 26
	draw_string(font, Vector2(BOX.position.x, y), "INVESTIGATOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_string(font, Vector2(BOX.position.x + 130, y), "HP", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	draw_rect(Rect2(BOX.position.x + 155, y - 14, 20 * MAX_HP, 16), Color(0.7, 0.1, 0.2))
	draw_rect(Rect2(BOX.position.x + 155, y - 14, 20 * hp, 16), Color(1, 0.9, 0.2))
	draw_string(font, Vector2(BOX.position.x + 270, y), "%d / %d" % [hp, MAX_HP], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_string(font, Vector2(BOX.position.x + 335, y), "%2ds" % maxi(0, int(TIME_LIMIT - t)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.8, 0.8, 0.8))
	draw_string(font, Vector2(BOX.position.x, y + 28), "TRUTH", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 1.0, 0.7))
	draw_rect(Rect2(BOX.position.x + 60, y + 14, 340, 16), Color(0.15, 0.15, 0.15))
	draw_rect(Rect2(BOX.position.x + 60, y + 14, 3.4 * meter, 16), Color(0.3, 0.95, 0.4))
	draw_rect(Rect2(BOX.position.x + 60, y + 14, 340, 16), Color.WHITE, false, 2.0)
	var tip := "%s  |  Move: WASD/Arrows   Pulse: SPACE or click on a green Truth Node" % mode["label"]
	draw_string(font, Vector2(BOX.position.x, y + 56), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.7, 0.7))
	if Game.pet_found:
		draw_string(font, Vector2(BOX.position.x + 250, y + 28), "Dog shield: %s" % ("READY" if shield_ready else "..."), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.5, 0.9, 1.0))
	if state == "won":
		draw_string(font, Vector2(BOX.position.x, 636), "They crack. Press SPACE.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.3, 1, 0.4))
	elif state == "lost":
		draw_string(font, Vector2(BOX.position.x, 636), "They clam up. Press SPACE.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.3, 0.3))
