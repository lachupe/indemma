# tier: fast
extends "res://tests/test_support.gd"

const Coverage = preload("res://tools/sound_coverage.gd")

class AudioWarnings extends Logger:
	var count: int = 0

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING and ("bed.cave" in code or "bed.cave" in rationale):
			count += 1

class RefusingReader extends KitLoad.Reader:
	func ask(_resolved: String) -> bool:
		return false

class DelayedEngine extends SoundEngine:
	var waiting: Array[SoundEngine.Request] = []

	func read_audio(ticket: SoundEngine.Request) -> void:
		waiting.append(ticket)

var PATH: String = test_path("audio-command-smoke.cfg")

const SOUNDS: Dictionary = {
	"bed.field": {"what": "open grass", "status": "chosen", "files": ["beds/field_day.ogg"], "bus": "ambience"},
	"bed.marsh": {"what": "reeds", "status": "chosen", "files": ["beds/marsh.ogg"], "bus": "ambience",
		"stingers": [{"sound": "pt.crow", "every_s": 60.0, "gap_s": 20.0, "near": 5.0, "far": 20.0, "span_s": 0.0}]},
	"pt.crow": {"what": "a crow calling", "status": "chosen", "files": ["points/crow_1.ogg"], "bus": "ambience"},
	"bed.hills": {"what": "wind", "status": "chosen", "files": ["beds/hills.ogg"], "bus": "ambience"},
	"bed.cave": {"what": "drips", "status": "chosen", "files": ["beds/cave.ogg"], "bus": "ambience"},
	"weather.rain": {"what": "rain", "status": "chosen", "files": ["beds/rain.ogg"], "bus": "world"},
	"weather.storm": {"what": "storm", "status": "wanted", "files": [], "fallback": "weather.rain", "bus": "world"},
	"note.hungry": {"what": "hunger", "status": "wanted", "files": [], "bus": "notify"},
}

func run() -> void:
	check_coverage()
	check_arguments()
	check_pages()
	await check_play_and_loops()
	await check_failures()
	await check_pending()
	await check_refused_read()
	await check_settings()
	await check_action()
	await check_silent()
	end_test(0)

func check_coverage() -> void:
	var rows := SOUNDS.duplicate(true)
	rows["bed.hills"]["files"].append("beds/absent.ogg")
	rows["weather.storm"]["files"] = ["beds/missing.ogg"]
	rows["music.zone"] = {"bus": "music", "dynamic": "zone"}
	rows["old"] = {"bus": "world", "status": "superseded"}
	rows["quiet"] = {"bus": "world", "status": "silent"}
	var usable := func(path: String) -> bool: return path.get_file() not in ["cave.ogg", "absent.ogg", "missing.ogg"]
	var issues := PackedStringArray()
	var report := Coverage.inspect_pack(SoundCatalogue.new(rows), usable, issues)
	check(report["bed.hills"]["kind"] == "direct" and report["bed.cave"]["kind"] == "missing",
		"a surviving take plays but a lost last take is missing")
	check(report["weather.storm"] == {"kind": "fallback", "plays": "weather.rain"},
		"coverage follows the installed fallback after a missing file")
	check(report["music.zone"]["kind"] == "dynamic" and report["note.hungry"]["kind"] == "planned"
		and report["old"]["kind"] == "superseded" and report["quiet"]["kind"] == "silent",
		"inactive, planned and dynamic ids are distinct")
	check(issues.size() == 4, "all three lost takes and the one unplayable id are reported")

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
	for count: int in range(engine.commands.once.size(), CommandVoices.SHOTS):
		check(not audio.run("play bed.cave").bad, "a free one-shot slot accepts a command")
	check(audio.run("play bed.cave").bad and engine.commands.once.size() == CommandVoices.SHOTS
		and engine.commands.loops.size() == CommandVoices.LOOPS, "playing commands have separate shot and loop limits")
	var listed: AudioCommand.Reply = audio.run("{list} {bed}")
	check(not listed.bad and "bed.cave" in listed.text and not "weather.rain" in listed.text, "list FILTER lists the ids that hold it")
	audio.run("{stop} {all}")
	check(engine.commands.loops.is_empty() and engine.commands.once.is_empty(), "stop all stops every command's sound")
	check(audio.run("{whistle}").bad, "an unknown #audio command is refused")
	engine.queue_free()
	await settle()

func check_failures() -> void:
	var pair: Array = made(false)
	var audio: AudioCommand = pair[0]
	var engine: SoundEngine = pair[1]
	var voices: CommandVoices = engine.commands
	voices.sounds = SoundCatalogue.shipped()
	check(voices.sounds.files("music.zone").is_empty() and voices.sounds.playable("music.zone").is_empty(),
		"dynamic area music has no recording in the sounds pack")
	check(audio.run("loop music.zone").bad and audio.run("play music.zone").bad and "automatic" in audio.run("list music.zone").text,
		"area music is identified and cannot be started as a command file")
	voices.sounds = SoundCatalogue.new(SOUNDS.duplicate(true), "res://absent-sounds-pack")
	check(audio.run("play note.hungry").bad and engine.failed_ids.is_empty(), "intended silence is not a failed load")
	var warnings := AudioWarnings.new()
	OS.add_logger(warnings)
	check(audio.run("loop bed.cave").bad and audio.run("play bed.cave").bad and "missing" in audio.run("list bed.cave").text,
		"missing files are reported for loops, shots and list")
	var shots := ShotVoices.new(engine, voices.sounds)
	engine.add_child(shots)
	var shot := ShotVoices.Shot.new()
	shot.id = "bed.cave"
	shots.warm([shot.id])
	check(not shots.play(shot) and shots.sounding() == 0, "missing shots take no voice")
	var path: String = voices.sounds.path_of(shot.id)
	check(shots.asked.has(path) and shots.asked[path].state == SoundEngine.Request.State.FAILED, "shot loading finishes on failure")
	OS.remove_logger(warnings)
	check(warnings.count == 1, "one diagnostic per failed id across voice types")
	var layer := LoopVoices.new(engine, SoundMix.AMBIENCE, "Absent", voices.sounds.path_of)
	engine.add_child(layer)
	layer.fade.want("bed.field")
	layer.tick(0.1, 1.0, 1.0, false)
	check(layer.settled() and layer.fade.missing.has("bed.field") and layer.fade.holding("bed.field") < 0,
		"an absent bed releases its fade slot")
	voices.sounds.folder = SoundCatalogue.FILES
	voices.sounds.sounds["weather.storm"]["files"] = ["absent.ogg"]
	check("by weather.rain" in audio.run("list weather.storm").text and not audio.run("play weather.storm").bad,
		"a missing recording can use its compatible fallback")
	voices.stop_all()
	voices.sounds.sounds["bed.cave"]["files"] = ["absent.ogg", "beds/cave.ogg"]
	check(not audio.run("play bed.cave").bad and shots.play(shot), "commands and game shots can use an installed alternate take")
	voices.stop_all()
	voices.sounds = SoundCatalogue.new({"invalid": {"files": ["acoustics.json"]}}, "res://data/audio")
	check(audio.run("play invalid").bad and engine.failed_ids.has("invalid"), "a real resource of the wrong type fails")
	check(voices.pending.is_empty() and voices.once.is_empty() and voices.loops.is_empty(), "failed commands release every slot")
	engine.queue_free()
	await settle()

func check_pending() -> void:
	var engine := DelayedEngine.new(SoundSettings.new(PATH, false))
	engine.silent = false
	var voices := CommandVoices.new(engine, SoundCatalogue.new(SOUNDS.duplicate(true)))
	engine.commands = voices
	engine.add_child(voices)
	root.add_child(engine)
	for count: int in CommandVoices.SHOTS:
		check(voices.start("bed.field", false) == CommandVoices.Start.LOADING, "a pending shot has a place")
	check(voices.start("bed.field", false) == CommandVoices.Start.FULL and voices.once.size() == CommandVoices.SHOTS,
		"pending shots count toward the command limit")
	var first: SoundEngine.Request = engine.waiting[0]
	first.finish(null)
	check(voices.once.size() == CommandVoices.SHOTS - 1 and voices.start("bed.cave", false) == CommandVoices.Start.LOADING,
		"a rejected read frees a command place")
	var stream: AudioStream = load(voices.sounds.path_of("bed.cave")) as AudioStream
	first.finish(stream)
	check(first.state == SoundEngine.Request.State.FAILED and first.stream == null, "failure finishes only once")
	voices.stop_all()
	check(voices.start("bed.cave", true) == CommandVoices.Start.LOADING, "loops can wait for a read")
	var old: SoundEngine.Request = engine.waiting.back()
	voices.stop("bed.cave")
	voices.start("bed.cave", true)
	old.finish(stream)
	check(old.state == SoundEngine.Request.State.CANCELLED and voices.loading("bed.cave") and voices.loops["bed.cave"].stream == null,
		"an old completion cannot start a replacement for the same id")
	var current: SoundEngine.Request = engine.waiting.back()
	current.finish(stream)
	current.finish(null)
	check(current.state == SoundEngine.Request.State.LOADED and voices.pending.is_empty() and voices.loops["bed.cave"].stream != null,
		"success finishes only once")
	voices.stop_all()
	var layer := LoopVoices.new(engine, SoundMix.AMBIENCE, "Delayed", voices.sounds.path_of)
	engine.add_child(layer)
	layer.fade.want("bed.cave")
	layer.tick(0.1, 1.0, 1.0, false)
	var previous: SoundEngine.Request = engine.waiting.back()
	layer.fade.want("")
	layer.tick(0.1, 1.0, 1.0, false)
	layer.fade.want("bed.cave")
	layer.tick(0.1, 1.0, 1.0, false)
	var replacement: SoundEngine.Request = engine.waiting.back()
	previous.finish(null)
	check(previous.state == SoundEngine.Request.State.CANCELLED and not layer.settled() and layer.fade.missing.is_empty(),
		"an old failure cannot settle a new fade in the same slot with the same file")
	replacement.finish(stream)
	check(layer.settled() and layer.fade.holding("bed.cave") >= 0, "the current fade settles on its own read")
	engine.queue_free()
	await settle()

func check_refused_read() -> void:
	var pair: Array = made(false)
	var engine: SoundEngine = pair[1]
	engine.commands.sounds = SoundCatalogue.new({"refused": {"files": ["points/forge.ogg"]}})
	var reader := KitLoad.reader
	var mode := KitLoad.mode
	var pending := KitLoad.pending()
	KitLoad.reader = RefusingReader.new()
	KitLoad.mode = KitLoad.Mode.PLAY
	var result := engine.commands.start("refused", true)
	KitLoad.mode = mode
	KitLoad.reader = reader
	check(result == CommandVoices.Start.MISSING and engine.commands.pending.is_empty()
		and engine.commands.loops.is_empty() and KitLoad.pending() == pending, "a refused threaded read leaves no callback or command")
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
	page.bind(engine.settings, engine.commands.sounds)
	await settle()
	check(page.stingers.size() == 1 and page.stingers.has("pt.crow"),
		"the page builds its stinger switches from the bound catalogue")
	audio.run("{volume} {music} {60}")
	check(is_equal_approx(engine.settings.level(SoundSettings.MUSIC), 0.6) and is_equal_approx(page.sliders[SoundSettings.MUSIC].value, 0.6)
		and is_equal_approx(strip.sliders[SoundSettings.MUSIC].value, 0.6),
		"volume music 60 is the page's and strip's music slider at once")
	audio.run("{volume} {master} {30}")
	check(is_equal_approx(strip.volume_button.fill, 0.3), "volume master moves the strip's volume")
	audio.run("{volume} {effects} {0}")
	check(engine.settings.level(SoundSettings.EFFECTS) == 0.0 and strip.sliders[SoundSettings.EFFECTS].value == 0.0,
		"effects is the Effects slider on the strip too")
	audio.run("{mute} {all}")
	check(strip.mute_button.on and page.ticks[SoundSettings.MUTE].button_pressed, "mute all shows on the strip and the page")
	audio.run("{mute} {music}")
	check(not strip.ticks[SoundSettings.MUSIC_ON].button_pressed and not page.ticks[SoundSettings.MUSIC_ON].button_pressed, "mute music turns the music off")
	audio.run("{unmute} {all}")
	audio.run("{unmute} {music}")
	check(not engine.settings.on(SoundSettings.MUTE) and engine.settings.on(SoundSettings.MUSIC_ON), "unmute turns them on again")
	audio.run("{mute} {effects}")
	audio.run("{mute} {notify}")
	check(not page.ticks[SoundSettings.EFFECTS_ON].button_pressed and not page.ticks[SoundSettings.NOTIFY_ON].button_pressed
		and not strip.ticks[SoundSettings.EFFECTS_ON].button_pressed and not strip.ticks[SoundSettings.NOTIFY_ON].button_pressed
		and AudioServer.is_bus_mute(AudioServer.get_bus_index(SoundMix.WORLD)) and AudioServer.is_bus_mute(AudioServer.get_bus_index(SoundMix.NOTIFY)),
		"mute effects and mute notify silence their buses and show on the page and strip")
	audio.run("{unmute} {effects}")
	audio.run("{unmute} {notify}")
	check(engine.settings.on(SoundSettings.EFFECTS_ON) and engine.settings.on(SoundSettings.NOTIFY_ON), "unmute effects and notify turn them on again")
	audio.run("{mute} {pt.crow}")
	check(engine.settings.list(SoundSettings.STINGERS_OFF).has("pt.crow") and not page.stingers["pt.crow"].button_pressed,
		"mute a stinger's sound switches that one off and shows on the page")
	audio.run("{mute} {occasional}")
	check(not engine.settings.on(SoundSettings.STINGERS_ON) and not page.ticks[SoundSettings.STINGERS_ON].button_pressed,
		"mute occasional switches the occasional sounds off")
	audio.run("{unmute} {occasional}")
	audio.run("{unmute} {pt.crow}")
	check(engine.settings.on(SoundSettings.STINGERS_ON) and engine.settings.list(SoundSettings.STINGERS_OFF).is_empty(),
		"unmute turns them on again")
	check(audio.run("{mute} {bed.field}").bad, "a sound no bed stings with has no switch of its own")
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
