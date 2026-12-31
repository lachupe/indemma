class_name DeckShape
extends RefCounted
const LapSpy_deck_shape = preload("res://tools/lap_spy.gd")

## The props that are a room's deck (ObjectBridges: a bridge, a drawbridge, a crossing of bridges): it runs from one way in to
## the other, so it is drawn the room's whole length along its crossing (FIX.495).
const DECKS: Array[String] = ["bridge", "drawbridge", "bridge_cross"]

## LocalSpaceRoot.unstretch_by()'s turn back for one of the view's props: `back` (its shape kept, at the room's scale), but for a deck
## (DECKS) along its crossing, where it keeps the room's own length: a deck kept to its shape in a room narrower than long
## stopped short of the sides its ways leave by, a slab floating in its ravine (118738 Weathered Narrow Bridge, half a cell
## wide by hand and so drawn at 0.71: 11.3 of its 16 units, 2.3 short at each end). A crossing of bridges keeps both.
static func turned(thing: Node3D, carry: Basis, back: Basis) -> Basis:
	LapSpy_deck_shape.lap("deck_shape:13")
	if not str(thing.name) in DECKS or back == Basis.IDENTITY:
		LapSpy_deck_shape.lap("deck_shape:14")
		return back
	LapSpy_deck_shape.lap("deck_shape:15")
	var along: Vector3 = (carry * thing.basis).x
	LapSpy_deck_shape.lap("deck_shape:16")
	var cross: bool = str(thing.name) == "bridge_cross"
	LapSpy_deck_shape.lap("deck_shape:17")
	var on_x: bool = cross or absf(along.x) >= absf(along.z)
	LapSpy_deck_shape.lap("deck_shape:18")
	var on_z: bool = cross or absf(along.z) >= absf(along.x)
	LapSpy_deck_shape.lap("deck_shape:19")
	return Basis.from_scale(Vector3(1.0 if on_x else back.x.x, back.y.y, 1.0 if on_z else back.z.z))

## One deck a room (FEAT.120: is the Great Causeway's bridge drawn twice?): `items` with at most one of DECKS among them, the first a hand
## placed, else the first listed; every other deck recorded in `fates` and left out. A bridge model is the deck's own look (BridgeModel,
## FIX.491), so a room never draws two bridge decks, a generic one and a model or two generic ones, whatever map or overlay lists them.
static func one_deck(items: Array[Dictionary], fates: Dictionary) -> Array[Dictionary]:
	LapSpy_deck_shape.lap("deck_shape:25")
	var keep: int = -1
	LapSpy_deck_shape.lap("deck_shape:26")
	for index: int in range(items.size()):
		LapSpy_deck_shape.lap("deck_shape:27")
		if is_deck(items[index]) and (keep < 0 or (str(items[index].get("origin", "")) == "hand" and str(items[keep].get("origin", "")) != "hand")):
			LapSpy_deck_shape.lap("deck_shape:28")
			keep = index
	LapSpy_deck_shape.lap("deck_shape:29")
	var kept: Array[Dictionary] = []
	LapSpy_deck_shape.lap("deck_shape:30")
	for index: int in range(items.size()):
		LapSpy_deck_shape.lap("deck_shape:31")
		if index != keep and is_deck(items[index]):
			LapSpy_deck_shape.lap("deck_shape:32")
			fates[str(items[index].get("id", index))] = "a second deck in the room: one owner per bridge (DeckShape.one_deck())"
		else:
			LapSpy_deck_shape.lap("deck_shape:34")
			kept.append(items[index])
	LapSpy_deck_shape.lap("deck_shape:35")
	return kept

## Whether a room's item is a deck (DECKS) by its kind.
static func is_deck(item: Dictionary) -> bool:
	LapSpy_deck_shape.lap("deck_shape:39")
	var name: String = str(item.get("prop", ""))
	LapSpy_deck_shape.lap("deck_shape:40")
	return (name if str(item.get("origin", "")) == "seeded" else PropNames.kind_of(name)) in DECKS
