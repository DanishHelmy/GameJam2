extends Node2D
## Final boss: every townsperson gathers in front of the clocktower and attacks at once,
## each with their own signature pattern. There are no Truth Nodes here: pulse the glowing
## cages to FREE THE SLEEPERS. Fill the bar before your HP or the clock runs out.

const Atk := preload("res://scripts/attacks.gd")
const Barks := preload("res://scripts/barks.gd")

const BOX := Rect2(376, 232, 400, 290)
const GLASS_RADIUS := 8.0
const SPEED := 215.0
const MAX_HP := 6
const INVULN_TIME := 1.1
const SHIELD_RECHARGE := 5.0
const TIME_LIMIT := 90.0
const PULSE_TIME := 0.3
const PULSE_COOLDOWN := 0.35
const CAGE_LIFE := 5.0
const CAGE_GAP := 1.0
const CAGE_RADIUS := 20.0
const FREE_GAIN := 100.0 / 8.0
const MAX_ATTACKS := 12
const BAR_NAME := "FREE THE SLEEPERS"

var t := 0.0
var hp := MAX_HP
var invuln := 0.0
var shield_ready := false
var shield_timer := 0.0
var soul := Vector2.ZERO
var attacks: Array = []
var timers := {}            # npc -> seconds until their next attack
var freed := 0
var meter := 0.0
var cage_pos := Vector2.ZERO
var cage_age := 0.0
var cage_active := false
var cage_gap := 1.5
var pulse := -1.0
var pulse_cd := 0.0
var flash := 0.0
var shake := 0.0
var line := ""
var line_t := 0.0
var line_i := 0
var state := "intro"        # intro / playing / won / lost
var state_t := 0.0
var rng := RandomNumberGenerator.new()
var space_was_down := true


func _ready() -> void:
	rng.randomize()
	soul = BOX.size / 2.0
	shield_ready = Game.pet_found
	for i in Game.ORDER.size():
		timers[Game.ORDER[i]] = 1.5 + i * 0.5
	line = "* The whole town stands before the clocktower. Smiling. Humming."


func _say(text: String) -> void:
	line = text
	line_t = 0.0


func _bark() -> void:
	var who: String = Game.ORDER[rng.randi() % Game.ORDER.size()]
	var lines: Array = Barks.lines_for(who, 3)
	var l: String = lines[rng.randi() % lines.size()]
	if ": " in l:
		l = l.substr(l.find(": ") + 2)
	_say("* %s: %s" % [who, l])


func _process(delta: float) -> void:
	var space := Input.is_key_pressed(KEY_SPACE)
	var space_pressed := space and not space_was_down
	space_was_down = space
	flash = maxf(0.0, flash - delta)
	shake = maxf(0.0, shake - delta)
	line_t += delta
	state_t += delta
	if state == "intro":
		if state_t > 0.6 and space_pressed:
			state = "playing"
			state_t = 0.0
			_bark()
		queue_redraw()
		return
	if state != "playing":
		if state_t > 0.6 and space_pressed:
			Game.reset_run()
			get_tree().change_scene_to_file("res://scenes/town.tscn")
			return
		queue_redraw()
		return

	t += delta
	invuln = maxf(0.0, invuln - delta)
	pulse_cd = maxf(0.0, pulse_cd - delta)
	if line_t > 3.6:
		_bark()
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

	# Every townsperson attacks on their own clock, with their own signature pattern.
	var ramp := 1.0 + clampf(t / TIME_LIMIT, 0.0, 1.0) * 0.6
	for n in Game.ORDER:
		timers[n] -= delta
		if timers[n] <= 0.0 and attacks.size() < MAX_ATTACKS:
			var kinds: Array = Barks.kinds_for(n)
			var k: String = kinds[rng.randi() % kinds.size()]
			attacks.append_array(Atk.make(k, rng, soul, 1.15, 1.0))
			timers[n] = rng.randf_range(4.2, 6.0) / ramp
		elif timers[n] <= 0.0:
			timers[n] = 0.6
	for a in attacks:
		Atk.update(a, delta, rng)
	attacks = attacks.filter(func(a): return not a.get("dead", false))
	if invuln <= 0.0:
		for a in attacks:
			if Atk.hits(a, soul, GLASS_RADIUS):
				invuln = INVULN_TIME
				shake = 0.25
				if shield_ready:
					shield_ready = false
					shield_timer = SHIELD_RECHARGE
				else:
					hp -= 1
					flash = 0.2
					if hp <= 0:
						state = "lost"
						state_t = 0.0
						_say("* The town hums on. The tower keeps its sleepers.")
				break

	_update_cage(delta)
	if state == "playing" and freed >= 8:
		state = "won"
		state_t = 0.0
		_say("* The clocktower bell rings out. One by one, the sleepers wake.")
	elif state == "playing" and t >= TIME_LIMIT:
		state = "lost"
		state_t = 0.0
		_say("* Midnight strikes. The tower hums, and the town forgets you.")
	queue_redraw()


func _update_cage(delta: float) -> void:
	if not cage_active:
		cage_gap -= delta
		if cage_gap <= 0.0:
			cage_active = true
			cage_age = 0.0
			cage_pos = Vector2(rng.randf_range(34, BOX.size.x - 34), rng.randf_range(34, BOX.size.y - 34))
			if cage_pos.distance_to(soul) < 80.0:
				cage_pos = BOX.size - cage_pos
		return
	cage_age += delta
	if pulse >= 0.0:
		var pr := 22.0 + 30.0 * (pulse / PULSE_TIME)
		if soul.distance_to(cage_pos) <= pr + CAGE_RADIUS * 0.6:
			freed += 1
			meter = minf(100.0, meter + FREE_GAIN)
			cage_active = false
			cage_gap = CAGE_GAP
			flash = 0.0
			return
	if cage_age >= CAGE_LIFE:      # the sleeper is dragged back under: you lose some progress
		meter = maxf(0.0, meter - FREE_GAIN * 0.5)
		freed = maxi(0, freed - (1 if meter < FREE_GAIN * freed else 0))
		cage_active = false
		cage_gap = CAGE_GAP


# ---------------------------------------------------------------- drawing

func _draw_glass(p: Vector2) -> void:
	if invuln > 0.0 and int(t * 20.0) % 2 == 0:
		return
	draw_line(p + Vector2(6, 6), p + Vector2(19, 19), Color("3b2a3f"), 7.0)
	draw_line(p + Vector2(6, 6), p + Vector2(19, 19), Color(0.75, 0.5, 0.25), 4.0)
	draw_circle(p, 11.0, Color("3b2a3f"))
	draw_circle(p, 9.0, Color(0.7, 0.9, 1.0, 0.55))
	draw_arc(p, 9.0, 0.0, TAU, 20, Color(1.0, 0.85, 0.3), 2.5)
	draw_arc(p, 5.0, PI * 1.1, PI * 1.5, 6, Color(1, 1, 1, 0.9), 2.0)
	if shield_ready:
		draw_arc(p, 20.0, 0.0, TAU, 32, Color(0.5, 0.9, 1.0, 0.9), 2.0)


func _draw_face(font: Font, name: String, cx: float, col: Color, idx: int) -> void:
	var y := 118.0 + sin(t * 3.0 + idx) * 3.0
	draw_circle(Vector2(cx, y), 29.0, Color("3b2a3f"))
	draw_circle(Vector2(cx, y), 26.0, col)
	draw_circle(Vector2(cx - 9, y - 5), 3.5, Color.WHITE)
	draw_circle(Vector2(cx + 9, y - 5), 3.5, Color.WHITE)
	draw_circle(Vector2(cx - 9, y - 5), 1.8, Color.BLACK)
	draw_circle(Vector2(cx + 9, y - 5), 1.8, Color.BLACK)
	draw_line(Vector2(cx - 13, y - 13), Vector2(cx - 5, y - 10), Color("3b2a3f"), 2.0)
	draw_line(Vector2(cx + 13, y - 13), Vector2(cx + 5, y - 10), Color("3b2a3f"), 2.0)
	draw_circle(Vector2(cx, y + 10), 3.0 + 2.0 * absf(sin(t * 6.0 + idx)), Color("3b2a3f"))
	draw_string(font, Vector2(cx - 48, y + 46), name.get_slice(" ", name.count(" ")), HORIZONTAL_ALIGNMENT_CENTER, 96, 11, Color.WHITE)


func _draw_cage(p: Vector2) -> void:
	var wob := 0.5 + 0.5 * sin(t * 6.0)
	draw_circle(p, CAGE_RADIUS + 8.0 + 4.0 * wob, Color(0.4, 0.9, 1.0, 0.2))
	draw_circle(p, 14.0, Color("3b2a3f"))
	draw_circle(p, 11.0, Color(0.95, 0.85, 0.7))             # the sleeper inside
	draw_line(p + Vector2(-5, -2), p + Vector2(-1, -2), Color("3b2a3f"), 1.5)
	draw_line(p + Vector2(1, -2), p + Vector2(5, -2), Color("3b2a3f"), 1.5)
	for i in range(-2, 3):                                    # cage bars
		draw_line(p + Vector2(i * 7, -20), p + Vector2(i * 7, 20), Color(0.8, 0.85, 1.0), 2.0)
	draw_rect(Rect2(p + Vector2(-20, -22), Vector2(40, 4)), Color(0.8, 0.85, 1.0))
	draw_rect(Rect2(p + Vector2(-20, 18), Vector2(40, 4)), Color(0.8, 0.85, 1.0))
	draw_arc(p, CAGE_RADIUS + 14.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - cage_age / CAGE_LIFE), 24, Color(0.4, 0.9, 1.0, 0.6), 2.0)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var shk := Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4)) if shake > 0.0 else Vector2.ZERO
	draw_set_transform(shk, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2.ZERO, Vector2(1152, 648)), Color(0.02, 0.02, 0.07))
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(1152, 648)), Color(1, 0.1, 0.2, flash * 1.2))

	# The whole town in a row above the box.
	var n := Game.ORDER.size()
	for i in n:
		var name: String = Game.ORDER[i]
		_draw_face(font, name, 140.0 + i * (872.0 / (n - 1)), Game.NPCS[name]["color"], i)

	# Narration box.
	var shown := mini(line.length(), int(line_t * 42.0))
	var nb := Rect2(376, 18, 400, 52)
	draw_rect(nb, Color.WHITE)
	draw_rect(nb.grow(-3), Color.BLACK)
	draw_multiline_string(font, Vector2(nb.position.x + 10, nb.position.y + 22), line.substr(0, shown), HORIZONTAL_ALIGNMENT_LEFT, nb.size.x - 20, 14, 2, Color.WHITE)

	draw_rect(BOX, Color(0, 0, 0))
	if state != "intro":
		if cage_active:
			_draw_cage(BOX.position + cage_pos)
		for a in attacks:
			Atk.draw(a, self, BOX.position, font)
		if pulse >= 0.0:
			var pr := 22.0 + 30.0 * (pulse / PULSE_TIME)
			draw_arc(BOX.position + soul, pr, 0.0, TAU, 32, Color(1, 1, 0.6, 1.0 - pulse / PULSE_TIME), 3.0)
	_draw_glass(BOX.position + soul)
	draw_rect(BOX, Color.WHITE, false, 4.0)

	var y := BOX.end.y + 26
	draw_string(font, Vector2(BOX.position.x, y), "INVESTIGATOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_string(font, Vector2(BOX.position.x + 130, y), "HP", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	draw_rect(Rect2(BOX.position.x + 155, y - 14, 16 * MAX_HP, 16), Color(0.7, 0.1, 0.2))
	draw_rect(Rect2(BOX.position.x + 155, y - 14, 16 * hp, 16), Color(1, 0.9, 0.2))
	draw_string(font, Vector2(BOX.position.x + 270, y), "%d / %d" % [hp, MAX_HP], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_string(font, Vector2(BOX.position.x + 335, y), "%2ds" % maxi(0, int(TIME_LIMIT - t)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.8, 0.8, 0.8))
	draw_string(font, Vector2(BOX.position.x, y + 28), BAR_NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.5, 0.9, 1.0))
	draw_rect(Rect2(BOX.position.x + 150, y + 14, 250, 16), Color(0.15, 0.15, 0.15))
	draw_rect(Rect2(BOX.position.x + 150, y + 14, 2.5 * meter, 16), Color(0.4, 0.9, 1.0))
	draw_rect(Rect2(BOX.position.x + 150, y + 14, 250, 16), Color.WHITE, false, 2.0)
	draw_string(font, Vector2(BOX.position.x, y + 56), "Move: WASD/Arrows   Pulse: SPACE over a glowing cage   Freed: %d / 8" % freed, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.7, 0.7))
	if state == "intro":
		draw_string(font, Vector2(BOX.position.x, 636), "FINAL CONFRONTATION - press SPACE", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.9, 0.3))
	elif state == "won":
		draw_string(font, Vector2(BOX.position.x - 60, 636), "THE SLEEPERS ARE FREE. Your brother takes your hand.  SPACE: play again", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.3, 1, 0.4))
	elif state == "lost":
		draw_string(font, Vector2(BOX.position.x, 636), "The town closes in.  SPACE: try again", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.3, 0.3))
