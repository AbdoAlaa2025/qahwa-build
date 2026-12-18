extends TestCase
## الصوت: كل ملف موجود، بيتحمّل كـAudioStream، وله مدة حقيقية، ولكل معدة صوت مختلف.

const SFX := "res://assets/audio/sfx/"
const MUS := "res://assets/audio/music/"
const SFX_FILES := [
	"click", "coin", "cook_done", "level_up", "error",
	"coffee_machine", "tea_pour", "pour", "fry", "oven_ding",
	"menu_open", "mission_complete", "customer_arrive", "ambience",
]

func run() -> Array:
	for name in SFX_FILES:
		var path: String = SFX + String(name) + ".wav"
		var exists := ResourceLoader.exists(path)
		truthy("sfx file exists: " + String(name), exists, path)
		if not exists:
			continue
		var stream: AudioStream = load(path)
		truthy("sfx loads: " + String(name), stream != null)
		if stream is AudioStreamWAV:
			var wav := stream as AudioStreamWAV
			truthy("sfx has duration: " + String(name), wav.get_length() > 0.02, "len=%.3f" % wav.get_length())

	var music_path := MUS + "cafe_loop.wav"
	truthy("music file exists", ResourceLoader.exists(music_path), music_path)
	var music: AudioStream = load(music_path)
	truthy("music loads", music != null)
	if music is AudioStreamWAV:
		var mw := music as AudioStreamWAV
		truthy("music is a real loop (>10s)", mw.get_length() > 10.0, "len=%.2f" % mw.get_length())

	for name in SFX_FILES:
		if name == "ambience":
			continue
		truthy("audio manager knows: " + String(name), Audio.SFX_PATHS.has(String(name)), String(name))

	var seen := {}
	for st in ["stove", "fryer", "oven", "drinks_machine", "juicer", "counter_drinks"]:
		var id := Audio.station_sfx(st)
		truthy("station has a sound: " + st, Audio.SFX_PATHS.has(id), id)
		seen[id] = true
	truthy("stations do not all share one sound", seen.size() >= 3, "distinct=%d" % seen.size())

	truthy("music path registered", Audio.MUSIC_PATHS.has("cafe"))
	truthy("ambience path registered", not Audio.AMBIENCE_PATH.is_empty())
	return results
