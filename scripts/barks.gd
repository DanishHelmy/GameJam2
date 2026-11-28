extends RefCounted
## Lines NPCs say inside the interrogation Soul Box.
## Everyone is part of the conspiracy: they start polite on Day 1 and turn hostile by Day 3.
## Each entry: attack kinds (see attacks.gd), and 3 tiers of lines (day 1 / day 2 / day 3).
## Fifi and Gigi are questioned together; their lines alternate speakers via "Name: text".

const KINDS := {
	"Madame Clothilde": ["scissor", "pinfall"],
	"Cinder": ["hammer", "anvil"],
	"Fifi": ["rocks", "sprint"],
	"Gigi": ["rocks", "sprint"],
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


# What each person says to you the moment you walk up, before you choose to question them.
# Three moods as the night gets darker (smiling, wary, hostile), three lines each; one is picked at random.
const GREETINGS := {
	"Madame Clothilde": [
		["Darling! Fresh off the street. Let me look at your hem.", "Oh, a new face. I do so love taking measurements.", "Come in, come in. I never turn away a customer."],
		["You keep coming back. I'm starting to think you like my needle.", "Don't touch the thread, darling. It bites.", "Everyone leaves my shop a perfect fit. Everyone."],
		["Still on your feet? Pity. I had your size ready.", "Closer, darling. I only want to take your measurements.", "The fitting room is waiting for you."]],
	"Cinder": [
		["Evening, friend. Mind the sparks.", "Come to watch the forge? Nobody else bothers.", "Iron's hot, welcome's warmer. Stand where it's safe."],
		["You ask a lot of a man with a hammer in his hand.", "Forge is louder at night. Funny, that.", "I just make hinges. Keep saying it, and it stays true."],
		["Step back. The iron's hot and so am I.", "Every hammer-blow sounds like a question tonight.", "Don't make me pick this up."]],
	"Fifi": [
		["Fifi: Ooh, a visitor! Gigi, look who it is!", "Fifi: You have the BEST coat. Doesn't he, Gigi?", "Fifi: Gossip? We have SO much gossip!"],
		["Fifi: Gigi, don't say anything. Not one word.", "Fifi: We were just talking about you. All good things!", "Fifi: Oh. It's you again. How... lovely."],
		["Fifi: Gigi, he's HERE. Be quiet!", "Fifi: Go away, go away, go away!", "Fifi: We know something. We're NOT telling."]],
	"Mayor Sterling": [
		["Welcome to Stillwater, the safest town in the county!", "A visitor! Do you have a moment to hear about our new fountain?", "Smile! You're in the best town there is."],
		["Ah. The investigator. I was told you'd call.", "Everything is perfectly fine. Why is everyone asking?", "Please keep your voice down. People are sleeping."],
		["You again. Tell me what it'll take to make you leave.", "My patience is a municipal resource, and it's run out.", "This is a restricted area. Which is to say, all of it."]],
	"Baker Barnaby": [
		["Fresh from the oven! Take a roll, dear. Take two.", "Smell that? Warm bread, ready any time!", "Don't be shy. Everyone in town loves my bread."],
		["The dough's been odd lately. Rising on its own.", "Eat, dear. You look tired. Everyone gets tired.", "The doctor's flour is so very good, you see."],
		["You're not eating. Why aren't you eating?", "The bread knows you're here.", "Don't make me roll you out."]],
	"Dr. Aris": [
		["Good evening! You look a little pale. Tonic?", "A visitor! Do sit. You must be exhausted.", "My door is always open. Come in, relax."],
		["Heart rate: elevated. Do try to breathe slowly.", "I do worry about you, wandering town at night.", "Would you like something to help you sleep?"],
		["Sleep is the kindest gift I can give you.", "I did wish you'd stayed home. For your own good.", "This will only take a moment. Roll up your sleeve."]],
	"Constable O'Malley": [
		["Evening. Everything's in order. Probably.", "Hmm? Oh, a citizen. Fill out a form first.", "Official business only. What's yours, exactly?"],
		["Don't write anything down. That's... not allowed.", "I haven't seen you. I haven't seen anything.", "Procedure forbids me from answering that. And this."],
		["Hands where I can see them. Politely.", "I'm supposed to arrest you. Haven't decided for what.", "Be quick. I'm only on shift until the hum starts."]],
	"Fisherman": [
		["Evening. Nothing biting. Never is, now.", "Sit a spell. The water's calm. Too calm.", "Not many folk walk down to the pier these days."],
		["Heard you asking about. Don't say it too loud.", "The water's watching tonight. I can feel it.", "Whatever you came for, it's not at the bottom."],
		["Go home, friend. While the pier still lets you.", "They already know you're here.", "I'd say good luck. I don't think luck's enough."]],
}
const GREETING_DEFAULT := [["Oh. Hello.", "Can I help you?", "Evening."], ["You again.", "Please don't.", "I'm busy."], ["Leave.", "Go away.", "Not now."]]


## A line the person says to you as you walk up. `story` is Game.story_amount() (0 early night, 1 deep night);
## `last` is the line they said last time, which is not repeated.
static func greeting_for(npc: String, story: float, last: String, rng: RandomNumberGenerator) -> String:
	var tiers: Array = GREETINGS.get(npc, GREETING_DEFAULT)
	var tier := 0 if story < 0.4 else (1 if story < 0.7 else 2)
	var pool: Array = (tiers[tier] as Array).duplicate()
	if pool.size() > 1:
		pool.erase(last)
	return pool[rng.randi() % pool.size()]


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
