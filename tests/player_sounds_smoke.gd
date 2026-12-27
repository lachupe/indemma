# tier: fast
extends "res://tests/test_support.gd"

class FileWarnings extends Logger:
	var count: int = 0
	var file: String = ""

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING and (file in code or file in rationale):
			count += 1

class CountingEngine extends SoundEngine:
	var probes: int = 0

	func probe(path: String) -> bool:
		probes += 1
		return super.probe(path)

class DelayedEngine extends SoundEngine:
	var waiting: Array[SoundEngine.Request] = []

	func read_audio(ticket: SoundEngine.Request) -> void:
		waiting.append(ticket)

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
	await check_kept_audio()
	make_folder()
	check_unread_folder()
	check_order()
	await check_new_id()
	await check_mp3()
	await check_shot_first_read()
	await check_unreadable()
	check_reload()
	check_music_choice()
	await check_music_falls_back()
	await check_shared_default_music()
	check_free_pending_read()
	end_test(0)

func check_kept_audio() -> void:
	var previous: KitLoad.Mode = KitLoad.mode
	var was_closed: bool = KitLoad.reader.closed()
	KitLoad.close()
	KitLoad.open()
	KitLoad.mode = KitLoad.Mode.PLAY
	var stream := load(GAME_HILLS) as AudioStream
	var engine := CountingEngine.new(SoundSettings.new(PATH, false))
	engine.sounds = SoundCatalogue.new(SOUNDS.duplicate(true))
	var before: int = read_hills(engine, stream)
	check(KitLoad.keep(GAME_HILLS), "the game keeps a preloaded recording")
	var after: int = read_hills(engine, stream)
	print("Player sounds, availability probes for 32 selections and reads, cached %d, kept %d" % [before, after])
	check(before > 0 and after == 0, "a kept recording needs no further availability probes")
	var cancelled := engine.request("bed.hills", GAME_HILLS)
	cancelled.cancel()
	engine.read_audio(cancelled)
	check(cancelled.state == SoundEngine.Request.State.CANCELLED and cancelled.stream == null, "an immediate read respects cancellation")
	engine.failed_paths[GAME_HILLS] = true
	var refused := SoundEngine.Request.new(GAME_HILLS, Callable(), Callable())
	engine.read_audio(refused)
	check(not engine.available(GAME_HILLS) and refused.state == SoundEngine.Request.State.FAILED, "a failed path stays unavailable while kept")
	engine.failed_paths.clear()
	await check_arrival_order(engine)
	KitLoad.close()
	check(read_hills(engine, stream) == before, "closing the session drops the held recording")
	if not was_closed:
		KitLoad.open()
	KitLoad.mode = previous
	engine.free()

func check_arrival_order(engine: SoundEngine) -> void:
	var path: String = ""
	for candidate: String in PackedStringArray([GAME_TAKE]) + engine.catalogue().every_file():
		if not ResourceLoader.has_cached(candidate) and ResourceLoader.exists(candidate):
			path = candidate
			break
	check(not path.is_empty(), "a second recording is available for deferred delivery")
	if path.is_empty():
		return
	var ticket := engine.request("second", path)
	check(KitLoad.keep(path), "a second recording starts loading")
	KitLoad.late(path, func(_resource: Resource) -> void:
		engine.read_audio(ticket)
		check(ticket.state == SoundEngine.Request.State.PENDING, "the second request waits its turn during delivery"))
	await await_until(func() -> bool:
		KitLoad.settle()
		return ticket.state != SoundEngine.Request.State.PENDING, 10.0, "queued recording delivery")
	check(ticket.state == SoundEngine.Request.State.LOADED, "the queued request receives the recording")

func read_hills(engine: CountingEngine, stream: AudioStream) -> int:
	engine.probes = 0
	for attempt: int in 32:
		var path: String = engine.picked("bed.hills")
		var ticket := engine.request("bed.hills", path)
		engine.read_audio(ticket)
		check(ticket.state == SoundEngine.Request.State.LOADED and ticket.stream == stream, "the selected recording arrives immediately and unchanged")
	return engine.probes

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
	FileAccess.open(folder.path_join("my.chime.mp3"), FileAccess.WRITE).store_buffer(silent_mp3())

static func silent_mp3() -> PackedByteArray:
	var frame := PackedByteArray()
	frame.resize(417)
	frame.fill(0)
	frame[0] = 0xFF
	frame[1] = 0xFB
	frame[2] = 0x90
	frame[3] = 0xC4
	var out := PackedByteArray()
	out.append_array(frame)
	out.append_array(frame)
	return out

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
	engine.settings.set_value(SoundSettings.OWN_BUS, SoundSettings.OWN_NOTIFY, false)
	check(voice != null and voice.bus == SoundMix.NOTIFY,
		"changing OWN_BUS moves an already-playing command voice to the new bus")
	engine.shots = ShotVoices.new(engine)
	engine.add_child(engine.shots)
	var shot := ShotVoices.Shot.new()
	shot.id = "my.alarm"
	check(engine.shots.play(shot), "a new id can play as a one-shot")
	await await_until(func() -> bool:
		return engine.shots.flats.any(func(v: ShotVoices.Voice) -> bool: return v.shot == shot and v.started),
		10.0, "the shot's read")
	var flat: ShotVoices.Voice = null
	for candidate: ShotVoices.Voice in engine.shots.flats:
		if candidate.shot == shot:
			flat = candidate
			break
	check(flat != null and flat.flat.bus == SoundMix.NOTIFY, "the new id shot starts on the current OWN_BUS")
	engine.settings.set_value(SoundSettings.OWN_BUS, SoundSettings.OWN_EFFECTS, false)
	check(flat != null and flat.flat.bus == SoundMix.WORLD,
		"changing OWN_BUS moves an already-playing shot voice to the new bus")
	engine.free()

func check_mp3() -> void:
	var both: Array = made()
	var command: AudioCommand = both[0]
	var engine: SoundEngine = both[1]
	check(engine.catalogue().yours("my.chime"), "a player mp3 file becomes a new id")
	check(not command.run("{play} {my.chime}").bad, "#audio play starts a player mp3")
	await await_until(func() -> bool: return engine.commands.pending.is_empty(), 10.0, "the mp3 read")
	var voice: AudioStreamPlayer = engine.commands.once[0] if not engine.commands.once.is_empty() else null
	check(voice != null and voice.stream is AudioStreamMP3 and voice.stream.get_length() > 0.0,
		"the player mp3 decodes into an AudioStreamMP3 with positive length")
	engine.free()

func check_shot_first_read() -> void:
	var engine: SoundEngine = made()[1]
	engine.shots = ShotVoices.new(engine)
	engine.add_child(engine.shots)
	var shot := ShotVoices.Shot.new()
	shot.id = "weather.rain"
	check(engine.shots.play(shot), "a first-read player one-shot reserves a voice instead of dropping")
	await await_until(func() -> bool:
		return engine.shots.flats.any(func(v: ShotVoices.Voice) -> bool: return v.shot == shot and v.started),
		10.0, "the player shot's first read")
	check(engine.shots.flats.any(func(v: ShotVoices.Voice) -> bool: return v.shot == shot and v.stream != null and v.started),
		"the first-read player one-shot plays on arrival")
	var fallback_shot := ShotVoices.Shot.new()
	fallback_shot.id = "bed.hills"
	check(engine.shots.play(fallback_shot), "an unreadable override one-shot reserves a voice")
	await await_until(func() -> bool:
		return engine.shots.flats.any(func(v: ShotVoices.Voice) -> bool: return v.shot == fallback_shot and v.started),
		10.0, "the fallback shot's read")
	check(engine.shots.flats.any(func(v: ShotVoices.Voice) -> bool: return v.shot == fallback_shot and v.stream != null and v.started),
		"an unreadable player override falls back to the game's sound on arrival")
	engine.shots.stop_all()
	engine.shots.asked.clear()
	var cancelled := ShotVoices.Shot.new()
	cancelled.id = "weather.rain"
	check(engine.shots.play(cancelled), "a shot starts reading before reload")
	engine.reload()
	await await_until(func() -> bool: return engine.reads.is_empty(), 10.0, "the cancelled shot's read")
	check(engine.shots.sounding() == 0, "a reload cancels an in-flight shot read so it does not play late")
	engine.free()
	var delayed := DelayedEngine.new(SoundSettings.new(PATH, false))
	delayed.silent = false
	delayed.sounds = SoundCatalogue.new(SOUNDS.duplicate(true))
	delayed.shots = ShotVoices.new(delayed)
	delayed.add_child(delayed.shots)
	root.add_child(delayed)
	var game_shot := ShotVoices.Shot.new()
	game_shot.id = "bed.hills"
	game_shot.rank = 1
	check(delayed.shots.play(game_shot) and delayed.waiting.size() == 1 and delayed.shots.sounding() == 1,
		"a first-read game one-shot reserves a voice while waiting for its async read")
	for extra: int in ShotVoices.FLATS - 1:
		var filler := ShotVoices.Shot.new()
		filler.id = "bed.field"
		filler.rank = 2
		check(delayed.shots.play(filler), "pending game shots respect the flat voice pool")
	var overflow := ShotVoices.Shot.new()
	overflow.id = "weather.rain"
	overflow.rank = 0
	check(not delayed.shots.play(overflow) and delayed.shots.sounding() == ShotVoices.FLATS,
		"a lower-ranked first-read shot does not exceed the voice limit")
	var game_ticket: SoundEngine.Request = delayed.waiting[0]
	game_ticket.finish(load(game_ticket.path))
	check(delayed.shots.flats.any(func(v: ShotVoices.Voice) -> bool: return v.shot == game_shot and v.stream != null and v.started),
		"the first-read game one-shot plays on arrival")
	delayed.free()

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

func check_shared_default_music() -> void:
	var engine: SoundEngine = made()[1]
	var map: MapCatalogue = made_up_catalogue({"1": {}, "2": {}})
	map.room_table.set_field("1", "area", ["Angmar"])
	map.room_table.set_field("2", "area", ["Eriador"])
	var contexts := Contexts.new()
	contexts.map.bind_ports(func() -> MapCatalogue: return map, func() -> MapOverlay: return null, func() -> MapWindow: return null)
	var music := MusicPlayer.new(engine, contexts)
	engine.music = music
	engine.add_child(music)
	music.set_process(false)
	engine.settings.set_value(SoundSettings.MUSIC_SOURCE, SoundSettings.MUSIC_MINE, false)
	contexts.body_view.stand("1")
	check(await await_until(func() -> bool:
		music.tick(0.2)
		return music.track.settled() and music.track.voices[0].stream != null and is_equal_approx(music.track.fade.slots[0].level, 1.0),
		10.0, "the first default-music zone"), "the first zone plays music.default")
	var stream_before: AudioStream = music.track.voices[0].stream
	contexts.body_view.stand("2")
	music.tick(0.2)
	check(music.track.settled() and music.track.voices[0].stream == stream_before
		and music.track.voices[1].stream == null and is_equal_approx(music.track.fade.slots[0].level, 1.0),
		"moving to another zone that also falls back to music.default keeps the track playing without restarting")
	engine.free()

func check_free_pending_read() -> void:
	var engine: SoundEngine = made()[1]
	var ticket := engine.request("my.chime", folder.path_join("my.chime.mp3"))
	engine.read_audio(ticket)
	check(engine.reads.size() == 1, "a player file read is queued on a worker")
	var read: SoundEngine.FileRead = engine.reads[0]
	var task: int = read.task
	engine.free()
	check(read.task == -1 and ticket.state == SoundEngine.Request.State.CANCELLED and not Workers.was_waited(task),
		"freeing the engine cancels, waits for, and forgets pending worker reads")

func music_plays(music: MusicPlayer, key: String) -> bool:
	music.track.fade.want(key)
	return await await_until(func() -> bool:
		music.track.tick(0.1, 1.0, 1.0, false)
		return music.track.settled() and music.track.voices.any(func(voice: AudioStreamPlayer) -> bool: return voice.stream != null),
		10.0, "the %s track" % key)

func slots_empty(track: LoopVoices) -> bool:
	return track.fade.slots.all(func(slot: MusicFade.Slot) -> bool: return slot.key.is_empty()) \
		and track.voices.all(func(voice: AudioStreamPlayer) -> bool: return voice.stream == null)
