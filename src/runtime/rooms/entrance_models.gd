class_name EntranceModels
extends RefCounted

# Which Meshy model draws the way into an instance (TODO FEAT.7), in place of PortalIcon's own shape: a ruined arch or a
# ruined passageway where the place is a ruin, a broken castle's keep or wall for a keep, its tower for a tower, and a
# gate of skulls for a gate or a door in an orcish or evil place. The BAKE chooses and seats it (B3 step 2b-2, bake/entrance_fronts.py):
# - a hand's choice wins: the space's overlay `model`, the res:// path of a .glb (PortalIcon.build_model()), or BUILT
#   for the icon's own shape;
# - else one of the pieces of the look the bake read for the way (the edge's portal `entrance_model`: what the place is, by its icon, its
#   kind, whether it is dark, its region and its words; FEAT.217), by a hash of the space's stored number
#   so that a place keeps its model from one run to the next and places of a look vary among its models: the row of the way in
#   mouth_seats.json `buildings` names it (`entrance`), BuildingFront.shown_of() hands it to PortalIcon. The game picks nothing.
# A cave's mouth (the opening cut into the rock or knoll the bake raised, CaveMouth.build_cave()), a barrow, a hobbit-hole, a town, a village, a ship, a waymark, the head of a stair and the rim of a
# shaft keep their own shapes, and so does a small dark tower. A dark tower on a wide footprint is the dark keep
# and a cave entered through a door a rock face with a door, both the bake's (portal `entrance_model`, DoorLook).

## A space's `model` that keeps the icon's own shape where a model would be chosen (OverlaySchema.valid_model()).
const BUILT: String = OverlaySchema.MODEL_BUILT
## The looks of a tower, which stands as tall as the kit's tower would (PortalIcon.tower_size()).
const TOWER_LOOKS: Array[String] = ["tower", "ruined_tower", "white_tower"]
## The portal pieces of a town or village drawn as its model: the city draws its own gate (bake/building_fronts.py, BuildingFront.add_gate()),
## no cover of the side's before it (its rows say drawer "model:", so no WayObject draws there, FIX.794).
const CITY_PIECES: Array[String] = ["town", "village"]
## How tall a model of a look stands at the most where its piece names nothing (its `entrance.tallest`), in units.
const TALLEST: float = 8.0

## The installed pieces that may draw a place of `look` (their `entrance.looks` in data/props/imported_pieces.json), by
## name.
static func pieces_of(look: String) -> Array[String]:
	var found: Array[String] = []
	var pieces: Dictionary = NatureKit.imported_pieces()
	for piece: String in pieces:
		var entrance: Dictionary = (pieces[piece] as Dictionary).get("entrance", {})
		if look in (entrance.get("looks", []) as Array) and ResourceLoader.exists(NatureKit.path_of(piece)):
			found.append(piece)
	found.sort()
	return found

## The look a piece was chosen for (its first), and the most it stands tall, in units.
static func look_of_piece(piece: String) -> String:
	var looks: Array = (NatureKit.entry_of(piece).get("entrance", {}) as Dictionary).get("looks", [])
	return str(looks[0]) if not looks.is_empty() else ""

static func tallest_of(piece: String) -> float:
	return float((NatureKit.entry_of(piece).get("entrance", {}) as Dictionary).get("tallest", TALLEST))

## The way in a model of the space `record` stands at, {"room", "dir", "to"}: `way` where the caller gives it (the
## Portal its root stands at, LocalSpaceRoot.entry), else the space's main way (MapLayout.front_way()); {} with no map.
static func way_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary) -> Dictionary:
	if not way.is_empty() or catalogue == null:
		return way
	return catalogue.layout.front_way(StringName(str(record.get("id", ""))))
