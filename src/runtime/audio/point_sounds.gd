class_name PointSounds
extends Node

const LOOPED: int = 6
const CALLED: int = 2
const PICK_EVERY: float = 0.5
const MOVE: float = 0.3
const FADE: float = 1.0
const RINGS: int = 2
const ABOVE: float = 4.0
const BELOW: float = 2.0
const LOUD_REACH: float = 2.0
const NEAREST: String = "nearest"
const CALLS: String = "calls"
const LOUD: String = "loud"
const UP: String = "above"
const DOWN: String = "below"
const SIDES: Dictionary[String, Vector2] = {
	"north": Vector2(0.0, -1.0), "south": Vector2(0.0, 1.0), "east": Vector2(1.0, 0.0), "west": Vector2(-1.0, 0.0),
	"northeast": Vector2(1.0, -1.0), "northwest": Vector2(-1.0, -1.0), "southeast": Vector2(1.0, 1.0),
	"southwest": Vector2(-1.0, 1.0),
}

class Source:
	var id: String = ""
	var playing: String = ""
	var at: Vector3 = Vector3.ZERO
	var across: Vector3 = Vector3.ZERO
	var along: Vector3 = Vector3.ZERO
	var scale: float = 1.0
	var gain: float = 1.0
	var span: float = 0.0

	func _init(sound: String, place: Vector3, reach: float = 1.0, half_across: Vector3 = Vector3.ZERO,
			half_along: Vector3 = Vector3.ZERO) -> void:
		id = sound
		at = place
		scale = reach
		across = half_across
		along = half_along

	func spread() -> bool:
		return across != Vector3.ZERO or along != Vector3.ZERO

	func nearest(ear: Vector3) -> Vector3:
		var off: Vector3 = ear - at
		return at + across * Source.share(off, across) + along * Source.share(off, along)

	static func share(off: Vector3, axis: Vector3) -> float:
		var size: float = axis.length_squared()
		return clampf(off.dot(axis) / size, -1.0, 1.0) if size > 0.0 else 0.0

class Voice:
	var player: AudioStreamPlayer3D
	var source: Source = null
	var sound: String = ""
	var path: String = ""
	var gain: float = 0.0
	var want: float = 0.0
	var from: Vector3 = Vector3.ZERO
	var to: Vector3 = Vector3.ZERO
	var moved: float = 1.0
	var held: float = 0.0

class Call:
	var id: String = ""
	var scale: float = 1.0
	var near: float = 0.0
	var far: float = 0.0
	var span: float = 0.0
	var gain: float = 1.0
	var wait: Callable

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
var callers: Dictionary[String, float] = {}
var stingers: Array[BedStingers.Stinger] = []
var wanted_calls: Dictionary[String, Call] = {}
var built_callers: Dictionary[String, float] = {}
var built_stingers: Array[BedStingers.Stinger] = []
var no_calls: Dictionary[String, Call] = {}
var streams: Dictionary[String, AudioStream] = {}
var asked: Dictionary[String, bool] = {}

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
		add_child(voice.player)
		if index < LOOPED:
			loops.append(voice)
		else:
			calls.append(voice)

static func area(sound: String, placed: Transform3D, side: String, floor_y: float, size: float, scale: float) -> Source:
	var half: float = Grid.SIZE * 0.5
	var toward: Vector2 = SIDES.get(side, Vector2.ZERO)
	var middle := Vector3(toward.x, 0.0, toward.y) * half * 0.5
	var across: Vector3 = placed.basis * Vector3(half * (0.5 if toward.x != 0.0 else 1.0), 0.0, 0.0)
	var along: Vector3 = placed.basis * Vector3(0.0, 0.0, half * (0.5 if toward.y != 0.0 else 1.0))
	var at: Vector3 = placed * middle
	var lift: float = ABOVE * size if side == UP else (-BELOW * size if side == DOWN else 0.0)
	at.y = floor_y + SoundEngine.HEAD + lift
	across.y = 0.0
	along.y = 0.0
	return Source.new(sound, at, scale, across, along)

func reach_of(id: String) -> float:
	return TypedRead.num(sounds.entry(id), "max_distance")

func near_of(id: String) -> float:
	return TypedRead.num(sounds.entry(id), "unit_size")

func closeness(source: Source, distance: float) -> float:
	return SoundMix.heard(near_of(source.id) * source.scale, reach_of(source.id) * source.scale, distance)

func heard(source: Source, ear: Vector3) -> float:
	return sounds.gain_of(source.id) * source.gain * closeness(source, source.nearest(ear).distance_to(ear))

func chosen(sources: Array[Source], ear: Vector3) -> Array[Source]:
	var best: Dictionary[String, Source] = {}
	for source: Source in sources:
		var playing: String = sounds.playable(source.id)
		if playing.is_empty() or sounds.emitter_of(source.id) != NEAREST:
			continue
		if heard(source, ear) <= 0.0:
			continue
		source.playing = playing
		var kept: Source = best[playing] if best.has(playing) else null
		if kept == null or source.nearest(ear).distance_squared_to(ear) < kept.nearest(ear).distance_squared_to(ear):
			best[playing] = source
	var out: Array[Source] = []
	out.assign(best.values())
	out.sort_custom(func(a: Source, b: Source) -> bool: return heard(a, ear) > heard(b, ear))
	return out.slice(0, LOOPED)

static func rooms_near(map: MapCatalogue, here: String, rings: int) -> Array[String]:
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

static func hears(map: MapCatalogue, here: String, reached: Array[String], id: String) -> bool:
	if id.is_empty() or not map.rooms.has(id) or not map.rooms.has(here):
		return false
	if reached.has(id):
		return true
	return map.layout.frame_of(id) == map.layout.frame_of(here) and map.layout.storey_of(id) == map.layout.storey_of(here)

func marked(map: MapCatalogue, window: MapWindow, here: String, reached: Array[String]) -> Array[Source]:
	var out: Array[Source] = []
	if not is_inside_tree() or map == null or window == null:
		return out
	for group: StringName in SoundMarks.ALL:
		for node: Node in get_tree().get_nodes_in_group(group):
			var spot := node as Node3D
			if spot == null or not spot.is_inside_tree() or not spot.is_visible_in_tree():
				continue
			if hears(map, here, reached, window.room_of(spot)):
				out.append(Source.new(String(group), spot.global_position))
	return out

func rows_of(map: MapCatalogue, id: String) -> Array:
	return TypedRead.arr(points, RoomKey.of(map, id, RoomKey.Purpose.PORTABLE))

func floor_of(window: MapWindow, id: String) -> float:
	var view: MapRoomView = window.view_of(id)
	if view != null:
		return view.global_position.y + FigureWalk.offset_of(view)
	return window.to_global(window.center(id)).y

func written(map: MapCatalogue, window: MapWindow, here: String, reached: Array[String]) -> Array[Source]:
	var out: Array[Source] = []
	callers = {}
	if map == null or window == null or not map.rooms.has(here):
		return out
	var close: Array[String] = rooms_near(map, here, 1)
	for id: String in reached:
		var rows: Array = rows_of(map, id)
		if rows.is_empty():
			continue
		var placed: Transform3D = window.global_transform * window.placement(id)
		var floor_y: float = floor_of(window, id)
		var size: float = window.drawn_scale(id)
		for row: Variant in rows:
			if not row is Array:
				continue
			var line: Array = row
			if line.size() < 3:
				continue
			var id_of: String = str(line[0])
			var scale: float = LOUD_REACH if str(line[2]) == LOUD else 1.0
			if sounds.emitter_of(id_of) == CALLS:
				if close.has(id):
					callers[id_of] = maxf(scale, callers[id_of] if callers.has(id_of) else 0.0)
				continue
			out.append(PointSounds.area(id_of, placed, str(line[1]), floor_y, size, scale))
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
	if engine.beds != null:
		stingers = engine.beds.now.stingers
	var ear: Vector3 = engine.listener.global_position
	var here: String = ports.body_view.body_room
	if here != room or since >= PICK_EVERY:
		since = 0.0
		room = here
		var map: MapCatalogue = ports.map.catalogue()
		var window: MapWindow = ports.map.window()
		var reached: Array[String] = rooms_near(map, here, RINGS) if map != null and map.rooms.has(here) else []
		var sources: Array[Source] = marked(map, window, here, reached)
		sources.append_array(written(map, window, here, reached))
		near = chosen(sources, ear)
		hold(near)
	call_round(ear)
	glide(delta, ear)

func hold(wanted: Array[Source]) -> void:
	var ids: Dictionary[String, Source] = {}
	for source: Source in wanted:
		ids[source.playing] = source
	for voice: Voice in loops:
		if not ids.has(voice.sound):
			voice.want = 0.0
	for playing: String in ids:
		var source: Source = ids[playing]
		var voice: Voice = voice_of(playing)
		if voice == null:
			voice = free_voice(loops)
			if voice == null:
				continue
			start(voice, source, sounds.path_of(playing), source.at, true)
		else:
			voice.source = source
			if not source.spread() and not voice.to.is_equal_approx(source.at):
				voice.from = voice.player.global_position
				voice.to = source.at
				voice.moved = 0.0
		voice.want = 1.0

func voice_of(playing: String) -> Voice:
	for voice: Voice in loops:
		if voice.sound == playing:
			return voice
	return null

func free_voice(pool: Array[Voice]) -> Voice:
	for voice: Voice in pool:
		if voice.sound.is_empty():
			return voice
	return null

func start(voice: Voice, source: Source, path: String, at: Vector3, faded: bool) -> void:
	voice.source = source
	voice.sound = source.playing
	voice.path = path
	voice.gain = 0.0 if faded else 1.0
	voice.want = 1.0
	voice.held = 0.0
	voice.from = at
	voice.to = at
	voice.moved = 1.0
	voice.player.global_position = at
	voice.player.stream = null
	stream_of(path, sounds.looped(source.playing))

func stream_of(path: String, looped: bool) -> AudioStream:
	if streams.has(path):
		return streams[path]
	if not asked.has(path):
		asked[path] = true
		KitLoad.late(path, arrived.bind(path, looped))
	return streams.get(path)

func arrived(got: Resource, path: String, looped: bool) -> void:
	var stream: AudioStream = got as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = looped
	streams[path] = stream

func call_round(ear: Vector3) -> void:
	var wanted: Dictionary[String, Call] = no_calls if SoundMix.ambience_off(engine.settings) else calls_wanted()
	for key: String in due.keys():
		if not wanted.has(key):
			due.erase(key)
	for key: String in wanted:
		var call: Call = wanted[key]
		var playing: String = sounds.playable(call.id)
		if playing.is_empty():
			continue
		if not due.has(key):
			due[key] = clock + TypedRead.num_of(call.wait.call())
			continue
		if clock < float(due[key]):
			continue
		var voice: Voice = free_voice(calls)
		if voice == null:
			continue
		due[key] = clock + TypedRead.num_of(call.wait.call())
		var source := Source.new(call.id, call_place(ear, call), call.scale)
		source.playing = playing
		source.gain = call.gain
		source.span = call.span
		start(voice, source, file_of(playing), source.at, call.span > 0.0)

func calls_wanted() -> Dictionary[String, Call]:
	if is_same(built_callers, callers) and is_same(built_stingers, stingers):
		return wanted_calls
	built_callers = callers
	built_stingers = stingers
	wanted_calls = {}
	for id: String in callers:
		wanted_calls[id] = caller(id, callers[id])
	for stinger: BedStingers.Stinger in stingers:
		wanted_calls[stinger.key] = stinging(stinger)
	return wanted_calls

func caller(id: String, scale: float) -> Call:
	var call := Call.new()
	call.id = id
	call.scale = scale
	call.near = near_of(id) * scale
	call.far = reach_of(id) * scale * 0.5
	call.wait = wait_of.bind(sounds.playable(id))
	return call

func stinging(stinger: BedStingers.Stinger) -> Call:
	var call := Call.new()
	call.id = stinger.sound
	call.near = stinger.near
	call.far = stinger.far
	call.span = stinger.span
	call.gain = stinger.gain
	call.wait = stinger.wait.bind(rng)
	return call

func wait_of(id: String) -> float:
	var span: Array = TypedRead.arr(sounds.entry(id), "interval_s")
	return rng.randf_range(TypedRead.num_of(span[0]), TypedRead.num_of(span[1])) if span.size() >= 2 else 0.0

func file_of(id: String) -> String:
	var held: PackedStringArray = sounds.files(id)
	return sounds.folder.path_join(held[rng.randi_range(0, held.size() - 1)]) if not held.is_empty() else ""

func call_place(ear: Vector3, call: Call) -> Vector3:
	var bearing: float = rng.randf_range(0.0, TAU)
	var distance: float = rng.randf_range(call.near, call.far)
	return ear + Vector3(sin(bearing), 0.0, cos(bearing)) * distance

func glide(delta: float, ear: Vector3) -> void:
	for voice: Voice in loops:
		if voice.sound.is_empty():
			continue
		voice.gain = move_toward(voice.gain, voice.want, delta / FADE)
		if voice.source.spread():
			voice.moved = 1.0
			voice.to = voice.source.nearest(ear)
			voice.player.global_position = voice.to
		elif voice.moved < 1.0:
			voice.moved = minf(1.0, voice.moved + delta / MOVE)
			voice.player.global_position = voice.from.lerp(voice.to, smoothstep(0.0, 1.0, voice.moved))
		if voice.gain <= 0.0 and voice.want <= 0.0:
			silence(voice)
			continue
		sound(voice, ear)
	for voice: Voice in calls:
		if voice.sound.is_empty():
			continue
		if voice.player.playing:
			voice.held += delta
		if voice.source.span > 0.0 and voice.held >= voice.source.span:
			voice.want = 0.0
		voice.gain = move_toward(voice.gain, voice.want, delta / FADE)
		var was: bool = voice.player.stream != null
		if (was and not voice.player.playing) or (voice.gain <= 0.0 and voice.want <= 0.0):
			silence(voice)
			continue
		sound(voice, ear)

func sound(voice: Voice, ear: Vector3) -> void:
	var close: float = closeness(voice.source, voice.player.global_position.distance_to(ear))
	var volume: float = voice.gain * sounds.gain_of(voice.source.id) * voice.source.gain * close
	voice.player.volume_db = linear_to_db(maxf(volume, 0.0001))
	voice.player.attenuation_filter_db = SoundMix.shelf_db(SoundMix.dull_db(close), volume)
	if voice.player.stream != null:
		return
	var looped: bool = sounds.looped(voice.sound)
	var stream: AudioStream = stream_of(voice.path, looped)
	if stream == null:
		return
	voice.player.stream = stream
	voice.player.play(rng.randf_range(0.0, stream.get_length()) if looped else 0.0)

func silence(voice: Voice) -> void:
	voice.player.stop()
	voice.player.stream = null
	voice.source = null
	voice.sound = ""
	voice.path = ""
	voice.gain = 0.0
	voice.want = 0.0
	voice.held = 0.0
