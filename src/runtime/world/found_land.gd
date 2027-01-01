class_name FoundLand
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const STATE: StringName = &"found_land"
const JOB: StringName = &"found_land"
const PATCHES: String = "hidden_patch"
const FOOTPRINT: String = "hidden_laid"
const FACE_WORDS: String = "fw"
const PARTS: Array[Array] = [["h", &"fine", 1, true], ["c", &"cuts", 1, false], ["f", &"faces", 2, false]]

signal changed(areas: Dictionary[String, Rect2], cuts: Array[Vector2i], faced: Array[String])

var threaded: bool = true
var hidden: Array = []
var _jobs := JobQueue.new()
var _busy: bool = false
var _seen: Array = []
var _surface: WorldSurfaceScript = null
var _read_for: Array = []
var _seats: Dictionary = {}

func follow(catalogue: MapCatalogue, surface: WorldSurfaceScript, ground: GroundHeight) -> void:
	_jobs.poll(1)
	if catalogue == null or surface == null or not surface.loaded or surface.fine == null:
		return
	var read_for: Array = [catalogue.get_instance_id(), surface.get_instance_id()]
	if read_for != _read_for:
		_read_for = read_for
		_seats = BuriedWays.seats(catalogue)
		hidden = BuriedWays.covered_keys(_seats)
	if hidden.is_empty():
		return
	if not is_same(surface, _surface):
		_jobs.bump(JOB)
		_busy = false
		_seen = []
		_surface = surface
	var state: Dictionary = state_of(surface)
	if not catalogue.has_meta(BuriedWays.LAID):
		publish(catalogue, surface, state)
	if ground != null and ground.land.surface == surface and ground.land.image != surface.fine:
		ground.hold(GroundLand.of_surface(surface))
	if _busy:
		return
	var laid: Dictionary = state["laid"]
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var seen: Array = [catalogue.get_instance_id(), policy.map_revision, policy.enabled, hidden.size()]
	if seen == _seen:
		return
	_seen = seen
	var wanted: Dictionary = {}
	for key: String in hidden:
		if BuriedWays.known(catalogue, key):
			wanted[key] = true
	if wanted.size() == laid.size() and laid.has_all(wanted.keys()):
		publish(catalogue, surface, state)
		return
	_busy = true
	var images: Dictionary = {}
	for part: Array in PARTS:
		images[part[0]] = surface.get(part[1])
	var held: Dictionary = {"catalogue": weakref(catalogue), "surface": surface,
		"ground": weakref(ground) if ground != null else null}
	var west: int = surface.west
	var north: int = surface.north
	_jobs.run(JOB, _jobs.stamp(JOB), laid_over.bind(images, state["record"], TypedRead.dict(_seats, PATCHES),
		TypedRead.dict(_seats, FOOTPRINT), wanted, laid.duplicate()), func(made: Dictionary) -> void:
		take(held, made, west, north))
	if not threaded:
		finish()

func finish() -> void:
	_jobs.drain()
	_jobs.poll()

func close() -> void:
	_jobs.drain(false)

static func state_of(surface: WorldSurfaceScript) -> Dictionary:
	if not surface.has_meta(STATE):
		surface.set_meta(STATE, {"laid": {}, "record": {}, "bare": {}, "faced": {}, "kept": []})
	return surface.get_meta(STATE)

static func publish(catalogue: MapCatalogue, surface: WorldSurfaceScript, state: Dictionary) -> void:
	if catalogue.layout.story != null:
		catalogue.layout.story.found_faces = state["faced"]
	catalogue.set_meta(BuriedWays.LAID, state["laid"])
	var points: Dictionary = state["bare"]
	var faces: Dictionary = state["laid"]
	catalogue.set_meta(BuriedWays.BARE, {} if faces.is_empty() else
		{"points": points, "faces": faces, "west": surface.west, "north": surface.north, "per": WorldSurfaceScript.FINE_PER_CELL})

func take(held: Dictionary, made: Dictionary, west: int, north: int) -> void:
	_busy = false
	_seen = []
	var surface: WorldSurfaceScript = held["surface"]
	var catalogue: MapCatalogue = (held["catalogue"] as WeakRef).get_ref() as MapCatalogue
	if catalogue == null:
		return
	var state: Dictionary = state_of(surface)
	var ground: GroundHeight = (held["ground"] as WeakRef).get_ref() as GroundHeight if held["ground"] != null else null
	var kept: Array = [ground.land if ground != null else null]
	for part: Array in PARTS:
		if (made["images"] as Dictionary).has(part[0]):
			kept.append(surface.get(part[1]))
			surface.set(part[1], made["images"][part[0]])
	if surface.faces_texture != null and surface.faces != null:
		surface.faces_texture.update(surface.faces)
	state["kept"] = kept
	state["laid"] = made["laid"]
	state["record"] = made["record"]
	state["bare"] = made["bare"]
	state["faced"] = made["faced"]
	publish(catalogue, surface, state)
	if ground != null and ground.land.surface == surface:
		ground.hold(GroundLand.of_surface(surface))
	var cuts: Array[Vector2i] = []
	cuts.assign(made["cuts"])
	var boxes: Dictionary[String, Rect2i] = made["boxes"]
	var per: float = float(WorldSurfaceScript.FINE_PER_CELL)
	var areas: Dictionary[String, Rect2] = {}
	for key: String in boxes:
		var box: Rect2i = boxes[key]
		areas[key] = Rect2((west - 0.5 + box.position.x / per) * Grid.SIZE, -(north + 0.5 - box.position.y / per) * Grid.SIZE,
			box.size.x / per * Grid.SIZE, box.size.y / per * Grid.SIZE) if box.has_area() else Rect2()
	var faced: Array[String] = []
	faced.assign(made["turned"])
	changed.emit(areas, cuts, faced)

static func points_of(text: String) -> Array[Array]:
	var out: Array[Array] = []
	for run: String in text.split(";", false):
		var at: String = run.get_slice("=", 0)
		var j: int = at.get_slice(":", 0).to_int()
		var i: int = at.get_slice(":", 1).to_int()
		var words: PackedStringArray = run.get_slice("=", 1).split(",")
		for k: int in words.size():
			out.append([Vector2i(i + k, j), words[k]])
	return out

static func footprint(runs: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for run: String in runs.split(" ", false):
		var j: int = run.get_slice(":", 0).to_int()
		var span: String = run.get_slice(":", 1)
		for i: int in range(span.get_slice("-", 0).to_int(), span.get_slice("-", 1).to_int()):
			out.append(Vector2i(i, j))
	return out

static func faces_of(patches: Dictionary, order: Array) -> Dictionary:
	var faced: Dictionary = {}
	for key: String in order:
		var words: Dictionary = TypedRead.dict(TypedRead.dict(patches, key), FACE_WORDS)
		for room: String in words:
			var chunks: String = str(words[room])
			var sides: Dictionary = faced.get(room, {})
			for at: int in range(0, chunks.length() - 2, 3):
				sides[chunks[at]] = chunks.substr(at + 1, 2)
			faced[room] = sides
	return faced

static func laid_over(images: Dictionary, record: Dictionary, patches: Dictionary, feet: Dictionary, wanted: Dictionary,
		was: Dictionary) -> Dictionary:
	var keys: Array = []
	for key: String in wanted.keys() + was.keys():
		if wanted.has(key) != was.has(key) and not key in keys:
			keys.append(key)
	var order: Array = wanted.keys()
	order.sort()
	var made: Dictionary = {}
	var next: Dictionary = {}
	var cuts: Array = []
	var boxes: Dictionary[String, Rect2i] = {}
	for key: String in keys:
		boxes[key] = Rect2i()
	for part: Array in PARTS:
		var image: Image = images[part[0]]
		if image == null:
			continue
		var name: String = part[0]
		var half: bool = part[3]
		var stride: int = int(part[2]) * (2 if half else 1)
		var data: PackedByteArray = image.get_data()
		var width: int = image.get_width()
		var scale: int = maxi(1, (images["h"] as Image).get_width() / width)
		var plain: Dictionary = record.get(name, {})
		for at: int in plain:
			var bytes: PackedByteArray = plain[at]
			for k: int in stride:
				data[at + k] = bytes[k]
		var held: Dictionary = {}
		for key: String in order:
			for point: Array in points_of(TypedRead.text(TypedRead.dict(patches, key), name)):
				var cell: Vector2i = point[0]
				if cell.x < 0 or cell.y < 0 or cell.x >= width or cell.y >= image.get_height():
					continue
				var at: int = (cell.y * width + cell.x) * stride
				if not held.has(at):
					held[at] = data.slice(at, at + stride)
				var words: PackedStringArray = str(point[1]).split("/")
				for channel: int in mini(words.size(), int(part[2])):
					if half:
						data.encode_half(at + channel * 2, words[channel].to_float())
					else:
						data[at + channel] = words[channel].to_int()
		for key: String in keys:
			for point: Array in points_of(TypedRead.text(TypedRead.dict(patches, key), name)):
				var cell: Vector2i = point[0]
				boxes[key] = widened(boxes[key], cell, scale)
				if name == "c":
					cuts.append(cell)
		next[name] = held
		made[name] = Image.create_from_data(width, image.get_height(), false, image.get_format(), data)
	var bare: Dictionary = {}
	for key: String in order:
		for cell: Vector2i in footprint(TypedRead.text(feet, key)):
			bare[cell] = true
	for key: String in keys:
		for cell: Vector2i in footprint(TypedRead.text(feet, key)):
			boxes[key] = widened(boxes[key], cell, 1)
	return {"images": made, "record": next, "laid": wanted, "bare": bare, "boxes": boxes, "cuts": cuts,
		"faced": faces_of(patches, order), "turned": faces_of(patches, keys).keys()}

static func meets(areas: Array[Rect2], box: Rect2) -> bool:
	for area: Rect2 in areas:
		if box.intersects(area):
			return true
	return false

static func widened(box: Rect2i, cell: Vector2i, scale: int) -> Rect2i:
	var laid := Rect2i(cell * scale, Vector2i.ONE * scale)
	return box.merge(laid) if box.has_area() else laid

static func rooms_under(catalogue: MapCatalogue, areas: Dictionary[String, Rect2]) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var rooms: Dictionary[String, bool] = {}
	for key: String in areas:
		var area: Rect2 = areas[key]
		var room: String = key.get_slice(":", 0)
		if not catalogue.room_table.has(room):
			continue
		rooms[room] = true
		if not area.has_area():
			continue
		area = area.grow(Grid.SIZE / float(WorldSurfaceScript.FINE_PER_CELL))
		var level: int = layout.cell_of(room).z
		for x: int in range(roundi(area.position.x / Grid.SIZE), roundi(area.end.x / Grid.SIZE) + 1):
			for y: int in range(roundi(-area.end.y / Grid.SIZE), roundi(-area.position.y / Grid.SIZE) + 1):
				for z: int in range(level - 1, level + 2):
					for other: Variant in layout.rooms_at(MapLayout.WORLD, Vector3i(x, y, z)):
						rooms[str(other)] = true
	var out: Array[String] = []
	out.assign(rooms.keys())
	return out

static func redraw(window: MapWindow, areas: Dictionary[String, Rect2], faced: Array[String]) -> void:
	var keys: Array[String] = []
	keys.assign(areas.keys())
	var laid: Array[Rect2] = []
	for key: String in keys:
		if areas[key].has_area():
			laid.append(areas[key])
	for hook: Node in window.get_children():
		if hook is WindowHook and not laid.is_empty():
			(hook as WindowHook).land_changed(laid)
	window.renew_ways(keys)
	var rooms: Array[String] = rooms_under(window.catalogue, areas)
	for room: String in faced:
		if window.catalogue.room_table.has(room) and not room in rooms:
			rooms.append(room)
	window.renew_rooms(rooms)
	window.resync_local_spaces()
