# tier: fast
extends "res://tests/test_support.gd"

# One deck a room (FEAT.120; the user, 2026-11-15, at the Great Causeway: does it show a double bridge?). Any map, any overlay: of the
# items a room lists, MapProps draws at most one deck (DeckShape.DECKS: a bridge, a drawbridge, a crossing of bridges), a hand's
# first, else the first listed; every other deck is left out with its fate. A bridge model is the deck's own look (BridgeModel,
# FIX.491), so with one deck a room no room draws a generic deck and a model, or two generic decks: the count of such rooms is 0.
#
#   ./run.sh --headless --script tests/deck_one_owner_smoke.gd

var failed: bool = false

func item(id: String, prop: String, origin: String = "reading") -> Dictionary:
	return {"id": id, "prop": prop, "origin": origin}

func decks(items: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	for each: Dictionary in items:
		if DeckShape.is_deck(each):
			found.append(str(each["id"]))
	return found

func run() -> void:
	var fates: Dictionary = {}
	var two: Array[Dictionary] = [item("a", "bridge:stone@east"), item("b", "barrel"), item("c", "bridge_cross:stone")]
	var kept: Array[Dictionary] = DeckShape.one_deck(two, fates)
	check(decks(kept) == ["a"], "of two decks the first listed stands: %s" % [decks(kept)])
	check(kept.size() == 2 and fates.has("c") and not fates.has("b"), "the second deck is left out with its fate, the barrel stays")
	fates.clear()
	var by_hand: Array[Dictionary] = [item("a", "bridge:stone"), item("h", "drawbridge", "hand"), item("s", "bridge", "seeded")]
	kept = DeckShape.one_deck(by_hand, fates)
	check(decks(kept) == ["h"], "a hand's deck outranks the readings' and the rules': %s" % [decks(kept)])
	check(fates.has("a") and fates.has("s"), "both other decks have their fate")
	fates.clear()
	var one: Array[Dictionary] = [item("a", "bridge@north"), item("b", "lamp")]
	check(DeckShape.one_deck(one, fates).size() == 2 and fates.is_empty(), "a room with one deck keeps everything")
	var none: Array[Dictionary] = [item("b", "lamp")]
	check(DeckShape.one_deck(none, fates).size() == 1, "a room with no deck keeps everything")
	print("Deck one owner smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
