class_name PropLand
extends RefCounted
const LapSpy_prop_land = preload("res://tools/lap_spy.gd")

const _ASHORE: JSON = preload("res://data/props/ashore.json")

class DryPlaces:
	extends RefCounted

	var room: MapRoomView
	var catalogue: MapCatalogue
	var _grid: FloatingGrid
	var _places: Dictionary = {}

	func _init(view: MapRoomView, map: MapCatalogue) -> void:
		room = view
		catalogue = map

	func grid() -> FloatingGrid:
		if _grid == null:
			_grid = FloatingGrid.new(room, catalogue)
		return _grid

	func of(spec: Dictionary) -> Array[Dictionary]:
		var radius: float = float(spec.get("footprint", 0.5))
		if not _places.has(radius):
			var found: Array[Dictionary] = []
			for candidate: Dictionary in PropSlots.gap_slots(radius):
				if PropLand.dry(grid(), spec, candidate):
					found.append(candidate)
			_places[radius] = found
		var places: Array[Dictionary] = _places[radius]
		return places

static func off_water(room: MapRoomView, catalogue: MapCatalogue, sides: Array[Dictionary], spec: Dictionary,
		taken: Array[Vector3], item: Dictionary, slot: Dictionary, seeded_with: int, dry_places: DryPlaces) -> Dictionary:
	LapSpy_prop_land.lap("prop_land:36")
	if slot.is_empty() or bool(item.get("by_hand", false)):
		LapSpy_prop_land.lap("prop_land:37")
		return slot
	LapSpy_prop_land.lap("prop_land:38")
	if bool(spec.get("on_land", false)):
		LapSpy_prop_land.lap("prop_land:39")
		return land_slot(room, catalogue, sides, spec, taken, seeded_with) if on_water(room, catalogue, slot) else slot
	LapSpy_prop_land.lap("prop_land:40")
	if named_ashore(item) and banked(room, catalogue):
		LapSpy_prop_land.lap("prop_land:41")
		return drawn_ashore(dry_places, spec, taken, item, slot)
	LapSpy_prop_land.lap("prop_land:42")
	return slot

static func named_ashore(item: Dictionary) -> bool:
	LapSpy_prop_land.lap("prop_land:45")
	var rules: Dictionary = _ASHORE.data
	LapSpy_prop_land.lap("prop_land:46")
	var kinds: Array = rules["kinds"]
	LapSpy_prop_land.lap("prop_land:47")
	if not PropNames.kind_of(str(item.get("prop", ""))) in kinds:
		LapSpy_prop_land.lap("prop_land:48")
		return false
	LapSpy_prop_land.lap("prop_land:49")
	var said: String = "%s %s" % [item.get("where", ""), item.get("evidence", "")]
	LapSpy_prop_land.lap("prop_land:50")
	return WordLists.compiled(str(rules["ashore"])).search(said) != null and WordLists.compiled(str(rules["afloat"])).search(said) == null

static func drawn_ashore(dry_places: DryPlaces, spec: Dictionary, taken: Array[Vector3], item: Dictionary, slot: Dictionary) -> Dictionary:
	LapSpy_prop_land.lap("prop_land:53")
	var toward: String = PropNames.side_of(str(item["prop"]))
	LapSpy_prop_land.lap("prop_land:54")
	var was_dry: bool = dry(dry_places.grid(), spec, slot)
	LapSpy_prop_land.lap("prop_land:55")
	if was_dry and PropSlots.on_named_side(slot, toward):
		LapSpy_prop_land.lap("prop_land:56")
		return slot
	LapSpy_prop_land.lap("prop_land:57")
	var aim: Vector3 = PropSlots.toward_direction(toward) * (Grid.SIZE / 2)
	LapSpy_prop_land.lap("prop_land:58")
	var from: Vector3 = slot["position"]
	LapSpy_prop_land.lap("prop_land:59")
	var best: Dictionary = slot
	LapSpy_prop_land.lap("prop_land:60")
	var best_named: bool = false
	LapSpy_prop_land.lap("prop_land:61")
	var best_off: float = from.distance_squared_to(aim) if was_dry else INF
	LapSpy_prop_land.lap("prop_land:62")
	for candidate: Dictionary in dry_places.of(spec):
		LapSpy_prop_land.lap("prop_land:63")
		var named: bool = PropSlots.on_named_side(candidate, toward)
		LapSpy_prop_land.lap("prop_land:64")
		if best_named and not named:
			LapSpy_prop_land.lap("prop_land:65")
			continue
		LapSpy_prop_land.lap("prop_land:66")
		var at: Vector3 = candidate["position"]
		LapSpy_prop_land.lap("prop_land:67")
		var off: float = at.distance_squared_to(from if named else aim)
		LapSpy_prop_land.lap("prop_land:68")
		if (named == best_named and off >= best_off) or not PropSlots.usable(dry_places.room, candidate, spec, taken):
			LapSpy_prop_land.lap("prop_land:69")
			continue
		LapSpy_prop_land.lap("prop_land:70")
		best = candidate.duplicate()
		LapSpy_prop_land.lap("prop_land:71")
		best_named = named
		LapSpy_prop_land.lap("prop_land:72")
		best_off = off
	LapSpy_prop_land.lap("prop_land:73")
	return best

static func dry(grid: FloatingGrid, spec: Dictionary, slot: Dictionary) -> bool:
	LapSpy_prop_land.lap("prop_land:76")
	for circle: Vector3 in PropSlots.footprints(spec, slot):
		LapSpy_prop_land.lap("prop_land:77")
		for rim: Vector2 in PropSlots.FLOAT_RIM:
			LapSpy_prop_land.lap("prop_land:78")
			if grid.wet_at(Vector3(circle.x + rim.x * circle.z, 0.0, circle.y + rim.y * circle.z)):
				LapSpy_prop_land.lap("prop_land:79")
				return false
	LapSpy_prop_land.lap("prop_land:80")
	return true

static func banked(room: MapRoomView, catalogue: MapCatalogue) -> bool:
	LapSpy_prop_land.lap("prop_land:83")
	return Vocab.has_terrain("open_water", BakedRooms.water_terrain(catalogue, room.id)) and not room.bridge and room.deck_front.is_empty()

static func on_water(room: MapRoomView, catalogue: MapCatalogue, slot: Dictionary) -> bool:
	LapSpy_prop_land.lap("prop_land:86")
	if not banked(room, catalogue):
		LapSpy_prop_land.lap("prop_land:87")
		return false
	LapSpy_prop_land.lap("prop_land:88")
	var at: Vector3 = slot["position"]
	LapSpy_prop_land.lap("prop_land:89")
	var inputs: Dictionary = GroundField.inputs_of(room)
	LapSpy_prop_land.lap("prop_land:90")
	if not inputs.has("pool") and room.has_meta("pool"):
		LapSpy_prop_land.lap("prop_land:91")
		inputs["pool"] = room.get_meta("pool")
	LapSpy_prop_land.lap("prop_land:92")
	if GroundField.paints_line(inputs):
		LapSpy_prop_land.lap("prop_land:93")
		return GroundField.water_margin(inputs, Vector2(at.x, at.z) * room.ground_facts.relief_scale) > 0.0
	LapSpy_prop_land.lap("prop_land:94")
	var kinds: Vector4 = BakedRooms.vector(catalogue, room.id, "water_kinds")
	LapSpy_prop_land.lap("prop_land:95")
	var half: float = Grid.SIZE / 2
	LapSpy_prop_land.lap("prop_land:96")
	var towards: Array[float] = [-at.x, -at.z, at.x, at.z]
	LapSpy_prop_land.lap("prop_land:97")
	for side: int in range(4):
		LapSpy_prop_land.lap("prop_land:98")
		if kinds[side] == 0.0 and towards[side] > half - PropSlots.BANK:
			LapSpy_prop_land.lap("prop_land:99")
			return false
	LapSpy_prop_land.lap("prop_land:100")
	return true

static func land_slot(room: MapRoomView, catalogue: MapCatalogue, sides: Array[Dictionary], spec: Dictionary,
		taken: Array[Vector3], seeded_with: int) -> Dictionary:
	LapSpy_prop_land.lap("prop_land:104")
	var rng := RandomNumberGenerator.new()
	LapSpy_prop_land.lap("prop_land:105")
	rng.seed = seeded_with + 1
	LapSpy_prop_land.lap("prop_land:106")
	for draw: int in range(6):
		LapSpy_prop_land.lap("prop_land:107")
		var slot: Dictionary = PropSlots.find_slot(room, sides, spec, taken, rng)
		LapSpy_prop_land.lap("prop_land:108")
		if not slot.is_empty() and not on_water(room, catalogue, slot):
			LapSpy_prop_land.lap("prop_land:109")
			return slot
	LapSpy_prop_land.lap("prop_land:110")
	return {}
