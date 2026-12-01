class_name SpaceFloor
extends RefCounted

# What the floors of a local space's rooms are laid with, as the space's overlay entry says (`floor`,
# OverlaySchema.FLOORS; docs/current/map-knowledge.md, "The Pandora map"). The orc city of Goblin-town is a cave
# whose guard rooms, kennels and halls MMapper marks INDOORS or CITY: laid by their terrain they were cobbled like a
# town's streets. Its entry in the generated layer data/overlays/pandora.json says "floor": "cave"
# (tools/pandora_place.py, the area's `place.floor`), and every dry room of it under rock is laid with the cave's rock
# (MapTerrain.lay_floor()); a cell its rooms left is rock too, not a closed house (MapWindow.sync_masses()).
#
# It says what the ground is, not how high it stands. The rooms of a space drawn as a frame already stand level on
# their storeys: a storey times Grid.LEVEL_HEIGHT and the room's own `elevation` (GroundHeight.room_floor(), which reads
# the world's land for the world's rooms alone), whatever the land does where MMapper drew them
# (tests/pandora_noc_smoke.gd holds it).
#
# Pure: functions of the layout handed in, no state, so they may be asked from any thread that may read that layout.

## The cave's own rock under every dry room under rock.
const CAVE: String = "cave"
## Each room's own ground, by its terrain: what an unsaid `floor` means, and what a layer writes to take back a "cave"
## said by a layer under it (a layer cannot unsay a field).
const ROOMS: String = "rooms"

## What the space's own entry says, or "" where it says nothing.
static func stated(layout: MapLayout, space: StringName) -> String:
	if space == MapLayout.WORLD:
		return ""
	return str(TypedRead.dict_of(layout.space(space).get("entry", {})).get("floor", ""))

## What the floors of a space are laid with: what its entry says, else what the space it stands in says (a house
## in a cave city stands on the cave's floor), ROOMS where none says anything.
static func of_space(layout: MapLayout, space: StringName) -> String:
	var steps: int = 0
	while space != MapLayout.WORLD and steps < 16:
		var said: String = stated(layout, space)
		if not said.is_empty():
			return said
		space = layout.parent_of(space)
		steps += 1
	return ROOMS

## What the floor of a room is laid with, by the space that holds it (MapLayout.space_of()).
static func of_room(layout: MapLayout, id: String) -> String:
	return of_space(layout, layout.space_of(id))

## Whether a room's floor is a cave's (CAVE).
static func cave(layout: MapLayout, id: String) -> bool:
	return of_room(layout, id) == CAVE
