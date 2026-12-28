class_name SoundEngine
extends Node

const HEAD: float = 1.6
const QUIET_ENV: String = "INDEMMA_SOUND"
const QUIET_ARG: String = "--no-sound"
const LOUD_ARG: String = "--sound"

class Request:
	enum State { PENDING, LOADED, FAILED, CANCELLED }

	var state: State = State.PENDING
	var path: String
	var stream: AudioStream
	var completed: Callable
	var failed: Callable
	var pick: Callable

	func _init(file: String, callback: Callable, report: Callable) -> void:
		path = file
		completed = callback
		failed = report

	func cancel() -> void:
		if state != State.PENDING:
			return
		state = State.CANCELLED
		completed = Callable()
		failed = Callable()

	func finish(resource: Resource) -> void:
		if state != State.PENDING:
			return
		stream = resource as AudioStream
		if stream != null and stream.get_length() <= 0.0:
			stream = null
		state = State.FAILED if stream == null else State.LOADED
		if stream == null and failed.is_valid():
			failed.call(path)
		var callback: Callable = completed
		completed = Callable()
		failed = Callable()
		if callback.is_valid():
			callback.call(stream)

class FileRead:
	var ticket: Request
	var task: int = -1
	var stream: AudioStream = null

var failed_ids: Dictionary[String, bool] = {}
var failed_paths: Dictionary[String, bool] = {}
var settings: SoundSettings
var sounds: SoundCatalogue = null
var own_folder: String = ""
var reads: Array[FileRead] = []
var silent: bool = false
var listener: AudioListener3D = null
var music: MusicPlayer = null
var beds: BedPlayer = null
var points: PointSounds = null
var commands: CommandVoices = null
var shots: ShotVoices = null
var fights: FightSounds = null
var skills: SkillSounds = null
var touches: SpellTouches = SpellTouches.shipped()
var touched: bool:
	get: return not touches.live.is_empty()
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var notes: NotifySounds = null
var spells: SpellSounds = null
var steps: StepSounds = null
var acoustics: RoomAcoustics = null
var ui: UiSounds = null
var things: ThingSounds = null
var _body: Contexts.BodyContext = null
var _view: BodyView = null

func _init(made: SoundSettings = null, quiet: bool = false) -> void:
	name = "SoundEngine"
	settings = made if made != null else SoundSettings.new()
	silent = quiet or quiet_asked() or not (settings.persist or loud_asked())
	own_folder = PlayerSounds.FOLDER if settings.persist else ""
	settings.changed.connect(settled)

func settled(key: StringName) -> void:
	if key == SoundSettings.MUSIC_SOURCE and music != null:
		music.track.renew()
		music.track.fade.want(music.wanted(music.room))
	elif key == SoundSettings.OWN_BUS and sounds != null:
		sounds.take_own(sounds.own, own_bus())
		if commands != null:
			commands.rebus()
	apply()

static func quiet_asked() -> bool:
	return OS.get_environment(QUIET_ENV) == "0" or QUIET_ARG in OS.get_cmdline_user_args()

static func loud_asked() -> bool:
	return LOUD_ARG in OS.get_cmdline_user_args()

func catalogue() -> SoundCatalogue:
	if sounds == null:
		sounds = SoundCatalogue.shipped()
		sounds.take_own(PlayerSounds.new(own_folder), own_bus())
	return sounds

func own_bus() -> String:
	return SoundSettings.OWN_BUSES.get(settings.choice(SoundSettings.OWN_BUS), SoundSettings.OWN_BUSES[SoundSettings.OWN_EFFECTS])

func reload() -> int:
	catalogue().take_own(PlayerSounds.new(own_folder), own_bus())
	if shots != null:
		shots.stop_all()
		shots.asked.clear()
	if music != null:
		music.track.renew()
	if beds != null:
		beds.renew()
	if points != null:
		points.renew()
	return sounds.own.files.size()

func bind_contexts(contexts: Contexts) -> void:
	_body = contexts.body
	_view = contexts.body_view
	if music == null:
		music = MusicPlayer.new(self, contexts)
		add_child(music)
	if beds == null:
		beds = BedPlayer.new(self, contexts)
		add_child(beds)
	if points == null:
		points = PointSounds.new(self, contexts)
		add_child(points)
	if commands == null:
		commands = CommandVoices.new(self)
		add_child(commands)
	if shots == null:
		shots = ShotVoices.new(self)
		add_child(shots)
		fights = FightSounds.new(shots)
		add_child(fights)
		fights.profile = func() -> Dictionary: return contexts.session.profiles().opened if contexts.session.profiles() != null else {}
		fights.trapped = SoundEngine.in_deathtrap.bind(contexts)
		fights.worn_in = func(slot: String) -> Array: return contexts.session.readers.char_items.worn_in(slot)
		notes = NotifySounds.new(shots)
		add_child(notes)
		spells = SpellSounds.new(shots)
		add_child(spells)
		steps = StepSounds.new(shots, contexts)
		add_child(steps)
		acoustics = RoomAcoustics.new(contexts)
		add_child(acoustics)
		ui = UiSounds.new(shots)
		add_child(ui)
		skills = SkillSounds.new(shots)
		add_child(skills)
		things = ThingSounds.new(shots, contexts)
		add_child(things)
	if fights.mobs == null:
		fights.mobs = MobVoices.shipped(contexts.session.mob_db)
	fights.bind(contexts.ui.combat, contexts.session.vitals)
	skills.bind(contexts.ui.combat)
	steps.bind(contexts.ui.combat)
	things.bind(contexts.session.readers.trade)
	spells.bind(contexts.ui.combat.fx if contexts.ui.combat != null else null)
	if contexts.ui.hud != null:
		contexts.ui.hud.bind_sound(settings)
		ui.watch(contexts.ui.hud, HudStyle.WINDOW_GROUP)

static func in_deathtrap(contexts: Contexts) -> bool:
	var map: MapCatalogue = contexts.map.catalogue()
	return map != null and contexts.body_view.body_confirmed and BakedRooms.deathtrap(map, contexts.body_view.body_room)

func notice(id: String) -> void:
	if ui != null:
		ui.notice(id)

func _enter_tree() -> void:
	make_buses()
	apply()
	if listener == null:
		listener = AudioListener3D.new()
		listener.name = "Listener"
		add_child(listener)
	listener.make_current()

func request(id: String, path: String, callback: Callable = Callable(), pick: Callable = Callable()) -> Request:
	var ticket := Request.new(path, callback, report_failure.bind(id, catalogue().own))
	ticket.pick = pick if pick.is_valid() else picked.bind(id)
	return ticket

func picked(id: String) -> String:
	return catalogue().resolve(id, available).path

func report_failure(path: String, id: String, own: PlayerSounds = null) -> void:
	if not path.is_empty() and not path.begins_with("res://"):
		if own != null and own.lose(path):
			push_warning("Audio: unreadable %s (%s)" % [path.get_file(), id])
		return
	if path.begins_with("res://") and ResourceLoader.exists(path):
		failed_paths[path] = true
	if not failed_ids.has(id):
		failed_ids[id] = true
		push_warning("Audio: %s (%s)" % [id, path])

func kept_audio(path: String) -> AudioStream:
	if not path.begins_with("res://") or failed_paths.has(path):
		return null
	return KitLoad.kept_ready(path) as AudioStream

func available(path: String) -> bool:
	return kept_audio(path) != null or probe(path)

func probe(path: String) -> bool:
	if path.is_empty() or failed_paths.has(path):
		return false
	return ResourceLoader.exists(path) if path.begins_with("res://") else catalogue().own.readable(path) == path

func recording(sounds: SoundCatalogue, id: String, rng: RandomNumberGenerator = null) -> SoundCatalogue.Recording:
	var found := sounds.resolve(id, available, rng)
	if found.kind == SoundCatalogue.Recording.Kind.MISSING:
		report_failure(found.path, id)
	return found

func read_audio(ticket: Request) -> void:
	var kept: AudioStream = kept_audio(ticket.path)
	if kept != null:
		ticket.finish(kept)
		return
	if not probe(ticket.path):
		if not fell_back(ticket):
			ticket.finish(null)
		return
	if not ticket.path.begins_with("res://"):
		var read := FileRead.new()
		read.ticket = ticket
		read.task = Workers.start(SoundEngine.read_file.bind(read))
		reads.append(read)
		return
	KitLoad.ask(ticket.path)
	KitLoad.late(ticket.path, ticket.finish)

static func read_file(read: FileRead) -> void:
	var path: String = read.ticket.path
	match path.get_extension().to_lower():
		"ogg":
			read.stream = AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			read.stream = AudioStreamMP3.load_from_file(path)
		"wav":
			read.stream = AudioStreamWAV.load_from_file(path)

func take_reads() -> void:
	if reads.is_empty():
		return
	var out: Array[FileRead] = []
	for read: FileRead in reads:
		if not Workers.is_done(read.task):
			out.append(read)
			continue
		Workers.wait(read.task)
		Workers.forget(read.task)
		if (read.stream == null or read.stream.get_length() <= 0.0) and fell_back(read.ticket):
			continue
		read.ticket.finish(read.stream)
	reads = out

func fell_back(ticket: Request) -> bool:
	if ticket.state != Request.State.PENDING or ticket.path.begins_with("res://"):
		return false
	if ticket.failed.is_valid():
		ticket.failed.call(ticket.path)
	var next: String = str(ticket.pick.call()) if ticket.pick.is_valid() else ""
	if next.is_empty() or next == ticket.path:
		return false
	ticket.path = next
	read_audio(ticket)
	return true

static func for_playback(stream: AudioStream, looped: bool) -> AudioStream:
	if stream is AudioStreamOggVorbis:
		if (stream as AudioStreamOggVorbis).loop == looped:
			return stream
	elif stream is AudioStreamMP3:
		if (stream as AudioStreamMP3).loop == looped:
			return stream
	elif stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		var mode := AudioStreamWAV.LOOP_FORWARD if looped else AudioStreamWAV.LOOP_DISABLED
		if wav.loop_mode == mode and (not looped or wav.loop_end > wav.loop_begin):
			return stream
	else:
		return stream
	var own := stream.duplicate() as AudioStream
	looping(own, looped)
	return own

static func looping(stream: AudioStream, on: bool) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = on
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = on
	elif stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if on else AudioStreamWAV.LOOP_DISABLED
		if on and wav.loop_end <= wav.loop_begin:
			wav.loop_end = int(wav.get_length() * wav.mix_rate)

func stream_voice(bus: StringName) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.bus = bus
	return voice

func spot_voice(bus: StringName) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.bus = bus
	voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	voice.max_distance = 0.0
	voice.max_db = 0.0
	voice.attenuation_filter_cutoff_hz = SoundMix.CUTOFF_HZ
	return voice

static func make_buses() -> void:
	if AudioServer.get_bus_index(SoundMix.GAME) < 0:
		AudioServer.add_bus(1)
		AudioServer.set_bus_name(1, SoundMix.GAME)
	AudioServer.set_bus_send(AudioServer.get_bus_index(SoundMix.GAME), SoundMix.MASTER)
	for bus: StringName in SoundMix.BUSES:
		if bus == SoundMix.MASTER:
			continue
		var index: int = AudioServer.get_bus_index(bus)
		if index < 0:
			AudioServer.add_bus()
			index = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, SoundMix.GAME if bus in SoundMix.GAME_CHANNELS else SoundMix.MASTER)
	make_muffled()
	make_echo()
	make_dull()
	var master: int = AudioServer.get_bus_index(SoundMix.MASTER)
	for at: int in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, at) is AudioEffectHardLimiter:
			return
	AudioServer.add_bus_effect(master, AudioEffectHardLimiter.new())

static func capture_mix(buffer_seconds: float) -> Dictionary[StringName, AudioEffectCapture]:
	var meters: Dictionary[StringName, AudioEffectCapture] = {}
	for bus: StringName in SoundMix.BUSES:
		var meter := AudioEffectCapture.new()
		meter.buffer_length = buffer_seconds
		AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), meter)
		meters[bus] = meter
	return meters

static func make_echo() -> void:
	if RoomAcoustics.effect() != null:
		return
	var echo := AudioEffectReverb.new()
	echo.dry = 1.0
	echo.wet = 0.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(SoundMix.WORLD), echo)

static func dull() -> AudioEffectLowPassFilter:
	var game: int = AudioServer.get_bus_index(SoundMix.GAME)
	for at: int in AudioServer.get_bus_effect_count(game):
		if AudioServer.get_bus_effect(game, at) is AudioEffectLowPassFilter:
			return AudioServer.get_bus_effect(game, at)
	return null

static func make_dull() -> void:
	if dull() != null:
		return
	var game: int = AudioServer.get_bus_index(SoundMix.GAME)
	var low := AudioEffectLowPassFilter.new()
	low.cutoff_hz = SpellTouches.OPEN_HZ
	AudioServer.add_bus_effect(game, low, 0)
	AudioServer.set_bus_effect_enabled(game, 0, false)

static func make_muffled() -> void:
	if AudioServer.get_bus_index(SoundMix.MUFFLED) >= 0:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, SoundMix.MUFFLED)
	AudioServer.set_bus_send(index, SoundMix.AMBIENCE)
	AudioServer.set_bus_volume_db(index, SoundMix.MUFFLED_DB)
	var low := AudioEffectLowPassFilter.new()
	low.cutoff_hz = SoundMix.MUFFLED_CUTOFF_HZ
	AudioServer.add_bus_effect(index, low)

func apply() -> void:
	var time: float = now()
	var levels: Dictionary[StringName, Dictionary] = SoundMix.levels(settings, silent)
	for bus: StringName in levels:
		var index: int = AudioServer.get_bus_index(bus)
		if index < 0:
			continue
		var change: float = touches.db_of(String(bus).to_lower(), time) if bus in SoundMix.GAME_CHANNELS else 0.0
		AudioServer.set_bus_volume_db(index, TypedRead.num(levels[bus], "db") + change)
		AudioServer.set_bus_mute(index, TypedRead.flag(levels[bus], "mute"))
	var game: int = AudioServer.get_bus_index(SoundMix.GAME)
	var low: AudioEffectLowPassFilter = dull()
	if low != null:
		low.cutoff_hz = touches.cutoff(time)
		for at: int in AudioServer.get_bus_effect_count(game):
			if AudioServer.get_bus_effect(game, at) == low:
				AudioServer.set_bus_effect_enabled(game, at, low.cutoff_hz < SpellTouches.OPEN_HZ)

func now() -> float:
	return TypedRead.num_of(clock.call())

func tick_touches() -> void:
	if not touched:
		return
	touches.idle(now())
	apply()

func _process(_delta: float) -> void:
	FrameBudget.begin(&"audio.sound_engine")
	take_reads()
	place_listener()
	tick_touches()
	FrameBudget.end(&"audio.sound_engine")

func place_listener() -> void:
	if listener == null or _body == null:
		return
	listener.global_transform = ear(_body, _view != null and _view.peeking)

static func ear(body: Contexts.BodyContext, peeking: bool = false) -> Transform3D:
	if body.first_person() and body.fps != null:
		return body.fps.camera.global_transform
	var at: Vector3 = Vector3.ZERO
	var figure: EntityView = body.ghost if peeking and body.ghost != null else body.actor
	if figure != null and figure.is_inside_tree():
		at = figure.global_position + Vector3.UP * HEAD
	var yaw: float = body.rig.yaw if body.rig != null else 0.0
	return Transform3D(Basis(Vector3.UP, yaw), at)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		drain_reads()

func drain_reads() -> void:
	if reads.is_empty():
		return
	var pending: Array[FileRead] = reads
	reads = []
	for read: FileRead in pending:
		read.ticket.cancel()
		if read.task >= 0:
			Workers.wait(read.task)
			Workers.forget(read.task)
			read.task = -1

func forget() -> void:
	touches.forget()
	apply()
	if commands != null:
		commands.stop_all()
	if shots != null:
		shots.stop_all()
		fights.forget()
		spells.forget()
		steps.forget()
		acoustics.forget()
