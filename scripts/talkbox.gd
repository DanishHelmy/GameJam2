extends Control
## A visual-novel style conversation (like the reference picture): the two speakers' portraits stand at the sides of
## the screen, a text box sits between them with a typewriter effect, and an action tag such as [nods] sits under it.
## Space / Enter: finish the line, then go to the next one. Emits `finished` after the last line.
##
##   talk.start([{"who": "npc", "mood": "grin", "text": "Hello.", "action": "[waves]"},
##               {"who": "you", "mood": "worried", "text": "Hi."}], "fisherman", "Gilly", "The Fisherman")
## "who" is "you" or "npc"; "mood" is "" (neutral), "grin" or "worried"; "action" is optional.

signal finished

const ART := "res://assets/art/"
const DogSprite := preload("res://scripts/dog_sprite.gd")
const SPEED := 38.0                       # typewriter characters per second
const SCALE := 7.0                        # the 44x40 bust sprites are drawn at 7x
const BAR := 46.0                         # the black cinematic bars at the top and bottom
const VW := 1152.0
const VH := 648.0
const BOX := Rect2(336, 380, 480, 176)
const YOU_SPRITE := "investigator"

var active := false
var lines: Array = []
var npc_sprite := ""
var npc_name := ""
var npc_title := ""
var i := 0
var shown := 0.0
var t := 0.0
var space_was := true
var tex := {}


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(VW, VH)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _t(n: String) -> Texture2D:
	if not tex.has(n):
		var path := ART + n + ".png"
		tex[n] = load(path) if ResourceLoader.exists(path) else null
	return tex[n]


func start(new_lines: Array, sprite: String, display_name: String, title: String) -> void:
	lines = new_lines
	npc_sprite = sprite
	npc_name = display_name
	npc_title = title
	i = 0
	shown = 0.0
	t = 0.0
	space_was = true                      # a Space already held must not skip the first line
	active = true
	visible = true
	queue_redraw()


func _line() -> Dictionary:
	return lines[i]


func _process(delta: float) -> void:
	if not active:
		return
	t += delta
	var full: String = _line()["text"]
	shown = minf(float(full.length()), shown + delta * SPEED)
	if int(shown) < full.length():
		Sfx.typing()
	var down := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER)
	if down and not space_was and t > 0.15:
		if int(shown) < full.length():
			shown = float(full.length())          # the first press finishes the line
		elif i < lines.size() - 1:
			i += 1
			shown = 0.0
			Sfx.play("select")
		else:
			active = false
			visible = false
			finished.emit()
	space_was = down
	queue_redraw()


func _bust(sprite: String, mood: String) -> Texture2D:
	var prefix := "shape_"
	if mood == "grin":
		prefix = "grin_"
	elif mood == "worried":
		prefix = "worried_"
	return _t(prefix + sprite)


func _portrait(sprite: String, mood: String, left_side: bool, speaking: bool) -> void:
	var tx := _bust(sprite, mood)
	if tx == null:
		return
	var sz := Vector2(tx.get_width(), tx.get_height()) * SCALE
	var x := 18.0 if left_side else VW - sz.x - 18.0
	var bob := sin(t * 5.0) * 3.0 if speaking else 0.0
	var y := VH - BAR + 8.0 - sz.y + bob
	var tint := Color.WHITE if speaking else Color(0.5, 0.5, 0.62)
	draw_texture_rect(tx, Rect2(Vector2(x, y), sz), false, tint)


## Rufus as the listener on the right: the dog sprite (facing left, toward you), always bright, wagging when happy.
func _dog_portrait(pose_name: String, speaking: bool = false) -> void:
	var pose := DogSprite.Pose.SIT
	match pose_name:
		"stand": pose = DogSprite.Pose.STAND
		"walk": pose = DogSprite.Pose.WALK
		"wag": pose = DogSprite.Pose.WAG
	var hop := absf(sin(t * 9.0)) * 8.0 if speaking else 0.0       # he hops a little as he barks
	var feet := Vector2(VW - 190.0, VH - BAR - 6.0 - hop)
	DogSprite.draw(self, feet, pose, t, false, SCALE)


func _draw() -> void:
	if not active:
		return
	var font := Game.ui_font
	var line := _line()
	var you_speaks: bool = line["who"] == "you"
	# Dim the world and add cinematic bars.
	draw_rect(Rect2(0, 0, VW, VH), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(0, 0, VW, BAR), Color.BLACK)
	draw_rect(Rect2(0, VH - BAR, VW, BAR), Color.BLACK)
	# Portraits: each keeps the mood of the last line they spoke; the quiet one is dimmed.
	var you_mood := ""
	var npc_mood := ""
	var npc_spr := npc_sprite
	var dog_pose := "sit"
	for k in range(0, i + 1):
		if lines[k].has("dog"):
			dog_pose = str(lines[k]["dog"])
		
		if lines[k]["who"] == "you":
			you_mood = str(lines[k].get("mood", ""))
		else:
			npc_mood = str(lines[k].get("mood", ""))
			npc_spr = str(lines[k].get("sprite", npc_sprite))          # the twins swap speakers line by line
	_portrait(YOU_SPRITE, you_mood, true, you_speaks)
	if npc_spr == "rufus":
		_dog_portrait(dog_pose, not you_speaks)
	else:
		_portrait(npc_spr, npc_mood, false, not you_speaks)
	# Name tag and the box (white frame, black fill, like the rest of the game).
	var who_name := "You" if you_speaks else str(line.get("name", npc_name))
	var who_title := "The Investigator" if you_speaks else str(line.get("title", npc_title))
	draw_rect(BOX.grow(6), Color.WHITE)
	draw_rect(BOX, Color.BLACK)
	var tag := "%s, %s" % [who_name, who_title]
	draw_string_outline(Game.bold_font, BOX.position + Vector2(10, -14), tag, HORIZONTAL_ALIGNMENT_LEFT, BOX.size.x, 26, 8, Color("1b1220"))
	draw_string(Game.bold_font, BOX.position + Vector2(10, -14), tag, HORIZONTAL_ALIGNMENT_LEFT, BOX.size.x, 26, Color(1.0, 0.92, 0.45) if not you_speaks else Color(0.7, 0.9, 1.0))
	var full: String = line["text"]
	draw_multiline_string(font, BOX.position + Vector2(24, 44), full.substr(0, int(shown)), HORIZONTAL_ALIGNMENT_LEFT, BOX.size.x - 48, 27, 4, Color.WHITE)
	if int(shown) >= full.length() and fmod(t, 1.0) < 0.6:
		draw_string(font, BOX.end - Vector2(40, 14), "v", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	# The action tag, like [nods] in the reference.
	var action: String = str(line.get("action", ""))
	if action != "" and int(shown) >= full.length() * 0.6:
		var ar := Rect2(BOX.end.x - 210.0, BOX.end.y + 18.0, 210.0, 34.0)
		draw_rect(ar.grow(3), Color.WHITE)
		draw_rect(ar, Color.BLACK)
		draw_string(font, ar.position + Vector2(0, 25), action, HORIZONTAL_ALIGNMENT_CENTER, ar.size.x, 22, Color(0.85, 0.95, 1.0))
	draw_string(font, Vector2(0, VH - 14), "Space: continue", HORIZONTAL_ALIGNMENT_CENTER, VW, 16, Color(1, 1, 1, 0.45))
