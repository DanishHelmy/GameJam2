extends RefCounted
## Side panels shown beside the Soul Box: the investigator's status on the left, what the attacks do on the right.

const INFO := {
	"scissor": ["Scissors", "Snip along a marked line. Stay off the line."],
	"pinfall": ["Pins", "Pins drop and stand like pillars. They block you."],
	"hammer": ["Hammer", "Swings in from the side and smacks a marked spot."],
	"anvil": ["Anvils", "Markers lock on, then anvils fall one by one."],
	"rocks": ["Rocks", "Stones thrown at you from the edges."],
	"sprint": ["Twin Sprint", "Both twins dash across on marked lanes."],
	"mirror": ["Mirror Prank", "Decoy twins flash by. Wait for the red tell: only that twin dashes."],
	"coin": ["Skipping Coin", "Coins skip along a line. Only the landings hurt."],
	"money": ["Hush Money", "Bills loop out and return like boomerangs."],
	"dough": ["Sticky Dough", "Dough patches slow you down, then dry up."],
	"pin": ["Rolling Pin", "A pin rolls through a marked lane."],
	"syringe": ["Syringe", "A needle thrusts along a marked lane."],
	"splash": ["Potion", "A purple puddle. It shrinks and fades."],
	"baton": ["Baton", "A swing across half the box. Dodge the cone."],
	"cuffs": ["Handcuffs", "Lock you in place for 0.7s. No damage."],
	"fish": ["Fish", "Flops around the box. HARD: it chases you."],
	"whirl": ["Whirlpool", "Pulls you to the middle. No damage."],
	"sweep": ["Sweep", "Bars slide across the box."],
	"slash": ["Slash", "Fast slashes at a slant."],
	"rain": ["Rain", "Debris falls from above."],
	"mix": ["Mixed", "Sweeps, slashes and falling debris."],
}


static func panel(c: CanvasItem, r: Rect2, title: String, col: Color = Color.WHITE) -> void:
	c.draw_rect(r, Color(0.0, 0.0, 0.0, 0.7))
	c.draw_rect(r, col, false, 3.0)
	Game.draw_bold(c, Vector2(r.position.x, r.position.y + 30), title, r.size.x, 22, col)
	c.draw_line(r.position + Vector2(14, 42), r.position + Vector2(r.size.x - 14, 42), Color(col.r, col.g, col.b, 0.5), 2.0)


static func heart(c: CanvasItem, p: Vector2, full: bool) -> void:
	var col := Color(1.0, 0.3, 0.45) if full else Color(0.25, 0.1, 0.15)
	c.draw_circle(p + Vector2(-6, -4), 9.0, Color("1b0a12"))
	c.draw_circle(p + Vector2(6, -4), 9.0, Color("1b0a12"))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-16, -1), p + Vector2(16, -1), p + Vector2(0, 17)]), Color("1b0a12"))
	c.draw_circle(p + Vector2(-6, -4), 7.0, col)
	c.draw_circle(p + Vector2(6, -4), 7.0, col)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -1), p + Vector2(13, -1), p + Vector2(0, 14)]), col)
	if full:
		c.draw_circle(p + Vector2(-8, -7), 2.5, Color(1, 0.8, 0.85))


## Left panel: health, Rufus's shield (only once you have him), the clock and the controls.
static func status(c: CanvasItem, font: Font, r: Rect2, hp: int, max_hp: int, clock: String, shield: String, shield_on: bool, controls: String) -> void:
	panel(c, r, "INVESTIGATOR")
	var x := r.position.x + 22.0
	var y := r.position.y + 78.0
	c.draw_string(font, Vector2(x, y), "HEALTH  %d / %d" % [hp, max_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	for i in max_hp:
		heart(c, Vector2(x + 14.0 + i * 36.0, y + 30.0), i < hp)
	y += 76.0
	if shield != "":
		var col := Color(0.5, 0.95, 1.0) if shield_on else Color(0.6, 0.6, 0.7)
		c.draw_string(font, Vector2(x, y), "RUFUS SHIELD", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		c.draw_circle(Vector2(x + 10.0, y + 24.0), 9.0, Color("1b1220"))
		c.draw_circle(Vector2(x + 10.0, y + 24.0), 7.0, col)
		c.draw_string(font, Vector2(x + 28.0, y + 31.0), shield, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col)
		y += 56.0
	c.draw_string(font, Vector2(x, y), "TIME  " + clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.85, 0.85))
	y += 34.0
	c.draw_multiline_string(font, Vector2(x, y), controls, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40.0, 16, 4, Color(0.7, 0.7, 0.7))


## Right panel: what each of this fighter's attacks does.
static func attacks(c: CanvasItem, font: Font, r: Rect2, kinds: Array, title: String = "ATTACKS", compact: bool = false) -> void:
	panel(c, r, title, Color(1.0, 0.55, 0.5))
	var x := r.position.x + 18.0
	var y := r.position.y + 76.0
	for k in kinds:
		var info: Array = INFO.get(k, ["?", ""])
		if compact:
			c.draw_string(font, Vector2(x, y), String(info[0]) + ": " + String(info[1]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 30.0, 13, Color(0.92, 0.92, 0.92))
			y += 30.0
			continue
		Game.draw_bold(c, Vector2(x - 18.0, y), String(info[0]), r.size.x, 20, Color(1.0, 0.9, 0.5))
		y += 26.0
		c.draw_multiline_string(font, Vector2(x, y), String(info[1]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36.0, 16, 4, Color(0.9, 0.9, 0.9))
		y += 76.0


## Bottom strip for the final fight (there are too many attacks to list): health, Rufus's shield, the clock, then
## the progress bar and the controls underneath.
static func bottom(c: CanvasItem, font: Font, y: float, hp: int, max_hp: int, clock: String, shield: String, shield_on: bool,
		bar_name: String, meter: float, bar_col: Color, controls: String) -> void:
	var r := Rect2(24, y, 1104, 108)
	c.draw_rect(r, Color(0, 0, 0, 0.7))
	c.draw_rect(r, Color.WHITE, false, 3.0)
	c.draw_string(font, Vector2(44, y + 30), "HEALTH  %d / %d" % [hp, max_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	for i in max_hp:
		heart(c, Vector2(52.0 + i * 36.0, y + 62.0), i < hp)
	var sx := 52.0 + max_hp * 36.0 + 30.0
	if shield != "":
		var col := Color(0.5, 0.95, 1.0) if shield_on else Color(0.6, 0.6, 0.7)
		c.draw_string(font, Vector2(sx, y + 30), "RUFUS SHIELD", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		c.draw_circle(Vector2(sx + 10.0, y + 54.0), 9.0, Color("1b1220"))
		c.draw_circle(Vector2(sx + 10.0, y + 54.0), 7.0, col)
		c.draw_string(font, Vector2(sx + 28.0, y + 61.0), shield, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col)
		sx += 230.0
	c.draw_string(font, Vector2(sx, y + 30), "TIME  " + clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.85, 0.85))
	var bx := maxf(sx + 150.0, 700.0)
	c.draw_string(font, Vector2(bx, y + 30), bar_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, bar_col)
	c.draw_rect(Rect2(bx, y + 40, 380, 24), Color(0.15, 0.15, 0.15))
	c.draw_rect(Rect2(bx, y + 40, 3.8 * meter, 24), bar_col)
	c.draw_rect(Rect2(bx, y + 40, 380, 24), Color.WHITE, false, 2.0)
	c.draw_string(font, Vector2(44, y + 96), controls, HORIZONTAL_ALIGNMENT_LEFT, 1040.0, 15, Color(0.72, 0.72, 0.72))
