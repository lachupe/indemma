class_name DeckArms
extends RefCounted
const LapSpy_deck_arms = preload("res://tools/lap_spy.gd")

const DECK: String = "bridge"
const WET: String = "water_and_under"
const MODEL_LOOKS: Dictionary = {"br1219_stone_arch": "stone", "br1219_plank_rotten": "plank_ruined",
	"br1219_narrow_weathered_stone": "stone_bare", "br1219_fallen_trunk": "log", "ks2_dwarven_causeway_span": "stone",
	"br1219_ruined_stone": "stone_ruined", "br1219_elven_ornate": "marble", "lorien_stone_bridge": "marble", "br1219_web": "web", "opening_last_bridge": "stone",
	"opening_durins_bridge": "stone_bare"}

static func ways_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, known: Array[Dictionary]) -> PackedVector3Array:
	LapSpy_deck_arms.lap("deck_arms:12")
	var ways := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	LapSpy_deck_arms.lap("deck_arms:13")
	var deck: String = level_deck(catalogue, overlay, id)
	LapSpy_deck_arms.lap("deck_arms:14")
	if deck.is_empty():
		LapSpy_deck_arms.lap("deck_arms:15")
		return ways
	LapSpy_deck_arms.lap("deck_arms:16")
	var pinned: int = Grid.SIDES.find(PropNames.side_of(deck))
	LapSpy_deck_arms.lap("deck_arms:17")
	var back: Basis = RectIndex.shape_back_of(catalogue.layout, id)
	LapSpy_deck_arms.lap("deck_arms:18")
	for side: int in range(4):
		LapSpy_deck_arms.lap("deck_arms:19")
		if pinned >= 0 and side % 2 == pinned % 2:
			LapSpy_deck_arms.lap("deck_arms:20")
			continue
		LapSpy_deck_arms.lap("deck_arms:21")
		if not TypedRead.arr(known[side], "targets").any(func(other: Variant) -> bool: return dry(catalogue, id, str(other))):
			LapSpy_deck_arms.lap("deck_arms:22")
			continue
		LapSpy_deck_arms.lap("deck_arms:23")
		var toward: Vector3 = known[side]["toward"]
		LapSpy_deck_arms.lap("deck_arms:24")
		ways[side] = Vector3(toward.x, Grid.SIZE * 0.5 / (back.x.x if side % 2 == 0 else back.z.z), toward.z)
	LapSpy_deck_arms.lap("deck_arms:25")
	return ways

static func level_deck(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	LapSpy_deck_arms.lap("deck_arms:28")
	if overlay == null or not BakedRooms.record(catalogue, id, "waterfront_deck").is_empty():
		LapSpy_deck_arms.lap("deck_arms:29")
		return ""
	LapSpy_deck_arms.lap("deck_arms:30")
	var deck: String = deck_of(catalogue, overlay, id)
	LapSpy_deck_arms.lap("deck_arms:31")
	return deck if PropNames.kind_of(deck) == DECK and level_road(catalogue, id) else ""

static func deck_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	LapSpy_deck_arms.lap("deck_arms:34")
	for item: Dictionary in DeckShape.one_deck(overlay.room_items(catalogue, id, false), {}):
		LapSpy_deck_arms.lap("deck_arms:35")
		if DeckShape.is_deck(item):
			LapSpy_deck_arms.lap("deck_arms:36")
			return str(item["prop"])
	LapSpy_deck_arms.lap("deck_arms:37")
	return ""

static func level_road(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_deck_arms.lap("deck_arms:40")
	if catalogue.layout.ground.deck_arch(id) > 0.0:
		LapSpy_deck_arms.lap("deck_arms:41")
		return false
	LapSpy_deck_arms.lap("deck_arms:42")
	var model: String = PropLooks.bridge_model(OverlayKeys.stable_key(catalogue, id))
	LapSpy_deck_arms.lap("deck_arms:43")
	return model.is_empty() or model in BridgeModel.JUNCTION_PIECES or MODEL_LOOKS.has(model)

static func dry(catalogue: MapCatalogue, id: String, other: String) -> bool:
	LapSpy_deck_arms.lap("deck_arms:46")
	return other != id and not BakedRooms.water_terrain(catalogue, other) in Vocab.terrain(WET) and not catalogue.layout.undrawn(other)

static func rows(room: MapRoomView, yaw: float) -> Array[Vector3]:
	LapSpy_deck_arms.lap("deck_arms:49")
	var result: Array[Vector3] = []
	LapSpy_deck_arms.lap("deck_arms:50")
	if room.shell_facts == null:
		LapSpy_deck_arms.lap("deck_arms:51")
		return result
	LapSpy_deck_arms.lap("deck_arms:52")
	var unturn := Basis(Vector3.UP, -yaw)
	LapSpy_deck_arms.lap("deck_arms:53")
	var half: float = WayShape.deck_width() / 2.0
	LapSpy_deck_arms.lap("deck_arms:54")
	for side: int in range(4):
		LapSpy_deck_arms.lap("deck_arms:55")
		var way: Vector3 = room.shell_facts.deck_ways[side]
		LapSpy_deck_arms.lap("deck_arms:56")
		var out: Vector3 = unturn * room.normals[side]
		LapSpy_deck_arms.lap("deck_arms:57")
		if way.y <= 0.0 or absf(out.z) < 0.5:
			LapSpy_deck_arms.lap("deck_arms:58")
			continue
		LapSpy_deck_arms.lap("deck_arms:59")
		var along: float = (unturn * Vector3(way.x, 0.0, way.z)).x
		LapSpy_deck_arms.lap("deck_arms:60")
		result.append(Vector3(along - half, along + half, signf(out.z) * way.y))
	LapSpy_deck_arms.lap("deck_arms:61")
	return result
