class_name PropLand
extends RefCounted

const _ASHORE: JSON = preload("res://data/props/ashore.json")

class DryPlaces:
	extends RefCounted

	var room: MapRoomView
	var catalogue: MapCatalogue
	var _grid: PropSlots.FloatingGrid
	var _places: Dictionary = {}

	func _init(view: MapRoomView, map: MapCatalogue) -> void:
		room = view
		catalogue = map

	func grid() -> PropSlots.FloatingGrid:
		if _grid == null:
			_grid = PropSlots.FloatingGrid.new(room, catalogue)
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
	if slot.is_empty() or bool(item.get("by_hand", false)):
		return slot
	if bool(spec.get("on_land", false)):
		return land_slot(room, catalogue, sides, spec, taken, seeded_with) if on_water(room, catalogue, slot) else slot
	if named_ashore(item) and banked(room, catalogue):
		return drawn_ashore(dry_places, spec, taken, item, slot)
	return slot

static func named_ashore(item: Dictionary) -> bool:
	var rules: Dictionary = _ASHORE.data
	var kinds: Array = rules["kinds"]
	if not PropNames.kind_of(str(item.get("prop", ""))) in kinds:
		return false
	var said: String = "%s %s" % [item.get("where", ""), item.get("evidence", "")]
	return WordLists.compiled(str(rules["ashore"])).search(said) != null and WordLists.compiled(str(rules["afloat"])).search(said) == null

static func drawn_ashore(dry_places: DryPlaces, spec: Dictionary, taken: Array[Vector3], item: Dictionary, slot: Dictionary) -> Dictionary:
	var toward: String = PropNames.side_of(str(item["prop"]))
	var was_dry: bool = dry(dry_places.grid(), spec, slot)
	if was_dry and PropSlots.on_named_side(slot, toward):
		return slot
	var aim: Vector3 = PropSlots.toward_direction(toward) * (Grid.SIZE / 2)
	var from: Vector3 = slot["position"]
	var best: Dictionary = slot
	var best_named: bool = false
	var best_off: float = from.distance_squared_to(aim) if was_dry else INF
	for candidate: Dictionary in dry_places.of(spec):
		var named: bool = PropSlots.on_named_side(candidate, toward)
		if best_named and not named:
			continue
		var at: Vector3 = candidate["position"]
		var off: float = at.distance_squared_to(from if named else aim)
		if (named == best_named and off >= best_off) or not PropSlots.usable(dry_places.room, candidate, spec, taken):
			continue
		best = candidate.duplicate()
		best_named = named
		best_off = off
	return best

static func dry(grid: PropSlots.FloatingGrid, spec: Dictionary, slot: Dictionary) -> bool:
	for circle: Vector3 in PropSlots.footprints(spec, slot):
		for rim: Vector2 in PropSlots.FLOAT_RIM:
			if grid.wet_at(Vector3(circle.x + rim.x * circle.z, 0.0, circle.y + rim.y * circle.z)):
				return false
	return true

static func banked(room: MapRoomView, catalogue: MapCatalogue) -> bool:
	return Vocab.has_terrain("open_water", BakedRooms.water_terrain(catalogue, room.id)) and not room.bridge and room.deck_front.is_empty()

static func on_water(room: MapRoomView, catalogue: MapCatalogue, slot: Dictionary) -> bool:
	if not banked(room, catalogue):
		return false
	var at: Vector3 = slot["position"]
	var inputs: Dictionary = GroundField.inputs_of(room)
	if not inputs.has("pool") and room.has_meta("pool"):
		inputs["pool"] = room.get_meta("pool")
	if GroundField.paints_line(inputs):
		return GroundField.water_margin(inputs, Vector2(at.x, at.z) * room.ground_facts.relief_scale) > 0.0
	var kinds: Vector4 = BakedRooms.vector(catalogue, room.id, "water_kinds")
	var half: float = Grid.SIZE / 2
	var towards: Array[float] = [-at.x, -at.z, at.x, at.z]
	for side: int in range(4):
		if kinds[side] == 0.0 and towards[side] > half - PropSlots.BANK:
			return false
	return true

static func land_slot(room: MapRoomView, catalogue: MapCatalogue, sides: Array[Dictionary], spec: Dictionary,
		taken: Array[Vector3], seeded_with: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seeded_with + 1
	for draw: int in range(6):
		var slot: Dictionary = PropSlots.find_slot(room, sides, spec, taken, rng)
		if not slot.is_empty() and not on_water(room, catalogue, slot):
			return slot
	return {}
