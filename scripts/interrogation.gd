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
const MAX_HP := 5
const HEART_GAP := {"charm": 14.0, "probe": 20.0, "confront": 30.0}     # seconds between hearts: more often on EASY
const HEART_LIFE := 7.0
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
var twins := false                       # Fifi & Gigi: two speakers, each with their own bubble and mood
var tline := ["", ""]                    # what each twin's bubble says
var tline_t := [0.0, 0.0]                # seconds since each bubble started typing
var smood := ""                          # a lone fighter's reaction face: "grin" / "worried"
var smood_t := 0.0
var tmood := ["", ""]                    # "" (normal) / "grin" (evil smile) / "worried"
var tmood_t := [0.0, 0.0]                # seconds left on the current mood
var bursts: Array = []
var box_glow := 0.0
var state := "playing"       # playing / won / lost
var end_t := 0.0
var heart_active := false
var heart_pos := Vector2.ZERO
var heart_age := 0.0
var heart_gap := 8.0
var cuff_t := 0.0                        # handcuffed: you cannot move while this is above zero
var whirl_next := 0.0                    # earliest time the next whirlpool may appear
var tutorial := not Game.tutorial_seen   # first fight: a how-to-play screen before anything starts
var remaining := 0                       # how many people are still left to question after this win
var rng := RandomNumberGenerator.new()
var space_was_down := true


func _ready() -> void:
	Sfx.stop_music()
	Sfx.play("encounter")                  # the sting as the fight begins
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
		twins = true
		kinds = ["rocks"]
	else:
		speakers = [npc]
		kinds = Barks.kinds_for(npc)
	Atk.hard = mode_id == "confront"
	_next_line()
	if twins:
		_next_line()            # the second call fills Gigi's bubble, so both twins are talking from the start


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
	if twins:                                # alternate: Fifi's lines go in her bubble, Gigi's in hers
		_twin_say(line_i % 2, line)
	line_i += 1
	line_t = 0.0


func _say_now(text: String) -> void:
	line = text
	line_t = 0.0
	if twins:
		_twin_say(line_i % 2, text)


## Put a line in one twin's bubble, without the "Name: " prefix the bark table uses.
func _twin_say(i: int, text: String) -> void:
	var cut := text.find(": ")
	tline[i] = text.substr(cut + 2) if cut > 0 and cut < 8 else text
	tline_t[i] = 0.0


## Both twins react at once: "hit" = an attack landed (evil grin), "truth" = you captured a Truth Node (worried).
func _twins_react(kind: String) -> void:
	if not twins:
		smood = "grin" if kind == "hit" else "worried"       # everyone else: their own line and face
		smood_t = 2.6
		var txt := Barks.react_line(npc, kind, rng)
		if txt != "":
			_say_now(txt)
		return
	for i in 2:
		tmood[i] = "grin" if kind == "hit" else "worried"
		tmood_t[i] = 2.4
		tline[i] = Barks.react_line(speakers[i], kind, rng)
		tline_t[i] = 0.0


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
	if tutorial:
		if space_pressed:
			tutorial = false
			Game.tutorial_seen = true
		queue_redraw()
		return
	if state != "playing":
		end_t += delta
		if end_t > 0.5 and space_pressed:
			Game.result = {"npc": npc, "mode": mode_id, "success": state == "won"}
			Sfx.stop_music()
			get_tree().change_scene_to_file("res://scenes/town.tscn")
			return
		queue_redraw()
		return
	t += delta
	line_t += delta
	for i in 2:
		tline_t[i] += delta
		tmood_t[i] = maxf(0.0, tmood_t[i] - delta)
		if tmood_t[i] <= 0.0:
			tmood[i] = ""
	invuln = maxf(0.0, invuln - delta)
	smood_t = maxf(0.0, smood_t - delta)
	if smood_t <= 0.0:
		smood = ""
	pulse_cd = maxf(0.0, pulse_cd - delta)
	if line_t > 4.2 and not (twins and tmood_t[0] > 0.0):       # a twin's reaction is never cut off by chatter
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
	cuff_t = maxf(0.0, cuff_t - delta)
	var vel_now := dir.normalized() * SPEED * Atk.slow(attacks, soul) * (0.0 if cuff_t > 0.0 else 1.0)
	soul += (vel_now + Atk.pull(attacks, soul)) * delta
	Atk.cur_soul = soul
	Atk.cur_vel = vel_now
	soul = soul.clamp(Vector2(GLASS_RADIUS, GLASS_RADIUS), BOX.size - Vector2(GLASS_RADIUS, GLASS_RADIUS))
	soul = Atk.block(attacks, soul, GLASS_RADIUS).clamp(Vector2(GLASS_RADIUS, GLASS_RADIUS), BOX.size - Vector2(GLASS_RADIUS, GLASS_RADIUS))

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
		if k == "pinfall" and attacks.any(func(x): return x["kind"] == "pinfall"):
			k = "scissor"               # one set of pins at a time
		if k == "whirl":                # only one whirlpool at a time, and a pause after it is gone
			var alive := attacks.any(func(x): return x["kind"] == "whirl")
			if alive or t < whirl_next:
				k = "fish" if kinds.has("fish") else k
		if k == "whirl" and (t < whirl_next or attacks.any(func(x): return x["kind"] == "whirl")):
			spawn_timer = 0.3
		elif k == "fish" and _fish_alive():
			spawn_timer = 0.25          # one fish attack at a time: wait until the last one is gone
		else:
			attacks.append_array(Atk.make(k, rng, soul, mode["speed"], TELE_MULT[mode_id], extra))
			Sfx.play("shoot")
			if k == "whirl":
				whirl_next = t + Atk.WHIRL_LIFE + 0.9 * TELE_MULT[mode_id] + Atk.WHIRL_GAP
			var ramp := 1.0 + clampf(t / TIME_LIMIT, 0.0, 1.0) * 0.5
			spawn_timer = BASE_SPAWN / (mode["density"] * ramp) * rng.randf_range(0.8, 1.25)
			if (k == "scissor" or k == "pinfall") and mode_id == "confront":
				spawn_timer = maxf(spawn_timer, 2.8)        # HARD tailor: fewer scissors
			if (k == "sprint" or k == "rocks") and mode_id == "confront":
				spawn_timer = maxf(spawn_timer, 2.4)        # HARD: fast and small, but they come less often
			if k == "dough" or k == "whirl":       # these dry up fast, so the next one comes sooner
				spawn_timer = minf(spawn_timer, 0.9 / mode["density"])
			if k == "baton":            # the next baton comes later, so each swing gets its own moment
				spawn_timer = maxf(spawn_timer, 3.0 / mode["density"])
	for a in attacks:
		Atk.update(a, delta, rng)
	attacks = attacks.filter(func(a): return not a.get("dead", false))
	if cuff_t <= 0.0 and Atk.cuff_hit(attacks, soul, GLASS_RADIUS):
		cuff_t = Atk.CUFF_LOCK                  # locked in place for a moment, no damage
		Sfx.play("shoot")
	if invuln <= 0.0:
		for a in attacks:
			if Atk.hits(a, soul, GLASS_RADIUS):
				invuln = INVULN_TIME
				shake = 0.25
				Sfx.play("hit")
				_twins_react("hit")             # the twins grin when an attack lands
				if shield_ready:            # the dog takes the hit for you
					shield_ready = false
					shield_timer = SHIELD_RECHARGE
				else:
					hp -= 1
					flash = 0.2
					if hp <= 0:
						state = "lost"
						Sfx.stop_music()
						Sfx.play("fail")
						_say_defeat()
				break

	_update_node(delta)
	_update_heart(delta)
	_check_cracks()
	if state == "playing" and meter >= 100.0 and t >= MIN_FIGHT:
		state = "won"
		remaining = Game.ORDER.size() - Game.cracked_count() - (0 if Game.cracked.has(npc) else 1)
		Sfx.stop_music()
		Sfx.play("questioned")           # they crack: the successful-questioning jingle
		_say_now(Barks.victory_for(npc))
		if twins:                                # both twins say it, each in their own bubble
			for i in 2:
				tline[i] = Barks.victory_for(speakers[i])
				tline_t[i] = 0.0
				tmood[i] = "worried"
				tmood_t[i] = 99.0
	elif state == "playing" and t >= TIME_LIMIT:
		state = "lost"
		Sfx.stop_music()
		Sfx.play("fail")
		_say_defeat()
	queue_redraw()


func _say_defeat() -> void:
	_say_now(Barks.defeat_for(npc))
	if twins:
		for i in 2:
			tline[i] = Barks.defeat_for(speakers[i])
			tline_t[i] = 0.0
			tmood[i] = "grin"
			tmood_t[i] = 99.0
	else:
		smood = "grin"
		smood_t = 99.0


## A heart appears in the box now and then; touch it to heal 1 HP. How often depends on the difficulty.
func _update_heart(delta: float) -> void:
	if heart_active:
		heart_age += delta
		if soul.distance_to(heart_pos) <= 18.0 + GLASS_RADIUS:
			heart_active = false
			heart_gap = HEART_GAP[mode_id]
			if hp < MAX_HP:
				hp += 1
			bursts.append(Burst.make(BOX.position + heart_pos, "+1 HP", Color(1.0, 0.45, 0.6), rng))
			Sfx.play("collect")
		elif heart_age >= HEART_LIFE:
			heart_active = false
			heart_gap = HEART_GAP[mode_id] * 0.5
		return
	heart_gap -= delta
	if heart_gap <= 0.0 and hp < MAX_HP:
		heart_active = true
		heart_age = 0.0
		heart_pos = Vector2(rng.randf_range(40, BOX.size.x - 40), rng.randf_range(40, BOX.size.y - 40))
		if heart_pos.distance_to(soul) < 80.0:
			heart_pos = BOX.size - heart_pos


func _draw_heart_pickup() -> void:
	if not heart_active:
		return
	var p := BOX.position + heart_pos
	var left := HEART_LIFE - heart_age
	if left < 2.0 and int(heart_age * 8.0) % 2 == 0:
		return                                              # blinks before it vanishes
	var bob := sin(t * 5.0) * 3.0
	var col := Color(1.0, 0.3, 0.45)
	draw_circle(p + Vector2(0, bob), 20.0, Color(1, 0.4, 0.55, 0.18))
	draw_circle(p + Vector2(-6, -4 + bob), 9.0, Color("2b0f1c"))
	draw_circle(p + Vector2(6, -4 + bob), 9.0, Color("2b0f1c"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-16, -1 + bob), p + Vector2(16, -1 + bob), p + Vector2(0, 17 + bob)]), Color("2b0f1c"))
	draw_circle(p + Vector2(-6, -4 + bob), 7.0, col)
	draw_circle(p + Vector2(6, -4 + bob), 7.0, col)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -1 + bob), p + Vector2(13, -1 + bob), p + Vector2(0, 14 + bob)]), col)
	draw_circle(p + Vector2(-8, -7 + bob), 2.5, Color(1, 0.8, 0.85))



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
		_twins_react("truth")                   # ...and look worried when you capture a Truth Node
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


## After a win: their last line stays for a moment, then the whole screen fades to black and a result card
## rises in: "TRUTH EXTRACTED" and how many people are still left to question. SPACE continues.
func _draw_truth_card(font: Font) -> void:
	var hold := 2.6                                          # seconds the victory line stays readable before the fade
	var fade := clampf((end_t - hold) / 1.4, 0.0, 1.0)
	if fade <= 0.0:
		draw_string(font, Vector2(BOX.position.x, 636), "They crack...", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.3, 1, 0.4))
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, Vector2(1152, 648)), Color(0, 0, 0, fade))
	var a := clampf((fade - 0.35) / 0.65, 0.0, 1.0)         # the text arrives a little after the fade starts
	if a <= 0.0:
		return
	var rise := (1.0 - a) * 24.0
	var who_name: String = "Fifi & Gigi" if twins else Game.display_name(npc)
	Game.draw_bold(self, Vector2(0, 250 + rise), "TRUTH EXTRACTED", 1152.0, 64, Color(0.4, 1.0, 0.55, a))
	draw_string(font, Vector2(0, 300 + rise), "from " + who_name, HORIZONTAL_ALIGNMENT_CENTER, 1152.0, 26, Color(1, 1, 1, a * 0.9))
	var line_text := "Everyone has been questioned." if remaining <= 0 else ("%d more to question" % remaining if remaining != 1 else "1 more to question")
	draw_rect(Rect2(376, 336 + rise, 400, 3), Color(0.4, 1.0, 0.55, a * 0.7))
	Game.draw_bold(self, Vector2(0, 392 + rise), line_text, 1152.0, 34, Color(1.0, 0.92, 0.5, a))
	if end_t > hold + 1.6:
		var blink := 0.55 + 0.45 * sin(t * 4.0 + end_t * 4.0)
		draw_string(font, Vector2(0, 470), "Press SPACE", HORIZONTAL_ALIGNMENT_CENTER, 1152.0, 20, Color(1, 1, 1, blink))


## Shown once, before the very first fight: how to dodge and what the controls are.
func _draw_tutorial(font: Font) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, Vector2(1152, 648)), Color(0.02, 0.01, 0.05, 0.96))
	Game.draw_bold(self, Vector2(0, 110), "HOW TO PLAY", 1152.0, 56, Color(1.0, 0.92, 0.5))
	var lines := [
		["DODGE", "Stay inside the box and dodge everything they throw at you.", Color(1, 0.45, 0.5)],
		["MOVE", "WASD or Arrow Keys move your magnifying glass (diagonals too).", Color.WHITE],
		["PULSE", "SPACE or Click pulses the glass. Use it on a green Truth Node.", Color(0.4, 1.0, 0.55)],
		["WIN", "Fill the TRUTH bar before the clock runs out.", Color(0.4, 1.0, 0.55)],
		["LOSE", "Every hit costs 1 HP. Lose them all and they clam up.", Color(1, 0.45, 0.5)],
	]
	var y := 200.0
	for l in lines:
		Game.draw_bold(self, Vector2(140, y), l[0], 160.0, 28, l[2])
		draw_string(font, Vector2(300, y), l[1], HORIZONTAL_ALIGNMENT_LEFT, 740.0, 22, Color.WHITE)
		y += 62.0
	var blink := 0.55 + 0.45 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)
	draw_string(font, Vector2(0, 580), "Press SPACE to begin", HORIZONTAL_ALIGNMENT_CENTER, 1152.0, 26, Color(1, 1, 1, blink))


func _draw_speaker(font: Font, name: String, cx: float, col: Color, talking: bool, mood: String = "") -> void:
	var bob := sin(t * 3.0 + cx) * 3.0
	var talk_hop := absf(sin(t * 14.0)) * 4.0 if talking else 0.0
	var worry := clampf(meter / 100.0, 0.0, 1.0)         # they get more worried as the Truth Meter rises
	var kind := "worried" if (worry > 0.33 or mode_id == "confront") else "shape"
	if mood != "":
		kind = mood                                     # a reaction (evil grin / worried) overrides the usual face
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
	var title := "The Twins" if twin else (Game.display_title(name) if Game.NPCS.has(name) else "")
	Game.draw_bold(self, Vector2(cx - 90, 192.0), label, 180.0, 20)
	draw_string(font, Vector2(cx - 90, 210.0), title, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 13, Color(1, 1, 1, 0.75))


## Two speech bubbles for the twins: Fifi's on the left pointing right, Gigi's on the right pointing left.
## A bubble flashes red while its twin is grinning, and blue while they are worried.
func _draw_twin_bubbles(font: Font) -> void:
	for i in 2:
		var text: String = tline[i]
		if text == "":
			continue
		var bw := 340.0
		var bx := 40.0 if i == 0 else 772.0
		var bub := Rect2(bx, 40, bw, 100)
		var edge := Color.WHITE
		if tmood[i] == "grin":
			edge = Color(1.0, 0.35, 0.4)
		elif tmood[i] == "worried":
			edge = Color(0.55, 0.8, 1.0)
		draw_rect(bub, edge)
		draw_rect(bub.grow(-4), Color.BLACK)
		var ty := 96.0 if i == 0 else 96.0
		if i == 0:      # tail pointing right toward Fifi
			draw_colored_polygon(PackedVector2Array([Vector2(bx + bw, ty - 16), Vector2(bx + bw + 28, ty + 4), Vector2(bx + bw, ty + 16)]), edge)
		else:           # tail pointing left toward Gigi
			draw_colored_polygon(PackedVector2Array([Vector2(bx, ty - 16), Vector2(bx - 28, ty + 4), Vector2(bx, ty + 16)]), edge)
		Game.draw_bold(self, Vector2(bx + 10, 58), speakers[i], 120.0, 14, edge)
		var shown := mini(text.length(), int(float(tline_t[i]) * 38.0))
		draw_multiline_string(font, Vector2(bx + 14, 84), "* " + text.substr(0, shown), HORIZONTAL_ALIGNMENT_LEFT, bw - 28, 18, 3, Color.WHITE)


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
		var talking := i == who_speaks and state == "playing" and line_t < 2.5
		if twins:
			talking = state == "playing" and float(tline_t[i]) < 2.5 and String(tline[i]) != ""
		_draw_speaker(font, s, cx, Game.NPCS[s]["color"] if Game.NPCS.has(s) else Color(0.6, 0.8, 0.9), talking, String(tmood[i]) if twins else (smood if state == "playing" else ""))
	if twins:
		_draw_twin_bubbles(font)
	else:
		var shown := mini(line.length(), int(line_t * 38.0))
		var ending := state != "playing"
		var bw := 250.0 if ending else 360.0               # win / lose lines get a smaller box
		var bx := 576.0 + (130.0 if n == 1 else 190.0)
		var bub := Rect2(bx, 40, bw, 76.0 if ending else 96.0)
		var bedge := Color.WHITE
		if smood == "grin" and not ending:
			bedge = Color(1.0, 0.3, 0.35)                  # red when they hit you
		elif smood == "worried" and not ending:
			bedge = Color(0.45, 0.75, 1.0)                 # blue when you get a Truth Node
		draw_rect(bub, bedge)
		draw_rect(bub.grow(-4), Color.BLACK)
		draw_colored_polygon(PackedVector2Array([Vector2(bx, 80), Vector2(bx - 26, 96), Vector2(bx, 104)]), Color.WHITE)
		draw_multiline_string(font, Vector2(bx + 14, 68), "* " + line.substr(0, shown), HORIZONTAL_ALIGNMENT_LEFT, bw - 28, 18, 3, Color.WHITE)

	# Soul Box.
	draw_rect(BOX, Color(0, 0, 0))
	for a in attacks:
		if Atk.is_floor(a):                      # puddles, whirlpools and dough lie under the Truth Node
			Atk.draw(a, self, BOX.position, font)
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
		if not Atk.is_floor(a):
			Atk.draw(a, self, BOX.position, font)
	if pulse >= 0.0:
		var pr := 22.0 + 30.0 * (pulse / PULSE_TIME)
		draw_arc(BOX.position + soul, pr, 0.0, TAU, 32, Color(1, 1, 0.6, 1.0 - pulse / PULSE_TIME), 3.0)
	_draw_heart_pickup()
	_draw_glass(BOX.position + soul)
	if cuff_t > 0.0:
		Atk._draw_cuffs(self, BOX.position + soul + Vector2(0, 2), t * 6.0)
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
	var tip := "%s  |  Move: WASD/Arrows   Pulse: SPACE or click on a green Truth Node   Hearts heal" % mode["label"]
	draw_string(font, Vector2(BOX.position.x, y + 56), tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.7, 0.7))
	if Game.pet_found:
		draw_string(font, Vector2(BOX.position.x + 250, y + 28), "Rufus shield: %s" % ("READY" if shield_ready else "..."), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.5, 0.9, 1.0))
	if tutorial:
		_draw_tutorial(font)
	if state == "won":
		_draw_truth_card(font)
	elif state == "lost":
		draw_string(font, Vector2(BOX.position.x, 636), "They clam up. Press SPACE.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.3, 0.3))
