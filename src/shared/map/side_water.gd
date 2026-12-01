class_name SideWater
extends RefCounted
## Water under a side (FEAT.144 T3/T8, one rule): no named opening, doorway or archway stands where either room of a side is
## water. MapPresentation.named_wall() and RoomArches.elven_wanted() both ask it.

## The terrains of water.
const WET: Array[String] = ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]

## Whether any of `rooms` (ids) is water.
static func wet(catalogue: MapCatalogue, rooms: Array) -> bool:
	return rooms.any(func(id: Variant) -> bool: return catalogue.field(str(id), "terrain", "") in WET)

## The `side_kinds` kinds of a side the words make rock where the river's bend recorded a bar (words_over_bar()).
const WORDS_ROCK: Array[String] = ["cliff", "crag"]

## FIX.302: whether the gravel bar the river's bend recorded on a side (MapPresentation.river_bank() "bar", a low open shore) stands where
## either room's `side_kinds` says cliff or crag from its words: the rock stays (15679 Narrow Field's "A wall of jagged, tumbling rock
## prevents travel to the south", over 15667's basin, stood open as a bar). A cut bank, the land's own face, still replaces the rock.
static func words_over_bar(catalogue: MapCatalogue, overlay: MapOverlay, laid: MapLayout, id: String, side: int, neighbours: Array) -> bool:
	if MapPresentation.river_bank(laid, id, side, neighbours) != "bar":
		return false
	if MapPresentation.side_kind(overlay.resolve(catalogue, id), side) in WORDS_ROCK:
		return true
	return neighbours.any(func(n: Variant) -> bool: return MapPresentation.side_kind(overlay.resolve(catalogue, str(n)), (side + 2) % 4) in WORDS_ROCK)

## The closure of a land room's side onto the world's sea that the sea's hand list does not open (FIX.69(a); the user, 2026-10-04: "Shoreline
## rule is a mistake and only exceptions should be treated differently", "Rooms like 108298, 1368, 1367 should have a wall to the west"):
## a side under the sky with no way out, nobody across and the land's sea class past it keeps its usual side, rock where the room's land or
## words are rock, else the shore's bank ("hedge", as a river's side onto land). "none" for any other side (Fable E1: nothing closes it).
## A hand's sea edge (side_kinds sea_edge) still opens it in MapPresentation.local_boundary(); a hand's "none" in boundary().
static func shore_kind(catalogue: MapCatalogue, laid: MapLayout, id: String, side: int, terrain: String) -> String:
	if terrain in Vocab.terrain("water") or laid == null or not laid.has_land() or laid.frame_of(id) != MapLayout.WORLD \
			or not laid.beside(id, side).is_empty():
		return "none"
	if not LandClasses.is_sea(LayoutLand.land_kind(laid, laid.cell_of(id) + MapPresentation.OFFSETS[side])):
		return "none"
	return "rock" if terrain in Vocab.terrain("rock_look") or MapPresentation.rocky_bank(catalogue, id) else "hedge"
