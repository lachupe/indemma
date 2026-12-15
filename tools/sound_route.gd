extends SceneTree

var engine: SoundEngine
var sounds: SoundCatalogue
var meters: Dictionary[StringName, AudioEffectCapture] = {}
var files: Dictionary[StringName, FileAccess] = {}
var rate: int
var last_frame: int = 0
var frames: int = 0
var failed: bool = false
var windows: Dictionary = {}

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if AudioServer.get_driver_name() != "Dummy" or args.size() != 2 or args[0] != "--sound":
		printerr("Use --headless --script tools/sound_route.gd -- --sound EMPTY_FOLDER")
		quit(1)
		return
	var folder := args[1]
	if not DirAccess.dir_exists_absolute(folder) or not DirAccess.get_files_at(folder).is_empty():
		printerr("Supply an empty output folder")
		quit(1)
		return
	Engine.max_fps = 60
	engine = SoundEngine.new(SoundSettings.new("", false))
	root.add_child(Camera3D.new())
	root.add_child(engine)
	if engine.silent:
		printerr("Audio disabled")
		quit(1)
		return
	sounds = SoundCatalogue.shipped()
	engine.shots = ShotVoices.new(engine, sounds)
	engine.add_child(engine.shots)
	engine.shots.rng.seed = 1166
	engine.notes = NotifySounds.new(engine.shots)
	engine.notes.focused = func() -> bool: return false
	engine.add_child(engine.notes)
	engine.spells = SpellSounds.new(engine.shots)
	engine.add_child(engine.spells)
	var ports := Contexts.new()
	var doors := RoomHearing.DoorStateScript.new()
	root.add_child(doors)
	set_up_rooms(ports, doors)
	engine.points = PointSounds.new(engine, ports, sounds, {})
	engine.add_child(engine.points)
	engine.points.set_process(false)
	engine.points.rng.seed = 1166
	engine.shots.warm(["step.foot.grass", "fight.swing", "fight.hit.slash", "cast.plain", "spell.fire", "spell.land.struck", "spell.land.received"])
	var zones := ZoneBook.load_from()
	zones.images_folder = ZoneBook.PACK_FOLDER
	var track := zones.music_path("bree")
	if track.is_empty():
		printerr("Missing Bree music")
		quit(1)
		return
	rate = int(AudioServer.get_mix_rate())
	for bus: StringName in SoundMix.BUSES:
		var meter := AudioEffectCapture.new()
		meter.buffer_length = 2.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), meter)
		meters[bus] = meter
		files[bus] = FileAccess.open(folder.path_join(String(bus) + ".f32"), FileAccess.WRITE)
		if files[bus] == null:
			quit(1)
			return
	last_frame = Time.get_ticks_msec()
	await walk(ports, doors, track)
	for bus: StringName in meters:
		if meters[bus].get_discarded_frames() > 0:
			printerr("Dropped frames ", bus)
			failed = true
		files[bus].close()
	print("SOUND_ROUTE ", JSON.stringify({"rate": rate, "windows": windows}))
	quit(1 if failed or not engine.failed_ids.is_empty() else 0)

func walk(ports: Contexts, doors: RoomHearing.DoorStateScript, track: String) -> void:
	ports.body_view.stand("1")
	await until(6, "field", 4)
	var music := engine.stream_voice(SoundMix.MUSIC)
	engine.add_child(music)
	music.stream = load(track) as AudioStreamMP3
	music.play()
	await until(12, "music", 7)
	for i: int in 8:
		shot("step.foot.grass", Vector3.DOWN * SoundEngine.HEAD)
		await until(12.5 + i * 0.5)
	windows["steps"] = [12, 16]
	var water := PointSounds.Source.new("pt.stream", Vector3.RIGHT * 3.0)
	engine.points.hold(engine.points.chosen([water], Vector3.ZERO))
	await until(20, "right", 17)
	engine.listener.rotation.y = PI
	await until(24, "left", 21)
	engine.points.hold([])
	engine.listener.rotation.y = 0
	ports.body_view.stand("2")
	await until(30, "street", 27)
	ports.body_view.stand("3")
	await until(38, "closed", 36)
	doors.want("east", true)
	await until(43, "open", 41)
	ports.body_view.stand("4")
	await until(48, "smith", 45)
	ports.body_view.stand("5")
	await until(53, "cave", 52)
	var facts := {"target_is_player": true, "caster_is_player": false, "positioned": true, "carried": true, "group": "fire", "voice": "plain", "serial": 1}
	for i: int in 3:
		var start := 53.0 + 3.0 * i
		facts["serial"] = i + 1
		var caster := Vector3.RIGHT * 4.0
		shot("fight.swing", Vector3.LEFT * 2.0)
		engine.spells.on_sounded(&"spell", &"gather", null, caster, facts)
		await until(start + 0.6)
		shot("fight.hit.slash", Vector3.LEFT)
		engine.spells.on_sounded(&"spell", &"carrier", null, caster, facts)
		await until(start + 1.1)
		engine.spells.on_sounded(&"spell", &"impact", null, Vector3.ZERO, facts)
		if i == 1 and not engine.notes.message(LastTeller.DIRECT, {}):
			failed = true
		await until(start + 3.0)
	windows["fight"] = [53, 62]
	windows["tell"] = [57, 58]
	music.stop()
	ports.body_view.stand("6")
	await until(67)
	await until(139, "shop", 67)
	ports.body_view.stand("1")
	await until(145)
	engine.points.stingers = engine.beds.now.stingers
	for stinger: BedStingers.Stinger in engine.points.stingers:
		if stinger.sound == "pt.field_birds":
			engine.points.due[stinger.key] = 0.0
	engine.points.call_round(Vector3.ZERO)
	if engine.points.calls[0].sound.is_empty():
		printerr("No field stinger")
		failed = true
	await until(153, "birds", 145)

func set_up_rooms(ports: Contexts, doors: RoomHearing.DoorStateScript) -> void:
	var map := MapCatalogue.new()
	var places := {}
	var rows := {}
	for i: int in 6:
		var id := str(i + 1)
		var terrain: String = ["FIELD", "CITY", "INDOORS", "INDOORS", "CAVERN", "INDOORS"][i]
		map.index_room({"room_id": id, "server_id": str(1000 + i), "name": id,
			"map_position_enu": [i, 0, 0], "fields": {"terrain": [terrain]}, "exits": {}})
		rows[id] = {"sky": BakedRooms.ROOFED if terrain == "INDOORS" else BakedRooms.OPEN}
		var place: String = ["", "place.street", "", "place.smithy", "", "place.shop"][i]
		if not place.is_empty():
			places[RoomKey.of(map, id, RoomKey.Purpose.PORTABLE)] = place
	BakedFixture.room_rows(map, rows)
	map.rooms["3"]["exits"]["east"] = {"flags": ["EXIT", "DOOR"], "outgoing": ["4"]}
	map.rooms["4"]["exits"]["west"] = {"flags": ["EXIT", "DOOR"], "outgoing": ["3"]}
	ports.session.readers.doors = doors
	doors.read_room_info({"id": RoomHearing.DoorStateScript.key_of(map, "3"), "exits": {"east": {"flags": ["door", "closed"]}}})
	ports.map.bind_ports(func() -> MapCatalogue: return map, func() -> MapOverlay: return MapOverlay.new(),
		func() -> MapWindow: return null)
	var terrain_beds := BedChoice.new({"terrain": BedChoice.shipped(sounds).terrain}, sounds)
	engine.beds = BedPlayer.new(engine, ports, sounds, terrain_beds, PlaceBed.new({"places": places}, sounds))
	engine.add_child(engine.beds)
	engine.acoustics = RoomAcoustics.new(ports)
	engine.add_child(engine.acoustics)

func shot(id: String, at: Vector3) -> void:
	var cue := ShotVoices.Shot.new()
	cue.id = id
	cue.place = SoundPlace.point(at)
	if not engine.shots.play(cue):
		printerr("Did not play ", id)
		failed = true

func until(seconds: float, label: String = "", start: float = 0.0) -> void:
	if not label.is_empty():
		windows[label] = [start, seconds]
	while not failed and frames < roundi(seconds * rate):
		if last_frame > 0 and Time.get_ticks_msec() - last_frame > 5000:
			printerr("Audio capture stalled")
			failed = true
			return
		await process_frame
		engine.points.glide(root.get_process_delta_time(), Vector3.ZERO)
		var count := meters[SoundMix.MASTER].get_frames_available()
		for bus: StringName in meters:
			count = mini(count, meters[bus].get_frames_available())
		if count == 0:
			continue
		for bus: StringName in meters:
			var samples := meters[bus].get_buffer(count)
			var gain := AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))
			for index: int in samples.size():
				samples[index] *= gain
			files[bus].store_buffer(samples.to_byte_array())
		last_frame = Time.get_ticks_msec()
		frames += count
	print("seconds ", seconds, " ", engine.beds.now.bed, " ", engine.beds.heard.sound, " ", engine.beds.place_share)
