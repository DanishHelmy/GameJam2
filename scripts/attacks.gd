extends RefCounted
## Telegraphed attack patterns for the interrogation Soul Box (box-local coordinates).
## Every attack is a Dictionary: it shows a warning for "tele" seconds, then strikes.

const SIZE := Vector2(400, 290)
const WARN := Color(1.0, 0.35, 0.3)
const BATON_REACH := 240.0           # baton cone length (the original size)
const BATON_SPAN := 55.0             # half-angle of the cone in degrees (the original size)
const BATON_SWING := 0.35            # one swing through the whole cone, in seconds (the original speed)
const HAMMER_R := 46.0               # slam radius: bigger than before
const HAMMER_WAVE := 36.0            # how far the shockwave ring grows past the slam
const FISH_HOPS := 4        # how many times a fish flops to a new spot
const FISH_HOP := 0.85      # seconds per flop
const FISH_AIR := 0.55      # airborne part of a flop
const FISH_REST := 0.6      # settle time after the first landing before it starts flopping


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
static func make(kind: String, rng: RandomNumberGenerator, soul: Vector2, sp: float, tl: float, extra: int = 0) -> Array:
	var W := SIZE.x
	var H := SIZE.y
	match kind:
		"scissor":     # tailor: laser guide line at any angle, then a fast snip along it
			var aim := rng.randf() < 0.7
			var q := (soul + Vector2(rng.randf_range(-25, 25), rng.randf_range(-25, 25))) if aim else Vector2(rng.randf_range(20, W - 20), rng.randf_range(20, H - 20))
			var ends := _line_through(q.clamp(Vector2(15, 15), SIZE - Vector2(15, 15)), _pick_angle(rng))
			return [{"kind": kind, "t": 0.0, "tele": 0.7 * tl, "life": 0.7 * tl + 0.45, "dur": 0.3, "p0": ends[0], "p1": ends[1]}]
		"hammer":      # blacksmith: ground marker, slam, shockwave
			var pos := (soul + Vector2(rng.randf_range(-55, 55), rng.randf_range(-55, 55))).clamp(Vector2(60, 60), SIZE - Vector2(60, 60))
			var drop := clampf(1.9 / sp, 1.05, 2.4)       # slow drop on easy, much faster on hard
			return [{"kind": kind, "t": 0.0, "tele": drop * tl, "life": drop * tl + 0.8, "pos": pos}]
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
		"money":       # mayor: bills thrown in a boomerang loop that returns to him. Harder = more bills.
			var nb := mini(4, 2 + extra)
			var bills := []
			var org := Vector2(rng.randf_range(70, W - 70), -22.0)
			for i in nb:
				var spread := 20.0 + 30.0 * i
				var tg := (soul + Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread))).clamp(Vector2(40, 40), SIZE - Vector2(40, 40))
				bills.append({"O": org, "T": tg, "side": 1.0 if rng.randf() < 0.5 else -1.0, "delay": 0.45 * i,
					"dur": 2.0 / sp, "p": Vector2(-999, -999), "on": false})
			var mt := 0.7 * tl
			return [{"kind": kind, "t": 0.0, "tele": mt, "life": mt + 0.45 * (nb - 1) + 2.0 / sp + 0.15, "bills": bills}]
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
		"fish":        # fisherman: a fish lands on a marked spot, then flops around the box. Harder = more fish.
			var n := mini(3, 1 + extra)
			var fish := []
			for i in n:
				var spread := 55.0 + 35.0 * i
				var fp := (soul + Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread))).clamp(Vector2(45, 45), SIZE - Vector2(45, 45))
				var hops := []
				var prev := fp
				for h in FISH_HOPS:
					var dest := prev
					var best := -1.0
					for tries in 8:
						var cand := Vector2(rng.randf_range(40, W - 40), rng.randf_range(40, H - 40))
						var dist := cand.distance_to(prev)
						if dist > best:          # keep the farthest candidate, stop early once it's far enough
							best = dist
							dest = cand
						if best >= 90.0:
							break
					hops.append(dest)
					prev = dest
				fish.append({"pos": fp, "hops": hops})
			var ft0 := 0.8 * tl
			return [{"kind": kind, "t": 0.0, "tele": ft0, "life": ft0 + 0.3 * (n - 1) + FISH_REST + FISH_HOPS * FISH_HOP + 0.1, "fish": fish}]
		"pin":         # baker: a rolling pin rolls through the box along a marked lane
			var horiz := rng.randf() < 0.5
			var lane := clampf((soul.y if horiz else soul.x) + rng.randf_range(-30, 30), 50, (H if horiz else W) - 50)
			var pdir := 1.0 if rng.randf() < 0.5 else -1.0
			var pspd := 270.0 * sp
			var travel := (W if horiz else H) + 160.0
			return [{"kind": kind, "t": 0.0, "tele": 0.8 * tl, "life": 0.8 * tl + travel / pspd + 0.1,
				"horiz": horiz, "lane": lane, "dir": pdir, "speed": pspd}]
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
				var u := (tt - float(b["delay"])) / float(b["dur"])
				b["on"] = u >= 0.0 and u <= 1.0
				b["p"] = _boom(b, tt)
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
				return d <= HAMMER_R + rad
			return tt <= 0.75 and absf(d - (HAMMER_R + (tt - 0.15) / 0.6 * HAMMER_WAVE)) <= 7.0 + rad
		"rocks":
			for r in a["rocks"]:
				if p.distance_to(r["p"]) <= 9.0 + rad:
					return true
		"money":
			for b in a["bills"]:
				if b["on"] and p.distance_to(b["p"]) <= 22.0 + rad:
					return true
		"fish":
			var fl: Array = a["fish"]
			for i in fl.size():
				var ft := tt - i * 0.3
				if ft < 0.0:
					continue
				var f: Dictionary = fl[i]
				var dd := p.distance_to(f["pos"])
				if ft <= 0.15:
					if dd <= 36.0 + rad:
						return true
				elif ft <= 0.55:
					if absf(dd - (36.0 + (ft - 0.15) / 0.4 * 50.0)) <= 6.0 + rad:
						return true
				elif ft >= FISH_REST:
					var hh := ft - FISH_REST
					var idx := int(hh / FISH_HOP)
					var hl: Array = f["hops"]
					if idx >= hl.size():
						continue
					var loc := hh - idx * FISH_HOP
					var dest: Vector2 = hl[idx]
					if loc >= FISH_AIR:               # airborne = harmless; the landing slams, then the body flops
						var d2 := p.distance_to(dest)
						if loc < FISH_AIR + 0.12:
							if d2 <= 30.0 + rad:
								return true
						elif d2 <= 17.0 + rad:
							return true
		"pin":
			var pr := _pin_rect(a, tt)
			return p.distance_to(p.clamp(pr.position, pr.end)) <= rad
		"syringe":
			var dir2: Vector2 = ((a["end"] as Vector2) - (a["start"] as Vector2)).normalized()
			var tip2: Vector2 = (a["start"] as Vector2) + dir2 * minf(float(a["speed"]) * tt, ((a["end"] as Vector2) - (a["start"] as Vector2)).length())
			return _seg_dist(p, tip2 - dir2 * 44.0, tip2) <= 5.0 + rad
		"splash":
			return p.distance_to(a["pos"]) <= 62.0 + rad
		"baton":
			if tt > BATON_SWING + 0.10:
				return false
			var cur := _baton_angle(a, tt)
			var rel: Vector2 = p - (a["pivot"] as Vector2)
			return rel.length() <= BATON_REACH and absf(angle_difference(rel.angle(), cur)) <= deg_to_rad(8.0) + rad / 120.0
		"rect":
			var rect := Rect2(a["pos"], a["size"])
			return p.distance_to(p.clamp(rect.position, rect.end)) <= rad
	return false


## Boomerang path: a loop from O out through T and back to O.
static func _boom(b: Dictionary, tt: float) -> Vector2:
	var u := (tt - float(b["delay"])) / float(b["dur"])
	if u < 0.0 or u > 1.0:
		return Vector2(-999, -999)
	var o: Vector2 = b["O"]
	var tg: Vector2 = b["T"]
	var ha := (tg - o) * 0.5
	var c := (o + tg) * 0.5
	var bb := Vector2(-ha.y, ha.x).normalized() * ha.length() * 0.55 * float(b["side"])
	var th := PI + TAU * u
	return c + ha * cos(th) + bb * sin(th)


static func _draw_bill(c: CanvasItem, p: Vector2, ang: float, font: Font) -> void:
	c.draw_set_transform(p, ang, Vector2.ONE)
	c.draw_rect(Rect2(-26, -15, 52, 30), Color(0.35, 0.8, 0.4))
	c.draw_rect(Rect2(-26, -15, 52, 30), Color(0.1, 0.4, 0.2), false, 3.0)
	c.draw_rect(Rect2(-20, -9, 40, 18), Color(0.1, 0.4, 0.2), false, 1.5)
	c.draw_circle(Vector2.ZERO, 7.0, Color(0.1, 0.4, 0.2))
	c.draw_string(font, Vector2(-5, 5), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 1.0, 0.7))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _pin_rect(a: Dictionary, tt: float) -> Rect2:
	var sd: float = float(a["speed"]) * tt
	var dr: float = a["dir"]
	var ln: float = a["lane"]
	if a["horiz"]:
		var x := (-80.0 + sd) if dr > 0.0 else (SIZE.x + 80.0 - sd)
		return Rect2(Vector2(x - 12.0, ln - 50.0), Vector2(24, 100))
	var y := (-80.0 + sd) if dr > 0.0 else (SIZE.y + 80.0 - sd)
	return Rect2(Vector2(ln - 50.0, y - 12.0), Vector2(100, 24))


static func _draw_fish(c: CanvasItem, p: Vector2, ang: float) -> void:
	c.draw_set_transform(p, ang, Vector2.ONE)
	c.draw_circle(Vector2.ZERO, 21.0, Color("3b2a3f"))
	c.draw_circle(Vector2.ZERO, 18.0, Color(0.4, 0.75, 0.95))
	c.draw_circle(Vector2(0, 6), 12.0, Color(0.8, 0.92, 1.0))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-16, 0), Vector2(-34, -13), Vector2(-34, 13)]), Color(0.3, 0.6, 0.85))
	c.draw_circle(Vector2(9, -4), 3.5, Color.WHITE)
	c.draw_circle(Vector2(10, -4), 2.0, Color.BLACK)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _baton_angle(a: Dictionary, tt: float) -> float:
	var span := deg_to_rad(BATON_SPAN)
	var s: float = a["sign"]
	var k := clampf(tt / BATON_SWING, 0.0, 1.0)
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
				var kk := clampf(t / tele, 0.0, 1.0)
				c.draw_circle(pos, HAMMER_R * kk, Color(1, 0.5, 0.2, 0.30))        # fills as the hammer comes down
				c.draw_arc(pos, HAMMER_R, 0.0, TAU, 36, Color(1, 0.6, 0.2, fl + 0.2), 3.0)
				var hy := -90.0 * (1.0 - kk * kk)                                  # the hammer lowers onto the marker
				c.draw_rect(Rect2(pos + Vector2(-5, hy - 40), Vector2(10, 40)), Color("3b2a3f"))
				c.draw_rect(Rect2(pos + Vector2(-18, hy - 62), Vector2(36, 24)), Color("3b2a3f"))
				c.draw_rect(Rect2(pos + Vector2(-15, hy - 59), Vector2(30, 18)), Color(0.62, 0.64, 0.7))
			elif tt <= 0.15:
				c.draw_circle(pos, HAMMER_R, Color(1, 0.95, 0.7))
			elif tt <= 0.75:
				var r := HAMMER_R + (tt - 0.15) / 0.6 * HAMMER_WAVE
				c.draw_arc(pos, r, 0.0, TAU, 48, Color(1, 0.8, 0.4, 1.0 - (tt - 0.15) / 0.65), 8.0)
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
			if warn:                                  # show every boomerang path before it is thrown
				for b in a["bills"]:
					var pts := PackedVector2Array()
					for i in range(0, 33):
						pts.append(o + _boom({"O": b["O"], "T": b["T"], "side": b["side"], "delay": 0.0, "dur": 1.0}, i / 32.0))
					c.draw_polyline(pts, Color(0.4, 1, 0.5, 0.25 + 0.35 * fl), 3.0)
					c.draw_string(font, o + (b["T"] as Vector2) + Vector2(-8, 8), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.4, 1, 0.5, fl + 0.2))
			else:
				for b in a["bills"]:
					if b["on"]:
						_draw_bill(c, o + (b["p"] as Vector2), tt * 9.0 + float(b["delay"]), font)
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
			var span := deg_to_rad(BATON_SPAN)
			var pts := PackedVector2Array([pv])
			for i in range(0, 13):
				pts.append(pv + Vector2.from_angle(cc - span + 2.0 * span * i / 12.0) * BATON_REACH)
			if warn:
				c.draw_colored_polygon(pts, Color(1, 0.35, 0.3, 0.10 + 0.15 * fl))
				c.draw_line(pv, pts[1], Color(1, 0.35, 0.3, fl + 0.2), 2.0)
				c.draw_line(pv, pts[pts.size() - 1], Color(1, 0.35, 0.3, fl + 0.2), 2.0)
			elif tt <= BATON_SWING + 0.10:
				c.draw_colored_polygon(pts, Color(1, 0.35, 0.3, 0.08))
				var cur := _baton_angle(a, tt)
				c.draw_line(pv, pv + Vector2.from_angle(cur) * BATON_REACH, Color("3b2a3f"), 14.0)
				c.draw_line(pv, pv + Vector2.from_angle(cur) * BATON_REACH, Color(0.35, 0.45, 0.9), 9.0)
		"fish":
			var fishes: Array = a["fish"]
			for i in fishes.size():
				var f: Dictionary = fishes[i]
				var fpos: Vector2 = o + (f["pos"] as Vector2)
				var land := tele + i * 0.3
				var ft := t - land
				if ft < 0.0:
					var k := clampf(t / land, 0.0, 1.0)
					c.draw_circle(fpos, 36.0 * k, Color(0.4, 0.75, 1.0, 0.28))
					c.draw_arc(fpos, 36.0, 0.0, TAU, 32, Color(0.5, 0.8, 1.0, fl + 0.2), 2.0)
					if ft > -0.4:             # the fish drops in from above onto the marker
						var fall := (-ft / 0.4) * (fpos.y - o.y + 40.0)
						_draw_fish(c, fpos - Vector2(0, fall), PI / 2.0)
				elif ft <= 0.15:
					c.draw_circle(fpos, 36.0, Color(0.85, 0.95, 1.0))
					_draw_fish(c, fpos, 0.0)
				elif ft <= 0.55:
					var ring := 36.0 + (ft - 0.15) / 0.4 * 50.0
					c.draw_arc(fpos, ring, 0.0, TAU, 40, Color(0.6, 0.85, 1.0, clampf(1.0 - (ft - 0.15) / 0.5, 0.0, 1.0)), 6.0)
					_draw_fish(c, fpos - Vector2(0, absf(sin(ft * 12.0)) * 10.0), sin(ft * 28.0) * 0.6)
				elif ft < FISH_REST:
					_draw_fish(c, fpos, sin(ft * 30.0) * 0.5)
				else:
					var hh := ft - FISH_REST
					var hl: Array = f["hops"]
					var idx := mini(int(hh / FISH_HOP), hl.size() - 1)
					var loc := hh - idx * FISH_HOP
					var prevp: Vector2 = f["pos"] if idx == 0 else hl[idx - 1]
					var dest: Vector2 = hl[idx]
					if loc < FISH_AIR:               # in the air: marker shows where it will land
						var kk := loc / FISH_AIR
						var gp: Vector2 = o + prevp.lerp(dest, kk)
						c.draw_circle(o + dest, 30.0 * kk, Color(0.4, 0.75, 1.0, 0.25))
						c.draw_arc(o + dest, 30.0, 0.0, TAU, 28, Color(0.5, 0.8, 1.0, fl + 0.2), 2.0)
						c.draw_circle(gp + Vector2(0, 6), 12.0, Color(0, 0, 0, 0.3))
						_draw_fish(c, gp - Vector2(0, sin(PI * kk) * 80.0), kk * TAU * 1.5)
					elif loc < FISH_AIR + 0.12:       # landing slam
						c.draw_circle(o + dest, 30.0, Color(0.85, 0.95, 1.0))
						_draw_fish(c, o + dest, 0.0)
					else:                              # flopping on the ground
						_draw_fish(c, o + dest - Vector2(0, absf(sin(loc * 16.0)) * 6.0), sin(loc * 30.0) * 0.55)
		"pin":
			var ln: float = a["lane"]
			var dr: float = a["dir"]
			var hz: bool = a["horiz"]
			if warn:
				var band := Rect2(o + Vector2(0, ln - 50.0), Vector2(SIZE.x, 100)) if hz else Rect2(o + Vector2(ln - 50.0, 0), Vector2(100, SIZE.y))
				c.draw_rect(band, Color(1.0, 0.7, 0.3, 0.10 + 0.20 * fl))
				c.draw_rect(band, Color(1.0, 0.7, 0.3, 0.6), false, 2.0)
				var fwd := Vector2(dr, 0) if hz else Vector2(0, dr)
				var side := Vector2(-fwd.y, fwd.x)
				var ent := band.get_center() - fwd * ((SIZE.x if hz else SIZE.y) * 0.5) + fwd * 34.0
				c.draw_colored_polygon(PackedVector2Array([ent + fwd * 24.0, ent - fwd * 6.0 + side * 18.0, ent - fwd * 6.0 - side * 18.0]), Color(1.0, 0.7, 0.3, fl + 0.2))
			else:
				var prc := _pin_rect(a, tt)
				var roll := float(a["speed"]) * tt
				c.draw_set_transform(o + prc.get_center(), 0.0 if hz else PI / 2.0, Vector2.ONE)
				c.draw_rect(Rect2(-8, -52, 16, 18), Color("3b2a3f"))
				c.draw_rect(Rect2(-8, 34, 16, 18), Color("3b2a3f"))
				c.draw_rect(Rect2(-6, -50, 12, 14), Color(0.6, 0.4, 0.22))
				c.draw_rect(Rect2(-6, 36, 12, 14), Color(0.6, 0.4, 0.22))
				c.draw_rect(Rect2(-14, -36, 28, 72), Color("3b2a3f"))
				c.draw_rect(Rect2(-12, -34, 24, 68), Color(0.92, 0.78, 0.5))
				for k in 3:
					var sx := fposmod(roll * 0.6 + k * 8.0, 24.0) - 12.0
					c.draw_line(Vector2(sx, -34), Vector2(sx, 34), Color(0.7, 0.5, 0.3), 2.0)
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"rect":
			if warn:
				var m: Vector2 = o + (a["mark"] as Vector2)
				c.draw_string(font, m - Vector2(5, -7), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.35, 0.3, fl + 0.2))
			else:
				c.draw_rect(Rect2(o + (a["pos"] as Vector2), a["size"]), a["col"])
