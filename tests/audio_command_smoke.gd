# tier: fast
extends "res://tests/test_support.gd"

var PATH: String = test_path("audio-command-smoke.cfg")

const SOUNDS: Dictionary = {
	"bed.field": {"what": "open grass", "status": "chosen", "files": ["beds/field_day.ogg"], "bus": "ambience"},
	"bed.marsh": {"what": "reeds", "status": "chosen", "files": ["beds/marsh.ogg"], "bus": "ambience"},
	"bed.hills": {"what": "wind", "status": "chosen", "files": ["beds/hills.ogg"], "bus": "ambience"},
	"bed.cave": {"what": "drips", "status": "chosen", "files": ["beds/cave.ogg"], "bus": "ambience"},
	"weather.rain": {"what": "rain", "status": "chosen", "files": ["beds/rain.ogg"], "bus": "world"},
	"weather.storm": {"what": "storm", "status": "wanted", "files": [], "fallback": "weather.rain", "bus": "world"},
	"note.hungry": {"what": "hunger", "status": "wanted", "files": [], "bus": "notify"},
}

func run() -> void:
	check_arguments()
	check_pages()
	await check_play_and_loops()
	await check_settings()
	await check_action()
	await check_silent()
	end_test(0)

func made(silent: bool) -> Array:
	var contexts := Contexts.new()
	var engine := SoundEngine.new(SoundSettings.new(PATH, false))
	engine.silent = silent
	engine.commands = CommandVoices.new(engine, SoundCatalogue.new(SOUNDS.duplicate(true)))
	engine.add_child(engine.commands)
	contexts.ui.sound = engine
	root.add_child(engine)
	return [AudioCommand.new(contexts), engine]

func check_arguments() -> void:
	check(CommandEngine.arguments("{play} {note.hungry}") == PackedStringArray(["play", "note.hungry"]), "the brace form splits into its arguments")
	check(CommandEngine.arguments("play note.hungry") == PackedStringArray(["play", "note.hungry"]), "bare words are arguments too")
	check(CommandEngine.arguments("{list}  {two words}") == PackedStringArray(["list", "two words"]), "a brace keeps its spaces")

func check_pages() -> void:
	check(AudioCommand.VERBS.all(func(verb: String) -> bool: return AudioCommand.PAGES.has(verb)), "every #audio command has its help page")
	check("Sound" in CommandEngine.GROUPS, "#help sound is a page")

func voice_of(engine: SoundEngine, id: String) -> AudioStreamPlayer:
	var all: Array[AudioStreamPlayer] = engine.commands.once.duplicate()
	all.append_array(engine.commands.loops.values())
	for voice: AudioStreamPlayer in all:
		if voice.get_meta(&"id", "") == id:
			return voice
	return null

func same_file(voice: AudioStreamPlayer, file: String) -> bool:
	var shipped: AudioStreamOggVorbis = load(SoundCatalogue.FILES.path_join(file)) as AudioStreamOggVorbis
	var own: AudioStreamOggVorbis = voice.stream as AudioStreamOggVorbis
	return shipped != null and own != null and own.packet_sequence == shipped.packet_sequence

func check_play_and_loops() -> void:
	var pair: Array = made(false)
	var audio: AudioCommand = pair[0]
	var engine: SoundEngine = pair[1]
	var played: AudioCommand.Reply = audio.run("{play} {bed.field}")
	var voice: AudioStreamPlayer = voice_of(engine, "bed.field")
	check(not played.bad and voice != null and voice.bus == SoundMix.AMBIENCE and voice.stream != null
		and same_file(voice, "beds/field_day.ogg"), "play: the catalogue's file on its bus")
	check(voice != null and voice.stream is AudioStreamOggVorbis and not (voice.stream as AudioStreamOggVorbis).loop, "play sounds once")
	var fallback: AudioCommand.Reply = audio.run("play weather.storm")
	var storm: AudioStreamPlayer = voice_of(engine, "weather.storm")
	check(not fallback.bad and storm != null and storm.bus == SoundMix.WORLD, "an id with no file plays its fallback")
	var unknown: AudioCommand.Reply = audio.run("{play} {bed.nowhere}")
	check(unknown.bad and "bed.nowhere" in unknown.text, "an unknown id is named back: %s" % unknown.text)
	var no_file: AudioCommand.Reply = audio.run("{play} {note.hungry}")
	check(no_file.bad and voice_of(engine, "note.hungry") == null, "an id with no file plays nothing and says so")
	for id: String in ["bed.field", "bed.marsh", "bed.hills", "bed.cave"]:
		check(not audio.run("{loop} {%s}" % id).bad, "loop %s" % id)
	var looped: AudioStreamPlayer = engine.commands.loops.get("bed.marsh")
	check(looped != null and (looped.stream as AudioStreamOggVorbis).loop, "a loop loops")
	var fifth: AudioCommand.Reply = audio.run("{loop} {weather.rain}")
	check(fifth.bad and engine.commands.loops.size() == CommandVoices.LOOPS and not engine.commands.looping("weather.rain"),
		"the fifth loop is refused: %s" % fifth.text)
	check(not audio.run("{stop} {bed.marsh}").bad and not engine.commands.looping("bed.marsh"), "stop ID stops that loop")
	check(not audio.run("{loop} {weather.rain}").bad, "a stopped loop frees its place")
	var listed: AudioCommand.Reply = audio.run("{list} {bed}")
	check(not listed.bad and "bed.cave" in listed.text and not "weather.rain" in listed.text, "list FILTER lists the ids that hold it")
	audio.run("{stop} {all}")
	check(engine.commands.loops.is_empty() and engine.commands.once.is_empty(), "stop all stops every command's sound")
	check(audio.run("{whistle}").bad, "an unknown #audio command is refused")
	engine.queue_free()
	await settle()

func check_settings() -> void:
	var pair: Array = made(false)
	var audio: AudioCommand = pair[0]
	var engine: SoundEngine = pair[1]
	var strip := SoundStrip.new()
	var page := SoundPage.new()
	root.add_child(strip)
	root.add_child(page)
	strip.bind(engine.settings)
	page.bind(engine.settings)
	await settle()
	audio.run("{volume} {music} {60}")
	check(is_equal_approx(engine.settings.level(SoundSettings.MUSIC), 0.6) and is_equal_approx(page.sliders[SoundSettings.MUSIC].value, 0.6),
		"volume music 60 is the page's music slider at once")
	audio.run("{volume} {master} {30}")
	check(is_equal_approx(strip.volume_button.fill, 0.3), "volume master moves the strip's volume")
	audio.run("{volume} {effects} {0}")
	check(engine.settings.level(SoundSettings.EFFECTS) == 0.0, "effects is the Effects slider")
	audio.run("{mute} {all}")
	check(strip.mute_button.on and page.ticks[SoundSettings.MUTE].button_pressed, "mute all shows on the strip and the page")
	audio.run("{mute} {music}")
	check(not strip.music_button.on and not page.ticks[SoundSettings.MUSIC_ON].button_pressed, "mute music turns the music off")
	audio.run("{unmute} {all}")
	audio.run("{unmute} {music}")
	check(not engine.settings.on(SoundSettings.MUTE) and engine.settings.on(SoundSettings.MUSIC_ON), "unmute turns them on again")
	audio.run("{mute} {effects}")
	audio.run("{mute} {notify}")
	check(not page.ticks[SoundSettings.EFFECTS_ON].button_pressed and not page.ticks[SoundSettings.NOTIFY_ON].button_pressed
		and AudioServer.is_bus_mute(AudioServer.get_bus_index(SoundMix.WORLD)) and AudioServer.is_bus_mute(AudioServer.get_bus_index(SoundMix.NOTIFY)),
		"mute effects and mute notify silence their buses and show on the page")
	audio.run("{unmute} {effects}")
	audio.run("{unmute} {notify}")
	check(engine.settings.on(SoundSettings.EFFECTS_ON) and engine.settings.on(SoundSettings.NOTIFY_ON), "unmute effects and notify turn them on again")
	check(audio.run("{volume} {thunder} {50}").bad and audio.run("{volume} {music} {150}").bad and audio.run("{mute} {thunder}").bad,
		"an unknown bus or a volume past 100 is refused")
	strip.queue_free()
	page.queue_free()
	engine.queue_free()
	await settle()

func check_action() -> void:
	var pair: Array = made(false)
	var audio: AudioCommand = pair[0]
	var engine: SoundEngine = pair[1]
	var commands := CommandEngine.new()
	commands.send = func(_text: String) -> void: pass
	commands.handlers["audio"] = func(args: String, _c: Dictionary) -> void: audio.run(args)
	commands.run_typed("#action ^The bell rings.={#audio {play} {bed.cave}}")
	check(commands.hear("The bell rings.") == 1 and voice_of(engine, "bed.cave") != null, "an #action body plays a sound")
	commands.handlers.clear()
	commands.send = Callable()
	engine.queue_free()
	await settle()

func check_silent() -> void:
	var pair: Array = made(true)
	var audio: AudioCommand = pair[0]
	var engine: SoundEngine = pair[1]
	check(audio.run("{play} {bed.field}").bad and engine.commands.once.is_empty(), "a silent run plays nothing")
	engine.queue_free()
	await settle()
