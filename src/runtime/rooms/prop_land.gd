class_name PropLand
extends RefCounted
## The water guard of the props (the user, 2026-11-01: trees stood in the middle of rivers): what grows on land (a
## kind's `on_land` in data/props/rules.json: a tree, a bush, crops, a hedge, flowers) never stands in the own water of a
## river's or a lake's room; on its bank, or not at all. Reeds and lilies are not `on_land`. The bake drops such kinds on
## the bottom of the water and counts those in rivers (tools/props_bake.py, WATER_GUARD).

## The slot `slot` of an item of `spec` kept off the water (on_water()): itself, another on the bank (land_slot()), or
## {}. A hand's place and a kind that is not `on_land` stay.
static func off_water(room: MapRoomView, catalogue: MapCatalogue, sides: Array[Dictionary], spec: Dictionary,
		taken: Array[Vector3], item: Dictionary, slot: Dictionary, seeded_with: int) -> Dictionary:
	if slot.is_empty() or not bool(spec.get("on_land", false)) or bool(item.get("by_hand", false)) \
			or not on_water(room, catalogue, slot):
		return slot
	return land_slot(room, catalogue, sides, spec, taken, seeded_with)

## The terrains whose room is a river's or a lake's own water with a bank drawn along its sides (PropSlots.water_slot()): what
## grows on land (a kind's `on_land`) stands on that bank only. The shallows (a marsh, an island, a flooded field) are
## ground with water on it, where trees and reeds grow.
const BANKED_TERRAINS: Array[String] = ["WATER", "RAPIDS"]

## Whether a slot in a river's or a lake's room (BANKED_TERRAINS) has its middle on the room's own water and not on its
## bank: by the water the floor paints (GroundField.water_margin(), as PropSlots.ashore() reads it), or where it paints none, more
## than PropSlots.BANK in from every side with no water across it. A bridge's or a waterfront deck's room stands things on the deck.
static func on_water(room: MapRoomView, catalogue: MapCatalogue, slot: Dictionary) -> bool:
	if not BakedRooms.water_terrain(catalogue, room.id) in BANKED_TERRAINS or room.bridge or not room.deck_front.is_empty():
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

## A slot on the bank of a river's or a lake's room for what grows on land (on_water()): a few more draws of the
## kind's places with the prop's own seed, the first on land; {} where none is (a lake's middle has no bank).
static func land_slot(room: MapRoomView, catalogue: MapCatalogue, sides: Array[Dictionary], spec: Dictionary,
		taken: Array[Vector3], seeded_with: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seeded_with + 1
	for draw: int in range(6):
		var slot: Dictionary = PropSlots.find_slot(room, sides, spec, taken, rng)
		if not slot.is_empty() and not on_water(room, catalogue, slot):
			return slot
	return {}
