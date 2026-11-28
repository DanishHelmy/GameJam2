extends Node2D
## Final boss: every townsperson gathers in front of the clocktower and attacks at once,
## each with their own signature pattern. There are no Truth Nodes here: pulse the glowing
## cages to FREE THE SLEEPERS. Fill the bar before your HP or the clock runs out.

const Atk := preload("res://scripts/attacks.gd")
const Barks := preload("res://scripts/barks.gd")
const Burst := preload("res://scripts/burst.gd")
const DogSprite := preload("res://scripts/dog_sprite.gd")

const BOX := Rect2(376, 232, 400, 290)
const GLASS_RADIUS := 8.0
const SPEED := 215.0
const MAX_HP := 6
const HEART_GAP := {"probe": 22.0, "charm": 22.0, "confront": 22.0}
const HEART_LIFE := 7.0
const INVULN_TIME := 1.1
const SHIELD_RECHARGE := 5.0
const TIME_LIMIT := 260.0
const MIN_FIGHT := 120.0         # the final fight can not be won sooner than this
const PULSE_TIME := 0.3
const PULSE_COOLDOWN := 0.35
const CAGE_LIFE := 6.0
const CAGE_GAP := 16.3           # a pause between sleepers: this is what stretches the fight past two minutes
const CAGE_RADIUS := 20.0
const FREE_GAIN := 100.0 / 8.0
const MAX_ATTACKS := 7
const BAR_NAME := "FREE THE SLEEPERS"
const DOG_SPEED := 300.0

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
var bursts: Array = []
var box_glow := 0.0
var shake := 0.0
var dog_state := "none"      # none / follow / dash / free / leave / gone
var dog_helped := 0
var dog_pos := Vector2.ZERO  # box-local
var dog_wait := 2.0          # seconds before the dog will go for a cage
var dog_t := 0.0
var heart_active := false
var heart_pos := Vector2.ZERO
var heart_age := 0.0
var heart_gap := 10.0
const mode_id := "probe"
var cuff_t := 0.0
var whirl_next := 0.0
var spawn_gap := 0.0                     # at most one new attack every so often, whoever it is
var line := ""
var line_t := 0.0
var line_i := 0
var state := "intro"        # intro / playing / won / lost
var state_t := 0.0
var rng := RandomNumberGenerator.new()
var space_was_down := true


func _ready() -> void:
	Sfx.music("final")
	rng.randomize()
	soul = BOX.size / 2.0
	shield_ready = Game.pet_found
	if Game.pet_found:
		dog_state = "follow"
		dog_pos = soul + Vector2(-26, 14)
	for i in Game.ORDER.size():
		timers[Game.ORDER[i]] = 2.0 + i * 4.0           # they join in one at a time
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
	box_glow = maxf(0.0, box_glow - delta * 3.0)
	for bu in bursts:
		Burst.update(bu, delta)
	bursts = bursts.filter(func(bu): return not bu["dead"])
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
		if state_t > 1.2 and space_pressed:
			Game.boss_result = state                     # "won" / "lost": read by the ending screen
			Game.end_stats = {"freed": freed, "cracked": Game.cracked_count(), "dog": Game.pet_found, "dog_helped": dog_helped}
			get_tree().change_scene_to_file("res://scenes/ending.tscn")
			return
		queue_redraw()
		return

	t += delta
	invuln = maxf(0.0, invuln - delta)
	pulse_cd = maxf(0.0, pulse_cd - delta)
	if line_t > 3.6:
		_bark()
	_update_dog(delta)
	_update_heart(delta)
	if dog_state != "none" and dog_state != "gone" and dog_state != "leave" and not shield_ready:
		shield_timer -= delta
		if shield_timer <= 0.0:
			shield_ready = true

	var dir := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
			- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
			- float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	cuff_t = maxf(0.0, cuff_t - delta)
	soul += dir.normalized() * SPEED * (0.0 if cuff_t > 0.0 else 1.0) * delta
	soul = Atk.block(attacks, soul, GLASS_RADIUS).clamp(Vector2(GLASS_RADIUS, GLASS_RADIUS), BOX.size - Vector2(GLASS_RADIUS, GLASS_RADIUS))

	if space_pressed and pulse_cd <= 0.0:
		pulse = 0.0
		pulse_cd = PULSE_COOLDOWN + PULSE_TIME
	if pulse >= 0.0:
		pulse += delta
		if pulse > PULSE_TIME:
			pulse = -1.0

	# Every townsperson attacks on their own clock, with their own signature pattern.
	var ramp := 1.0 + clampf(t / TIME_LIMIT, 0.0, 1.0) * 0.6
	spawn_gap = maxf(0.0, spawn_gap - delta)
	for n in Game.ORDER:
		timers[n] -= delta
		if timers[n] <= 0.0 and spawn_gap > 0.0:
			timers[n] = 0.4
		elif timers[n] <= 0.0 and attacks.size() < MAX_ATTACKS:
			var kinds: Array = Barks.kinds_for(n)
			var k: String = kinds[rng.randi() % kinds.size()]
			if k == "pinfall" and attacks.any(func(x): return x["kind"] == "pinfall"):
				k = "scissor"
			if k == "whirl" and (t < whirl_next or attacks.any(func(x): return x["kind"] == "whirl")):
				k = "fish"                  # one whirlpool at a time, with a pause between
			if k == "whirl":
				whirl_next = t + Atk.WHIRL_LIFE + 0.9 + Atk.WHIRL_GAP
			if k == "fish" and attacks.any(func(x): return x["kind"] == "fish"):
				timers[n] = 0.5
				continue
			attacks.append_array(Atk.make(k, rng, soul, 1.15, 1.0, int(t / TIME_LIMIT * 2.0)))
			Sfx.play("shoot")
			spawn_gap = 1.3
			timers[n] = rng.randf_range(6.0, 8.5) / ramp
		elif timers[n] <= 0.0:
			timers[n] = 0.6
	for a in attacks:
		Atk.update(a, delta, rng)
	attacks = attacks.filter(func(a): return not a.get("dead", false))
	if cuff_t <= 0.0 and Atk.cuff_hit(attacks, soul, GLASS_RADIUS):
		cuff_t = Atk.CUFF_LOCK
		Sfx.play("shoot")
	if invuln <= 0.0:
		for a in attacks:
			if Atk.hits(a, soul, GLASS_RADIUS):
				invuln = INVULN_TIME
				shake = 0.25
				Sfx.play("hit")
				if shield_ready:
					shield_ready = false
					shield_timer = SHIELD_RECHARGE
				else:
					hp -= 1
					flash = 0.2
					if hp <= 0:
						state = "lost"
						state_t = 0.0
						Sfx.stop_music()
						Sfx.play("lose")
						_say("* The town hums on. The tower keeps its sleepers.")
				break

	_update_cage(delta)
	if state == "playing" and freed >= 8 and t >= MIN_FIGHT:
		state = "won"
		Sfx.stop_music()
		Sfx.play("win")
		state_t = 0.0
		_say("* The clocktower bell rings out. One by one, the sleepers wake.")
	elif state == "playing" and t >= TIME_LIMIT:
		state = "lost"
		state_t = 0.0
		Sfx.stop_music()
		Sfx.play("lose")
		_say("* Midnight strikes. The tower hums, and the town forgets you.")
	queue_redraw()


func _free_cage(label: String) -> void:
	freed += 1
	bursts.append(Burst.make(BOX.position + cage_pos, label, Color(0.45, 0.9, 1.0), rng))
	Sfx.play("collect")
	box_glow = 1.0
	shake = maxf(shake, 0.12)
	meter = minf(100.0, meter + FREE_GAIN)
	cage_active = false
	cage_gap = CAGE_GAP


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



## The dog trails you, dashes to a cage to free it (at most DOG_HELPS times), then runs out of the box.
func _update_dog(delta: float) -> void:
	if dog_state == "none" or dog_state == "gone":
		return
	dog_t += delta
	match dog_state:
		"follow":
			var want := soul + Vector2(-26, 14)
			dog_pos = dog_pos.move_toward(want, DOG_SPEED * 0.8 * delta)
			dog_wait -= delta
			if cage_active and dog_wait <= 0.0 and cage_age > 0.4 and cage_age < CAGE_LIFE - 1.4 and dog_helped < Game.DOG_HELPS:
				dog_state = "dash"
		"dash":
			if not cage_active:
				dog_state = "follow"           # you got there first
				dog_wait = 1.0
			else:
				dog_pos = dog_pos.move_toward(cage_pos, DOG_SPEED * delta)
				if dog_pos.distance_to(cage_pos) < 12.0:
					_free_cage("DOG FREED!")
					dog_helped += 1
					dog_wait = 4.0
					if dog_helped >= Game.DOG_HELPS:
						dog_state = "leave"
						_say("* Rufus gives one last bark, then bolts out of the box. It has done all it can.")
						shield_ready = false      # it takes its shield with it
					else:
						dog_state = "follow"
		"leave":
			var out := Vector2(-90.0, dog_pos.y)                # runs off the left edge of the box
			dog_pos = dog_pos.move_toward(out, DOG_SPEED * 1.2 * delta)
			if dog_pos.x <= -60.0:
				dog_state = "gone"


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
			_free_cage("FREED!")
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
	var bob := sin(t * 3.0 + idx) * 3.0
	var tx: Texture2D = Game.sprite(name, "worried" if t > 0.0 else "shape")
	if tx == null:
		draw_circle(Vector2(cx, 118.0), 26.0, col)
	else:
		var h := 70.0
		var sz := Vector2(float(tx.get_width()) * h / float(tx.get_height()), h)
		draw_circle(Vector2(cx, 160.0 + bob), sz.x * 0.38, Color(0, 0, 0, 0.3))
		draw_texture_rect(tx, Rect2(Vector2(cx - sz.x / 2.0, 160.0 + bob - sz.y), sz), false)
	Game.draw_bold(self, Vector2(cx - 52, 176.0), Game.display_name(name).get_slice(" ", Game.display_name(name).count(" ")), 104.0, 14)


func _draw_dog(p: Vector2, running: bool) -> void:
	var pose := DogSprite.Pose.RUN if running else (DogSprite.Pose.WAG if int(t * 0.7) % 2 == 0 else DogSprite.Pose.STAND)
	var face_right := true if dog_state != "leave" else false              # runs off the left edge facing left
	if dog_state == "dash":
		face_right = cage_pos.x > dog_pos.x
	DogSprite.draw(self, p + Vector2(0, 16), pose, t, face_right, 1.5)
	if shield_ready and dog_state != "leave":
		draw_arc(p + Vector2(0, -4), 24.0, 0.0, TAU, 28, Color(0.5, 0.9, 1.0, 0.45), 2.0)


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
	var font := Game.ui_font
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
	if dog_state != "none" and dog_state != "gone":
		_draw_dog(BOX.position + dog_pos, dog_state == "dash" or dog_state == "leave")
	_draw_heart_pickup()
	_draw_glass(BOX.position + soul)
	if cuff_t > 0.0:
		Atk._draw_cuffs(self, BOX.position + soul + Vector2(0, 2), t * 6.0)
	for bu in bursts:
		Burst.draw(bu, self, font)
	draw_rect(BOX, Color.WHITE.lerp(Color(0.45, 0.9, 1.0), box_glow), false, 4.0 + 4.0 * box_glow)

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
	draw_string(font, Vector2(BOX.position.x, y + 56), "Move: WASD/Arrows   Pulse: SPACE over a glowing cage   Freed: %d / 8%s" % [freed, ("   Rufus helps left: %d" % (Game.DOG_HELPS - dog_helped)) if Game.pet_found and dog_helped < Game.DOG_HELPS else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.7, 0.7))
	if state == "intro":
		draw_string(font, Vector2(BOX.position.x, 636), "FINAL CONFRONTATION - press SPACE", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.9, 0.3))
	elif state == "won":
		draw_string(font, Vector2(BOX.position.x - 60, 636), "THE SLEEPERS ARE FREE.  SPACE: continue", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.3, 1, 0.4))
	elif state == "lost":
		draw_string(font, Vector2(BOX.position.x, 636), "The town closes in.  SPACE: continue", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.3, 0.3))
