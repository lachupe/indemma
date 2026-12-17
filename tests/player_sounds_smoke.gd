# tier: fast
extends "res://tests/test_support.gd"

class FileWarnings extends Logger:
	var count: int = 0
	var file: String = ""

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING and (file in code or file in rationale):
			count += 1

const GAME_TAKE: String = "res://assets/sounds/beds/marsh.ogg"
const GAME_HILLS: String = "res://assets/sounds/beds/hills.ogg"
const SOUNDS: Dictionary = {
	"bed.field": {"what": "open grass", "status": "chosen", "files": ["beds/field_day.ogg"], "bus": "ambience"},
	"bed.hills": {"what": "wind", "status": "chosen", "files": ["beds/hills.ogg"], "bus": "ambience"},
	"weather.rain": {"what": "rain", "status": "chosen", "files": ["beds/rain.ogg"], "bus": "world"},
	"weather.storm": {"what": "storm", "status": "wanted", "files": [], "fallback": "weather.rain", "bus": "world"},
	"music.zone": {"what": "area music", "status": "chosen", "bus": "music", "dynamic": "zone"},
}

var PATH: String = test_path("player-sounds-smoke.cfg")
var folder: String = test_path("player-sounds")

func run() -> void:
	make_folder()
	check_unread_folder()
	check_order()
	await check_new_id()
	await check_unreadable()
	check_reload()
	check_music_choice()
	await check_music_falls_back()
	end_test(0)

func make_folder() -> void:
	DirAccess.make_dir_recursive_absolute(folder.path_join(PlayerSounds.ZONES))
	var take: PackedByteArray = FileAccess.get_file_as_bytes(GAME_TAKE)
	check(not take.is_empty(), "the game's take to copy is in the checkout")
	for name: String in ["bed.field.ogg", "weather.rain.ogg", "music.default.ogg", "notes.txt"]:
		FileAccess.open(folder.path_join(name), FileAccess.WRITE).store_buffer(take)
	FileAccess.open(folder.path_join(PlayerSounds.ZONES).path_join("shire.ogg"), FileAccess.WRITE).store_buffer(take)
	FileAccess.open(folder.path_join("bed.hills.ogg"), FileAccess.WRITE).store_string("not a sound")
	FileAccess.open(folder.path_join(PlayerSounds.ZONES).path_join("moria.ogg"), FileAccess.WRITE).store_string("not a sound")
	var beep := AudioStreamWAV.new()
	beep.format = AudioStreamWAV.FORMAT_16_BITS
	beep.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(22050)
	for at: int in range(0, data.size(), 2):
		data.encode_s16(at, int(sin(at * 0.05) * 8000.0))
	beep.data = data
	beep.save_to_wav(folder.path_join("my.alarm.wav"))

func made(bus: String = SoundSettings.OWN_EFFECTS) -> Array:
	var settings := SoundSettings.new(PATH, false)
	settings.set_value(SoundSettings.OWN_BUS, bus, false)
	var engine := SoundEngine.new(settings)
	engine.silent = false
	engine.own_folder = folder
	engine.sounds = SoundCatalogue.new(SOUNDS.duplicate(true))
	engine.reload()
	engine.commands = CommandVoices.new(engine)
	engine.add_child(engine.commands)
	var contexts := Contexts.new()
	contexts.ui.sound = engine
	root.add_child(engine)
	return [AudioCommand.new(contexts), engine]

func check_unread_folder() -> void:
	var engine := SoundEngine.new(SoundSettings.new(PATH, false))
	engine.sounds = SoundCatalogue.new(SOUNDS.duplicate(true))
	check(engine.own_folder.is_empty() and engine.reload() == 0 and engine.catalogue().own.files.is_empty(),
		"an engine whose settings are not kept reads no sounds folder")
	engine.free()

func check_order() -> void:
	var engine: SoundEngine = made()[1]
	var sounds: SoundCatalogue = engine.catalogue()
	var field := sounds.resolve("bed.field", engine.available)
	check(field.own and field.id == "bed.field" and field.path == folder.path_join("bed.field.ogg"),
		"the player's file named after an id comes before the game's")
	var storm := sounds.resolve("weather.storm", engine.available)
	check(storm.own and storm.id == "weather.rain" and storm.path == folder.path_join("weather.rain.ogg"),
		"the fallback chain reaches the player's file of the id it falls back to")
	check(sounds.bus_of("bed.field") == SoundMix.AMBIENCE and sounds.path_of("bed.field") == field.path,
		"a player's file keeps the catalogue's bus")
	check(not sounds.has("notes") and not sounds.has(PlayerSounds.DEFAULT) and not sounds.has("shire"),
		"only sound files outside the music names become ids")
	engine.free()

func check_new_id() -> void:
	var both: Array = made(SoundSettings.OWN_NOTIFY)
	var command: AudioCommand = both[0]
	var engine: SoundEngine = both[1]
	var sounds: SoundCatalogue = engine.catalogue()
	check(sounds.yours("my.alarm") and sounds.bus_of("my.alarm") == SoundMix.NOTIFY,
		"a file with a new name is an id on the bus the player picked")
	engine.settings.set_value(SoundSettings.OWN_BUS, SoundSettings.OWN_EFFECTS, false)
	check(sounds.bus_of("my.alarm") == SoundMix.WORLD, "picking the other bus moves the new id")
	var listed: String = command.run("{list} {my.alarm}").text
	check("my.alarm" in listed and "your file" in listed, "#audio list marks the player's file: %s" % listed)
	check("your file" in command.run("{list} {bed.field}").text, "#audio list marks an override")
	check(not command.run("{play} {my.alarm}").bad, "#audio play starts a new id")
	await await_until(func() -> bool: return engine.commands.pending.is_empty(), 10.0, "the new file's read")
	var voice: AudioStreamPlayer = engine.commands.once[0] if not engine.commands.once.is_empty() else null
	check(voice != null and voice.stream is AudioStreamWAV and voice.bus == SoundMix.WORLD,
		"the new id plays its wav file on the picked bus")
	engine.free()

func check_unreadable() -> void:
	var warnings := FileWarnings.new()
	warnings.file = "bed.hills.ogg"
	OS.add_logger(warnings)
	var engine: SoundEngine = made()[1]
	var sounds: SoundCatalogue = engine.catalogue()
	check(sounds.resolve("bed.hills", engine.available).own, "the unreadable file is tried first")
	engine.commands.start("bed.hills", false)
	await await_until(func() -> bool: return engine.commands.pending.is_empty(), 10.0, "the read")
	var first: AudioStreamPlayer = engine.commands.once[0] if not engine.commands.once.is_empty() else null
	check(first != null and first.stream != null, "the game's sound plays on the first try when the player's file will not read")
	var after := sounds.resolve("bed.hills", engine.available)
	check(not after.own and after.path == GAME_HILLS, "a file that will not read gives way to the game's")
	check(sounds.path_of("bed.hills") == GAME_HILLS and sounds.paths_of("bed.hills")[0] == GAME_HILLS,
		"path_of and paths_of give the same answer as resolve")
	engine.commands.stop_all()
	engine.commands.start("bed.hills", false)
	await await_until(func() -> bool: return engine.commands.pending.is_empty(), 10.0, "the second read")
	check(warnings.count == 1, "an unreadable file is reported once, not %d times" % warnings.count)
	engine.reload()
	check(sounds.resolve("bed.hills", engine.available).own, "a reload tries the player's file again")
	engine.commands.stop_all()
	engine.commands.start("bed.hills", false)
	engine.reload()
	await await_until(func() -> bool: return engine.commands.pending.is_empty(), 10.0, "the read across a reload")
	check(sounds.resolve("bed.hills", engine.available).own, "a read begun before a reload does not mark the file the reload found")
	OS.remove_logger(warnings)
	engine.free()

func check_reload() -> void:
	var engine: SoundEngine = made()[1]
	DirAccess.remove_absolute(folder.path_join("bed.field.ogg"))
	var sounds: SoundCatalogue = engine.catalogue()
	check(not sounds.resolve("bed.field", engine.available).own and sounds.own.has("bed.field"),
		"a removed file gives way to the game's before the folder is read again")
	engine.reload()
	var field := sounds.resolve("bed.field", engine.available)
	check(not field.own and field.path == "res://assets/sounds/beds/field_day.ogg", "after #audio reload the game's file is back")
	DirAccess.remove_absolute(folder.path_join("my.alarm.wav"))
	engine.reload()
	check(not sounds.has("my.alarm"), "a removed new id leaves the catalogue on reload")
	engine.free()

func check_music_choice() -> void:
	var engine: SoundEngine = made()[1]
	var contexts := Contexts.new()
	var music := MusicPlayer.new(engine, contexts)
	engine.settings.set_value(SoundSettings.MUSIC_SOURCE, SoundSettings.MUSIC_MINE, false)
	check(music.path_of("shire") == folder.path_join(PlayerSounds.ZONES).path_join("shire.ogg"),
		"the player's zone track replaces that zone's")
	check(music.path_of("angmar") == folder.path_join("music.default.ogg"), "music.default fills a zone with no track")
	engine.settings.set_value(SoundSettings.MUSIC_SOURCE, SoundSettings.MUSIC_GAME, false)
	check(music.path_of("shire").is_empty(), "the game's music ignores the player's tracks")
	engine.settings.set_value(SoundSettings.MUSIC_SOURCE, SoundSettings.MUSIC_NONE, false)
	check(music.wanted("1").is_empty() and engine.settings.on(SoundSettings.MUSIC_ON) and not engine.settings.on(SoundSettings.MUTE),
		"none silences the music without muting it")
	music.free()
	engine.free()

func check_music_falls_back() -> void:
	var engine: SoundEngine = made()[1]
	var music := MusicPlayer.new(engine, Contexts.new())
	engine.music = music
	engine.add_child(music)
	music.set_process(false)
	var mine: String = folder.path_join("music.default.ogg")
	check(await music_plays(music, "moria"), "a track plays where the zone's own file will not read")
	check(music.path_of("moria") == mine and not music.track.fade.missing.has("moria"),
		"an unreadable zone track gives way and the zone still has music")
	engine.settings.set_value(SoundSettings.MUSIC_SOURCE, SoundSettings.MUSIC_GAME, false)
	check(slots_empty(music.track), "changing the music played renews the track")
	engine.settings.set_value(SoundSettings.MUSIC_SOURCE, SoundSettings.MUSIC_MINE, false)
	check(await music_plays(music, "shire"), "the zone's own track plays")
	engine.reload()
	check(slots_empty(music.track), "#audio reload renews the track")
	engine.free()

func music_plays(music: MusicPlayer, key: String) -> bool:
	music.track.fade.want(key)
	return await await_until(func() -> bool:
		music.track.tick(0.1, 1.0, 1.0, false)
		return music.track.settled() and music.track.voices.any(func(voice: AudioStreamPlayer) -> bool: return voice.stream != null),
		10.0, "the %s track" % key)

func slots_empty(track: LoopVoices) -> bool:
	return track.fade.slots.all(func(slot: MusicFade.Slot) -> bool: return slot.key.is_empty()) \
		and track.voices.all(func(voice: AudioStreamPlayer) -> bool: return voice.stream == null)
