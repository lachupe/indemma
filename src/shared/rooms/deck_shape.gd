class_name DeckShape
extends RefCounted

const DECKS: Array[String] = ["bridge", "drawbridge", "bridge_cross"]

static func turned(thing: Node3D, carry: Basis, back: Basis) -> Basis:
	if not str(thing.name) in DECKS or back == Basis.IDENTITY:
		return back
	var along: Vector3 = (carry * thing.basis).x
	var cross: bool = str(thing.name) == "bridge_cross"
	var on_x: bool = cross or absf(along.x) >= absf(along.z)
	var on_z: bool = cross or absf(along.z) >= absf(along.x)
	return Basis.from_scale(Vector3(1.0 if on_x else back.x.x, back.y.y, 1.0 if on_z else back.z.z))

static func one_deck(items: Array[Dictionary], fates: Dictionary) -> Array[Dictionary]:
	var keep: int = -1
	for index: int in range(items.size()):
		if is_deck(items[index]) and (keep < 0 or (str(items[index].get("origin", "")) == "hand" and str(items[keep].get("origin", "")) != "hand")):
			keep = index
	var kept: Array[Dictionary] = []
	for index: int in range(items.size()):
		if index != keep and is_deck(items[index]):
			fates[str(items[index].get("id", index))] = "a second deck in the room: one owner per bridge (DeckShape.one_deck())"
		else:
			kept.append(items[index])
	return kept

static func is_deck(item: Dictionary) -> bool:
	var name: String = str(item.get("prop", ""))
	return (name if str(item.get("origin", "")) == "seeded" else PropNames.kind_of(name)) in DECKS
