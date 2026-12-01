class_name FoundFamily
extends RefCounted
## What a found place is by its words, over the family its rule gave it (FIX.664, decided by Fable 2026-11-26, batch D decision 6;
## ADR 0144): the house rule (S-7) took every small roofed place for a house, and a rotting stump, a hollow trunk, a lair, a barrow
## and a tree house were drawn as one, with a built floor and kit walls. One function reads the place's name, then its own rooms'
## names, and says what the words make it:
##   den    a natural shelter: a stump, a trunk or hollow, a den, lair, nest or burrow, the inside of a tree, under the wagon --
##          drawn in place, natural floor, no kit wall (KitFace.of()), no house model;
##   cave   a barrow, tomb, grave, crypt or cairn dug in the earth -- the cave family's drawing;
##   perch  a tree house, a flet, a platform in the branches -- the up-a-tree handling the rooms have (RoomFacts), laid over its foot;
##          a roofed perch room the tree handling does not take (MMapper's INDOORS: not aloft) stands in place with no kit wall;
##   patch  a garden, orchard or yard -- open land.
## A building word in any of the names (a hobbit-hole, a barn, a cabin, a hut, a cottage, a cellar, a bedroom ...) keeps it a house:
## a crypt under a temple, a garden of a house. Only a `house` family is refined (refine()); the place's id never changes with it
## (FoundLayer.same_family() compares the refined families, tests/found_family_smoke.gd).

const HOUSE: String = "house"
const DEN: String = "den"
const CAVE: String = "cave"
const PERCH: String = "perch"
const PATCH: String = "patch"
## The families whose rooms are on the land's own ground: no kit wall, no built floor (KitFace.of(), PlaceFloor.BUILT_FAMILIES). A perch
## too (decided by Fable, 2026-11-26): a flet or a tree house MMapper calls INDOORS is not up its tree for RoomFacts and stood in stone
## kit walls on the field (A Cosy Flet 111030).
const NATURAL: Array[String] = [DEN, PERCH]

## What the words make the place `name` of rooms named `room_names`: {"family": den|cave|perch|patch, "by": what said it}, or {}
## where they say nothing or a building word keeps it a house.
static func read(name: String, room_names: Array) -> Dictionary:
	var compiled: Array = _made()
	var names: Array[String] = [name.to_lower()]
	for room: Variant in room_names:
		names.append(str(room).to_lower())
	var found: Dictionary = _first(compiled, names[0], "the place's name")
	if found.is_empty():
		for index: int in range(1, names.size()):
			found = _first(compiled, names[index], "a room's name")
			if not found.is_empty():
				break
	if found.is_empty():
		return {}
	var perch: RegEx = compiled[0][1]
	# A building's words: any of them in a name keeps the place a house (its perch words taken out first: a tree house is no house here).
	var building: RegEx = WordLists.rx("found_family.BUILDING_WORDS")
	for text: String in names:
		var kept: RegExMatch = building.search(perch.sub(text, " ", true))
		if kept != null:
			return {}
	return found

## The family a place takes: `family` refined by what its words said (read()'s "family", or ""): only a house changes.
static func refine(family: String, said: String) -> String:
	return said if family == HOUSE and not said.is_empty() else family

## Whether a space of `family` has its rooms on the land's own ground (NATURAL): no kit wall, no built floor.
static func natural(family: String) -> bool:
	return family in NATURAL

static func _first(compiled: Array, text: String, where: String) -> Dictionary:
	for pair: Array in compiled:
		var hit: RegExMatch = (pair[1] as RegEx).search(text)
		if hit != null:
			return {"family": str(pair[0]), "by": "%s \"%s\"" % [where, hit.get_string()]}
	return {}

## The words of each family (data/vocab/room_words.json, WordLists; RulesHash.RULE_WORDS keys them), in the order they are tried on
## one name: a tree house before a trunk, a grave before a hollow.
static func _made() -> Array:
	return [[PERCH, WordLists.rx("found_family.PERCH_WORDS")], [CAVE, WordLists.rx("found_family.CAVE_WORDS")],
		[DEN, WordLists.rx("found_family.DEN_WORDS")], [PATCH, WordLists.rx("found_family.PATCH_WORDS")]]
