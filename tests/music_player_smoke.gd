# tier: fast
extends "res://tests/test_support.gd"

var PATH: String = test_path("music-player-smoke.cfg")

func run() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {}, "2": {}, "3": {}, "4": {}})
	map.room_table.set_field("1", "area", ["the Shire"])
	map.room_table.set_field("2", "area", ["Angmar"])
	map.room_table.set_field("4", "area", ["Unrecorded area"])
	check(MusicPlayer.track_of(map, "1") == "shire" and MusicPlayer.track_of(map, "3") == "" and MusicPlayer.track_of(map, "9") == "",
		"an area's track is its key; a room with no area or not on the map has none")
	await check_drawn(map)
	await check_kept(map)
	await check_silent(map)
	end_test(0)

func made_contexts(map: MapCatalogue) -> Contexts:
	var contexts := Contexts.new()
	contexts.map.bind_ports(func() -> MapCatalogue: return map, func() -> MapOverlay: return null, func() -> MapWindow: return null)
	contexts.map.zones = ZoneBook.load_from()
	return contexts

func made_engine(contexts: Contexts, silent: bool) -> SoundEngine:
	var settings := SoundSettings.new(PATH, true)
	settings.set_value(SoundSettings.MUSIC_FADE, 10.0, false)
	var engine := SoundEngine.new(settings)
	engine.silent = silent
	engine.bind_contexts(contexts)
	root.add_child(engine)
	engine.music.set_process(false)
	return engine

func walk_to(engine: SoundEngine, contexts: Contexts, id: String) -> void:
	contexts.body_view.stand(id)
	engine.music.tick(0.0)
	await await_until(func() -> bool:
		engine.music.tick(0.0)
		return engine.music.track.settled(), 30.0, "the track's load")
	for count: int in 3:
		engine.music.tick(6.0)

func voice_of(engine: SoundEngine, key: String) -> AudioStreamPlayer:
	for index: int in engine.music.track.voices.size():
		var voice: AudioStreamPlayer = engine.music.track.voices[index]
		if voice.stream != null and engine.music.track.files[index].get_file() == key + ".mp3":
			return voice
	return null

func check_drawn(map: MapCatalogue) -> void:
	var contexts := made_contexts(map)
	if contexts.map.zones.music_path("shire").is_empty() or contexts.map.zones.music_path("angmar").is_empty():
		check(false, "the zones pack's tracks are in the checkout (tools/store.sh pull)")
		return
	var engine := made_engine(contexts, false)
	await walk_to(engine, contexts, "1")
	var shire: AudioStreamPlayer = voice_of(engine, "shire")
	check(shire != null and shire.bus == SoundMix.MUSIC and is_equal_approx(shire.volume_linear, 1.0),
		"the body's area's track is on the Music bus at full after the fade")
	check(shire != null and (shire.stream as AudioStreamMP3).loop, "the track loops")
	if shire != null and shire.stream is AudioStreamMP3:
		var track := shire.stream as AudioStreamMP3
		var once := SoundEngine.for_playback(track, false) as AudioStreamMP3
		check(not once.loop and track.loop and once.get_length() == track.get_length(), "MP3 loop is local to the playing track")
	contexts.body_view.view("2")
	contexts.body_view.set_peeking(true)
	engine.music.tick(6.0)
	check(voice_of(engine, "angmar") == null and voice_of(engine, "shire") == shire, "peeking across a zone keeps the body’s track")
	contexts.body_view.set_peeking(false)
	check(engine.commands.start("music.zone", true) == CommandVoices.Start.ZONE, "a command cannot replace the area track")
	await walk_to(engine, contexts, "4")
	check(engine.music.track.fade.missing.has(MusicPlayer.track_of(map, "4")) and voice_of(engine, "shire") == shire,
		"a missing area track settles and keeps the previous music")
	await walk_to(engine, contexts, "2")
	var angmar: AudioStreamPlayer = voice_of(engine, "angmar")
	check(angmar != null and angmar.bus == SoundMix.MUSIC and is_equal_approx(angmar.volume_linear, 1.0) and voice_of(engine, "shire") == null,
		"walking into the other area leaves its track alone at full after the fade")
	check(engine.music.track.fade.places.has("shire"), "the old track's place is kept")
	engine.settings.set_value(SoundSettings.MUSIC_ON, false, false)
	engine.music.tick(0.1)
	check(angmar != null and angmar.stream_paused and angmar.stream != null, "music off pauses the track and keeps it")
	engine.reload()
	check(engine.music.track.fade.places.is_empty(), "reload invalidates saved and currently playing positions")
	engine.queue_free()
	await settle()

func check_kept(map: MapCatalogue) -> void:
	var engine := made_engine(made_contexts(map), false)
	var track: LoopVoices = engine.music.track
	var areas: Array[String] = ["shire", "angmar", "bree", "rohan", "trollshaws", "blue-mountains"]
	for key: String in areas:
		track.fade.want(key)
		track.tick(0.0, 1.0, 1.0, false)
		await await_until(func() -> bool: return track.settled(), 30.0, "the load of " + key)
		track.tick(2.0, 1.0, 1.0, false)
		track.tick(2.0, 1.0, 1.0, false)
	var held: Array[Node] = track.get_children().filter(func(child: Node) -> bool: return (child as AudioStreamPlayer).stream != null)
	check(track.resting.keys() == areas.slice(2, 5) and held.size() == 4, "of the areas left only the last three keep their recording, %d held" % held.size())
	check(areas.slice(0, 5).all(func(key: String) -> bool: return track.fade.places.has(key)), "and every one keeps its place")
	engine.queue_free()
	await settle()

func check_silent(map: MapCatalogue) -> void:
	var contexts := made_contexts(map)
	var engine := made_engine(contexts, true)
	contexts.body_view.stand("1")
	for count: int in 5:
		engine.music.tick(6.0)
		await process_frame
	check(engine.music.track.voices.all(func(voice: AudioStreamPlayer) -> bool: return voice.stream == null), "a silent engine plays no music")
	engine.queue_free()
	await settle()
