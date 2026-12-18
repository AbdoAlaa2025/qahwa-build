extends Node
## Audio — كل الأصوات مولّدة أصلًا بـtools/gen_audio.py. مفيش أي ملف خارجي ولا عينات مسروقة.
## Original procedural audio only: every file is synthesized by tools/gen_audio.py.

const SFX_PATHS := {
	"click": "res://assets/audio/sfx/click.wav",
	"coin": "res://assets/audio/sfx/coin.wav",
	"cook_done": "res://assets/audio/sfx/cook_done.wav",
	"level_up": "res://assets/audio/sfx/level_up.wav",
	"error": "res://assets/audio/sfx/error.wav",
	"coffee_machine": "res://assets/audio/sfx/coffee_machine.wav",
	"tea_pour": "res://assets/audio/sfx/tea_pour.wav",
	"pour": "res://assets/audio/sfx/pour.wav",
	"fry": "res://assets/audio/sfx/fry.wav",
	"oven_ding": "res://assets/audio/sfx/oven_ding.wav",
	"menu_open": "res://assets/audio/sfx/menu_open.wav",
	"mission_complete": "res://assets/audio/sfx/mission_complete.wav",
	"customer_arrive": "res://assets/audio/sfx/customer_arrive.wav",
}

const MUSIC_PATHS := {
	"cafe": "res://assets/audio/music/cafe_loop.wav",
}

const AMBIENCE_PATH := "res://assets/audio/sfx/ambience.wav"

## صوت كل معدة على حدة — كل استيشن له صوته مش نفس النغمة.
const STATION_SFX := {
	"stove": "fry",
	"fryer": "fry",
	"grill": "fry",
	"oven": "oven_ding",
	"drinks_machine": "coffee_machine",
	"juicer": "coffee_machine",
	"counter": "pour",
	"counter_drinks": "tea_pour",
	"counter_sweets": "pour",
}
const POOL_SIZE := 4

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var current_music: String = ""
var sfx_volume: float = 0.9
var music_volume: float = 0.7
var muted: bool = false

func _ready() -> void:
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.name = "Music"
	_music.bus = "Master"
	add_child(_music)
	_ambience = AudioStreamPlayer.new()
	_ambience.name = "Ambience"
	_ambience.bus = "Master"
	add_child(_ambience)

func play_sfx(id: String) -> void:
	if muted or sfx_volume <= 0.0:
		return
	var stream: AudioStream = _stream_for(id)
	if stream == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = stream
			p.volume_db = linear_to_db(clampf(sfx_volume, 0.0001, 1.0))
			p.play()
			return

func _stream_for(id: String) -> AudioStream:
	if _streams.has(id):
		return _streams[id]
	var path := String(SFX_PATHS.get(id, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var stream: AudioStream = load(path)
	_streams[id] = stream
	return stream

## صوت المعدة اللي بتطبخ دلوقتي.
func station_sfx(station_type: String) -> String:
	return String(STATION_SFX.get(station_type, "click"))

## موسيقى الخلفية: بتشتغل مرة واحدة وتفضل شغالة.
func play_music(id: String = "cafe") -> void:
	var path := String(MUSIC_PATHS.get(id, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	if current_music == id and _music.playing:
		return
	current_music = id
	_music.stream = load(path)
	_music.volume_db = linear_to_db(maxf(music_volume * 0.55, 0.0001))
	_music.play()

func stop_music() -> void:
	current_music = ""
	if _music:
		_music.stop()

## همهمة القهوة: طبقة خفيفة تحت الموسيقى.
func play_ambience() -> void:
	if not ResourceLoader.exists(AMBIENCE_PATH):
		return
	if _ambience.playing:
		return
	_ambience.stream = load(AMBIENCE_PATH)
	_ambience.volume_db = linear_to_db(maxf(music_volume * 0.28, 0.0001))
	_ambience.play()

func stop_ambience() -> void:
	if _ambience:
		_ambience.stop()

func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	if _music:
		_music.volume_db = linear_to_db(maxf(music_volume * 0.55, 0.0001))
	if _ambience:
		_ambience.volume_db = linear_to_db(maxf(music_volume * 0.28, 0.0001))
