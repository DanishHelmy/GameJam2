extends RefCounted
## Capture effect for a Truth Node (and the boss's cages): expanding rings, a spark burst,
## a bright core flash and a rising "+TRUTH" label. Keep a list of these and call
## update() / draw() every frame; remove entries once dead.

const LIFE := 0.9


static func make(pos: Vector2, label: String, col: Color, rng: RandomNumberGenerator) -> Dictionary:
	var sparks := []
	for i in 22:
		var ang := rng.randf() * TAU
		sparks.append({"v": Vector2.from_angle(ang) * rng.randf_range(80.0, 230.0), "size": rng.randf_range(2.5, 5.5),
			"star": i % 4 == 0})
	return {"pos": pos, "t": 0.0, "label": label, "col": col, "sparks": sparks, "dead": false}


static func update(b: Dictionary, delta: float) -> void:
	b["t"] += delta
	if b["t"] >= LIFE:
		b["dead"] = true


static func draw(b: Dictionary, c: CanvasItem, font: Font) -> void:
	var t: float = b["t"]
	var k := clampf(t / LIFE, 0.0, 1.0)
	var pos: Vector2 = b["pos"]
	var col: Color = b["col"]
	var fade := 1.0 - k
	# Bright core flash, quick and soft.
	if t < 0.22:
		var f := 1.0 - t / 0.22
		c.draw_circle(pos, 16.0 + 30.0 * (1.0 - f), Color(1, 1, 1, 0.85 * f))
		c.draw_circle(pos, 8.0 + 14.0 * (1.0 - f), Color(col.r, col.g, col.b, f))
	# Two expanding rings, the second a beat later.
	var r1 := 14.0 + 80.0 * (1.0 - pow(1.0 - minf(t / 0.55, 1.0), 3.0))
	c.draw_arc(pos, r1, 0.0, TAU, 40, Color(col.r, col.g, col.b, clampf(1.0 - t / 0.55, 0.0, 1.0)), 5.0)
	if t > 0.08:
		var r2 := 10.0 + 55.0 * (1.0 - pow(1.0 - minf((t - 0.08) / 0.5, 1.0), 3.0))
		c.draw_arc(pos, r2, 0.0, TAU, 32, Color(1, 1, 1, clampf(1.0 - (t - 0.08) / 0.5, 0.0, 1.0)), 3.0)
	# Sparks fly out, slow down and fall a little.
	for s in b["sparks"]:
		var v: Vector2 = s["v"]
		var drag := 1.0 - 0.75 * k
		var sp: Vector2 = pos + v * t * drag + Vector2(0, 60.0 * t * t)
		var sz: float = float(s["size"]) * (1.0 - 0.6 * k)
		var sc := Color(col.r, col.g, col.b, fade)
		if s["star"]:
			c.draw_line(sp + Vector2(-sz * 1.6, 0), sp + Vector2(sz * 1.6, 0), Color(1, 1, 1, fade), 2.0)
			c.draw_line(sp + Vector2(0, -sz * 1.6), sp + Vector2(0, sz * 1.6), Color(1, 1, 1, fade), 2.0)
		else:
			c.draw_circle(sp, sz, sc)
	# Rising label.
	var up := 46.0 * (1.0 - pow(1.0 - minf(t / 0.6, 1.0), 2.0))
	var txt: String = b["label"]
	c.draw_string(font, pos + Vector2(-38, -22 - up) + Vector2(2, 2), txt, HORIZONTAL_ALIGNMENT_CENTER, 76, 18, Color(0, 0, 0, fade))
	c.draw_string(font, pos + Vector2(-38, -22 - up), txt, HORIZONTAL_ALIGNMENT_CENTER, 76, 18, Color(1, 1, 1, fade))
