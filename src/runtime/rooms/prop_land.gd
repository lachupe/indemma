class_name PropLand
extends RefCounted

static var ASHORE_WORDS: RegEx = RegEx.create_from_string(r"(?i)\b(?:banks?|shores?|shoreline|ledges?|slopes?|ashore)\b")
static var AFLOAT_WORDS: RegEx = RegEx.create_from_string(r"(?i)\b(?:float\w*|afloat|drifting|sunken|submerged|waterlogged)\b|\bdisappear\w*\s+into\b|" \
		+ r"\b(?:in|into|on|under|across)\s+(?:the\s+)?(?:[\w-]+\s+)?(?:waters?|stream|river|current|surface|pools?)\b(?![\s-]*(?:bank|shore|edge|side))")

static func off_water(room: MapRoomView, catalogue: MapCatalogue, sides: Array[Dictionary], spec: Dictionary,
		taken: Array[Vector3], item: Dictionary, slot: Dictionary, seeded_with: int) -> Dictionary:
	if slot.is_empty() or bool(item.get("by_hand", false)):
		return slot
	var grows: bool = bool(spec.get("on_land", false))
	var lies: bool = bool(spec.get("lies_ashore", false)) and named_ashore(item)
	if not (grows or lies) or not on_water(room, catalogue, slot):
		return slot
	var bank: Dictionary = land_slot(room, catalogue, sides, spec, taken, seeded_with)
	return slot if bank.is_empty() and not grows else bank

static func named_ashore(item: Dictionary) -> bool:
	var said: String = "%s %s" % [item.get("where", ""), item.get("evidence", "")]
	return ASHORE_WORDS.search(said) != null and AFLOAT_WORDS.search(said) == null

static func on_water(room: MapRoomView, catalogue: MapCatalogue, slot: Dictionary) -> bool:
	if not Vocab.has_terrain("open_water", BakedRooms.water_terrain(catalogue, room.id)) or room.bridge or not room.deck_front.is_empty():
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
