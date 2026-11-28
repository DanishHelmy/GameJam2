extends Node
## Global state + world data that survive scene changes.
## One long day that fades into night. Beat every townsperson's interrogation,
## then they all gather at the clocktower for the final boss.

const START_CELL := Vector2i(29, 36)        # on the pier, where the boat drops you
const PET_CELL := Vector2i(20, 32)    # on the ground in FRONT of the dumpster (the dumpster is at 20, 31)
const DAY_LENGTH := 480.0          # seconds of exploring for the sky to go from noon to full night
const DOG_HELPS := 2                  # in the boss fight the dog frees at most this many sleepers, then runs off
const FINAL_BOSS_CELL := Vector2i(38, 15)    # in front of the clocktower

# The 7 fighters. Fifi and Gigi are one fight. "cell" is where they stand in town.
# who = species/job, kind = attack styles (see attacks.gd), lines = what they say after you crack them.
const NPCS := {
	"Madame Clothilde": {"who": "spider seamstress", "color": Color(0.55, 0.2, 0.55), "cell": Vector2i(19, 13),
		"lie": true, "lines": ["Darling, a doctor ordered forty black coats, all in one size. Sleepers' sizes. Your brother measured for one, once."]},
	"Cinder": {"who": "salamander blacksmith", "color": Color(0.9, 0.35, 0.15), "cell": Vector2i(44, 17),
		"lie": true, "lines": ["I forged a cellar key for the clocktower. A.A. paid in advance. I never asked what for."]},
	"Fifi": {"who": "twin gossips", "color": Color(0.9, 0.6, 0.8), "cell": Vector2i(40, 32),
		"lie": true, "lines": ["He's beneath the clocktower, with all the missing! Don't tell Gigi we told you!"]},
	"Mayor Sterling": {"who": "goat mayor", "color": Color(0.9, 0.9, 0.85), "cell": Vector2i(30, 9),
		"lie": true, "lines": ["Hush-money budget: forty thousand. Everyone in town took it. Everyone knows. I'm so sorry."]},
	"Dr. Aris": {"who": "axolotl apothecary", "color": Color(1.0, 0.7, 0.8), "cell": Vector2i(40, 25),
		"lie": true, "lines": ["Lullaby-moss in the bread, in the wells, in the tea. The sleepers don't wake. They hum for the tower."]},
	"Constable O'Malley": {"who": "hound constable", "color": Color(0.7, 0.5, 0.3), "cell": Vector2i(17, 24),
		"lie": true, "lines": ["My records say there were no disappearances. I wrote that myself. I'm sorry. I was told to."]},
	"Baker Barnaby": {"who": "bear baker", "color": Color(0.6, 0.4, 0.25), "cell": Vector2i(17, 33),
		"lie": true, "lines": ["The doctor pays me double to mix lullaby-moss into every loaf. I thought it was flavouring. ...I thought."]},
	"Fisherman": {"who": "frog fisherman", "color": Color(0.3, 0.7, 0.4), "cell": Vector2i(30, 38),
		"lie": true, "lines": ["I rowed them to the pier at night. Sleeping. Forty of them. Your brother was the last."]},
}
## What the player sees. IDs (the keys of NPCS) are internal and never change.
const DISPLAY := {
	"Mayor Sterling": {"name": "Mayor Sterling", "title": "The Mayor"},
	"Fifi": {"name": "Fifi & Gigi", "title": "The Twins"},
	"Baker Barnaby": {"name": "Barnaby", "title": "The Baker"},
	"Madame Clothilde": {"name": "Madame Clothilde", "title": "The Tailor"},
	"Cinder": {"name": "Cinder", "title": "The Blacksmith"},
	"Constable O'Malley": {"name": "Constable O'Malley", "title": "The Constable"},
	"Dr. Aris": {"name": "Dr. Aris", "title": "The Doctor"},
	"Fisherman": {"name": "Gilly", "title": "The Fisherman"},
}

## Draw bold text on any CanvasItem: the emboldened font plus a dark drop shadow so it reads on any background.
func draw_bold(c: CanvasItem, pos: Vector2, text: String, width: float, size: int, col: Color = Color.WHITE) -> void:
	# bold fill with a dark outline, so the name stands out on any background
	var o := maxi(2, size / 8)
	c.draw_string_outline(bold_font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, o * 2, Color("1b1220"))
	c.draw_string(bold_font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, col)


## Which character sprite (assets/art/shape_<name>.png, worried_<name>.png) each fighter uses.
const SPRITE_OF := {
	"Madame Clothilde": "tailor", "Cinder": "blacksmith", "Fifi": "fifi", "Gigi": "gigi", "Mayor Sterling": "mayor",
	"Baker Barnaby": "baker", "Dr. Aris": "doctor", "Constable O'Malley": "constable", "Fisherman": "fisherman",
}
var _sprite_cache := {}


## The character's picture: kind is "shape" (normal face) or "worried".
func sprite(id: String, kind: String = "shape") -> Texture2D:
	var key: String = kind + "_" + String(SPRITE_OF.get(id, ""))
	if not _sprite_cache.has(key):
		var path := "res://assets/art/%s.png" % key
		_sprite_cache[key] = load(path) if ResourceLoader.exists(path) else null
	return _sprite_cache[key]


func display_name(id: String) -> String:
	return DISPLAY.get(id, {}).get("name", id)


func display_title(id: String) -> String:
	return DISPLAY.get(id, {}).get("title", "")


## "Gilly, The Fisherman" with the name in bold for RichTextLabel (BBCode).
func bold_name(id: String) -> String:
	return "[outline_size=7][outline_color=#1b1220][b]%s[/b][/outline_color][/outline_size], %s" % [display_name(id), display_title(id)]


const ORDER := ["Madame Clothilde", "Cinder", "Fifi", "Mayor Sterling", "Baker Barnaby", "Dr. Aris", "Constable O'Malley", "Fisherman"]

# --- Interrogation modes ---
# speed = attack speed multiplier, density = attacks per second multiplier,
# gain = Truth Meter gained per node (meter fills at 100), radius = node capture radius,
# linger = node fills by lingering inside it (no Space needed).
const MODES := {
	"probe": {"label": "NORMAL", "speed": 1.15, "density": 1.2, "gain": 17.0, "radius": 18.0, "linger": false,
		"hint": "Press them on inconsistencies. Standard attacks, normal Truth Nodes."},
	"charm": {"label": "EASY", "speed": 0.8, "density": 0.9, "gain": 17.0, "radius": 44.0, "linger": false,
		"hint": "Slower attacks and a big Truth Node. Just pulse it."},
	"confront": {"label": "HARD", "speed": 1.6, "density": 1.7, "gain": 17.0, "radius": 18.0, "linger": false,
		"hint": "Slam the facts on the table. Brutal attacks, but every Truth Node counts for more."},
}

# Each fighter has a POOL of questions per difficulty (charm = EASY, probe = NORMAL, confront = HARD).
# The menu shows one random question from each pool, in shuffled order, so every visit differs.
const QUESTIONS := {
	"Madame Clothilde": {
		"charm": ["\"Who else in town buys fabric by the bolt?\"", "\"What would you make for someone who never wakes?\"", "\"Which customers order the same thing every season?\"", "\"Where do you get your thread these days?\""],
		"probe": ["\"How long have you kept the shop on this corner?\"", "\"Who last stood on your fitting platform?\"", "\"What sizes do you cut most often?\"", "\"When do you close up for the evening?\""],
		"confront": ["\"Who asked for the black coats?\"", "\"What do you do with the measurements you take?\"", "\"Did anyone pay you ahead for a fitting?\"", "\"Why are your windows always covered?\""]
	},
	"Cinder": {
		"charm": ["\"What brought you to Stillwater in the first place?\"", "\"Who's been ordering iron work from you lately?\"", "\"What's the hardest thing you've ever forged?\"", "\"Who helps you at the forge?\""],
		"probe": ["\"How hot does the forge have to run for a key?\"", "\"Where do you buy your iron?\"", "\"How long does a lock take you to make?\"", "\"Who else in town works with metal?\""],
		"confront": ["\"Who paid for the last key you made?\"", "\"Did you ever cut one with initials on it?\"", "\"Where were you the night the lights went out?\"", "\"What did you hammer out so late?\""]
	},
	"Fifi": {
		"charm": ["\"Who do you two talk about most these days?\"", "\"Which of you usually hears the news first?\"", "\"What's the best story you've heard this week?\"", "\"Who tells you everything in this town?\""],
		"probe": ["\"When was the last time you walked by the tower?\"", "\"Who did you see on the square last night?\"", "\"What do people whisper about lately?\"", "\"Where do you two usually sit?\""],
		"confront": ["\"Who has been going into the tower?\"", "\"What did you hear after dark?\"", "\"Who asked you to keep quiet?\"", "\"Why did you both stop talking about the missing?\""]
	},
	"Mayor Sterling": {
		"charm": ["\"How are the town's accounts looking this season?\"", "\"Who decides what goes into the town records?\"", "\"What's your proudest project as mayor?\"", "\"How many people live in Stillwater now?\""],
		"probe": ["\"When did you last speak with the constable?\"", "\"Who signs off on the tower repairs?\"", "\"What is the budget for the town fund?\"", "\"Who attends your private meetings?\""],
		"confront": ["\"Where does the quiet budget go?\"", "\"Who else received the hush money?\"", "\"Why is there no report of the missing?\"", "\"Who told you to keep this out of the papers?\""]
	},
	"Baker Barnaby": {
		"charm": ["\"Where do you get the flour for each batch?\"", "\"Who takes the most bread from you each week?\"", "\"How early do you start baking?\"", "\"What's the best loaf you've made?\""],
		"probe": ["\"What goes into the loaves besides flour and yeast?\"", "\"Who delivers your supplies?\"", "\"Who else handles the dough?\"", "\"Which customers never come back?\""],
		"confront": ["\"Why does everyone sleep so soundly after your bread?\"", "\"Who pays you for the extra ingredient?\"", "\"Did the doctor ever visit your kitchen?\"", "\"What did you mix in last night?\""]
	},
	"Dr. Aris": {
		"charm": ["\"What do most of your patients come to you for?\"", "\"Where do you keep the herbs that you dispense?\"", "\"How long have you practiced here?\"", "\"What do you recommend for sleepless nights?\""],
		"probe": ["\"How often do you walk up to the clocktower?\"", "\"Who restocks your cabinet?\"", "\"What's in the tonic you hand out?\"", "\"Which patients visit you most?\""],
		"confront": ["\"What are the lullaby-moss deliveries for?\"", "\"Who is sleeping beneath the tower?\"", "\"Why do the missing never return?\"", "\"Where were you at nine o'clock?\""]
	},
	"Constable O'Malley": {
		"charm": ["\"When was the last full report you filed?\"", "\"Who do you answer to in this town?\"", "\"How do you keep your records?\"", "\"What do you do on a quiet night?\""],
		"probe": ["\"How do you decide what goes in your records?\"", "\"Who reads your reports?\"", "\"How many cases are open right now?\"", "\"Who else has the keys to the station?\""],
		"confront": ["\"Who told you to write that nobody had vanished?\"", "\"Why are the files so empty?\"", "\"Who did you see near the pier that night?\"", "\"What did you burn in the stove?\""]
	},
	"Fisherman": {
		"charm": ["\"How did the pond get so still these days?\"", "\"What time do you usually go out on the water?\"", "\"What's the biggest catch you remember?\"", "\"How deep is the water by the pier?\""],
		"probe": ["\"Who else uses the pier after dark?\"", "\"Where do you keep your boat at night?\"", "\"Have you been out past midnight lately?\"", "\"Who rents your boat?\""],
		"confront": ["\"What did you row across the water?\"", "\"Who paid you to stay quiet?\"", "\"Why does your boat smell like moss?\"", "\"How many people did you carry at night?\""]
	}
}

## The one UI font. Uses assets/fonts/determination.ttf (Undertale-style) when present.
const FONT_PATH := "res://assets/fonts/determination.ttf"
var ui_font: Font = null
var bold_font: Font = null


func _ready() -> void:
	if ResourceLoader.exists(FONT_PATH):
		ui_font = load(FONT_PATH)
	if ui_font == null:
		ui_font = ThemeDB.fallback_font
	var fv := FontVariation.new()
	fv.base_font = ui_font
	fv.variation_embolden = 0.9            # synthetic bold
	bold_font = fv
	# Make every Control (labels in the town dialogue, HUD) use it too.
	var theme := Theme.new()
	theme.default_font = ui_font
	ThemeDB.get_project_theme()
	get_tree().root.theme = theme


var met := {}                    # npc id -> true once their introduction scene has played this run
var met_fisherman := false      # the opening conversation with Gilly on the pier has played
var player_cell := START_CELL
var player_facing := Vector2i.DOWN
var elapsed := 0.0                  # seconds into the day; drives the sky
var cracked := {}                   # npc name -> true once their interrogation is won
var attempts := {}                  # npc name -> times you've tried
var tutorial_seen := false          # the how-to-play screen has been shown once
var locked_npc := ""                # beat you last: you must question somebody else before trying them again
var pet_found := false              # sidequest: the dog is tamed and follows you
var has_dog_treat := false          # the baker gave you a dog treat (spent when you tame the dog)
var treat_asked := false            # you already asked the baker for a treat
var pending_npc := ""
var pending_mode := ""
var result := {}                    # set by the interrogation scene: {"npc", "mode", "success"}
var end_stats := {}                  # numbers the ending screen shows
var boss_result := ""               # "" / "won" / "lost"


func all_cracked() -> bool:
	for n in ORDER:
		if not cracked.has(n):
			return false
	return true


func cracked_count() -> int:
	return cracked.size()


## 0.0 = bright noon, 1.0 = full night.
## The whole game is set at night, so the sky always looks like deep night.
func night_amount() -> float:
	return 1.0


## How far the story has darkened: drives how angry people get and how the greetings read. This is the old
## "sky" value, now kept separate from how the town looks.
func story_amount() -> float:
	var base := clampf(elapsed / DAY_LENGTH, 0.0, 1.0)
	# Cracking townspeople also darkens the sky: the story always gets darker.
	var story := float(cracked_count()) / float(ORDER.size())
	return clampf(maxf(base, story * 0.85), 0.0, 1.0)


## F11 (or Alt+Enter) toggles fullscreen. The picture scales up with black bars instead of stretching.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed)):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func reset_run() -> void:
	elapsed = 0.0
	cracked.clear()
	attempts.clear()
	locked_npc = ""
	boss_result = ""
	result = {}
	has_dog_treat = false
	treat_asked = false
	pet_found = false           # a new run starts with the dog back at the dumpster
	met_fisherman = false
	met.clear()
	player_cell = START_CELL
	player_facing = Vector2i.DOWN
