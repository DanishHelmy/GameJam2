extends Node
## Audio manager (autoload "Sfx"). Music loops and survives scene changes; sound effects overlap.
## Every play call silently does nothing if a file is missing, so the game never breaks over audio.
##   Sfx.music("menu")  Sfx.music("town")  Sfx.music("final")  Sfx.music(Sfx.fighter_theme(name))  Sfx.stop_music()
##   Sfx.play("select")     Sfx.play("hit")         Sfx.play("shoot")     Sfx.play("lose")     Sfx.play("die")

const FILES := {
	"menu": "res://audio/Menu Screen Music.mp3",
	"baker": "res://audio/Baker.mp3",
	"town": "res://audio/Town ambience sound.mp3",
	"final": "res://audio/Final Fight.mp3",
	"tailor": "res://audio/Tailor.mp3",
	"doctor": "res://audio/Doctor.mp3",
	"constable": "res://audio/Constable (2).mp3",
	"fisherman": "res://audio/Fisherman.mp3",
	"mayor": "res://audio/Mayor (2).mp3",
	"blacksmith": "res://audio/Blacksmith.mp3",
	"twins": "res://audio/Twins.mp3",
	"collect": "res://audio/Truth node collect.mp3",
	"select": "res://audio/select between question or walk away.mp3",
	"hit": "res://audio/Hit.mp3",
	"shoot": "res://audio/Projectile spawning (pcm16).wav",
	"lose": "res://audio/Game over.mp3",
	"die": "res://audio/Die from not getting all truths.mp3",
}
const VOLUME_DB := {"menu": -6.0, "town": -9.0, "final": -7.0, "tailor": -8.0, "doctor": -8.0, "constable": -8.0, "fisherman": -8.0, "mayor": -8.0, "blacksmith": -8.0, "twins": -8.0, "collect": -2.0, "baker": -8.0, "select": -4.0, "hit": -2.0, "shoot": -10.0, "lose": -2.0, "die": -2.0}
const POOL := 8                      # how many effects can overlap

var _music := AudioStreamPlayer.new()
var _pool: Array = []
var _cache := {}
var _music_key := ""
var _last_shoot := -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music)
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
