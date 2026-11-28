extends RefCounted
## The visual-novel conversations (see talkbox.gd), one pair per townsperson:
##   INTRO: plays the first time you walk up to them, before the QUESTION menu (like Gilly on the pier).
##   OUTRO: plays after you win the interrogation. The clue they let slip (Game.NPCS[..]["lines"][0]) is added as
##          the last line by town.gd, so these lines only lead up to it.
## Each line: {"who": "you" | "npc", "mood": "" | "grin" | "worried", "text": ..., "action": "[...]" (optional)}.
## The twins also set "sprite" / "name" / "title" per line so Fifi and Gigi can trade lines.

const INTRO := {
	"Madame Clothilde": [
		{"who": "npc", "mood": "grin", "text": "Darling! Mind the threads, they bite. You must be the stranger who tied up at the pier.", "action": "[measures you with her eyes]"},
		{"who": "you", "mood": "", "text": "I'm looking for my brother. Four years ago he vanished from this town."},
		{"who": "npc", "mood": "worried", "text": "Vanished? What a dreadful word. People here simply... change their minds about staying.", "action": "[adjusts her glasses]"},
		{"who": "you", "mood": "worried", "text": "He wore a red coat. He'd have come through your shop, I'm sure of it."},
		{"who": "npc", "mood": "", "text": "Sweet thing, I've sewn a thousand coats. I never ask who wears them. I only ask their size."},
		{"who": "you", "mood": "grin", "text": "Then you can tell me whose sizes they were. Let's start with a few questions."},
		{"who": "npc", "mood": "grin", "text": "Questions! How delicious. Hold still, darling, and let's see who comes apart at the seams.", "action": "[snips her scissors]"},
	],
	"Cinder": [
		{"who": "npc", "mood": "", "text": "Evening, stranger. Mind the sparks. The forge never sleeps. Nobody in this town does.", "action": "[hammers a bar of iron]"},
		{"who": "you", "mood": "", "text": "I'm searching for my brother. He disappeared four years ago."},
		{"who": "npc", "mood": "worried", "text": "...Four years. That's about when the strange orders started.", "action": "[stops hammering]"},
		{"who": "you", "mood": "worried", "text": "What orders? Who from?"},
		{"who": "npc", "mood": "", "text": "Hinges. Locks. Nothing a man should lose sleep over. I'd rather not say more."},
		{"who": "you", "mood": "grin", "text": "Then you won't mind a few questions."},
		{"who": "npc", "mood": "grin", "text": "Heh. Ask all you want. I'll answer with the hammer if I have to.", "action": "[lifts the hammer]"},
	],
	"Fifi": [
		{"who": "npc", "mood": "grin", "sprite": "fifi", "name": "Fifi", "title": "The Twin", "text": "Ooh, a visitor! Gigi, look, a VISITOR!", "action": "[bounces on her toes]"},
		{"who": "npc", "mood": "", "sprite": "gigi", "name": "Gigi", "title": "The Twin", "text": "We know. We saw your boat from the window. We see everything from up here."},
		{"who": "you", "mood": "", "text": "I'm looking for my brother. He vanished from this town four years ago."},
		{"who": "npc", "mood": "worried", "sprite": "fifi", "name": "Fifi", "title": "The Twin", "text": "Vanished? Gigi, he said vanished. Say something."},
		{"who": "npc", "mood": "worried", "sprite": "gigi", "name": "Gigi", "title": "The Twin", "text": "I'm not saying anything. We saw nothing. Absolutely nothing at all.", "action": "[hides behind Fifi]"},
		{"who": "you", "mood": "grin", "text": "You two see everything. Let's talk."},
		{"who": "npc", "mood": "grin", "sprite": "fifi", "name": "Fifi", "title": "The Twin", "text": "An interview! Gigi, get the rocks!", "action": "[giggles]"},
	],
	"Mayor Sterling": [
		{"who": "npc", "mood": "grin", "text": "Welcome, welcome to Stillwater! The safest town in the county! Smile, you're among friends!", "action": "[shakes your hand a bit too long]"},
		{"who": "you", "mood": "", "text": "I'm looking for my brother. He disappeared here four years ago."},
		{"who": "npc", "mood": "worried", "text": "Disappeared? Nobody disappears in Stillwater. There must be some mistake.", "action": "[loosens his collar]"},
		{"who": "you", "mood": "", "text": "Then there's no harm in my asking around."},
		{"who": "npc", "mood": "", "text": "Ask? Ask whom? About what? There's a form for that. A rather expensive form.", "action": "[slides an envelope across]"},
		{"who": "you", "mood": "worried", "text": "I'm not for sale, Mayor."},
		{"who": "npc", "mood": "grin", "text": "Everyone is, dear. It's only ever a matter of the price.", "action": "[smirks]"},
	],
	"Baker Barnaby": [
		{"who": "npc", "mood": "grin", "text": "Fresh from the oven! Take a roll, dear. Take two! Everyone loves my bread.", "action": "[holds out a basket]"},
		{"who": "you", "mood": "", "text": "Thank you. I'm looking for my brother. He vanished four years ago."},
		{"who": "npc", "mood": "", "text": "Oh, that poor lamb. He'd come in for a cinnamon bun every morning, if I remember rightly.", "action": "[taps his chin]"},
		{"who": "you", "mood": "worried", "text": "You remember him?"},
		{"who": "npc", "mood": "worried", "text": "...Funny. Everyone here sleeps so soundly. Even I do, since the new flour came.", "action": "[yawns]"},
		{"who": "you", "mood": "grin", "text": "Then let's talk about the flour."},
		{"who": "npc", "mood": "grin", "text": "Careful, dear. I've a rolling pin and a very short temper before breakfast.", "action": "[raises the rolling pin]"},
	],
	"Dr. Aris": [
		{"who": "npc", "mood": "grin", "text": "Good evening! You look pale. A little tonic, perhaps? Only herbs. Entirely harmless.", "action": "[offers a tiny glass vial]"},
		{"who": "you", "mood": "", "text": "I'm looking for my brother. He vanished from here four years ago."},
		{"who": "npc", "mood": "", "text": "How distressing. Grief is a heavy burden, and sleep is the best medicine for it.", "action": "[smiles softly]"},
		{"who": "you", "mood": "worried", "text": "I don't want to sleep, Doctor. I want answers."},
		{"who": "npc", "mood": "worried", "text": "Of course you do. Everyone starts out that way. They always get tired in the end.", "action": "[dims the lamp]"},
		{"who": "you", "mood": "grin", "text": "Then let's see who tires first. A few questions."},
		{"who": "npc", "mood": "grin", "text": "By all means. Do sit. Take your time. I have plenty of it.", "action": "[adjusts his stethoscope]"},
	],
	"Constable O'Malley": [
		{"who": "npc", "mood": "", "text": "*yawn* Evening, citizen. Constable O'Malley. Procedure says I ask what you're doing out so late.", "action": "[flips open a notebook]"},
		{"who": "you", "mood": "", "text": "I'm looking for my brother. He vanished here four years ago."},
		{"who": "npc", "mood": "worried", "text": "Vanished? Not in my records. Four years of quiet streets. Spotless, this book.", "action": "[snaps the notebook shut]"},
		{"who": "you", "mood": "worried", "text": "Spotless? A man went missing."},
		{"who": "npc", "mood": "", "text": "Not according to the paperwork, he didn't. And the paperwork is never wrong.", "action": "[stands very straight]"},
		{"who": "you", "mood": "grin", "text": "Then let's check your paperwork, Constable. With some questions."},
		{"who": "npc", "mood": "grin", "text": "Questions require Form 12-B. Which I've lost. So. Hands where I can see them.", "action": "[raises the baton]"},
	],
}

const OUTRO := {
	"Madame Clothilde": [
		{"who": "npc", "mood": "worried", "text": "Oh... you've pulled the thread, haven't you? And now the whole hem is coming undone.", "action": "[drops her scissors]"},
		{"who": "you", "mood": "", "text": "Tell me what you know. Everything."},
		{"who": "npc", "mood": "worried", "text": "I only sew what I'm paid to sew, darling. I never asked who wore it, or why they never woke.", "action": "[wrings her hands]"},
	],
	"Cinder": [
		{"who": "npc", "mood": "worried", "text": "Enough. Enough! You hit harder than the iron ever did.", "action": "[lowers the hammer]"},
		{"who": "you", "mood": "", "text": "Whose orders were they? What did you make?"},
		{"who": "npc", "mood": "worried", "text": "I made one thing, friend, and I've regretted every spark of it since.", "action": "[stares into the embers]"},
	],
	"Fifi": [
		{"who": "npc", "mood": "worried", "sprite": "gigi", "name": "Gigi", "title": "The Twin", "text": "Okay, okay! Stop! No more!", "action": "[covers her ears]"},
		{"who": "npc", "mood": "worried", "sprite": "fifi", "name": "Fifi", "title": "The Twin", "text": "We only gossip, we don't DO anything. Honest. Cross our hearts."},
		{"who": "you", "mood": "", "text": "Then gossip. Tell me where my brother is."},
		{"who": "npc", "mood": "worried", "sprite": "gigi", "name": "Gigi", "title": "The Twin", "text": "...We'll tell you. But you didn't hear it from us.", "action": "[whispers]"},
		{"who": "npc", "mood": "", "sprite": "fifi", "name": "Fifi", "title": "The Twin", "text": "Come closer. Closer! Gigi, you tell him."},
	],
	"Mayor Sterling": [
		{"who": "npc", "mood": "worried", "text": "Stop! Please, stop. The budget cannot survive another round of this.", "action": "[mops his brow]"},
		{"who": "you", "mood": "", "text": "Where did all the money go, Mayor?"},
		{"who": "npc", "mood": "worried", "text": "Into every pocket in town. I kept Stillwater quiet, and Stillwater kept me mayor.", "action": "[stares at the floor]"},
	],
	"Baker Barnaby": [
		{"who": "npc", "mood": "worried", "text": "Alright, alright, step back from the oven! You've half-baked my nerves.", "action": "[wipes flour from his paws]"},
		{"who": "you", "mood": "", "text": "What was in the bread, Barnaby?"},
		{"who": "npc", "mood": "worried", "text": "Only what I was told to add. I kneaded it in loaf by loaf, and I never once tasted it.", "action": "[looks at his hands]"},
	],
	"Dr. Aris": [
		{"who": "npc", "mood": "worried", "text": "Impossible. Nobody has ever stayed awake this long in my presence.", "action": "[steadies himself on the table]"},
		{"who": "you", "mood": "", "text": "What have you done to them, Doctor?"},
		{"who": "npc", "mood": "worried", "text": "I helped them rest. Only rest. The tower hums so sweetly when everyone sleeps in time.", "action": "[goes pale]"},
	],
	"Constable O'Malley": [
		{"who": "npc", "mood": "worried", "text": "Alright, you win! Put the... I'll put the baton down. See? Down.", "action": "[drops the baton]"},
		{"who": "you", "mood": "", "text": "You wrote those records yourself, didn't you?"},
		{"who": "npc", "mood": "worried", "text": "Every page. Someone told me to leave the missing out, so I did. I've been ashamed ever since.", "action": "[lowers his cap]"},
	],
	"Fisherman": [
		{"who": "npc", "mood": "worried", "text": "Alright, alright. You've got me. I knew you'd be the one to ask it.", "action": "[sets down his rod]"},
		{"who": "you", "mood": "", "text": "You were on the water that night. What did you see?"},
		{"who": "npc", "mood": "worried", "text": "I'm the only one in town with a boat, friend. They needed rowing, so I rowed.", "action": "[wrings his cap]"},
	],
}


## Rufus scenes. You talk to yourself (and to him); Rufus answers in barks and whines. Everything Rufus says is wrapped
## in * ... * at the front and the end. His lines are "who": "npc" with name/title set; the optional "dog" key sets his pose
## in the portrait on the right: "sit" (scared), "stand", "walk" or "wag" (happy).
## RUFUS_FIRST: the first time you find him in the dumpster. RUFUS_AGAIN: every time after, until you have a treat.
## RUFUS_TREAT: when you give him the biscuit and he becomes your sidekick.
const RUFUS_FIRST := [
	{"who": "you", "mood": "worried", "dog": "sit", "text": "A scruffy dog, rummaging through a dumpster. Ribs showing. Ears flat."},
	{"who": "npc", "mood": "", "dog": "sit", "name": "Rufus", "title": "The Dog", "text": "*Grrr... woof!*", "action": "[tail tucked]"},
	{"who": "you", "mood": "worried", "dog": "sit", "text": "He bolted a few paces the moment I stepped close. Now he's growling at me."},
	{"who": "you", "mood": "", "dog": "sit", "text": "...Wait. That collar tag. It says RUFUS."},
	{"who": "npc", "mood": "", "dog": "sit", "name": "Rufus", "title": "The Dog", "text": "*...Woof?*", "action": "[ears twitch]"},
	{"who": "you", "mood": "worried", "dog": "sit", "text": "Rufus. The dog from the photograph. My brother's dog. He's still here after all this time."},
	{"who": "you", "mood": "", "dog": "sit", "text": "He's not dangerous. He's hungry, and he's scared. He wants food, not a stranger."},
	{"who": "npc", "mood": "", "dog": "stand", "name": "Rufus", "title": "The Dog", "text": "*Whine... woof.*", "action": "[his stomach growls]"},
	{"who": "you", "mood": "", "dog": "stand", "text": "Somebody in this town must have a treat. I'll come back for you, boy."},
	{"who": "npc", "mood": "", "dog": "stand", "name": "Rufus", "title": "The Dog", "text": "*Woof!*"},
]
const RUFUS_AGAIN := [
	{"who": "you", "mood": "", "dog": "sit", "text": "Rufus watches me from beside the dumpster, ears low, still wary."},
	{"who": "npc", "mood": "", "dog": "sit", "name": "Rufus", "title": "The Dog", "text": "*Grrr... woof.*", "action": "[backs away]"},
	{"who": "you", "mood": "worried", "dog": "sit", "text": "Words won't win him over. I need to find him something to eat."},
]
const RUFUS_TREAT := [
	{"who": "you", "mood": "", "dog": "sit", "text": "Easy, boy. Look. I've got something for you.", "action": "[holds out the biscuit]"},
	{"who": "npc", "mood": "", "dog": "stand", "name": "Rufus", "title": "The Dog", "text": "*...Sniff, sniff. Woof?*", "action": "[ears up]"},
	{"who": "you", "mood": "worried", "dog": "walk", "text": "Slowly, he creeps out of the dumpster. Takes the treat as gently as anything."},
	{"who": "npc", "mood": "", "dog": "wag", "name": "Rufus", "title": "The Dog", "text": "*Woof! Woof!*", "action": "[tail wagging]"},
	{"who": "you", "mood": "", "dog": "wag", "text": "You remember me, don't you, Rufus? Four years, and you still remember me."},
	{"who": "npc", "mood": "", "dog": "wag", "name": "Rufus", "title": "The Dog", "text": "*Arf! Arf!*", "action": "[leans against your leg]"},
	{"who": "you", "mood": "", "dog": "wag", "text": "I'm not on my own in this town anymore. Come on, boy. Let's find him together."},
]


static func intro_for(npc: String) -> Array:
	return INTRO.get(npc, [])


static func outro_for(npc: String) -> Array:
	return OUTRO.get(npc, [])
