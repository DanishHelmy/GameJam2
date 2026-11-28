extends Node
## Global state + world data that survive scene changes.
## One long day that fades into night. Beat every townsperson's interrogation,
## then they all gather at the clocktower for the final boss.

const START_CELL := Vector2i(31, 22)
const PET_CELL := Vector2i(4, 36)
const DAY_LENGTH := 480.0          # seconds of exploring for the sky to go from noon to full night
const FINAL_BOSS_CELL := Vector2i(43, 9)    # in front of the clocktower

# The 7 fighters. Fifi and Gigi are one fight. "cell" is where they stand in town.
# who = species/job, kind = attack styles (see attacks.gd), lines = what they say after you crack them.
const NPCS := {
	"Madame Clothilde": {"who": "spider seamstress", "color": Color(0.55, 0.2, 0.55), "cell": Vector2i(11, 17),
		"lie": true, "lines": ["Darling, a doctor ordered forty black coats, all in one size. Sleepers' sizes. Your brother measured for one, once."]},
	"Cinder": {"who": "salamander blacksmith", "color": Color(0.9, 0.35, 0.15), "cell": Vector2i(37, 31),
		"lie": true, "lines": ["I forged a cellar key for the clocktower. A.A. paid in advance. I never asked what for."]},
	"Fifi": {"who": "twin gossips", "color": Color(0.9, 0.6, 0.8), "cell": Vector2i(24, 19),
		"lie": true, "lines": ["He's beneath the clocktower, with all the missing! Don't tell Gigi we told you!"]},
	"Mayor Sterling": {"who": "goat mayor", "color": Color(0.9, 0.9, 0.85), "cell": Vector2i(31, 13),
		"lie": true, "lines": ["Hush-money budget: forty thousand. Everyone in town took it. Everyone knows. I'm so sorry."]},
	"Dr. Aris": {"who": "axolotl apothecary", "color": Color(1.0, 0.7, 0.8), "cell": Vector2i(41, 9),
		"lie": true, "lines": ["Lullaby-moss in the bread, in the wells, in the tea. The sleepers don't wake. They hum for the tower."]},
	"Constable O'Malley": {"who": "hound constable", "color": Color(0.7, 0.5, 0.3), "cell": Vector2i(40, 22),
		"lie": true, "lines": ["My records say there were no disappearances. I wrote that myself. I'm sorry. I was told to."]},
	"Fisherman": {"who": "frog fisherman", "color": Color(0.3, 0.7, 0.4), "cell": Vector2i(31, 38),
		"lie": true, "lines": ["I rowed them to the pier at night. Sleeping. Forty of them. Your brother was the last."]},
}
const ORDER := ["Madame Clothilde", "Cinder", "Fifi", "Mayor Sterling", "Dr. Aris", "Constable O'Malley", "Fisherman"]

# --- Interrogation modes ---
# speed = attack speed multiplier, density = attacks per second multiplier,
# gain = Truth Meter gained per node (meter fills at 100), radius = node capture radius,
# linger = node fills by lingering inside it (no Space needed).
const MODES := {
	"probe": {"label": "PROBE", "speed": 1.15, "density": 1.2, "gain": 20.0, "radius": 18.0, "linger": false,
		"hint": "Press them on inconsistencies. Standard attacks, normal Truth Nodes."},
	"charm": {"label": "CHARM", "speed": 0.8, "density": 0.9, "gain": 20.0, "radius": 30.0, "linger": true,
		"hint": "Disarm them with rapport. Slower attacks, wide Truth Nodes you fill by staying near."},
	"confront": {"label": "CONFRONT", "speed": 1.6, "density": 1.7, "gain": 34.0, "radius": 18.0, "linger": false,
		"hint": "Slam the facts on the table. Brutal attacks, but every Truth Node counts for more."},
}

var player_cell := START_CELL
var player_facing := Vector2i.DOWN
var elapsed := 0.0                  # seconds into the day; drives the sky
var cracked := {}                   # npc name -> true once their interrogation is won
var attempts := {}                  # npc name -> times you've tried
var pet_found := false              # sidequest: unlocks the loyal sidekick
var pending_npc := ""
var pending_mode := ""
var result := {}                    # set by the interrogation scene: {"npc", "mode", "success"}
var boss_result := ""               # "" / "won" / "lost"


func all_cracked() -> bool:
	for n in ORDER:
		if not cracked.has(n):
			return false
	return true


func cracked_count() -> int:
	return cracked.size()


## 0.0 = bright noon, 1.0 = full night.
func night_amount() -> float:
	var base := clampf(elapsed / DAY_LENGTH, 0.0, 1.0)
	# Cracking townspeople also darkens the sky: the story always gets darker.
	var story := float(cracked_count()) / float(ORDER.size())
	return clampf(maxf(base, story * 0.85), 0.0, 1.0)


func reset_run() -> void:
	elapsed = 0.0
	cracked.clear()
	attempts.clear()
	boss_result = ""
	result = {}
	player_cell = START_CELL
	player_facing = Vector2i.DOWN
