class_name PointSounds
extends Node

const LOOPED: int = 6
const CALLED: int = 2
const MOVE: float = 0.3
const FADE: float = 1.0
const ABOVE: float = 4.0
const BELOW: float = 2.0
const LOUD_REACH: float = 2.0
const NEAREST: String = "nearest"
const CALLS: String = "calls"
const LOUD: String = "loud"
const UP: String = "above"
const DOWN: String = "below"
const WAY_UP: String = "up"
const WAY_DOWN: String = "down"
const SIDES: Dictionary[String, Vector2] = {
	"north": Vector2(0.0, -1.0), "south": Vector2(0.0, 1.0), "east": Vector2(1.0, 0.0), "west": Vector2(-1.0, 0.0),
	"northeast": Vector2(1.0, -1.0), "northwest": Vector2(-1.0, -1.0), "southeast": Vector2(1.0, 1.0),
	"southwest": Vector2(-1.0, 1.0),
}

class Source:
	var room: String = ""
	var id: String = ""
	var playing: String = ""
	var path: String = ""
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
	var ticket: SoundEngine.Request
	var gain: float = 0.0
	var want: float = 0.0
	var from: Vector3 = Vector3.ZERO
	var to: Vector3 = Vector3.ZERO
	var moved: float = 1.0
	var held: float = 0.0

class Call:
	var room: String = ""
	var anchor: Source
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
var since: float = RoomHearing.PICK_EVERY
var catalogue: MapCatalogue
var due: Dictionary[String, float] = {}
var clock: float = 0.0
var near: Array[Source] = []
var callers: Dictionary[String, Call] = {}
var stingers: Array[BedStingers.Stinger] = []
var wanted_calls: Dictionary[String, Call] = {}
var built_callers: Dictionary[String, Call] = {}
var built_stingers: Array[BedStingers.Stinger] = []
var no_calls: Dictionary[String, Call] = {}

func _init(owner_engine: SoundEngine, contexts: Contexts, catalogue: SoundCatalogue = null, table: Variant = null) -> void:
	name = "Points"
	engine = owner_engine
	ports = contexts
	sounds = catalogue if catalogue != null else owner_engine.catalogue()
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
	var recordings: Dictionary[String, SoundCatalogue.Recording] = {}
	for source: Source in sources:
		if sounds.emitter_of(source.id) != NEAREST or heard(source, ear) <= 0.0:
			continue
		if not recordings.has(source.id):
			recordings[source.id] = engine.recording(sounds, source.id)
		var recording := recordings[source.id]
		if recording.id.is_empty():
			continue
		source.playing = recording.id
		source.path = recording.path
		var kept: Source = best.get(source.playing)
		if kept == null or source.nearest(ear).distance_squared_to(ear) < kept.nearest(ear).distance_squared_to(ear):
			best[source.playing] = source
	var out: Array[Source] = []
	out.assign(best.values())
	out.sort_custom(func(a: Source, b: Source) -> bool: return heard(a, ear) > heard(b, ear))
	return out.slice(0, LOOPED)

func marked(window: MapWindow, reached: Dictionary[String, int]) -> Array[Source]:
	var out: Array[Source] = []
	if not is_inside_tree() or window == null or reached.is_empty():
		return out
	for group: StringName in SoundMarks.ALL:
		for node: Node in get_tree().get_nodes_in_group(group):
			var spot := node as Node3D
			if spot == null or not spot.is_inside_tree() or not spot.is_visible_in_tree():
				continue
			if reached.has(window.room_of(spot)):
				out.append(Source.new(String(group), spot.global_position))
	return out

func rows_of(map: MapCatalogue, id: String) -> Array:
	return TypedRead.arr(points, RoomKey.of(map, id, RoomKey.Purpose.PORTABLE))

static func floor_of(window: MapWindow, id: String) -> float:
	var view: MapRoomView = window.view_of(id)
	if view != null:
		return view.global_position.y + FigureWalk.offset_of(view)
	return window.to_global(window.center(id)).y

static func way_at(window: MapWindow, id: String, side: String) -> Vector3:
	return at_side(window.global_transform * window.placement(id), side, floor_of(window, id), window.drawn_scale(id))

static func at_side(placed: Transform3D, direction: String, floor_y: float, size: float) -> Vector3:
	var toward: Vector2 = SIDES.get(direction, Vector2.ZERO)
	var at: Vector3 = placed * (Vector3(toward.x, 0.0, toward.y) * Grid.SIZE * 0.5)
	var lift: float = SoundPlace.CHEST
	if direction == WAY_UP:
		lift = ABOVE * size
	elif direction == WAY_DOWN:
		lift = 0.0
	at.y = floor_y + lift
	return at

func written(map: MapCatalogue, window: MapWindow, reached: Dictionary[String, int], ear: Vector3) -> Array[Source]:
	var out: Array[Source] = []
	callers = {}
	if map == null or window == null or reached.is_empty():
		return out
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
			var side: String = str(line[1])
			var source := PointSounds.area(id_of, placed, side, floor_y, size, scale)
			if sounds.emitter_of(id_of) == CALLS:
				if reached[id] <= 1:
					offer_call(source, id, side, ear)
				continue
			out.append(source)
	return out

func offer_call(source: Source, id: String, side: String, ear: Vector3) -> void:
	var kept: Call = callers.get(source.id)
	var fixed: bool = SIDES.has(side) or side == UP or side == DOWN
	if fixed:
		var close: float = closeness(source, source.at.distance_to(ear))
		if close <= 0.0 or (kept != null and kept.anchor != null and close <= closeness(kept.anchor, kept.anchor.at.distance_to(ear))):
			return
	elif kept != null and (kept.anchor != null or kept.scale >= source.scale):
		return
	var call := caller(source.id, source.scale)
	call.room = id
	if fixed:
		call.anchor = source
	callers[source.id] = call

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
	var here: String = RoomHearing.listener_room(ports.body_view)
	var map: MapCatalogue = ports.map.catalogue()
	if here != room or map != catalogue or since >= RoomHearing.PICK_EVERY:
		since = 0.0
		room = here
		catalogue = map
		var window: MapWindow = ports.map.window()
		var doors := ports.session.readers.doors as RoomHearing.DoorStateScript
		var reached := RoomHearing.reached(map, here, doors)
		var sources: Array[Source] = marked(window, reached)
		sources.append_array(written(map, window, reached, ear))
		near = chosen(sources, ear)
		hold(near)
		for voice: Voice in calls:
			if voice.source != null and not voice.source.room.is_empty() and reached.get(voice.source.room, RoomHearing.RINGS) > 1:
				voice.want = 0.0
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
			start(voice, source, true)
			continue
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

func start(voice: Voice, source: Source, faded: bool) -> void:
	var at: Vector3 = source.at
	voice.source = source
	voice.sound = source.playing
	voice.path = source.path
	voice.gain = 0.0 if faded else 1.0
	voice.want = 1.0
	voice.held = 0.0
	voice.from = at
	voice.to = at
	voice.moved = 1.0
	voice.player.global_position = at
	voice.player.stream = null
	voice.ticket = engine.request(source.id, source.path, arrived.bind(voice))
	engine.read_audio(voice.ticket)

func arrived(stream: AudioStream, voice: Voice) -> void:
	if stream == null:
		silence(voice)
		return
	voice.ticket.stream = SoundEngine.for_playback(stream, sounds.looped(voice.sound))

func call_round(ear: Vector3) -> void:
	var wanted: Dictionary[String, Call] = no_calls if SoundMix.ambience_off(engine.settings) else calls_wanted()
	for key: String in due.keys():
		if not wanted.has(key):
			due.erase(key)
	for key: String in wanted:
		var call: Call = wanted[key]
		if not due.has(key):
			if sounds.playable(call.id).is_empty():
				continue
			due[key] = clock + TypedRead.num_of(call.wait.call())
			continue
		if clock < float(due[key]):
			continue
		var voice: Voice = free_voice(calls)
		if voice == null:
			continue
		due[key] = clock + TypedRead.num_of(call.wait.call())
		var recording := engine.recording(sounds, call.id, rng)
		if recording.id.is_empty():
			continue
		var at: Vector3 = call_place(ear, call)
		var source := Source.new(call.id, at, call.scale)
		source.room = call.room
		if closeness(source, at.distance_to(ear)) <= 0.0:
			continue
		source.playing = recording.id
		source.path = recording.path
		source.gain = call.gain
		source.span = call.span
		start(voice, source, call.span > 0.0)

func calls_wanted() -> Dictionary[String, Call]:
	if is_same(built_callers, callers) and is_same(built_stingers, stingers):
		return wanted_calls
	built_callers = callers
	built_stingers = stingers
	wanted_calls = {}
	for id: String in callers:
		wanted_calls[id] = callers[id]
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

func call_place(ear: Vector3, call: Call) -> Vector3:
	if call.anchor != null:
		return call.anchor.at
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
	var gain: float = voice.gain * sounds.gain_of(voice.source.id) * voice.source.gain
	SoundMix.apply_distance(voice.player, gain, close)
	if voice.player.stream != null:
		return
	var looped: bool = sounds.looped(voice.sound)
	var stream: AudioStream = voice.ticket.stream
	if stream == null:
		return
	voice.ticket = null
	voice.player.stream = stream
	voice.player.play(rng.randf_range(0.0, stream.get_length()) if looped else 0.0)

func renew() -> void:
	for voice: Voice in loops:
		silence(voice)
	for voice: Voice in calls:
		silence(voice)

func silence(voice: Voice) -> void:
	if voice.ticket != null:
		voice.ticket.cancel()
		voice.ticket = null
	voice.player.stop()
	voice.player.stream = null
	voice.source = null
	voice.sound = ""
	voice.path = ""
	voice.gain = 0.0
	voice.want = 0.0
	voice.held = 0.0
