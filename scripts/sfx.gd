extends Node
## Audio manager (autoload "Sfx"). Music loops and survives scene changes; sound effects overlap.
## Every play call silently does nothing if a file is missing, so the game never breaks over audio.
##   Sfx.music("menu")  Sfx.music("town")  Sfx.music("final")  Sfx.music(Sfx.fighter_theme(name))  Sfx.stop_music()
##   Sfx.typing()   (call every frame while text is typing out)
##   Sfx.ambience("crickets")  Sfx.stop_ambience()
##   Sfx.play("select")     Sfx.play("hit")         Sfx.play("shoot")     Sfx.play("lose")     Sfx.play("die")

const FILES := {
	"menu": "res://audio/Menu Screen Music.mp3",
	"baker": "res://audio/Baker.mp3",
	"town": "res://audio/Town song.mp3",
	"crickets": "res://audio/cricket sound.mp3",
	"final": "res://audio/Final Fight.mp3",
	"tailor": "res://audio/Tailor.mp3",
	"doctor": "res://audio/Doctor.mp3",
	"constable": "res://audio/Constable (2).mp3",
	"fisherman": "res://audio/Fisherman.mp3",
	"mayor": "res://audio/Mayor (2).mp3",
	"blacksmith": "res://audio/Blacksmith.mp3",
	"twins": "res://audio/Twins.mp3",
	"collect": "res://audio/Truth node collect.mp3",
	"step_grass": "res://audio/walk on grass.mp3",
	"walk_stone": "res://audio/stepping on stone path.mp3",
	"select": "res://audio/select between question or walk away.mp3",
	"hit": "res://audio/Hit.mp3",
	"shoot": "res://audio/Projectile spawning (pcm16).wav",
	"lose": "res://audio/Game over for if you lose the last fight.mp3",
	"die": "res://audio/Die from not getting all truths.mp3",
	"win": "res://audio/Win Game for if you win final fight.mp3",
	"fail": "res://audio/Lose.mp3",
	"questioned": "res://audio/Succesfull questioning..mp3",
	"encounter": "res://audio/Encounter enemy.mp3",
	"bark": "res://audio/bark.mp3",
	"dialog": "res://audio/Dialog text.mp3",
}
const VOLUME_DB := {"menu": -6.0, "town": -9.0, "crickets": -16.0, "final": -7.0, "tailor": -8.0, "doctor": -8.0, "constable": -8.0, "fisherman": -8.0, "mayor": -8.0, "blacksmith": -8.0, "twins": -8.0, "collect": -2.0, "step_grass": -9.0, "walk_stone": -9.0, "baker": -8.0, "select": -4.0, "hit": -2.0, "shoot": -10.0, "lose": -2.0, "die": -2.0, "win": -2.0, "fail": -2.0, "questioned": -2.0, "encounter": -4.0, "bark": -3.0, "dialog": -9.0}
const POOL := 8                      # how many effects can overlap

var _music := AudioStreamPlayer.new()
var _typing := AudioStreamPlayer.new()             # the speaking blips, looped while dialogue text is being typed
var _typing_idle := 1.0
var _ambience := AudioStreamPlayer.new()          # a quiet looping background layer (night crickets) under the music
var _pool: Array = []
var _cache := {}
var _music_key := ""
var _last_shoot := -1.0
var _step_player := AudioStreamPlayer.new()      # the long stone-walking recording, looped while you walk on stone
var _step_timer := 0.0
var _stone_on := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music)
	add_child(_ambience)
	add_child(_typing)
	add_child(_step_player)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)


func _stream(key: String) -> AudioStream:
	if not _cache.has(key):
		var path: String = FILES.get(key, "")
		_cache[key] = load(path) if path != "" and ResourceLoader.exists(path) else null
	return _cache[key]


## Start looping music. Calling it again with the same track keeps it playing (no restart).
func music(key: String) -> void:
	if key == _music_key and _music.playing:
		return
	var s := _stream(key)
	if s == null:
		return
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	_music_key = key
	_music.stream = s
	_music.volume_db = VOLUME_DB.get(key, -6.0)
	_music.play()


## Which fighter has which theme.
const FIGHTER_THEME := {
	"Baker Barnaby": "baker", "Madame Clothilde": "tailor", "Dr. Aris": "doctor",
	"Constable O'Malley": "constable", "Fisherman": "fisherman", "Mayor Sterling": "mayor",
	"Fifi": "twins", "Gigi": "twins", "Cinder": "blacksmith",
}


func fighter_theme(npc: String) -> String:
	return FIGHTER_THEME.get(npc, "")


## Call every frame from the town. `speed` is how fast the player is moving (px/sec); `surface` is "grass" or "stone".
## Grass: one short step sound, repeated at a rate that follows your speed. Stone: the long walking recording,
## looping while you move and stopping when you stop.
func walking(delta: float, speed: float, surface: String) -> void:
	var moving := speed > 20.0
	if not moving or surface != "stone":
		if _stone_on:
			_step_player.stop()
			_stone_on = false
	if not moving:
		_step_timer = 0.0
		return
	if surface == "stone":
		if not _stone_on:
			var st := _stream("walk_stone")
			if st != null:
				if st is AudioStreamMP3:
					(st as AudioStreamMP3).loop = true
				_step_player.stream = st
				_step_player.volume_db = VOLUME_DB.get("walk_stone", -9.0)
				_step_player.play()
				_stone_on = true
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		play("step_grass")
		_step_timer = clampf(60.0 / maxf(speed, 1.0) * 1.6, 0.28, 0.6)      # faster walking = quicker steps


func stop_walking() -> void:
	if _stone_on:
		_step_player.stop()
		_stone_on = false
	_step_timer = 0.0


## A quiet looping background layer under the music (e.g. Sfx.ambience("crickets") in town). Calling it again keeps it playing.
func ambience(key: String) -> void:
	var s := _stream(key)
	if s == null:
		return
	if _ambience.stream == s and _ambience.playing:
		return
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	_ambience.stream = s
	_ambience.volume_db = VOLUME_DB.get(key, -16.0)
	_ambience.play()


func stop_ambience() -> void:
	_ambience.stop()


## Call every frame while dialogue text is being typed. The sound loops while you keep calling it and stops
## by itself a moment after you stop (line finished, skipped, or the scene changed), so it can never get stuck on.
func typing() -> void:
	_typing_idle = 0.0
	if _typing.playing:
		return
	var s := _stream("dialog")
	if s == null:
		return
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	_typing.stream = s
	_typing.volume_db = VOLUME_DB.get("dialog", -9.0)
	_typing.play(randf() * maxf(s.get_length() - 1.0, 0.0))        # start somewhere different each time


func _process(delta: float) -> void:
	if _typing.playing:
		_typing_idle += delta
		if _typing_idle > 0.12:
			_typing.stop()


func stop_music() -> void:
	_music_key = ""
	_music.stop()


func play(key: String) -> void:
	var s := _stream(key)
	if s == null:
		return
	if key == "shoot":                      # attacks spawn often: keep it from becoming a buzz
		var now := Time.get_ticks_msec() / 1000.0
		if now - _last_shoot < 0.12:
			return
		_last_shoot = now
	for p in _pool:
		if not (p as AudioStreamPlayer).playing:
			(p as AudioStreamPlayer).stream = s
			(p as AudioStreamPlayer).volume_db = VOLUME_DB.get(key, 0.0)
			(p as AudioStreamPlayer).play()
			return
