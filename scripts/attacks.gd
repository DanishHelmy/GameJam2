extends RefCounted
## Telegraphed attack patterns for the interrogation Soul Box (box-local coordinates).
## Every attack is a Dictionary: it shows a warning for "tele" seconds, then strikes.

const SIZE := Vector2(400, 290)
const WARN := Color(1.0, 0.35, 0.3)


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 == 0.0:
		return p.distance_to(a)
	return p.distance_to(a + ab * clampf((p - a).dot(ab) / l2, 0.0, 1.0))


static func _flash(t: float) -> float:
	return 0.55 + 0.35 * sin(t * 22.0)


## Line through q at `ang`, clipped to the box expanded by `pad`. Returns [entry, exit].
static func _line_through(q: Vector2, ang: float, pad: float = 40.0) -> Array:
	var d := Vector2.from_angle(ang)
	var lo := Vector2(-pad, -pad)
	var hi := SIZE + Vector2(pad, pad)
	var u0 := -INF
	var u1 := INF
	for axis in 2:
		var dv: float = d[axis]
		var qv: float = q[axis]
		if absf(dv) < 0.0001:
			continue
		var ua: float = (lo[axis] - qv) / dv
		var ub: float = (hi[axis] - qv) / dv
		u0 = maxf(u0, minf(ua, ub))
		u1 = minf(u1, maxf(ua, ub))
	return [q + d * u0, q + d * u1]


## Random attack angle: straight lanes and true diagonals.
static func _pick_angle(rng: RandomNumberGenerator) -> float:
	var angs := [0.0, 90.0, 45.0, 135.0, 30.0, 150.0, 60.0, 120.0, 45.0, 135.0]
	var a: float = angs[rng.randi() % angs.size()]
	return deg_to_rad(a + (180.0 if rng.randf() < 0.5 else 0.0))


## Builds one or more attacks. sp = speed multiplier, tl = telegraph-time multiplier.
static func make(kind: String, rng: RandomNumberGenerator, soul: Vector2, sp: float, tl: float) -> Array:
	var W := SIZE.x
	var H := SIZE.y
	match kind:
		"scissor":     # tailor: laser guide line at any angle, then a fast snip along it
			var aim := rng.randf() < 0.7
			var q := (soul + Vector2(rng.randf_range(-25, 25), rng.randf_range(-25, 25))) if aim else Vector2(rng.randf_range(20, W - 20), rng.randf_range(20, H - 20))
			var ends := _line_through(q.clamp(Vector2(15, 15), SIZE - Vector2(15, 15)), _pick_angle(rng))
			return [{"kind": kind, "t": 0.0, "tele": 0.7 * tl, "life": 0.7 * tl + 0.45, "dur": 0.3, "p0": ends[0], "p1": ends[1]}]
		"hammer":      # blacksmith: ground marker, slam, shockwave
			var pos := (soul + Vector2(rng.randf_range(-55, 55), rng.randf_range(-55, 55))).clamp(Vector2(50, 50), SIZE - Vector2(50, 50))
			return [{"kind": kind, "t": 0.0, "tele": 0.75 * tl, "life": 0.75 * tl + 0.75, "pos": pos}]
		"rocks":       # twins: stones from opposite sides
			var ya := rng.randf_range(30, H - 30)
			var yb := rng.randf_range(30, H - 30)
			var left := Vector2(-12, ya)
			var right := Vector2(W + 12, yb)
			var top := Vector2(rng.randf_range(40, W - 40), -12)
			var rocks := [
				{"p": left, "v": (soul - left).normalized() * 250.0 * sp},
				{"p": right, "v": (soul - right + Vector2(rng.randf_range(-60, 60), 0)).normalized() * 250.0 * sp},
				{"p": top, "v": (soul - top + Vector2(rng.randf_range(-40, 40), 0)).normalized() * 230.0 * sp}]
			return [{"kind": kind, "t": 0.0, "tele": 0.45 * tl, "life": 0.45 * tl + 3.2, "rocks": rocks}]
		"money":       # mayor: fluttering bills
			var bills := []
			for i in 6:
				bills.append({"x": rng.randf_range(30, W - 30), "vy": (110.0 + rng.randf_range(0, 50)) * sp,
					"amp": rng.randf_range(20, 45), "ph": rng.randf_range(0, TAU), "p": Vector2(-99, -99)})
			return [{"kind": kind, "t": 0.0, "tele": 0.5 * tl, "life": 0.5 * tl + 5.5, "bills": bills}]
		"syringe":     # doctor: needle thrust along a marked lane, straight or diagonal
			var q2 := (soul + Vector2(rng.randf_range(-20, 20), rng.randf_range(-20, 20))).clamp(Vector2(20, 20), SIZE - Vector2(20, 20))
			var line := _line_through(q2, _pick_angle(rng))
			var dvec: Vector2 = (line[1] - line[0])
			return [{"kind": kind, "t": 0.0, "tele": 0.65 * tl, "life": 0.65 * tl + dvec.length() / (700.0 * sp) + 0.15,
				"start": line[0], "end": line[1], "speed": 700.0 * sp}]
		"splash":      # doctor: chemical puddle
			var sp_pos := (soul + Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60))).clamp(Vector2(65, 65), SIZE - Vector2(65, 65))
			return [{"kind": kind, "t": 0.0, "tele": 0.7 * tl, "life": 0.7 * tl + 2.0, "pos": sp_pos}]
		"baton":       # constable: swing arc, then a heavy sweep
			var pivots := [[Vector2(0, H / 2), 0.0], [Vector2(W, H / 2), PI], [Vector2(W / 2, 0), PI / 2], [Vector2(W / 2, H), -PI / 2]]
			var pick: Array = pivots[rng.randi() % 4]
			return [{"kind": kind, "t": 0.0, "tele": 0.75 * tl, "life": 0.75 * tl + 0.5, "pivot": pick[0], "c": pick[1],
				"sign": 1.0 if rng.randf() < 0.5 else -1.0}]
		"fish":        # fisherman: flopping fish
			var fish := []
			for i in (2 + rng.randi() % 2):
				var from_left := rng.randf() < 0.5
				fish.append({"p": Vector2(-8 if from_left else W + 8, H - 24),
					"v": Vector2((170.0 if from_left else -170.0) * sp, -330.0)})
			return [{"kind": kind, "t": 0.0, "tele": 0.55 * tl, "life": 0.55 * tl + 5.5, "fish": fish}]
	# Generic bars for everyone else: sweep / slash / rain.
	var k := kind
	if k == "mix":
		k = ["sweep", "slash", "rain"][rng.randi() % 3]
	var spd := 170.0 * sp
	var pos2: Vector2
	var vel: Vector2
	var size: Vector2
	var col := Color(0.95, 0.5, 0.2)
	if k == "sweep":
		if rng.randf() < 0.5:
			var left2 := rng.randf() < 0.5
			pos2 = Vector2(-70 if left2 else W + 10, rng.randf_range(20, H - 40))
			vel = Vector2(spd if left2 else -spd, 0)
			size = Vector2(60, 22)
		else:
			var up := rng.randf() < 0.5
			pos2 = Vector2(rng.randf_range(20, W - 40), H + 10 if up else -70)
			vel = Vector2(0, -spd if up else spd)
			size = Vector2(22, 60)
	elif k == "slash":
		var fl := rng.randf() < 0.5
		pos2 = Vector2(-50 if fl else W + 10, rng.randf_range(-20, H * 0.6))
		vel = Vector2(spd * 1.25 * (1.0 if fl else -1.0), spd * rng.randf_range(0.3, 0.8))
		size = Vector2(44, 10)
		col = Color(0.9, 0.9, 1.0)
	else:
		pos2 = Vector2(rng.randf_range(10, W - 34), -30)
		vel = Vector2(0, spd * rng.randf_range(0.9, 1.3))
		size = Vector2(24, 24)
		col = Color(0.95, 0.85, 0.3)
	var mark := (pos2 + size / 2.0).clamp(Vector2(14, 14), SIZE - Vector2(14, 14))
	return [{"kind": "rect", "t": 0.0, "tele": 0.4 * tl, "life": 0.4 * tl + 6.0, "pos": pos2, "vel": vel, "size": size, "col": col, "mark": mark}]


static func update(a: Dictionary, delta: float, rng: RandomNumberGenerator) -> void:
	a["t"] += delta
	var t: float = a["t"]
	var tele: float = a["tele"]
	if t >= float(a["life"]):
		a["dead"] = true
		return
	if t < tele:
		return
	var tt := t - tele
	match a["kind"]:
		"rocks":
			for r in a["rocks"]:
				r["p"] += r["v"] * delta
		"money":
			for b in a["bills"]:
				b["p"] = Vector2(float(b["x"]) + float(b["amp"]) * sin(float(b["ph"]) + tt * 2.5), -20.0 + float(b["vy"]) * tt)
		"fish":
			for f in a["fish"]:
				var v: Vector2 = f["v"]
				var p: Vector2 = f["p"]
				v.y += 520.0 * delta
				p += v * delta
				if p.y > SIZE.y - 22:
					p.y = SIZE.y - 22
					v.y = -(220.0 + rng.randf_range(0, 130))
					v.x += rng.randf_range(-60, 60)
				if p.x < 8:
					p.x = 8
					v.x = absf(v.x)
				elif p.x > SIZE.x - 8:
					p.x = SIZE.x - 8
					v.x = -absf(v.x)
				f["v"] = v
				f["p"] = p
		"rect":
			a["pos"] += a["vel"] * delta


static func hits(a: Dictionary, p: Vector2, rad: float) -> bool:
	var t: float = a["t"]
	var tele: float = a["tele"]
	if t < tele:
		return false
	var tt := t - tele
	match a["kind"]:
		"scissor":
			return tt <= float(a["dur"]) and _seg_dist(p, a["p0"], a["p1"]) <= 7.0 + rad
		"hammer":
			var d := p.distance_to(a["pos"])
			if tt <= 0.15:
				return d <= 44.0 + rad
			return tt <= 0.7 and absf(d - (44.0 + (tt - 0.15) / 0.55 * 80.0)) <= 7.0 + rad
		"rocks":
			for r in a["rocks"]:
				if p.distance_to(r["p"]) <= 9.0 + rad:
					return true
		"money":
			for b in a["bills"]:
				if p.distance_to(b["p"]) <= 22.0 + rad:
					return true
		"fish":
			for f in a["fish"]:
				if p.distance_to(f["p"]) <= 20.0 + rad:
					return true
		"syringe":
			var dir2: Vector2 = ((a["end"] as Vector2) - (a["start"] as Vector2)).normalized()
			var tip2: Vector2 = (a["start"] as Vector2) + dir2 * minf(float(a["speed"]) * tt, ((a["end"] as Vector2) - (a["start"] as Vector2)).length())
			return _seg_dist(p, tip2 - dir2 * 44.0, tip2) <= 5.0 + rad
		"splash":
			return p.distance_to(a["pos"]) <= 62.0 + rad
		"baton":
			if tt > 0.45:
				return false
			var cur := _baton_angle(a, tt)
			var rel: Vector2 = p - (a["pivot"] as Vector2)
			return rel.length() <= 240.0 and absf(angle_difference(rel.angle(), cur)) <= deg_to_rad(8.0) + rad / 120.0
		"rect":
			var rect := Rect2(a["pos"], a["size"])
			return p.distance_to(p.clamp(rect.position, rect.end)) <= rad
	return false


static func _baton_angle(a: Dictionary, tt: float) -> float:
	var span := deg_to_rad(55.0)
	var s: float = a["sign"]
	var k := clampf(tt / 0.35, 0.0, 1.0)
	return float(a["c"]) + s * (-span + 2.0 * span * k)


static func draw(a: Dictionary, c: CanvasItem, o: Vector2, font: Font) -> void:
	var t: float = a["t"]
	var tele: float = a["tele"]
	var tt := t - tele
	var warn := t < tele
	var fl := _flash(t)
	match a["kind"]:
		"scissor":
			if warn:
				c.draw_line(o + a["p0"], o + a["p1"], Color(1, 0.3, 0.4, fl), 2.0)
			elif tt <= float(a["dur"]):
				c.draw_line(o + a["p0"], o + a["p1"], Color(1, 1, 1), 14.0)
				c.draw_line(o + a["p0"], o + a["p1"], Color(1, 0.3, 0.4), 4.0)
		"hammer":
			var pos: Vector2 = o + (a["pos"] as Vector2)
			if warn:
				c.draw_circle(pos, 44.0 * (t / tele), Color(1, 0.5, 0.2, 0.3))
				c.draw_arc(pos, 44.0, 0.0, TAU, 32, Color(1, 0.6, 0.2, fl + 0.2), 2.0)
			elif tt <= 0.15:
				c.draw_circle(pos, 44.0, Color(1, 0.95, 0.7))
			elif tt <= 0.7:
				var r := 44.0 + (tt - 0.15) / 0.55 * 80.0
				c.draw_arc(pos, r, 0.0, TAU, 48, Color(1, 0.8, 0.4, 1.0 - (tt - 0.15) / 0.6), 8.0)
		"rocks":
			for r in a["rocks"]:
				if warn:
					var e: Vector2 = (r["p"] as Vector2).clamp(Vector2(12, 12), SIZE - Vector2(12, 12))
					var dir: Vector2 = (r["v"] as Vector2).normalized()
					var side := Vector2(-dir.y, dir.x)
					c.draw_colored_polygon(PackedVector2Array([o + e + dir * 12, o + e - dir * 6 + side * 8, o + e - dir * 6 - side * 8]), Color(1, 0.35, 0.3, fl + 0.2))
				else:
					c.draw_circle(o + r["p"], 10.0, Color("3b2a3f"))
					c.draw_circle(o + r["p"], 8.0, Color(0.6, 0.6, 0.68))
		"money":
			if warn:
				for b in a["bills"]:
					c.draw_string(font, o + Vector2(float(b["x"]) - 10, 24), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.4, 1, 0.5, fl + 0.2))
			else:
				for b in a["bills"]:
					c.draw_set_transform(o + b["p"], tt * 4.0 + float(b["ph"]), Vector2.ONE)
					c.draw_rect(Rect2(-26, -15, 52, 30), Color(0.35, 0.8, 0.4))
					c.draw_rect(Rect2(-26, -15, 52, 30), Color(0.1, 0.4, 0.2), false, 3.0)
					c.draw_rect(Rect2(-20, -9, 40, 18), Color(0.1, 0.4, 0.2), false, 1.5)
					c.draw_circle(Vector2.ZERO, 7.0, Color(0.1, 0.4, 0.2))
					c.draw_string(font, Vector2(-5, 5), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 1.0, 0.7))
					c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"syringe":
			var st: Vector2 = a["start"]
			var en: Vector2 = a["end"]
			var dir3 := (en - st).normalized()
			if warn:
				c.draw_line(o + st, o + en, Color(0.4, 1, 0.6, 0.15 + 0.25 * fl), 18.0)
				c.draw_line(o + st, o + en, Color(0.4, 1, 0.6, 0.4 + 0.3 * fl), 2.0)
			else:
				var tip3: Vector2 = st + dir3 * minf(float(a["speed"]) * tt, (en - st).length())
				var back3 := tip3 - dir3 * 44.0
				c.draw_line(o + back3, o + tip3, Color(0.85, 0.9, 0.95), 6.0)
				c.draw_line(o + back3, o + back3.lerp(tip3, 0.5), Color(0.4, 1, 0.6), 4.0)
				c.draw_circle(o + tip3, 4.0, Color(1, 1, 1))
		"splash":
			var pos: Vector2 = o + (a["pos"] as Vector2)
			if warn:
				c.draw_circle(pos, 62.0 * (t / tele), Color(0.4, 1, 0.4, 0.25))
				c.draw_arc(pos, 62.0, 0.0, TAU, 32, Color(0.4, 1, 0.4, fl + 0.2), 2.0)
			else:
				c.draw_circle(pos, 62.0, Color(0.4, 1, 0.4, 0.55))
				for i in 5:
					c.draw_circle(pos + Vector2(cos(i * 1.9) * 30.0, sin(i * 2.3 + tt * 3.0) * 22.0), 5.0, Color(0.8, 1, 0.8, 0.8))
		"baton":
			var pv: Vector2 = o + (a["pivot"] as Vector2)
			var cc: float = a["c"]
			var span := deg_to_rad(55.0)
			var pts := PackedVector2Array([pv])
			for i in range(0, 13):
				pts.append(pv + Vector2.from_angle(cc - span + 2.0 * span * i / 12.0) * 240.0)
			if warn:
				c.draw_colored_polygon(pts, Color(1, 0.35, 0.3, 0.10 + 0.15 * fl))
				c.draw_line(pv, pts[1], Color(1, 0.35, 0.3, fl + 0.2), 2.0)
				c.draw_line(pv, pts[pts.size() - 1], Color(1, 0.35, 0.3, fl + 0.2), 2.0)
			elif tt <= 0.45:
				c.draw_colored_polygon(pts, Color(1, 0.35, 0.3, 0.08))
				var cur := _baton_angle(a, tt)
				c.draw_line(pv, pv + Vector2.from_angle(cur) * 240.0, Color("3b2a3f"), 14.0)
				c.draw_line(pv, pv + Vector2.from_angle(cur) * 240.0, Color(0.35, 0.45, 0.9), 9.0)
		"fish":
			if warn:
				for f in a["fish"]:
					c.draw_arc(o + Vector2(clampf((f["p"] as Vector2).x, 20, SIZE.x - 20), SIZE.y - 6), 14.0 + 22.0 * (t / tele), PI, TAU, 12, Color(0.5, 0.8, 1, fl), 2.0)
			else:
				for f in a["fish"]:
					var v: Vector2 = f["v"]
					c.draw_set_transform(o + f["p"], v.angle() if v.x >= 0.0 else v.angle() - PI, Vector2.ONE)
					c.draw_circle(Vector2.ZERO, 21.0, Color("3b2a3f"))
					c.draw_circle(Vector2.ZERO, 18.0, Color(0.4, 0.75, 0.95))
					c.draw_circle(Vector2(0, 6), 12.0, Color(0.8, 0.92, 1.0))
					c.draw_colored_polygon(PackedVector2Array([Vector2(-16, 0), Vector2(-34, -13), Vector2(-34, 13)]), Color(0.3, 0.6, 0.85))
					c.draw_circle(Vector2(9, -4), 3.5, Color.WHITE)
					c.draw_circle(Vector2(10, -4), 2.0, Color.BLACK)
					c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"rect":
			if warn:
				var m: Vector2 = o + (a["mark"] as Vector2)
				c.draw_string(font, m - Vector2(5, -7), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.35, 0.3, fl + 0.2))
			else:
				c.draw_rect(Rect2(o + (a["pos"] as Vector2), a["size"]), a["col"])
