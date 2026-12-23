class_name ShotVoices
extends Node

const SPOTS: int = 8
const FLATS: int = 4
const FADE: float = 0.03
const STAGGER_MOST: float = 0.08
const UNIT: float = 4.0
const REACH: float = 40.0
const QUIET: float = 0.0001

class Shot:
	var id: String = ""
	var place: SoundPlace.Place = SoundPlace.none()
	var gain_db: float = 0.0
	var rank: int = 0
	var span: float = 0.0
	var delay: float = 0.0
	var begun: bool = false
	var pitch: float = 1.0
	var urgent: bool = false
	var notification: bool = false

	func bus(sounds: SoundCatalogue, playable: String) -> StringName:
		return SoundMix.NOTIFY if notification else sounds.bus_of(playable)

	func outranks(other: Shot) -> bool:
		return urgent if urgent != other.urgent else rank > other.rank

class Voice:
	var spot: AudioStreamPlayer3D = null
	var flat: AudioStreamPlayer = null
	var shot: Shot = null
	var playing: String = ""
	var starts_at: float = 0.0
	var ends_at: float = INF
	var level: float = 1.0
	var stream: AudioStream = null
	var ticket: SoundEngine.Request = null
	var started: bool = false

	func free_now() -> bool:
		return shot == null

	func sounding() -> bool:
		return spot.playing if spot != null else flat.playing

	func to_bus(bus: StringName) -> void:
		if spot != null:
			spot.bus = bus
		else:
			flat.bus = bus

	func mix(close: float, fade: float) -> void:
		if spot != null:
			spot.global_position = shot.place.at
			SoundMix.apply_distance(spot, level * fade, close)
		else:
			flat.volume_db = linear_to_db(maxf(level * fade, QUIET))

	func begin(pitch: float) -> void:
		started = true
		if spot != null:
			spot.stream = stream
			spot.pitch_scale = pitch
			spot.play()
		else:
			flat.stream = stream
			flat.pitch_scale = pitch
			flat.play()

	func end() -> void:
		if spot != null:
			spot.stop()
			spot.stream = null
		else:
			flat.stop()
			flat.stream = null
		shot = null
		playing = ""
		stream = null
		ticket = null
		started = false
		ends_at = INF

var engine: SoundEngine
var sounds: SoundCatalogue
var spots: Array[Voice] = []
var flats: Array[Voice] = []
var asked: Dictionary[String, SoundEngine.Request] = {}
var last: Dictionary[String, float] = {}
var rng := RandomNumberGenerator.new()
var clock: float = 0.0
var inaudible: Array[StringName] = []

func _init(owner_engine: SoundEngine, catalogue: SoundCatalogue = null) -> void:
	name = "Shots"
	engine = owner_engine
	sounds = catalogue if catalogue != null else owner_engine.catalogue()
	for index: int in SPOTS:
		var voice := Voice.new()
		voice.spot = engine.spot_voice(SoundMix.WORLD)
		voice.spot.name = "Spot%d" % index
		add_child(voice.spot)
		spots.append(voice)
	for index: int in FLATS:
		var voice := Voice.new()
		voice.flat = engine.stream_voice(SoundMix.WORLD)
		voice.flat.name = "Flat%d" % index
		add_child(voice.flat)
		flats.append(voice)
	engine.settings.changed.connect(update_channels)
	update_channels()

func update_channels(_key: StringName = &"") -> void:
	var levels: Dictionary[StringName, Dictionary] = SoundMix.levels(engine.settings, false)
	inaudible.clear()
	for bus: StringName in levels:
		if TypedRead.flag(levels[bus], "mute") or TypedRead.num(levels[bus], "db") <= SoundMix.SILENT_DB:
			inaudible.append(bus)
	for voice: Voice in voices():
		if voice.shot == null:
			continue
		var bus: StringName = voice.shot.bus(sounds, voice.playing)
		if muted(bus):
			voice.end()
		else:
			voice.to_bus(bus)

func muted(bus: StringName) -> bool:
	return SoundMix.MASTER in inaudible or bus in inaudible

func warm(ids: Array[String]) -> void:
	for id: String in ids:
		for path: String in sounds.paths_of(sounds.playable(id)):
			request_of(id, path)

func pick_path(id: String) -> String:
	return sounds.resolve(id, engine.available).path

func request_of(id: String, path: String) -> SoundEngine.Request:
	if not asked.has(path) or (asked[path].state == SoundEngine.Request.State.FAILED and engine.available(path)):
		var ticket := engine.request(id, path, Callable(), pick_path.bind(id))
		asked[path] = ticket
		ticket.completed = arrived.bind(ticket)
		engine.read_audio(ticket)
	return asked[path]

func stream_of(id: String, path: String) -> AudioStream:
	return request_of(id, path).stream

func arrived(stream: AudioStream, ticket: SoundEngine.Request) -> void:
	if stream != null and not asked.has(ticket.path):
		asked[ticket.path] = ticket
	for voice: Voice in voices():
		if voice.ticket != ticket:
			continue
		voice.ticket = null
		if stream == null:
			voice.end()
			continue
		var close: float = heard(voice.playing, voice.shot.place)
		if close <= 0.0:
			voice.end()
			continue
		voice.stream = stream
		voice.starts_at = maxf(voice.starts_at, clock)
		voice.ends_at = voice.starts_at + voice.shot.span if voice.shot.span > 0.0 else INF
		voice.mix(close, 1.0)
		if clock >= voice.starts_at:
			begin(voice)

func voices() -> Array[Voice]:
	var all: Array[Voice] = spots.duplicate()
	all.append_array(flats)
	return all

func holds(shot: Shot) -> bool:
	return voices().any(func(voice: Voice) -> bool: return voice.shot == shot)

func sounding(id: String = "") -> int:
	return count_in(voices(), id)

static func count_in(pool: Array[Voice], id: String) -> int:
	var count: int = 0
	for voice: Voice in pool:
		if voice.shot != null and (id.is_empty() or voice.playing == id):
			count += 1
	return count

static func staggered(since_last: float, gap: float) -> float:
	if since_last >= gap:
		return 0.0
	var wait: float = gap - since_last
	return wait if wait <= STAGGER_MOST else -1.0

func heard(playable: String, place: SoundPlace.Place) -> float:
	if not place.placed or engine.listener == null or not engine.listener.is_inside_tree():
		return 1.0
	var distance: float = place.at.distance_to(engine.listener.global_position)
	return SoundMix.heard(sounds.number(playable, "unit_size", UNIT), sounds.number(playable, "max_distance", REACH), distance)

func play(shot: Shot) -> bool:
	var recording := engine.recording(sounds, shot.id, rng)
	var playable: String = recording.id
	if playable.is_empty():
		return false
	var bus: StringName = shot.bus(sounds, playable)
	if muted(bus):
		return false
	var level: float = sounds.gain_of(playable) * db_to_linear(shot.gain_db)
	var close: float = heard(playable, shot.place)
	if level <= 0.0 or close <= 0.0:
		return false
	var ticket: SoundEngine.Request = request_of(shot.id, recording.path)
	if ticket.state != SoundEngine.Request.State.LOADED and ticket.state != SoundEngine.Request.State.PENDING:
		return false
	var pool: Array[Voice] = spots if shot.place.placed else flats
	var all: Array[Voice] = voices()
	var replaced: Voice = null
	if count_in(all, playable) >= int(sounds.number(playable, "max_instances", SPOTS)):
		replaced = weakest(pool, shot, playable)
		if replaced == null:
			replaced = weakest(all, shot, playable)
		if replaced == null:
			return false
	var voice: Voice = replaced if replaced in pool else weakest(pool, shot)
	if voice == null:
		return false
	var wait: float = 0.0
	if not shot.notification:
		var latest: float = last.get(playable, -INF)
		for pending: Voice in all:
			if pending != replaced and pending != voice and pending.playing == playable and not pending.started:
				latest = maxf(latest, pending.starts_at)
		wait = staggered(clock + shot.delay - latest, sounds.number(playable, "cooldown_s", 0.0))
	if wait < 0.0:
		return false
	wait += shot.delay
	if replaced != null and replaced != voice:
		replaced.end()
	if not voice.free_now():
		voice.end()
	voice.shot = shot
	voice.playing = playable
	voice.to_bus(bus)
	voice.starts_at = clock + wait
	voice.ends_at = voice.starts_at + shot.span if shot.span > 0.0 else INF
	voice.level = level
	voice.mix(close, 1.0)
	if ticket.stream != null:
		voice.stream = ticket.stream
		if wait <= 0.0:
			begin(voice)
	else:
		voice.ticket = ticket
	return true

func begin(voice: Voice) -> void:
	voice.shot.begun = true
	if not voice.shot.notification:
		last[voice.playing] = voice.starts_at
	voice.begin(pitched(voice.playing, voice.shot))

func pitched(playable: String, shot: Shot) -> float:
	var wide: float = maxf(1.0, sounds.number(playable, "random_pitch", 1.0))
	return shot.pitch * rng.randf_range(1.0 / wide, wide)

static func weakest(pool: Array[Voice], shot: Shot, only: String = "") -> Voice:
	var lowest: Voice = null
	for voice: Voice in pool:
		if not only.is_empty() and voice.playing != only:
			continue
		if voice.free_now():
			return voice
		if not shot.outranks(voice.shot):
			continue
		if lowest == null or lowest.shot.outranks(voice.shot):
			lowest = voice
		elif not voice.started and not voice.shot.outranks(lowest.shot):
			lowest = voice
	return lowest

func _process(delta: float) -> void:
	FrameBudget.begin(&"audio.shots")
	tick(delta)
	FrameBudget.end(&"audio.shots")

func tick(delta: float) -> void:
	clock += delta
	for voice: Voice in voices():
		if voice.shot == null:
			continue
		if voice.stream == null:
			if heard(voice.playing, voice.shot.place) <= 0.0:
				voice.end()
			continue
		if clock >= voice.ends_at or (voice.started and not voice.sounding()):
			voice.end()
			continue
		var close: float = heard(voice.playing, voice.shot.place)
		if close <= 0.0:
			voice.end()
			continue
		if clock < voice.starts_at:
			continue
		voice.mix(close, minf(1.0, (voice.ends_at - clock) / FADE))
		if not voice.started:
			begin(voice)

func end(shot: Shot) -> void:
	for voice: Voice in voices():
		if voice.shot == shot:
			if voice.started:
				voice.ends_at = minf(voice.ends_at, clock + FADE)
			else:
				voice.end()

func stop_all() -> void:
	for path: String in asked.keys():
		if asked[path].state == SoundEngine.Request.State.PENDING:
			asked[path].cancel()
			asked.erase(path)
	last.clear()
	for voice: Voice in voices():
		if voice.shot != null:
			voice.end()
