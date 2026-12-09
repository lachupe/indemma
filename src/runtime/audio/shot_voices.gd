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
	var pitch: float = 1.0

class Voice:
	var spot: AudioStreamPlayer3D = null
	var flat: AudioStreamPlayer = null
	var shot: Shot = null
	var playing: String = ""
	var wait: float = 0.0
	var left: float = INF
	var level: float = 1.0
	var stream: AudioStream = null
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

	func loud(volume: float) -> void:
		var db: float = linear_to_db(maxf(volume, QUIET))
		if spot != null:
			spot.volume_db = db
		else:
			flat.volume_db = db

	func begin(pitch: float) -> void:
		started = true
		if spot != null:
			spot.global_position = shot.place.at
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
		started = false
		left = INF

var engine: SoundEngine
var sounds: SoundCatalogue
var spots: Array[Voice] = []
var flats: Array[Voice] = []
var streams: Dictionary[String, AudioStream] = {}
var asked: Dictionary[String, bool] = {}
var last: Dictionary[String, float] = {}
var rng := RandomNumberGenerator.new()
var clock: float = 0.0

func _init(owner_engine: SoundEngine, catalogue: SoundCatalogue = null) -> void:
	name = "Shots"
	engine = owner_engine
	sounds = catalogue if catalogue != null else SoundCatalogue.shipped()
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

func warm(ids: Array[String]) -> void:
	for id: String in ids:
		for path: String in sounds.paths_of(sounds.playable(id)):
			stream_of(path)

func stream_of(path: String) -> AudioStream:
	if streams.has(path):
		return streams[path]
	if not asked.has(path):
		asked[path] = true
		KitLoad.late(path, func(got: Resource) -> void: streams[path] = got as AudioStream)
	return streams.get(path)

func voices() -> Array[Voice]:
	var all: Array[Voice] = spots.duplicate()
	all.append_array(flats)
	return all

func sounding(id: String = "") -> int:
	var count: int = 0
	for voice: Voice in voices():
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
	var playable: String = sounds.playable(shot.id)
	if playable.is_empty():
		return false
	var paths: PackedStringArray = sounds.paths_of(playable)
	var stream: AudioStream = stream_of(paths[rng.randi_range(0, paths.size() - 1)])
	if stream == null:
		return false
	if sounding(playable) >= int(sounds.number(playable, "max_instances", SPOTS)):
		return false
	var wait: float = staggered(clock - (last[playable] if last.has(playable) else -INF), sounds.number(playable, "cooldown_s", 0.0))
	if wait < 0.0:
		return false
	var voice: Voice = taken(flats if not shot.place.placed else spots, shot.rank)
	if voice == null:
		return false
	last[playable] = clock + wait
	voice.shot = shot
	voice.playing = playable
	voice.to_bus(sounds.bus_of(playable))
	voice.stream = stream
	voice.wait = wait
	voice.left = shot.span + wait if shot.span > 0.0 else INF
	voice.level = sounds.gain_of(playable) * db_to_linear(shot.gain_db) * heard(playable, shot.place)
	voice.loud(voice.level)
	if wait <= 0.0:
		voice.begin(pitched(playable, shot))
	return true

func pitched(playable: String, shot: Shot) -> float:
	var wide: float = maxf(1.0, sounds.number(playable, "random_pitch", 1.0))
	return shot.pitch * rng.randf_range(1.0 / wide, wide)

static func taken(pool: Array[Voice], rank: int) -> Voice:
	var lowest: Voice = null
	for voice: Voice in pool:
		if voice.free_now():
			return voice
		if voice.shot.rank < rank and (lowest == null or voice.shot.rank < lowest.shot.rank):
			lowest = voice
	if lowest != null:
		lowest.end()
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
		if not voice.started:
			voice.wait -= delta
			if voice.wait <= 0.0:
				voice.begin(pitched(voice.playing, voice.shot))
			continue
		voice.left -= delta
		if voice.left <= 0.0 or not voice.sounding():
			voice.end()
		elif voice.left < FADE:
			voice.loud(voice.level * voice.left / FADE)

func end(shot: Shot) -> void:
	for voice: Voice in voices():
		if voice.shot == shot:
			voice.left = minf(voice.left, FADE) if voice.started else 0.0

func stop_all() -> void:
	for voice: Voice in voices():
		if voice.shot != null:
			voice.end()
