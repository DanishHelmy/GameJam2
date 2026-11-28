extends RefCounted
## Lines NPCs say inside the interrogation Soul Box.
## Everyone is part of the conspiracy: they start polite on Day 1 and turn hostile by Day 3.
## Each entry: attack kinds (see attacks.gd), and 3 tiers of lines (day 1 / day 2 / day 3).
## Fifi and Gigi are questioned together; their lines alternate speakers via "Name: text".

const KINDS := {
	"Madame Clothilde": ["scissor", "pinfall"],
	"Cinder": ["hammer", "anvil"],
	"Fifi": ["rocks", "sprint", "mirror"],
	"Gigi": ["rocks", "sprint", "mirror"],
	"Mayor Sterling": ["coin", "money"],
	"Dr. Aris": ["syringe", "splash"],
	"Constable O'Malley": ["baton", "cuffs"],
	"Fisherman": ["fish", "whirl"],
	"Baker Barnaby": ["pin", "dough"],
	"Barnaby": ["sweep"], "Barnaby Jr.": ["sweep"], "Bart": ["sweep"], "Mrs. Gable": ["sweep"],
	"Gideon": ["rain"], "Nico": ["rain"], "Grimsby": ["slash"],
}

const LINES := {
	"Madame Clothilde": [
		["Darling, hold still. I'm only measuring!", "Forty inches, forty-one... how dramatic!", "Such a lovely line you cut. Mind the scissors."],
		["You ask a lot of questions for a customer.", "Snip, snip. Nobody leaves without a fitting.", "I've sewn for sleepers before. Never for you. Yet."],
		["ENOUGH. The final fitting is tonight!", "Measure twice, darling, CUT ONCE!", "Your brother never complained about the needle."]],
	"Cinder": [
		["Iron takes patience. So does the truth.", "Heat it slow. Strike it true.", "I make hinges, friend. Nothing more."],
		["The forge remembers every hand that's touched it.", "Patience. The metal is not yet ready.", "I did not make that key. ...Not tonight."],
		["The iron is hot and I am done being patient.", "Stand there. See what the hammer says.", "Some things should stay beneath the tower."]],
	"Fifi": [
		["Fifi: Ooh, an interview! Gigi, sit up!", "Fifi: Don't throw that, Gigi!", "Fifi: We saw NOTHING, absolutely nothing!"],
		["Fifi: Gigi says it was Cinder. I say don't ask.", "Fifi: She's lying! I'm the honest twin!", "Fifi: Stop ASKING us things!"],
		["Fifi: We're not telling you!", "Fifi: Throw harder, Gigi!", "Fifi: Go home, investigator!"]],
	"Gigi": [
		["Gigi: Fifi, you're embarrassing us.", "Gigi: Oops! That was an accident.", "Gigi: We heard it was the mayor. Probably."],
		["Gigi: Fifi talks too much, as usual.", "Gigi: Whoops, my aim slipped!", "Gigi: Neither of us saw anything. Right, Fifi?"],
		["Gigi: Go AWAY!", "Gigi: Fifi, shut UP!", "Gigi: He's under the tower, OKAY?!"]],
	"Mayor Sterling": [
		["Stillwater has NEVER been safer!", "Property values are up three percent!", "Budget? What budget? Ha ha!"],
		["Nobody has vanished. They are on holiday!", "Hush? I merely budget for... quiet.", "Please. Take a bill. Or ten."],
		["You are RUINING my town's image!", "Take the money and LEAVE!", "Another word and you'll be fined for it."]],
	"Dr. Aris": [
		["I'm only here to help. Please, relax.", "A tonic? It's just herbs. Truly.", "How unpleasant. Do try to calm down."],
		["Your pulse is racing. Shall I take it?", "I... I'm afraid I can't discuss patients.", "You really should rest. Permanently, perhaps."],
		["You... clever little thing.", "I wanted to keep this POLITE.", "The tower hums for them. It will hum for you."]],
	"Constable O'Malley": [
		["*yawn* Official procedure, you understand.", "Where did I put the paperwork? And my coffee...", "Form 12-B, in triplicate. Wait here."],
		["Records are... lost. Procedurally speaking.", "I cannot comment on an ongoing something.", "You need a permit to ask me that."],
		["Stand back! This is a lawful baton!", "You're under arrest for... asking!", "Official procedure says GO HOME."]],
	"Baker Barnaby": [
		["Fresh bread! Don't mind the rolling pin, dear.", "Knead, roll, bake. That's all I know.", "Everyone buys my bread. Everyone."],
		["The bread rises so quickly lately. Odd, isn't it?", "I add... a little something. Doctor's orders.", "Roll, roll, roll. Hold still, dear."],
		["It's in the BREAD. It was always in the bread!", "Stop asking, or I'll roll you flat!", "Eat. Sleep. Hum. That's all anyone does now."]],
	"Fisherman": [
		["Biting slow lately. Real slow.", "The water's gone still. Weird, huh?", "Caught a boot once. Big boot."],
		["Saw ripples by the pier. Wrong ripples.", "Fish don't flop like that. Not unless scared.", "Not supposed to say. They'd notice."],
		["They watch the water, you know.", "Leave it, friend. The pier gives nothing back.", "Take the fish. Take them all. Just go."]],
}

const DEFAULT := [
	["Hmm? Oh. Hello there.", "I really don't know anything.", "Is that all you wanted?"],
	["Please stop asking.", "I can't help you.", "Why are you still here?"],
	["Leave me alone!", "You don't know what you're doing!", "Go. Home."]]

# Spoken when the Truth Meter crosses 33% and 66%, then on victory / defeat.
const CRACK := {
	"Dr. Aris": ["...A small slip. Forget it.", "The tower. I... never said the tower.", "FINE. Yes. Beneath the clocktower. Are you happy?"],
	"default": ["Er... that's not quite what I meant.", "Fine. Maybe I saw something.", "...All right. You win."]}


## What each character says when you win the fight (the text you wrote, verbatim).
const VICTORY := {
	"Mayor Sterling": "Fine, fine—take the hush money back. Ask around the Clocktower if you want to see what's really running this town.",
	"Fifi": "Okay, okay, we're done throwing rocks! Just don't blame us when the whole street knows.",
	"Gigi": "Okay, okay, we're done throwing rocks! Just don't blame us when the whole street knows.",
	"Baker Barnaby": "Alright, alright, step back from the oven! I kept quiet because they told me not to ask questions.",
	"Madame Clothilde": "Sharp tongue, isn't it? You've got the thread now—see where it leads.",
	"Cinder": "Heavy hits, kid. You've got the weight of the truth now—use it.",
	"Constable O'Malley": "Look, I just patrol the beat... and even I know something's off beneath the square.",
	"Dr. Aris": "Fascinating persistence. You're getting closer to the quietest part of Stillwater.",
	"Fisherman": "Plenty of things get dragged under around here—and none of 'em stay buried forever.",
}


## What each character says when they beat you (you run out of HP or time).
const DEFEAT := {
	"Mayor Sterling": "Another satisfied constituent. Do shut the door on your way out.",
	"Fifi": "Told you! We saw NOTHING. Go home, investigator!",
	"Gigi": "Told you! We saw NOTHING. Go home, investigator!",
	"Baker Barnaby": "Hush now, dear. Have a roll and forget all this.",
	"Madame Clothilde": "A little snip here, a little hem there. You'll forget by morning, darling.",
	"Cinder": "The forge doesn't waste heat on the stubborn. Come back when you're ready.",
	"Constable O'Malley": "That's one citation for obstructing procedure. Move along.",
	"Dr. Aris": "Rest now. It's only a little sedative. We'll talk when you're calmer.",
	"Fisherman": "Told you, friend. The water keeps what it keeps.",
}


static func defeat_for(npc: String) -> String:
	return DEFEAT.get(npc, "You'll get nothing from me.")


static func victory_for(npc: String) -> String:
	return VICTORY.get(npc, "...All right. You win.")


static func lines_for(npc: String, day: int) -> Array:
	var tiers: Array = LINES.get(npc, DEFAULT)
	return tiers[clampi(day, 1, 3) - 1]


static func crack_for(npc: String) -> Array:
	return CRACK.get(npc, CRACK["default"])


## Reactions inside the fight. Only the twins have them: when an attack lands on you they grin evilly,
## and when you capture a Truth Node they get worried. Each twin has their own voice.
const REACT := {
	"Madame Clothilde": {
		"hit": ["Snip! A perfect fit, darling.", "Oh, did I nick you? How clumsy~", "Hold still, the hem isn't done!"],
		"truth": ["Don't pull that thread!", "Careful... that seam is holding everything.", "You're unravelling it, darling!"]},
	"Cinder": {
		"hit": ["Struck true.", "Feel that? That's iron.", "Heh. Tempered you."],
		"truth": ["Put that down. It's not cooled yet.", "...You're hitting something real.", "Stop. Not that question."]},
	"Mayor Sterling": {
		"hit": ["Fined! Pay at the door.", "Hush money has a sharp edge.", "Ha ha! Budget cuts!"],
		"truth": ["That's... a private ledger!", "Who told you about that account?!", "Not for the press, not for anyone!"]},
	"Baker Barnaby": {
		"hit": ["Fresh out of the oven, dear!", "Rolled you right out!", "Hee hee, flat as a pancake."],
		"truth": ["Not the bread! Don't look at the bread!", "Oh dear, oh dear, oh dear...", "I didn't say that. I didn't!"]},
	"Dr. Aris": {
		"hit": ["Just a small prick. Relax.", "Excellent. Right on schedule.", "The dosage was perfectly calibrated."],
		"truth": ["...That was not in your chart.", "You were not meant to find that.", "Impossible. Who told you?"]},
	"Constable O'Malley": {
		"hit": ["Resisting! Noted in the report.", "Official procedure, I'm afraid.", "Ha! Direct hit, regulation style."],
		"truth": ["That's... outside my jurisdiction!", "Er, lose that form, would you?", "I never filed that. Honest."]},
	"Fisherman": {
		"hit": ["Hooked you. Sorry, friend.", "Splash! Told you, wrong water.", "Heh. Slippery one, aren't you?"],
		"truth": ["Don't dig there. Please.", "The water... it noticed that.", "I can't be seen talking about this."]},
	"Fifi": {
		"hit": ["Hee hee hee! Gotcha!", "Ooh, that must have stung~", "Right in the bullseye!", "We throw SO well, don't we?"],
		"truth": ["Wait, no! Don't look at that!", "Gigi, she's getting close!", "Th-that's not what it looks like!", "Stop! Stop being clever!"]},
	"Gigi": {
		"hit": ["Ehehe... right on target.", "Don't cry, investigator.", "Again? Again! Again!", "Oops~ Not sorry."],
		"truth": ["Fifi, you talk too much!", "Uh oh. Uh oh uh oh.", "Stop smiling, Fifi, they'll know!", "That... was not supposed to show."]},
}


static func react_line(npc: String, kind: String, rng: RandomNumberGenerator) -> String:
	var lines: Array = REACT.get(npc, {}).get(kind, [])
	if lines.is_empty():
		return ""
	return lines[rng.randi() % lines.size()]


static func kinds_for(npc: String) -> Array:
	return KINDS.get(npc, ["mix"])
