class_name DeckArms
extends RefCounted

const DECK: String = "bridge"
const WET: String = "water_and_under"
const MODEL_LOOKS: Dictionary = {"br1219_stone_arch": "stone", "br1219_plank_rotten": "plank_ruined",
	"br1219_narrow_weathered_stone": "stone_bare", "br1219_fallen_trunk": "log", "ks2_dwarven_causeway_span": "stone",
	"br1219_ruined_stone": "stone_ruined", "br1219_elven_ornate": "marble", "br1219_web": "web", "opening_last_bridge": "stone",
	"opening_durins_bridge": "stone_bare"}

static func ways_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, known: Array[Dictionary]) -> Array[Vector3]:
	var ways: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var deck: String = level_deck(catalogue, overlay, id)
	if deck.is_empty():
		return ways
	var pinned: int = Grid.SIDES.find(PropNames.side_of(deck))
	var back: Basis = RectIndex.shape_back_of(catalogue.layout, id)
	for side: int in range(4):
		if pinned >= 0 and side % 2 == pinned % 2:
			continue
		if not TypedRead.arr(known[side], "targets").any(func(other: Variant) -> bool: return dry(catalogue, id, str(other))):
			continue
		var toward: Vector3 = known[side]["toward"]
		ways[side] = Vector3(toward.x, Grid.SIZE * 0.5 / (back.x.x if side % 2 == 0 else back.z.z), toward.z)
	return ways

static func level_deck(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	if overlay == null or not BakedRooms.record(catalogue, id, "waterfront_deck").is_empty():
		return ""
	var deck: String = deck_of(catalogue, overlay, id)
	return deck if PropNames.kind_of(deck) == DECK and level_road(catalogue, id) else ""

static func deck_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	for item: Dictionary in DeckShape.one_deck(overlay.room_items(catalogue, id, false), {}):
		if DeckShape.is_deck(item):
			return str(item["prop"])
	return ""

static func level_road(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue.layout.ground.deck_arch(id) > 0.0:
		return false
	var key: String = OverlayKeys.stable_key(catalogue, id)
	var model: String = PropLooks.bridge_model(key)
	return model.is_empty() or (MODEL_LOOKS.has(model) and not PropLooks.bridge_fit(key).has(BridgeModel.FIT_ARCH))

static func dry(catalogue: MapCatalogue, id: String, other: String) -> bool:
	return other != id and not BakedRooms.water_terrain(catalogue, other) in Vocab.terrain(WET) and not BakedRooms.deathtrap(catalogue, other)

static func rows(room: MapRoomView, yaw: float) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if room.shell_facts == null:
		return result
	var unturn := Basis(Vector3.UP, -yaw)
	var half: float = WayShape.deck_width() / 2.0
	for side: int in range(4):
		var way: Vector3 = room.shell_facts.deck_ways[side]
		var out: Vector3 = unturn * room.normals[side]
		if way.y <= 0.0 or absf(out.z) < 0.5:
			continue
		var along: float = (unturn * Vector3(way.x, 0.0, way.z)).x
		result.append(Vector3(along - half, along + half, signf(out.z) * way.y))
	return result

static func build(parent: Node3D, look: String, openings: Array, width: float) -> void:
	for arm: Rect2 in PropSlots.deck_rects(0, openings, width).slice(1):
		var at: Vector2 = arm.get_center()
		ObjectBridges.build_arm(parent, str(ObjectBridges.TURN_LOOKS.get(look, look)), Vector3(at.x, 0.0, at.y),
			-signf(at.y) * PI / 2.0, arm.size.y / ObjectBridges.DECK_LENGTH, [], width)
