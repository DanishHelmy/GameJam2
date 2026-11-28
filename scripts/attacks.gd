extends RefCounted
## Telegraphed attack patterns for the interrogation Soul Box (box-local coordinates).
## Every attack is a Dictionary: it shows a warning for "tele" seconds, then strikes.

const SIZE := Vector2(400, 290)
const WARN := Color(1.0, 0.35, 0.3)
const BATON_REACH := 170.0           # baton cone length: about half the box (half the area it used to cover)
const BATON_SPAN := 55.0             # half-angle of the cone in degrees (the original size)
const BATON_SWING := 0.35            # one swing through the whole cone, in seconds (the original speed)
const HAMMER_R := 46.0               # slam radius: bigger than before
const HAMMER_WAVE := 36.0            # how far the shockwave ring grows past the slam
const FISH_HOPS := 4        # how many times a fish flops to a new spot
const FISH_HOP := 0.85      # seconds per flop
const FISH_AIR := 0.55      # airborne part of a flop
const FISH_REST := 0.6      # settle time after the first landing before it starts flopping
const WHIRL_PULL := 80.0    # px/s the whirlpool drags the glass toward the centre
const DOUGH_SLOW := 0.42    # speed multiplier while standing in sticky dough
const BLADE_LEN := 44.0          # how far the open blades reach in front of the scissors
const SCISSOR_SCALE := 0.7       # the scissor sprite is drawn at this scale of its design size
const PIN_R := 15.0              # a standing pin is a solid pillar this wide
const PIN_STAY := 3.4            # how long a pin stays standing
const CUFF_LOCK := 0.7           # handcuffs lock you in place this long (no damage)
const DOUGH_LIFE := 3.2     # dough dries up, shrinking and fading, this long after it lands
const WHIRL_LIFE := 3.4
const SPLASH_LIFE := 2.6    # a potion puddle shrinks and fades over this long
const SPLASH_R := 62.0
const WHIRL_GAP := 5.0      # seconds of calm after a whirlpool is gone before the next can appear

## The controllers feed these every frame: the glass position / velocity, and whether tracking attacks are "hard".
static var cur_soul := Vector2(200, 145)
static var cur_vel := Vector2.ZERO
static var hard := false


## Attacks that lie on the floor: the Truth Node is drawn above these.
static func is_floor(a: Dictionary) -> bool:
	return a["kind"] == "splash" or a["kind"] == "whirl" or a["kind"] == "dough"


## Standing pins are solid: push the glass out of them.
static func block(attacks: Array, p: Vector2, rad: float) -> Vector2:
	for a in attacks:
		if a["kind"] != "pinfall" or a["t"] < a["tele"] or a["t"] >= float(a["life"]) - 0.4:
			continue
		var tt: float = float(a["t"]) - float(a["tele"])
		for q in a["pins"]:
			if tt - float(q["delay"]) < 0.18:
				continue
			var qp: Vector2 = q["pos"]
			var d: Vector2 = p - qp
			var m := PIN_R + rad
			if d.length() < m:
				p = qp + (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * m
	return p


## True once when a flying handcuff catches the glass (that cuff is used up). They never do damage.
static func cuff_hit(attacks: Array, p: Vector2, rad: float) -> bool:
	for a in attacks:
		if a["kind"] != "cuffs" or a["t"] < a["tele"]:
			continue
		var tt: float = float(a["t"]) - float(a["tele"])
		for cf in a["cuffs"]:
			var ct: float = tt - float(cf["delay"])
			if ct < 0.0 or cf.get("done", false):
				continue
			var dist: float = float(a["speed"]) * ct
			if dist > float(cf["len"]):
				continue
			var pos: Vector2 = (cf["p0"] as Vector2) + (cf["dir"] as Vector2) * dist
			if p.distance_to(pos) <= 14.0 + rad:
				cf["done"] = true
				return true
	return false


## Total drag on the glass from active whirlpools (px/s).
static func pull(attacks: Array, soul: Vector2) -> Vector2:
	var v := Vector2.ZERO
	for a in attacks:
		if a["kind"] == "whirl" and a["t"] >= a["tele"]:
			var to: Vector2 = (a["pos"] as Vector2) - soul
			if to.length() > 4.0:
				v += to.normalized() * WHIRL_PULL * clampf((float(a["life"]) - float(a["t"])) / 0.8, 0.0, 1.0)
	return v


## 1.0 when the dough lands, shrinking to 0.35 as it dries up.
static func dough_scale(a: Dictionary) -> float:
	return 1.0 - 0.65 * clampf((float(a["t"]) - float(a["tele"])) / DOUGH_LIFE, 0.0, 1.0)


## Movement multiplier from sticky dough patches under the glass.
static func slow(attacks: Array, soul: Vector2) -> float:
	for a in attacks:
		if a["kind"] == "dough" and a["t"] >= a["tele"]:
			for d in a["patches"]:
				if soul.distance_to(d["pos"]) <= float(d["r"]) * dough_scale(a):
					return DOUGH_SLOW
	return 1.0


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
		"scissor":     # tailor: a guide line is marked, then scissors snap their way along it
			var pairs := []
			var sn := mini(3, 1 + (extra + 1) / 2)
			var sspd := 430.0 * sp
			if sp >= 1.5:                                   # HARD: at least 4 scissors, and they are fast
				sn = mini(6, 4 + extra / 2)
				sspd = 560.0 * sp
			var longest := 0.0
			for i in sn:
				var q := (soul + Vector2(rng.randf_range(-35, 35), rng.randf_range(-35, 35))) if i == 0 else Vector2(rng.randf_range(20, W - 20), rng.randf_range(20, H - 20))
				var ends := _line_through(q.clamp(Vector2(15, 15), SIZE - Vector2(15, 15)), _pick_angle(rng))
				var ln := ((ends[1] as Vector2) - (ends[0] as Vector2)).length()
				longest = maxf(longest, ln / sspd + (0.22 if sp >= 1.5 else 0.35) * i)
				pairs.append({"p0": ends[0], "p1": ends[1], "dir": ((ends[1] as Vector2) - (ends[0] as Vector2)).normalized(), "len": ln, "delay": (0.22 if sp >= 1.5 else 0.35) * i})
			return [{"kind": kind, "t": 0.0, "tele": 0.8 * tl, "life": 0.8 * tl + longest + 0.15, "pairs": pairs, "speed": sspd}]
		"hammer":      # blacksmith: markers lock on one after another, then a hammer smacks each one
			var out := []
			var hn := mini(3, 1 + (extra + 1) / 2)
			var drop := clampf(1.9 / sp, 1.05, 2.4)       # slow drop on easy, much faster on hard
			var wave := clampf(36.0 - (sp - 1.0) * 38.0, 12.0, 36.0)       # ...but the shockwave is smaller the harder it is
			if sp >= 1.5:
				drop = 0.85
			var base := (soul + Vector2(rng.randf_range(-45, 45), rng.randf_range(-45, 45)))
			for i in hn:
				var pos := (base if i == 0 else (soul + Vector2(rng.randf_range(-95, 95), rng.randf_range(-95, 95)))).clamp(Vector2(60, 60), SIZE - Vector2(60, 60))
				var tt0 := drop * tl + i * 0.55
				out.append({"kind": kind, "t": 0.0, "tele": tt0, "life": tt0 + 0.8, "pos": pos, "wave": wave, "side": 1.0 if rng.randf() < 0.5 else -1.0})
			return out
		"pinfall":     # tailor: sewing pins fall and stay standing like pillars
			var pins := []
			var pn := mini(4, 2 + extra / 2)
			if sp >= 1.5:                                   # HARD: many more pins
				pn = mini(7, 5 + extra / 2)
			var tries := 0
			while pins.size() < pn and tries < 90:
				tries += 1
				var cand := (soul + Vector2(rng.randf_range(-130, 130), rng.randf_range(-100, 100))).clamp(Vector2(40, 50), SIZE - Vector2(40, 30))
				if cand.distance_to(soul) < 42.0:
					continue
				var ok := true
				for q in pins:
					if cand.distance_to(q["pos"]) < (46.0 if sp >= 1.5 else 55.0):
						ok = false
				if ok:
					pins.append({"pos": cand, "delay": 0.28 * pins.size()})
			var pt := 0.8 * tl
			var last := 0.28 * maxi(0, pins.size() - 1)
			return [{"kind": kind, "t": 0.0, "tele": pt, "life": pt + last + 0.18 + PIN_STAY, "pins": pins}]
		"cuffs":       # constable: handcuffs fly across the box; if they catch you they lock you for a moment
			var list := []
			var cn2 := mini(3, 1 + extra / 2)
			var cspd2 := 330.0 * sp
			var far := 0.0
			for i in cn2:
				var q2 := (soul + Vector2(rng.randf_range(-45, 45), rng.randf_range(-45, 45))).clamp(Vector2(15, 15), SIZE - Vector2(15, 15))
				var ends2 := _line_through(q2, _pick_angle(rng), 30.0)
				var l2 := ((ends2[1] as Vector2) - (ends2[0] as Vector2)).length()
				far = maxf(far, 0.5 * i + l2 / cspd2)
				list.append({"p0": ends2[0], "p1": ends2[1], "dir": ((ends2[1] as Vector2) - (ends2[0] as Vector2)).normalized(), "len": l2, "delay": 0.5 * i, "done": false})
			return [{"kind": kind, "t": 0.0, "tele": 0.75 * tl, "life": 0.75 * tl + far + 0.15, "cuffs": list, "speed": cspd2}]
		"anvil":       # blacksmith: target markers lock on, then heavy anvils fall one after another
			var an := []
			var cnt := mini(3, 1 + (extra + 1) / 2)
			var fall := clampf(1.5 / sp, 0.8, 1.8)
			for i in cnt:
				var ap := (soul + Vector2(rng.randf_range(-70, 70), rng.randf_range(-70, 70))).clamp(Vector2(50, 50), SIZE - Vector2(50, 50))
				var at := fall * tl + i * 0.6
				an.append({"kind": kind, "t": 0.0, "tele": at, "life": at + 0.9, "pos": ap})
			return an
		"rocks":       # twins: stones from opposite sides
			var ya := rng.randf_range(30, H - 30)
			var yb := rng.randf_range(30, H - 30)
			var left := Vector2(-12, ya)
			var right := Vector2(W + 12, yb)
			var top := Vector2(rng.randf_range(40, W - 40), -12)
			var rocks := [
				{"p": left, "v": (soul - left).normalized() * 230.0 * sp},
				{"p": right, "v": (soul - right + Vector2(rng.randf_range(-60, 60), 0)).normalized() * 230.0 * sp}]
			if rng.randf() < 0.5:
				rocks.remove_at(1)
				rocks.append({"p": top, "v": (soul - top + Vector2(rng.randf_range(-40, 40), 0)).normalized() * 220.0 * sp})
			return [{"kind": kind, "t": 0.0, "tele": 0.45 * tl, "life": 0.45 * tl + 3.2, "rocks": rocks}]
		"money":       # mayor: bills thrown in a boomerang loop that returns to him. Harder = more bills.
			var nb := mini(3, 1 + (extra + 1) / 2)
			var bills := []
			var org := Vector2(rng.randf_range(70, W - 70), -22.0)
			for i in nb:
				var spread := 20.0 + 30.0 * i
				var tg := (soul + Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread))).clamp(Vector2(40, 40), SIZE - Vector2(40, 40))
				bills.append({"O": org, "T": tg, "side": 1.0 if rng.randf() < 0.5 else -1.0, "delay": 0.7 * i,
					"dur": 2.7 / sp, "p": Vector2(-999, -999), "on": false})
			var mt := 0.7 * tl
			return [{"kind": kind, "t": 0.0, "tele": mt, "life": mt + 0.7 * (nb - 1) + 2.7 / sp + 0.15, "bills": bills}]
		"syringe":     # doctor: needle thrust along a marked lane, straight or diagonal
			var q2 := (soul + Vector2(rng.randf_range(-20, 20), rng.randf_range(-20, 20))).clamp(Vector2(20, 20), SIZE - Vector2(20, 20))
			var line := _line_through(q2, _pick_angle(rng))
			var dvec: Vector2 = (line[1] - line[0])
			return [{"kind": kind, "t": 0.0, "tele": 0.65 * tl, "life": 0.65 * tl + dvec.length() / (700.0 * sp) + 0.15,
				"start": line[0], "end": line[1], "speed": 700.0 * sp}]
		"splash":      # doctor: chemical puddle
			var sp_pos := (soul + Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60))).clamp(Vector2(65, 65), SIZE - Vector2(65, 65))
			return [{"kind": kind, "t": 0.0, "tele": 0.7 * tl, "life": 0.7 * tl + SPLASH_LIFE, "pos": sp_pos}]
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
				var aimp := soul + (cur_vel * 0.55 if hard else Vector2.ZERO)      # HARD: lands where you are heading
				var jit := spread * (0.35 if hard else 1.0)
				var fp := (aimp + Vector2(rng.randf_range(-jit, jit), rng.randf_range(-jit, jit))).clamp(Vector2(45, 45), SIZE - Vector2(45, 45))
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
				fish.append({"pos": fp, "hops": hops, "done": 0})
			var ft0 := 0.8 * tl
			return [{"kind": kind, "t": 0.0, "tele": ft0, "life": ft0 + 0.3 * (n - 1) + FISH_REST + FISH_HOPS * FISH_HOP + 0.1, "fish": fish, "hard": hard}]
		"sprint":      # twins: both bolt across on overlapping lanes
			var runners := []
			var gap := rng.randf_range(34, 52)
			if rng.randf() < 0.6:
				var ly := clampf(soul.y + rng.randf_range(-30, 30), 50, H - 90)
				runners.append({"horiz": true, "lane": ly, "dir": 1.0, "delay": 0.0, "suit": "heart"})
				runners.append({"horiz": true, "lane": ly + gap, "dir": -1.0, "delay": 0.3, "suit": "spade"})
			else:
				var lx := clampf(soul.x + rng.randf_range(-30, 30), 50, W - 50)
				var ly2 := clampf(soul.y + rng.randf_range(-30, 30), 50, H - 50)
				runners.append({"horiz": true, "lane": ly2, "dir": 1.0 if rng.randf() < 0.5 else -1.0, "delay": 0.0, "suit": "heart"})
				runners.append({"horiz": false, "lane": lx, "dir": 1.0 if rng.randf() < 0.5 else -1.0, "delay": 0.3, "suit": "spade"})
			var spd3 := 600.0 * sp
			return [{"kind": kind, "t": 0.0, "tele": 0.7 * tl, "life": 0.7 * tl + 0.3 + (W + 140.0) / spd3 + 0.15, "runners": runners, "speed": spd3}]
		"mirror":      # twins: decoy silhouettes flash across, then only the REAL twin dashes through its lane
			var horiz3 := rng.randf() < 0.5
			var dim := H if horiz3 else W
			var ln1 := clampf((soul.y if horiz3 else soul.x) + rng.randf_range(-40, 40), 55.0, dim - 55.0)
			var ln2 := dim - ln1                                  # the mirrored lane on the other side
			if absf(ln1 - ln2) < 80.0:
				ln1 = dim / 2.0 - 50.0
				ln2 = dim / 2.0 + 50.0
			var real_i := 0 if rng.randf() < 0.5 else 1
			var runners2 := [
				{"horiz": horiz3, "lane": ln1, "dir": 1.0, "delay": 0.0, "suit": "heart", "real": real_i == 0},
				{"horiz": horiz3, "lane": ln2, "dir": -1.0, "delay": 0.0, "suit": "spade", "real": real_i == 1}]
			var ghost := 0.4 * tl
			var spd4 := 620.0 * sp
			var mt2 := 1.0 * tl
			return [{"kind": kind, "t": 0.0, "tele": mt2, "life": mt2 + (W + 140.0) / spd4 + 0.15, "runners": runners2, "speed": spd4, "ghost": ghost}]
		"coin":        # mayor: coins skip along straight lines, only dangerous where they land
			var coins := []
			var cn := mini(3, 1 + extra / 2)
			var cspd := 230.0 * sp
			for i in cn:
				var horiz2 := rng.randf() < 0.5
				var tg2 := (soul + Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60))).clamp(Vector2(30, 30), SIZE - Vector2(30, 30))
				var st2: Vector2
				var dv: Vector2
				if horiz2:
					var l2 := rng.randf() < 0.5
					st2 = Vector2(-30.0 if l2 else W + 30.0, tg2.y)
					dv = Vector2(1.0 if l2 else -1.0, rng.randf_range(-0.25, 0.25)).normalized()
				else:
					var t2 := rng.randf() < 0.5
					st2 = Vector2(tg2.x, -30.0 if t2 else H + 30.0)
					dv = Vector2(rng.randf_range(-0.25, 0.25), 1.0 if t2 else -1.0).normalized()
				coins.append({"p0": st2, "dir": dv, "delay": 0.4 * i})
			return [{"kind": kind, "t": 0.0, "tele": 0.8 * tl, "life": 0.8 * tl + 0.4 * cn + (W + 80.0) / cspd + 0.4, "coins": coins, "speed": cspd, "period": 0.52}]
		"dough":       # baker: sticky patches slow you down
			var patches := []
			var dn := mini(4, 2 + extra)
			for i in dn:
				var dp := (soul + Vector2(rng.randf_range(-110, 110), rng.randf_range(-90, 90))).clamp(Vector2(55, 55), SIZE - Vector2(55, 55))
				if i == 0:
					dp = (soul + Vector2(rng.randf_range(-35, 35), rng.randf_range(-35, 35))).clamp(Vector2(55, 55), SIZE - Vector2(55, 55))
				patches.append({"pos": dp, "r": rng.randf_range(42, 58)})
			return [{"kind": kind, "t": 0.0, "tele": 0.7 * tl, "life": 0.7 * tl + DOUGH_LIFE, "patches": patches}]
		"whirl":       # fisherman: a whirlpool drags you to the middle while debris circles it
			return [{"kind": kind, "t": 0.0, "tele": 0.9 * tl, "life": 0.9 * tl + WHIRL_LIFE, "pos": SIZE / 2.0 + Vector2(rng.randf_range(-40, 40), rng.randf_range(-30, 30)),
				"dir": 1.0 if rng.randf() < 0.5 else -1.0}]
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
		"fish":
			if a.get("hard", false):                  # HARD: each flop heads for where you are (and where you're going)
				var fl2: Array = a["fish"]
				for i in fl2.size():
					var hh := tt - i * 0.3 - FISH_REST
					if hh < 0.0:
						continue
					var idx := int(hh / FISH_HOP)
					var f2: Dictionary = fl2[i]
					var hl2: Array = f2["hops"]
					while int(f2["done"]) <= idx and int(f2["done"]) < hl2.size():
						var j := int(f2["done"])
						hl2[j] = (cur_soul + cur_vel * 0.45).clamp(Vector2(40, 40), SIZE - Vector2(40, 40))
						f2["done"] = j + 1


static func hits(a: Dictionary, p: Vector2, rad: float) -> bool:
	var t: float = a["t"]
	var tele: float = a["tele"]
	if t < tele:
		return false
	var tt := t - tele
	match a["kind"]:
		"scissor":
			for pr in a["pairs"]:
				var st := tt - float(pr["delay"])
				if st < 0.0:
					continue
				var dist := float(a["speed"]) * st
				if dist > float(pr["len"]) + BLADE_LEN:
					continue
				var pos: Vector2 = (pr["p0"] as Vector2) + (pr["dir"] as Vector2) * dist
				var op := _snip_open(st)
				for sgn: float in [-1.0, 1.0]:
					var tip := pos + Vector2.from_angle((pr["dir"] as Vector2).angle() + sgn * op) * BLADE_LEN
					if _seg_dist(p, pos, tip) <= 5.0 + rad:
						return true
			return false
		"hammer":
			var d := p.distance_to(a["pos"])
			if tt <= 0.15:
				return d <= HAMMER_R + rad
			return tt <= 0.75 and absf(d - (HAMMER_R + (tt - 0.15) / 0.6 * float(a["wave"]))) <= 7.0 + rad
		"pinfall":
			for q in a["pins"]:
				var lt := tt - float(q["delay"])
				if lt >= 0.0 and lt <= 0.15 and p.distance_to(q["pos"]) <= PIN_R + 12.0 + rad:
					return true
			return false
		"cuffs":
			return false
		"anvil":
			return tt <= 0.18 and p.distance_to(a["pos"]) <= 34.0 + rad
		"sprint":
			for r in a["runners"]:
				var rp := _runner_pos(a, r, tt)
				if p.distance_to(rp) <= 11.0 + rad:
					return true
		"mirror":
			for r in a["runners"]:
				if r["real"] and p.distance_to(_runner_pos(a, r, tt)) <= 11.0 + rad:
					return true
		"coin":
			for c in a["coins"]:
				var ct := tt - float(c["delay"])
				if ct < 0.0:
					continue
				var ph: float = fposmod(ct, float(a["period"])) / float(a["period"])
				if ph < 0.2 and p.distance_to(_coin_pos(a, c, ct)) <= 17.0 + rad:
					return true
		"whirl":
			return false                  # the whirlpool only drags you; it never does damage
		"rocks":
			for r in a["rocks"]:
				if p.distance_to(r["p"]) <= 16.0 + rad:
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
			return p.distance_to(a["pos"]) <= SPLASH_R * splash_scale(a) + rad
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


## Blades snap open and shut as the scissors travel.
static func _snip_open(st: float) -> float:
	return 0.12 + 0.36 * (0.5 + 0.5 * sin(st * 13.0))


static func _draw_scissors(c: CanvasItem, pos: Vector2, ang: float, open: float) -> void:
	c.draw_set_transform(pos, ang, Vector2(SCISSOR_SCALE, SCISSOR_SCALE))
	for sgn: float in [-1.0, 1.0]:
		var d := Vector2.from_angle(sgn * open)
		var n := Vector2(-d.y, d.x) * sgn
		var tip := d * (BLADE_LEN / SCISSOR_SCALE)
		c.draw_colored_polygon(PackedVector2Array([-n * 6.0, n * 6.0, tip]), Color("2b2030"))
		c.draw_colored_polygon(PackedVector2Array([-n * 3.0 + d * 4.0, n * 3.0 + d * 4.0, tip - d * 4.0]), Color(0.86, 0.9, 0.97))
		c.draw_line(Vector2.ZERO, -d * 18.0, Color("2b2030"), 6.0)
		var ring := -d * 30.0 - n * 7.0
		c.draw_circle(ring, 11.0, Color("2b2030"))
		c.draw_circle(ring, 7.0, Color(0.92, 0.35, 0.45))
		c.draw_circle(ring, 3.5, Color(0.05, 0.03, 0.08))
	c.draw_circle(Vector2.ZERO, 4.0, Color(0.95, 0.8, 0.3))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _runner_pos(a: Dictionary, r: Dictionary, tt: float) -> Vector2:
	var d := float(a["speed"]) * maxf(0.0, tt - float(r["delay"]))
	var dr: float = r["dir"]
	var ln: float = r["lane"]
	if r["horiz"]:
		return Vector2((-60.0 + d) if dr > 0.0 else (SIZE.x + 60.0 - d), ln)
	return Vector2(ln, (-60.0 + d) if dr > 0.0 else (SIZE.y + 60.0 - d))


static func _coin_pos(a: Dictionary, c: Dictionary, ct: float) -> Vector2:
	return (c["p0"] as Vector2) + (c["dir"] as Vector2) * float(a["speed"]) * ct


static func _splash(c: CanvasItem, pos: Vector2, k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	for i in 10:
		var ang := i * TAU / 10.0 + 0.3
		var r := 10.0 + k * 38.0
		var up := sin(PI * k) * 16.0
		var q := pos + Vector2(cos(ang) * r, sin(ang) * r * 0.5 - up)
		c.draw_circle(q, 5.0 * (1.0 - k) + 1.5, Color(0.7, 0.92, 1.0, 1.0 - k))
	c.draw_arc(pos, 14.0 + k * 40.0, 0.0, TAU, 30, Color(0.8, 0.95, 1.0, 1.0 - k), 3.0)


static func _draw_rock(c: CanvasItem, p: Vector2, ang: float) -> void:
	c.draw_set_transform(p, ang, Vector2(1.6, 1.6))
	var pts := PackedVector2Array([Vector2(-11, -3), Vector2(-6, -10), Vector2(3, -11), Vector2(11, -4), Vector2(10, 6), Vector2(2, 11), Vector2(-8, 9)])
	var big := PackedVector2Array()
	for v in pts:
		big.append(v * 1.18)
	c.draw_colored_polygon(big, Color("2b2030"))
	c.draw_colored_polygon(pts, Color(0.58, 0.55, 0.52))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-6, -8), Vector2(3, -9), Vector2(6, -3), Vector2(-4, -2)]), Color(0.76, 0.73, 0.68))
	c.draw_line(Vector2(0, -1), Vector2(4, 7), Color(0.38, 0.35, 0.34), 2.0)
	c.draw_circle(Vector2(-5, 5), 2.0, Color(0.42, 0.4, 0.38))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_baton(c: CanvasItem, pv: Vector2, ang: float) -> void:
	c.draw_set_transform(pv, ang, Vector2.ONE)
	c.draw_rect(Rect2(0, -9, BATON_REACH + 6, 18), Color("1b1220"))            # outline
	c.draw_rect(Rect2(4, -6, BATON_REACH - 4, 12), Color(0.12, 0.14, 0.3))     # dark blue club
	c.draw_rect(Rect2(4, -6, BATON_REACH - 4, 4), Color(0.25, 0.3, 0.6))
	for i in 3:
		c.draw_rect(Rect2(BATON_REACH - 60.0 + i * 18.0, -6, 7, 12), Color(0.95, 0.95, 1.0))   # reflective stripes
	c.draw_rect(Rect2(0, -7, 54, 14), Color("1b1220"))                         # the grip
	c.draw_rect(Rect2(2, -5, 50, 10), Color(0.08, 0.08, 0.1))
	for i in 5:
		c.draw_line(Vector2(8 + i * 9, -5), Vector2(8 + i * 9, 5), Color(0.3, 0.3, 0.36), 1.5)
	c.draw_rect(Rect2(54, -10, 5, 20), Color(0.75, 0.75, 0.8))                 # guard ring
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 1.0 when the potion lands, shrinking to 0.3 as it dries up.
static func splash_scale(a: Dictionary) -> float:
	return 1.0 - 0.7 * clampf((float(a["t"]) - float(a["tele"])) / SPLASH_LIFE, 0.0, 1.0)


static func _draw_syringe(c: CanvasItem, tip: Vector2, dir: Vector2) -> void:
	c.draw_set_transform(tip, dir.angle(), Vector2.ONE)
	c.draw_line(Vector2(-6, 0), Vector2(0, 0), Color("1b1220"), 5.0)                          # needle
	c.draw_line(Vector2(-6, 0), Vector2(-1, 0), Color(0.88, 0.9, 0.96), 2.0)
	c.draw_rect(Rect2(-12, -6, 8, 12), Color("1b1220"))                                        # hub
	c.draw_rect(Rect2(-11, -4, 6, 8), Color(0.55, 0.6, 0.75))
	c.draw_rect(Rect2(-46, -9, 36, 18), Color("1b1220"))                                       # barrel outline
	c.draw_rect(Rect2(-44, -7, 32, 14), Color(0.85, 0.93, 1.0, 0.95))
	c.draw_rect(Rect2(-44, -2, 26, 9), Color(0.7, 0.3, 0.95))                                  # purple medicine
	c.draw_rect(Rect2(-44, -2, 26, 3), Color(0.85, 0.55, 1.0))
	for i in 4:
		c.draw_line(Vector2(-40 + i * 7, -7), Vector2(-40 + i * 7, -3), Color("1b1220"), 1.5)  # graduation marks
	c.draw_rect(Rect2(-50, -12, 5, 24), Color("1b1220"))                                       # finger flange
	c.draw_rect(Rect2(-49, -10, 3, 20), Color(0.9, 0.92, 1.0))
	c.draw_line(Vector2(-50, 0), Vector2(-66, 0), Color("1b1220"), 6.0)                        # plunger rod
	c.draw_line(Vector2(-50, 0), Vector2(-66, 0), Color(0.75, 0.78, 0.9), 3.0)
	c.draw_rect(Rect2(-72, -9, 6, 18), Color("1b1220"))                                        # thumb pad
	c.draw_rect(Rect2(-71, -7, 4, 14), Color(0.9, 0.92, 1.0))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_flask(c: CanvasItem, p: Vector2, ang: float) -> void:
	c.draw_set_transform(p, ang, Vector2.ONE)
	c.draw_circle(Vector2(0, 6), 15.0, Color("1b1220"))
	c.draw_rect(Rect2(-5, -14, 10, 14), Color("1b1220"))
	c.draw_circle(Vector2(0, 6), 12.0, Color(0.75, 0.9, 1.0, 0.95))
	c.draw_circle(Vector2(0, 9), 10.0, Color(0.65, 0.25, 0.9))
	c.draw_rect(Rect2(-3, -12, 6, 11), Color(0.75, 0.9, 1.0))
	c.draw_rect(Rect2(-6, -18, 12, 6), Color("1b1220"))
	c.draw_rect(Rect2(-4, -17, 8, 4), Color(0.7, 0.5, 0.3))
	c.draw_circle(Vector2(-5, 3), 3.0, Color(1, 1, 1, 0.7))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_pin(c: CanvasItem, base: Vector2, rise: float, alpha: float) -> void:
	c.draw_circle(base + Vector2(0, 2), 15.0, Color(0, 0, 0, 0.3 * alpha))
	var top := base + Vector2(0, -rise)
	c.draw_rect(Rect2(top + Vector2(-7, 0), Vector2(14, rise)), Color(0.1, 0.07, 0.13, alpha))
	c.draw_rect(Rect2(top + Vector2(-5, 0), Vector2(10, rise)), Color(0.82, 0.86, 0.94, alpha))
	c.draw_rect(Rect2(top + Vector2(-5, 0), Vector2(3, rise)), Color(1, 1, 1, 0.8 * alpha))
	c.draw_rect(Rect2(top + Vector2(2, 0), Vector2(3, rise)), Color(0.55, 0.6, 0.72, alpha))
	c.draw_circle(top + Vector2(0, -6), 12.0, Color(0.1, 0.07, 0.13, alpha))                 # the round pin head
	c.draw_circle(top + Vector2(0, -6), 9.5, Color(0.95, 0.3, 0.5, alpha))
	c.draw_circle(top + Vector2(-3, -9), 3.0, Color(1, 0.8, 0.88, alpha))


static func _draw_cuffs(c: CanvasItem, p: Vector2, ang: float) -> void:
	c.draw_set_transform(p, ang, Vector2.ONE)
	c.draw_line(Vector2(-10, 0), Vector2(10, 0), Color("1b1220"), 5.0)                        # the chain
	c.draw_line(Vector2(-10, 0), Vector2(10, 0), Color(0.7, 0.72, 0.8), 2.0)
	for sx: float in [-1.0, 1.0]:
		c.draw_circle(Vector2(sx * 13.0, 0), 10.0, Color("1b1220"))
		c.draw_circle(Vector2(sx * 13.0, 0), 7.5, Color(0.78, 0.8, 0.88))
		c.draw_circle(Vector2(sx * 13.0, 0), 4.0, Color(0, 0, 0, 0))
		c.draw_arc(Vector2(sx * 13.0, 0), 5.0, 0.0, TAU, 14, Color("1b1220"), 2.0)
		c.draw_rect(Rect2(Vector2(sx * 13.0 - 2.0, -12.0), Vector2(4, 4)), Color(0.95, 0.8, 0.3))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_anvil(c: CanvasItem, p: Vector2) -> void:
	c.draw_rect(Rect2(p + Vector2(-30, -20), Vector2(60, 12)), Color("1b1220"))
	c.draw_rect(Rect2(p + Vector2(-27, -18), Vector2(54, 8)), Color(0.5, 0.52, 0.6))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-34, -20), p + Vector2(-48, -14), p + Vector2(-34, -10)]), Color("1b1220"))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-33, -18), p + Vector2(-43, -14), p + Vector2(-33, -12)]), Color(0.5, 0.52, 0.6))
	c.draw_rect(Rect2(p + Vector2(-13, -9), Vector2(26, 12)), Color("1b1220"))
	c.draw_rect(Rect2(p + Vector2(-10, -9), Vector2(20, 10)), Color(0.38, 0.4, 0.48))
	c.draw_rect(Rect2(p + Vector2(-24, 2), Vector2(48, 12)), Color("1b1220"))
	c.draw_rect(Rect2(p + Vector2(-21, 2), Vector2(42, 9)), Color(0.45, 0.47, 0.55))
	c.draw_rect(Rect2(p + Vector2(-27, -18), Vector2(54, 3)), Color(0.78, 0.8, 0.88))


static func _draw_hammer(c: CanvasItem, g: Vector2, ang: float) -> void:
	c.draw_set_transform(g, ang, Vector2.ONE)
	c.draw_rect(Rect2(-4, -7, 118, 14), Color("1b1220"))
	c.draw_rect(Rect2(0, -4, 112, 8), Color(0.55, 0.36, 0.2))                  # wooden handle
	c.draw_rect(Rect2(98, -30, 44, 60), Color("1b1220"))
	c.draw_rect(Rect2(101, -27, 38, 54), Color(0.55, 0.58, 0.66))              # iron head
	c.draw_rect(Rect2(101, -27, 12, 54), Color(0.78, 0.8, 0.88))
	c.draw_rect(Rect2(126, -27, 13, 54), Color(0.38, 0.4, 0.48))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A flat silhouette of a twin (used for the decoys and the tell).
static func _draw_twin_shadow(c: CanvasItem, p: Vector2, col: Color) -> void:
	c.draw_set_transform(p, 0.0, Vector2(0.68, 0.68))
	c.draw_circle(Vector2.ZERO, 17.0, col)
	c.draw_circle(Vector2(-11, -9), 7.0, col)
	c.draw_circle(Vector2(11, -9), 7.0, col)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The real twin, full colour.
static func _draw_twin_real(c: CanvasItem, p: Vector2, suit: String) -> void:
	var fur := Color(0.98, 0.9, 0.95) if suit == "heart" else Color(0.85, 0.82, 0.98)
	c.draw_set_transform(p, 0.0, Vector2(0.68, 0.68))
	c.draw_circle(Vector2(0, 0), 17.0, Color("2b2030"))
	c.draw_circle(Vector2(0, 0), 14.0, fur)
	c.draw_circle(Vector2(-11, -9), 6.0, fur)
	c.draw_circle(Vector2(11, -9), 6.0, fur)
	_draw_suit(c, Vector2(0, 1), suit)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_suit(c: CanvasItem, p: Vector2, suit: String) -> void:
	if suit == "heart":
		c.draw_circle(p + Vector2(-4, -3), 5.0, Color(0.95, 0.2, 0.3))
		c.draw_circle(p + Vector2(4, -3), 5.0, Color(0.95, 0.2, 0.3))
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -1), p + Vector2(9, -1), p + Vector2(0, 10)]), Color(0.95, 0.2, 0.3))
	else:
		c.draw_circle(p + Vector2(-4, 3), 5.0, Color(0.15, 0.12, 0.25))
		c.draw_circle(p + Vector2(4, 3), 5.0, Color(0.15, 0.12, 0.25))
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 1), p + Vector2(9, 1), p + Vector2(0, -10)]), Color(0.15, 0.12, 0.25))
		c.draw_rect(Rect2(p + Vector2(-2, 4), Vector2(4, 7)), Color(0.15, 0.12, 0.25))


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
			for pr in a["pairs"]:
				if warn:
					c.draw_line(o + (pr["p0"] as Vector2), o + (pr["p1"] as Vector2), Color(1, 0.3, 0.4, 0.25 + 0.5 * fl), 2.0)
					c.draw_circle(o + (pr["p0"] as Vector2), 6.0, Color(1, 0.3, 0.4, 0.6 + 0.4 * fl))
				else:
					var st := tt - float(pr["delay"])
					if st < 0.0:
						c.draw_line(o + (pr["p0"] as Vector2), o + (pr["p1"] as Vector2), Color(1, 0.3, 0.4, 0.35), 2.0)
						continue
					var dist := float(a["speed"]) * st
					if dist > float(pr["len"]) + BLADE_LEN:
						continue
					c.draw_line(o + (pr["p0"] as Vector2), o + (pr["p1"] as Vector2), Color(1, 0.3, 0.4, 0.3), 2.0)
					_draw_scissors(c, o + (pr["p0"] as Vector2) + (pr["dir"] as Vector2) * dist, (pr["dir"] as Vector2).angle(), _snip_open(st))
		"hammer":
			var pos: Vector2 = o + (a["pos"] as Vector2)
			var sd: float = a["side"]
			var grip := pos + Vector2(sd * 118.0, -14.0)           # the smith swings in from the side
			var smack := (pos - grip).angle()
			var raised := smack + sd * 1.95
			if warn:
				var kk := clampf(t / tele, 0.0, 1.0)
				c.draw_circle(pos, HAMMER_R * kk, Color(1, 0.5, 0.2, 0.30))        # the marker locks on and fills
				c.draw_arc(pos, HAMMER_R, 0.0, TAU, 36, Color(1, 0.6, 0.2, fl + 0.2), 3.0)
				var swing := clampf((t - (tele - 0.14)) / 0.14, 0.0, 1.0)         # winds up slowly, then swings down fast
				_draw_hammer(c, grip, lerpf(raised + sin(t * 9.0) * 0.04, smack, swing * swing))
			elif tt <= 0.15:
				c.draw_circle(pos, HAMMER_R, Color(1, 0.95, 0.7))
				_draw_hammer(c, grip, smack)
			elif tt <= 0.75:
				var r := HAMMER_R + (tt - 0.15) / 0.6 * float(a["wave"])
				c.draw_arc(pos, r, 0.0, TAU, 48, Color(1, 0.8, 0.4, 1.0 - (tt - 0.15) / 0.65), 8.0)
				if tt <= 0.5:
					_draw_hammer(c, grip, smack - (tt - 0.15) * 0.15)
				for i in 8:                                              # sparks off the impact
					var sa := i * TAU / 8.0
					c.draw_circle(pos + Vector2.from_angle(sa) * (HAMMER_R * 0.6 + (tt - 0.15) * 160.0), 3.0, Color(1, 0.85, 0.4, 1.0 - (tt - 0.15) / 0.6))
		"pinfall":
			for q in a["pins"]:
				var qp: Vector2 = o + (q["pos"] as Vector2)
				var lt := t - (tele + float(q["delay"]))
				var fade := clampf((float(a["life"]) - t) / 0.4, 0.0, 1.0)
				if lt < 0.0:
					c.draw_circle(qp, PIN_R + 6.0, Color(1, 0.4, 0.6, 0.22))
					c.draw_arc(qp, PIN_R + 6.0, 0.0, TAU, 24, Color(1, 0.45, 0.65, fl + 0.2), 2.0)
					c.draw_line(qp + Vector2(-8, 0), qp + Vector2(8, 0), Color(1, 0.45, 0.65, fl + 0.2), 2.0)
					c.draw_line(qp + Vector2(0, -8), qp + Vector2(0, 8), Color(1, 0.45, 0.65, fl + 0.2), 2.0)
					if lt > -0.35:                                          # the pin drops in from above
						_draw_pin(c, qp, 70.0, 1.0)
						c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
						_draw_pin(c, qp + Vector2(0, (lt / 0.35) * 330.0), 70.0, 1.0)
				else:
					if lt < 0.18:
						c.draw_circle(qp, PIN_R + 14.0, Color(1, 0.95, 0.8, 0.8 * (1.0 - lt / 0.18)))
					c.draw_arc(qp, PIN_R + 6.0 + lt * 40.0, 0.0, TAU, 20, Color(1, 0.8, 0.9, clampf(1.0 - lt / 0.4, 0.0, 1.0)), 3.0)
					_draw_pin(c, qp, 70.0 * (0.4 + 0.6 * fade), fade)
		"cuffs":
			for cf in a["cuffs"]:
				if cf.get("done", false):
					continue
				var l0: Vector2 = o + (cf["p0"] as Vector2)
				var l1: Vector2 = o + (cf["p1"] as Vector2)
				if warn:
					c.draw_line(l0, l1, Color(0.8, 0.85, 1.0, 0.18 + 0.3 * fl), 18.0)
					c.draw_line(l0, l1, Color(0.85, 0.9, 1.0, 0.4 + 0.4 * fl), 2.0)
				else:
					var ct := tt - float(cf["delay"])
					if ct < 0.0:
						c.draw_line(l0, l1, Color(0.85, 0.9, 1.0, 0.3), 2.0)
						continue
					var dist := float(a["speed"]) * ct
					if dist > float(cf["len"]):
						continue
					c.draw_line(l0, l1, Color(0.85, 0.9, 1.0, 0.25), 2.0)
					_draw_cuffs(c, l0 + (cf["dir"] as Vector2) * dist, ct * 9.0)
		"anvil":
			var ap: Vector2 = o + (a["pos"] as Vector2)
			if warn:
				var kk := clampf(t / tele, 0.0, 1.0)
				c.draw_circle(ap, 34.0 * kk, Color(1, 0.4, 0.2, 0.28))
				c.draw_arc(ap, 34.0, 0.0, TAU, 28, Color(1, 0.55, 0.25, fl + 0.2), 3.0)
				c.draw_line(ap + Vector2(-14, 0), ap + Vector2(14, 0), Color(1, 0.55, 0.25, fl + 0.2), 2.0)
				c.draw_line(ap + Vector2(0, -14), ap + Vector2(0, 14), Color(1, 0.55, 0.25, fl + 0.2), 2.0)
				if t > tele - 0.35:                                   # the anvil plunges in from above the box
					var left := (tele - t) / 0.35
					_draw_anvil(c, ap + Vector2(0, -left * 360.0 - 6.0))
			elif tt <= 0.18:
				c.draw_circle(ap, 34.0, Color(1, 0.95, 0.7))
				_draw_anvil(c, ap + Vector2(0, -6))
			elif tt <= 0.9:
				_draw_anvil(c, ap + Vector2(0, -6))
				c.draw_arc(ap, 34.0 + (tt - 0.18) * 50.0, 0.0, TAU, 30, Color(1, 0.8, 0.4, 1.0 - (tt - 0.18) / 0.72), 4.0)
		"sprint":
			for r in a["runners"]:
				var ln: float = r["lane"]
				var hz: bool = r["horiz"]
				if warn:
					var band := Rect2(o + Vector2(0, ln - 20.0), Vector2(SIZE.x, 40)) if hz else Rect2(o + Vector2(ln - 20.0, 0), Vector2(40, SIZE.y))
					var colr := Color(1.0, 0.5, 0.65, 0.10 + 0.18 * fl) if r["suit"] == "heart" else Color(0.6, 0.5, 1.0, 0.10 + 0.18 * fl)
					c.draw_rect(band, colr)
					c.draw_rect(band, Color(colr.r, colr.g, colr.b, 0.7), false, 2.0)
				else:
					var tt2 := tt - float(r["delay"])
					if tt2 < 0.0:
						continue
					var rp := o + _runner_pos(a, r, tt)
					var fx := float(r["dir"]) if hz else 0.0
					c.draw_circle(rp + Vector2(0, 14), 14.0, Color(0, 0, 0, 0.3))
					for k in 3:                                          # speed streaks
						var back := Vector2(-fx * (22.0 + k * 14.0), 0) if hz else Vector2(0, -float(r["dir"]) * (22.0 + k * 14.0))
						c.draw_circle(rp + back, 9.0 - k * 2.5, Color(1, 1, 1, 0.35 - k * 0.1))
					c.draw_set_transform(rp, 0.0, Vector2(0.68, 0.68))
					rp = Vector2.ZERO
					c.draw_circle(rp, 17.0, Color("2b2030"))
					c.draw_circle(rp, 14.0, Color(0.98, 0.9, 0.95) if r["suit"] == "heart" else Color(0.85, 0.82, 0.98))
					c.draw_circle(rp + Vector2(-11, -9), 6.0, Color(0.98, 0.9, 0.95) if r["suit"] == "heart" else Color(0.85, 0.82, 0.98))
					c.draw_circle(rp + Vector2(11, -9), 6.0, Color(0.98, 0.9, 0.95) if r["suit"] == "heart" else Color(0.85, 0.82, 0.98))
					_draw_suit(c, rp + Vector2(0, 1), r["suit"])
					c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"mirror":
			var gh: float = a["ghost"]
			for r in a["runners"]:
				var ln: float = r["lane"]
				var hz: bool = r["horiz"]
				var dr: float = r["dir"]
				var real: bool = r["real"]
				if warn:
					var along := (SIZE.x if hz else SIZE.y) + 120.0
					if t < gh:                                         # phase 1: both decoys flash across, harmless
						var k := t / gh
						var d := -60.0 + k * along
						var gp := Vector2(d if dr > 0.0 else SIZE.x + 60.0 - k * along, ln) if hz else Vector2(ln, d if dr > 0.0 else SIZE.y + 60.0 - k * along)
						_draw_twin_shadow(c, o + gp, Color(0.75, 0.85, 1.0, 0.6 + 0.2 * sin(t * 40.0)))
					else:                                              # phase 2: the tell. The real lane burns red.
						var band := Rect2(o + Vector2(0, ln - 20.0), Vector2(SIZE.x, 40)) if hz else Rect2(o + Vector2(ln - 20.0, 0), Vector2(40, SIZE.y))
						var ep := Vector2(16.0 if dr > 0.0 else SIZE.x - 16.0, ln) if hz else Vector2(ln, 16.0 if dr > 0.0 else SIZE.y - 16.0)
						if real:
							c.draw_rect(band, Color(1.0, 0.3, 0.35, 0.12 + 0.22 * fl))
							c.draw_rect(band, Color(1.0, 0.35, 0.4, 0.8), false, 2.0)
							_draw_twin_shadow(c, o + ep, Color(1.0, 0.35, 0.4, 0.55 + 0.4 * fl))
							c.draw_string(font, o + ep + Vector2(-5, -18), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.4, 0.4, fl + 0.3))
						else:
							var fade := 1.0 - clampf((t - gh) / maxf(0.01, tele - gh), 0.0, 1.0)
							c.draw_rect(band, Color(0.5, 0.7, 1.0, 0.07 * fade))
							_draw_twin_shadow(c, o + ep, Color(0.6, 0.75, 1.0, 0.3 * fade + 0.05 * sin(t * 30.0)))
				elif real:
					var rp := o + _runner_pos(a, r, tt)
					var fx := dr if hz else 0.0
					c.draw_circle(rp + Vector2(0, 14), 14.0, Color(0, 0, 0, 0.3))
					for k in 3:
						var back := Vector2(-fx * (22.0 + k * 14.0), 0) if hz else Vector2(0, -dr * (22.0 + k * 14.0))
						c.draw_circle(rp + back, 9.0 - k * 2.5, Color(1, 1, 1, 0.35 - k * 0.1))
					_draw_twin_real(c, rp, r["suit"])
		"coin":
			for cn in a["coins"]:
				if warn:
					var dv: Vector2 = cn["dir"]
					var step := float(a["speed"]) * float(a["period"])
					var q := (cn["p0"] as Vector2) + dv * step * 0.5
					var guard := 0
					while guard < 24:
						guard += 1
						if q.x > -20.0 and q.x < SIZE.x + 20.0 and q.y > -20.0 and q.y < SIZE.y + 20.0:
							c.draw_circle(o + q, 9.0, Color(1, 0.85, 0.3, 0.2 + 0.3 * fl))
							c.draw_arc(o + q, 9.0, 0.0, TAU, 14, Color(1, 0.85, 0.3, 0.7), 2.0)
						q += dv * step
				else:
					var ct := tt - float(cn["delay"])
					if ct < 0.0:
						continue
					var ph := fposmod(ct, float(a["period"])) / float(a["period"])
					var gp := o + _coin_pos(a, cn, ct)
					var hgt := sin(PI * minf(1.0, ph / 0.9)) * 34.0 if ph < 0.9 else 0.0
					c.draw_circle(gp + Vector2(0, 8), 10.0, Color(0, 0, 0, 0.3))
					var cp := gp - Vector2(0, hgt)
					var wide := absf(cos(ct * 14.0)) * 15.0 + 3.0
					c.draw_set_transform(cp, 0.0, Vector2(wide / 16.0, 1.0))
					c.draw_circle(Vector2.ZERO, 16.0, Color("3b2a3f"))
					c.draw_circle(Vector2.ZERO, 13.0, Color(1.0, 0.82, 0.25))
					c.draw_circle(Vector2.ZERO, 8.0, Color(0.9, 0.65, 0.15))
					c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
					if ph < 0.2:
						c.draw_arc(gp, 16.0 + ph * 60.0, 0.0, TAU, 20, Color(1, 0.9, 0.5, 1.0 - ph / 0.2), 3.0)
		"dough":
			for d in a["patches"]:
				var dp: Vector2 = o + (d["pos"] as Vector2)
				var dr: float = float(d["r"]) * (1.0 if warn else dough_scale(a))
				var fade := 1.0 if warn else clampf(1.0 - (tt / DOUGH_LIFE - 0.45) / 0.55, 0.0, 1.0)
				if warn:
					c.draw_arc(dp, dr, 0.0, TAU, 32, Color(0.85, 0.65, 0.35, fl + 0.2), 2.0)
					c.draw_circle(dp, dr * (t / tele), Color(0.85, 0.65, 0.35, 0.2))
				else:
					c.draw_circle(dp, dr + 3.0, Color(0.23, 0.16, 0.25, fade))
					c.draw_circle(dp, dr, Color(0.9, 0.75, 0.45, 0.85 * fade))
					c.draw_circle(dp + Vector2(-dr * 0.3, -dr * 0.25), dr * 0.45, Color(0.97, 0.88, 0.62, 0.6 * fade))
					for i in 4:                                          # bubbling
						var bph := fposmod(tt * 0.9 + i * 0.27, 1.0)
						c.draw_circle(dp + Vector2(cos(i * 1.7) * dr * 0.55, sin(i * 2.1) * dr * 0.45 - bph * 6.0), 2.0 + 4.0 * bph, Color(1, 0.95, 0.75, (1.0 - bph) * fade))
		"whirl":
			var wc: Vector2 = o + (a["pos"] as Vector2)
			if warn:
				c.draw_arc(wc, 78.0, 0.0, TAU, 36, Color(0.5, 0.8, 1.0, fl + 0.2), 2.0)
				c.draw_circle(wc, 78.0 * (t / tele), Color(0.4, 0.7, 1.0, 0.2))
			else:
				var wf := clampf((float(a["life"]) - t) / 0.8, 0.0, 1.0)
				c.draw_circle(wc, 96.0 * (0.5 + 0.5 * wf), Color(0.25, 0.5, 0.85, 0.18 * wf))
				for k in 4:                                              # spiral arms
					var pts2 := PackedVector2Array()
					for j in 16:
						var rr := 8.0 + j * 6.0
						pts2.append(wc + Vector2.from_angle(float(a["dir"]) * (tt * 3.0 - j * 0.22) + k * TAU / 4.0) * rr)
					c.draw_polyline(pts2, Color(0.7, 0.9, 1.0, 0.55), 3.0)
				c.draw_circle(wc, 20.0, Color(0.05, 0.12, 0.3))
				for i in 3:
					var ang := float(a["dir"]) * tt * 2.6 + i * TAU / 3.0
					var dq := wc + Vector2.from_angle(ang) * 78.0
					c.draw_set_transform(dq, ang * 2.0, Vector2.ONE)
					c.draw_rect(Rect2(-13, -6, 26, 12), Color("2b2030"))
					c.draw_rect(Rect2(-11, -4, 22, 8), Color(0.55, 0.38, 0.22))
					c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"rocks":
			for r in a["rocks"]:
				if warn:
					var e: Vector2 = (r["p"] as Vector2).clamp(Vector2(12, 12), SIZE - Vector2(12, 12))
					var dir: Vector2 = (r["v"] as Vector2).normalized()
					var side := Vector2(-dir.y, dir.x)
					c.draw_colored_polygon(PackedVector2Array([o + e + dir * 12, o + e - dir * 6 + side * 8, o + e - dir * 6 - side * 8]), Color(1, 0.35, 0.3, fl + 0.2))
				else:
					_draw_rock(c, o + r["p"], tt * 6.0 + (r["p"] as Vector2).x * 0.02)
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
				c.draw_line(o + st, o + en, Color(0.7, 0.35, 1.0, 0.15 + 0.25 * fl), 18.0)
				c.draw_line(o + st, o + en, Color(0.75, 0.45, 1.0, 0.4 + 0.3 * fl), 2.0)
			else:
				var tip3: Vector2 = st + dir3 * minf(float(a["speed"]) * tt, (en - st).length())
				_draw_syringe(c, o + tip3, dir3)
		"splash":
			var pos: Vector2 = o + (a["pos"] as Vector2)
			if warn:
				c.draw_circle(pos, SPLASH_R * (t / tele), Color(0.65, 0.3, 0.95, 0.25))
				c.draw_arc(pos, SPLASH_R, 0.0, TAU, 32, Color(0.75, 0.45, 1.0, fl + 0.2), 2.0)
				var kf := clampf(t / tele, 0.0, 1.0)                       # a flask arcs in and lands on the marker
				var fp := pos + Vector2(0, -(1.0 - kf) * (1.0 - kf) * 300.0 - 4.0)
				_draw_flask(c, fp, (1.0 - kf) * 7.0)
			else:
				var sc := splash_scale(a)
				var fade := clampf(1.0 - (tt / SPLASH_LIFE - 0.4) / 0.6, 0.0, 1.0)
				var rr := SPLASH_R * sc
				c.draw_circle(pos, rr + 3.0, Color(0.2, 0.08, 0.3, fade))
				c.draw_circle(pos, rr, Color(0.6, 0.25, 0.9, 0.7 * fade))
				c.draw_circle(pos + Vector2(-rr * 0.25, -rr * 0.2), rr * 0.45, Color(0.8, 0.55, 1.0, 0.45 * fade))
				for i in 5:                                                # bubbles
					var bph := fposmod(tt * 0.8 + i * 0.21, 1.0)
					c.draw_circle(pos + Vector2(cos(i * 1.9) * rr * 0.5, sin(i * 2.3) * rr * 0.4 - bph * 8.0), (2.0 + 4.0 * bph) * sc, Color(0.9, 0.75, 1.0, (1.0 - bph) * fade))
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
				_draw_baton(c, pv, cur)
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
					_splash(c, fpos, (ft - 0.15) / 0.4)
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
						_splash(c, o + dest, (loc - FISH_AIR) / 0.3)
						_draw_fish(c, o + dest, 0.0)
					else:                              # flopping on the ground
						_splash(c, o + dest, (loc - FISH_AIR - 0.12) / 0.3)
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
