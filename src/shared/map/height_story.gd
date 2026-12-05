class_name HeightStory
extends RefCounted

# The bake's story, as the client reads it (docs/tasks/archive/height-field/SPEC.md sections 4 and 5, step 3): data/world/heights.json
# says which rooms of the world frame stand off storey 0 and why (`rooms[id].storey/reason/origin`), which the layers put
# off storey 0 without a reason (`storeys_dropped`), what the hand's height statements came to (`statements`), and which
# up or down the bake could not keep (`unmet`). The layout puts the storeys right after the positions
# (LayoutLand.apply_storeys()); the room panel's Height section shows the rest.
#
# One HeightStory is the file as read; nothing here is static state. The room panel gets one in RoomDossier.Sources.story (the
# playground keeps it); the layout puts the storeys right with apply_storeys()/settle_storeys() below, which MapLayout.apply_spaces() is
# to call at its end (docs/tasks/archive/height-field/step3.md, "Left": the hooks wait for step 2b, which owns those files). The file is the bake folder's (BakeFolder.heights_path(): a trial bake's under MUME_WORLD_FINE, the same file
# WorldSurface.load_fine() reads its floors from); INDEMMA_HEIGHTS=off reads none (the story off). Without the file
# `loaded` is false, nothing is applied and the panel says so.

## The file as parsed, {} where there was none or it could not be read.
var data: Dictionary = {}
## Where it was read from.
var path: String = ""
var loaded: bool = false

## Reads the file at `from` (a test's), else the bake folder's heights.json unless the story is off (any thread). Never null;
## `loaded` says whether there was a file.
static func read(from: String = "") -> HeightStory:
	var story := HeightStory.new()
	if from.is_empty() and not BakeFolder.story_on():
		return story
	story.path = from if not from.is_empty() else BakeFolder.heights_path()
	var parsed: Variant = BakeFolder.read_heights(story.path)
	if parsed is Dictionary:
		story.data = parsed
		story.loaded = true
	return story

## The side letters of a view's sides 0..3 (west, north, east, south): the runtime's side index. The only side-index table in src/.
const VIEW_LETTERS: Array[String] = ["w", "n", "e", "s"]
## The order the bake writes heights.json `sides` in (bake/side_record.py SIDE_ORDER, data/vocab/sides.json `order`).
const BAKE_ORDER: String = "nesw"
## heights.json `faces` letters of a face family (bake/side_record.py FAMILY_LETTER, data/vocab/sides.json `family_letter`).
const FAMILY_OF_LETTER: Dictionary = {"R": "rock", "C": "clay", "S": "sandstone", "I": "ice", "B": "bank", "K": "chalk"}

## The `sides` letters of a closed side (a cliff) and of a climb side (data/vocab/sides.json `cliff_letter`, `climb_letter`). A climb side is
## crossed by climbing, a hard and steep way: passable, never closed. Every other letter (F, S, T) is open.
const CLIFF_LETTER: String = "C"
const CLIMB_LETTER: String = "L"

## The compass letter of view side `side` (0..3), as heights.json keys `closed`, `side_facts` and `faces` by it.
static func letter_of(side: int) -> String:
	return VIEW_LETTERS[side]

## A baked room entry's side `side` (0..3): {"letter": the `sides` letter (F, S, T, C, L; "" where the entry has none), "family": the face
## family ("" where no face), "variant": the face's variant (-1 where no face), "fact": the `side_facts` entry [way, height, got] or null,
## "closed": the letter is the cliff's, "climb": the letter is the climb's (passable and steep, never closed)}.
static func side_in(entry: Dictionary, side: int) -> Dictionary:
	var compass: String = VIEW_LETTERS[side]
	var letters: String = str(entry.get("sides", ""))
	var out: Dictionary = {"letter": "", "family": "", "variant": -1, "fact": null, "closed": false, "climb": false}
	if letters.length() == 4:
		out["letter"] = letters[BAKE_ORDER.find(compass)]
		out["closed"] = out["letter"] == CLIFF_LETTER
		out["climb"] = out["letter"] == CLIMB_LETTER
	var word: String = str(entry.get("faces", ""))
	var at: int = 0
	while at + 3 <= word.length():
		if word[at] == compass:
			out["family"] = str(FAMILY_OF_LETTER.get(word[at + 1], ""))
			out["variant"] = int(word[at + 2])
			break
		at += 3
	var facts: Variant = entry.get("side_facts")
	if facts is Dictionary:
		var fact: Variant = (facts as Dictionary).get(compass)
		if fact is Array and (fact as Array).size() == 3:
			out["fact"] = fact
	return out

## Side `side` (0..3) of room `id` as the bake wrote it (side_in() of baked(id)).
func side(id: String, side: int) -> Dictionary:
	return HeightStory.side_in(baked(id), side)

## What the bake baked for a room: {"floor", "sides", "core", "inset"} for a room on the grid, {"floor", "storey", "reason", "origin",
## "was"} for a room off storey 0; {} where the file has nothing for it.
func baked(id: String) -> Dictionary:
	var rooms: Variant = data.get("rooms", {})
	if rooms is Dictionary and (rooms as Dictionary).get(id) is Dictionary:
		return rooms[id]
	return {}

## The four sides' kinds in words, "north slope, east flat, south cliff, west steep", from a room's baked letters (n, e, s, w).
static func sides_words(letters: String) -> String:
	var kinds: Dictionary = {"F": "flat", "S": "slope", "T": "steep", "C": "cliff", "L": "climb"}
	var names: PackedStringArray = ["north", "east", "south", "west"]
	var parts: PackedStringArray = []
	for index: int in range(mini(letters.length(), 4)):
		parts.append("%s %s" % [names[index], kinds.get(letters[index], letters[index])])
	return ", ".join(parts)

## The room's storey as the story has it: {"storey", "reason", "origin", "was"}; for a room put on storey 0 {"storey": 0, "reason":
## "no reason for storey N", "origin": "bake rule", "was": N}; {} for a room the story says nothing of.
func storey_of(id: String) -> Dictionary:
	var entry: Dictionary = baked(id)
	if entry.has("reason"):
		return {"storey": int(entry["storey"]), "reason": str(entry["reason"]), "origin": str(entry.get("origin", "")), "was": int(entry.get("was", entry["storey"]))}
	for dropped: Variant in data.get("storeys_dropped", []):
		if dropped is Dictionary and str((dropped as Dictionary).get("room", "")) == id:
			return {"storey": 0, "reason": "no reason for storey %d" % int(dropped["was"]), "origin": "bake rule", "was": int(dropped["was"])}
	return {}

## Every hand statement that names the room (heights.json `statements`, as the bake read and judged them).
func statements_of(id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for statement: Variant in data.get("statements", []):
		if statement is Dictionary and id in (statement as Dictionary).get("rooms", []):
			found.append(statement)
	return found

## Every up or down the bake could not keep that has the room at either end.
func unmet_of(id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for row: Variant in data.get("unmet", []):
		if row is Dictionary and (str((row as Dictionary).get("a", "")) == id or str((row as Dictionary).get("b", "")) == id):
			found.append(row)
	return found
