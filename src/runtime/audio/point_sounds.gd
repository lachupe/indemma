class_name PointSounds
extends Node

const LOOPED: int = 6
const CALLED: int = 2
const PICK_EVERY: float = 0.5
const MOVE: float = 0.3
const FADE: float = 1.0
const RINGS: int = 2
const INSET: float = 5.6
const ABOVE: float = 4.0
const BELOW: float = 2.0
const LOUD_REACH: float = 2.0
const CALL_NEAR: float = 6.0
const CALL_FAR: float = 14.0
const CUTOFF_HZ: float = 5000.0
const NEAREST: String = "nearest"
const CALLS: String = "calls"
const LOUD: String = "loud"
const AROUND: String = "around"
const UP: String = "above"
const DOWN: String = "below"

class Source:
	var id: String = ""
	var at: Vector3 = Vector3.ZERO
	var reach: float = 1.0

	func _init(sound: String, place: Vector3, scale: float = 1.0) -> void:
		id = sound
		at = place
		reach = scale

class Voice:
	var player: AudioStreamPlayer3D
	var id: String = ""
	var path: String = ""
	var gain: float = 0.0
	var want: float = 0.0
	var from: Vector3 = Vector3.ZERO
	var to: Vector3 = Vector3.ZERO
	var moved: float = 1.0

var engine: SoundEngine
var ports: Contexts
var sounds: SoundCatalogue
var points: Dictionary = {}
var loops: Array[Voice] = []
var calls: Array[Voice] = []
var rng := RandomNumberGenerator.new()
var room: String = ""
var since: float = PICK_EVERY
var due: Dictionary[String, float] = {}
var clock: float = 0.0
var near: Array[Source] = []
var callers: PackedStringArray = PackedStringArray()
var streams: Dictionary[String, AudioStream] = {}

func _init(owner_engine: SoundEngine, contexts: Contexts, catalogue: SoundCatalogue = null, table: Variant = null) -> void:
	name = "Points"
	engine = owner_engine
	ports = contexts
	sounds = catalogue if catalogue != null else SoundCatalogue.shipped()
	var read: Dictionary = TypedRead.dict_of(table if table != null else JsonFile.fixed(BedChoice.TABLE))
	points = TypedRead.dict(read, "points")
	for index: int in LOOPED + CALLED:
		var voice := Voice.new()
		voice.player = engine.spot_voice(SoundMix.AMBIENCE)
		voice.player.name = "Voice%d" % index
		voice.player.attenuation_filter_cutoff_hz = CUTOFF_HZ
		add_child(voice.player)
		if index < LOOPED:
			loops.append(voice)
		else:
			calls.append(voice)

static func place_of(centre: Vector3, side: String) -> Vector3:
	if side == UP:
		return centre + Vector3.UP * ABOVE
	if side == DOWN:
		return centre + Vector3.DOWN * BELOW
	var across: Vector2 = Vector2.ZERO
	if RoomLamps.FROM.has(side):
		across = RoomLamps.FROM[side]
	return centre + Vector3(across.x, 0.0, across.y) * INSET

func reach_of(id: String) -> float:
	return TypedRead.num(sounds.entry(id), "max_distance")

func near_of(id: String) -> float:
	return TypedRead.num(sounds.entry(id), "unit_size")

func heard(source: Source, ear: Vector3) -> float:
	var near_at: float = near_of(source.id) * source.reach
	var far: float = reach_of(source.id) * source.reach
	var distance: float = source.at.distance_to(ear)
	if distance > far or near_at <= 0.0:
		return 0.0
	return sounds.gain_of(source.id) * minf(1.0, near_at / maxf(distance, 0.001))

func chosen(sources: Array[Source], ear: Vector3) -> Array[Source]:
	var best: Dictionary[String, Source] = {}
	for source: Source in sources:
		var playing: String = sounds.playable(source.id)
		if playing.is_empty() or TypedRead.text(sounds.entry(source.id), "emitter") != NEAREST:
			continue
		if heard(source, ear) <= 0.0:
			continue
		var kept: Source = best[playing] if best.has(playing) else null
		if kept == null or source.at.distance_squared_to(ear) < kept.at.distance_squared_to(ear):
			best[playing] = Source.new(playing, source.at, source.reach)
	var out: Array[Source] = []
	out.assign(best.values())
	out.sort_custom(func(a: Source, b: Source) -> bool: return heard(a, ear) > heard(b, ear))
	return out.slice(0, LOOPED)

func marked() -> Array[Source]:
	var out: Array[Source] = []
	if not is_inside_tree():
		return out
	for group: StringName in SoundMarks.ALL:
		for node: Node in get_tree().get_nodes_in_group(group):
			var spot := node as Node3D
			if spot != null and spot.is_inside_tree():
				out.append(Source.new(String(group), spot.global_position))
	return out

func rooms_near(map: MapCatalogue, here: String, rings: int) -> Array[String]:
	var seen: Array[String] = [here]
	var edge: Array[String] = [here]
	for ring: int in rings:
		var next: Array[String] = []
		for id: String in edge:
			for direction: Variant in map.exits_of(id):
				for target: String in map.known_targets(id, str(direction)):
					if not seen.has(target) and map.rooms.has(target):
						seen.append(target)
						next.append(target)
		edge = next
	return seen

func rows_of(map: MapCatalogue, id: String) -> Array:
	return TypedRead.arr(points, RoomKey.of(map, id, RoomKey.Purpose.PORTABLE))

func centre_of(window: MapWindow, id: String) -> Vector3:
	var at: Vector3 = window.to_global(window.center(id))
	var view: MapRoomView = window.view_of(id)
	var floor_y: float = view.global_position.y + FigureWalk.offset_of(view) if view != null else at.y
	return Vector3(at.x, floor_y + SoundEngine.HEAD, at.z)

func written(map: MapCatalogue, window: MapWindow, here: String) -> Array[Source]:
	var out: Array[Source] = []
	callers = PackedStringArray()
	if map == null or window == null or not map.rooms.has(here):
		return out
	var close: Array[String] = rooms_near(map, here, 1)
	for id: String in rooms_near(map, here, RINGS):
		var rows: Array = rows_of(map, id)
		if rows.is_empty():
			continue
		var centre: Vector3 = centre_of(window, id)
		for row: Variant in rows:
			if not row is Array:
				continue
			var line: Array = row
			if line.size() < 3:
				continue
			var id_of: String = str(line[0])
			var scale: float = LOUD_REACH if str(line[2]) == LOUD else 1.0
			if TypedRead.text(sounds.entry(id_of), "emitter") == CALLS:
				if close.has(id) and not callers.has(id_of):
					callers.append(id_of)
				continue
			out.append(Source.new(id_of, place_of(centre, str(line[1])), scale))
	return out

func _process(delta: float) -> void:
	FrameBudget.begin(&"audio.points")
	tick(delta)
	FrameBudget.end(&"audio.points")

func tick(delta: float) -> void:
	if engine.silent or ports.map.loading() or engine.listener == null:
		return
	clock += delta
	since += delta
	var here: String = ports.body_view.body_room
	if here != room or since >= PICK_EVERY:
		since = 0.0
		room = here
		var window: MapWindow = ports.map.window()
		var sources: Array[Source] = marked()
		sources.append_array(written(ports.map.catalogue(), window, here))
		near = chosen(sources, engine.listener.global_position)
		hold(near)
	call_round(engine.listener.global_position)
	glide(delta)

func hold(wanted: Array[Source]) -> void:
	var ids: Dictionary[String, Source] = {}
	for source: Source in wanted:
		ids[source.id] = source
	for voice: Voice in loops:
		if not ids.has(voice.id):
			voice.want = 0.0
	for id: String in ids:
		var source: Source = ids[id]
		var voice: Voice = voice_of(id)
		if voice == null:
			voice = free_voice(loops)
			if voice == null:
				continue
			start(voice, id, sounds.path_of(id), source.at, source.reach, true)
		elif not voice.to.is_equal_approx(source.at):
			voice.from = voice.player.global_position
			voice.to = source.at
			voice.moved = 0.0
		voice.want = 1.0

func voice_of(id: String) -> Voice:
	for voice: Voice in loops:
		if voice.id == id:
			return voice
	return null

func free_voice(pool: Array[Voice]) -> Voice:
	for voice: Voice in pool:
		if voice.id.is_empty():
			return voice
	return null

func start(voice: Voice, id: String, path: String, at: Vector3, scale: float, looped: bool) -> void:
	voice.id = id
	voice.path = path
	voice.gain = 0.0 if looped else 1.0
	voice.want = 1.0
	voice.from = at
	voice.to = at
	voice.moved = 1.0
	voice.player.global_position = at
	voice.player.unit_size = near_of(id) * scale
	voice.player.max_distance = reach_of(id) * scale
	voice.player.stream = null
	KitLoad.request(path)

func stream_of(path: String, looped: bool) -> AudioStream:
	if streams.has(path):
		return streams[path]
	KitLoad.poll()
	if KitLoad.reading(path):
		return null
	var got: AudioStream = KitLoad.take(path) as AudioStream
	if got == null:
		got = load(path) as AudioStream
	if got is AudioStreamOggVorbis:
		(got as AudioStreamOggVorbis).loop = looped
	streams[path] = got
	return got

func call_round(ear: Vector3) -> void:
	for id: String in due.keys():
		if not callers.has(id):
			due.erase(id)
	for id: String in callers:
		var playing: String = sounds.playable(id)
		if playing.is_empty():
			continue
		if not due.has(id):
			due[id] = clock + wait_of(playing)
			continue
		if clock < float(due[id]):
			continue
		var voice: Voice = free_voice(calls)
		if voice == null:
			continue
		due[id] = clock + wait_of(playing)
		start(voice, playing, file_of(playing), call_place(ear), 1.0, false)

func wait_of(id: String) -> float:
	var span: Array = TypedRead.arr(sounds.entry(id), "interval_s")
	return rng.randf_range(TypedRead.num_of(span[0]), TypedRead.num_of(span[1])) if span.size() >= 2 else 0.0

func file_of(id: String) -> String:
	var held: PackedStringArray = sounds.files(id)
	return sounds.folder.path_join(held[rng.randi_range(0, held.size() - 1)]) if not held.is_empty() else ""

func call_place(ear: Vector3) -> Vector3:
	var bearing: float = rng.randf_range(0.0, TAU)
	var distance: float = rng.randf_range(CALL_NEAR, CALL_FAR)
	return ear + Vector3(sin(bearing), 0.0, cos(bearing)) * distance

func glide(delta: float) -> void:
	for voice: Voice in loops:
		if voice.id.is_empty():
			continue
		voice.gain = move_toward(voice.gain, voice.want, delta / FADE)
		if voice.moved < 1.0:
			voice.moved = minf(1.0, voice.moved + delta / MOVE)
			voice.player.global_position = voice.from.lerp(voice.to, smoothstep(0.0, 1.0, voice.moved))
		if voice.gain <= 0.0 and voice.want <= 0.0:
			silence(voice)
			continue
		sound(voice, true)
	for voice: Voice in calls:
		if voice.id.is_empty():
			continue
		var was: bool = voice.player.stream != null
		sound(voice, false)
		if was and not voice.player.playing:
			silence(voice)

func sound(voice: Voice, looped: bool) -> void:
	voice.player.volume_db = linear_to_db(maxf(voice.gain * sounds.gain_of(voice.id), 0.0001))
	if voice.player.stream != null:
		return
	var stream: AudioStream = stream_of(voice.path, looped)
	if stream == null:
		return
	voice.player.stream = stream
	voice.player.play(rng.randf_range(0.0, stream.get_length()) if looped else 0.0)

func silence(voice: Voice) -> void:
	voice.player.stop()
	voice.player.stream = null
	voice.id = ""
	voice.path = ""
	voice.gain = 0.0
	voice.want = 0.0
