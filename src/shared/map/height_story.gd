class_name HeightStory
extends RefCounted
const LapSpy_height_story = preload("res://tools/lap_spy.gd")

## The file as parsed, {} where there was none or it could not be read.
var data: Dictionary = {}
## Where it was read from.
var path: String = ""
var loaded: bool = false

## Reads the file at `from` (a test's), else the bake folder's heights.json unless the story is off (any thread). Never null;
## `loaded` says whether there was a file.
static func read(from: String = "") -> HeightStory:
	LapSpy_height_story.lap("height_story:13")
	var story := HeightStory.new()
	LapSpy_height_story.lap("height_story:14")
	if from.is_empty() and not BakeFolder.story_on():
		LapSpy_height_story.lap("height_story:15")
		return story
	LapSpy_height_story.lap("height_story:16")
	story.path = from if not from.is_empty() else BakeFolder.heights_path()
	LapSpy_height_story.lap("height_story:17")
	var parsed: Variant = BakeFolder.read_heights(story.path)
	LapSpy_height_story.lap("height_story:18")
	if parsed is Dictionary:
		LapSpy_height_story.lap("height_story:19")
		story.data = parsed
		LapSpy_height_story.lap("height_story:20")
		story.loaded = true
	LapSpy_height_story.lap("height_story:21")
	return story

## The side letters of a view's sides 0..3 (west, north, east, south): the runtime's side index. The only side-index table in src/.
const VIEW_LETTERS: Array[String] = ["w", "n", "e", "s"]
## The order the bake writes heights.json `sides` in (bake/side_plan/side_record.py SIDE_ORDER, data/vocab/sides.json `order`).
const BAKE_ORDER: String = "nesw"
## heights.json `faces` letters of a face family (bake/side_plan/side_record.py FAMILY_LETTER, data/vocab/sides.json `family_letter`).
const FAMILY_OF_LETTER: Dictionary = {"R": "rock", "C": "clay", "S": "sandstone", "I": "ice", "B": "bank", "K": "chalk"}

## The `sides` letters of a closed side (a cliff) and of a climb side (data/vocab/sides.json `cliff_letter`, `climb_letter`). A climb side is
## crossed by climbing, a hard and steep way: passable, never closed. Every other letter (F, S, T) is open.
const CLIFF_LETTER: String = "C"
const CLIMB_LETTER: String = "L"

## The compass letter of view side `side` (0..3), as heights.json keys `closed`, `side_facts` and `faces` by it.
static func letter_of(side: int) -> String:
	LapSpy_height_story.lap("height_story:37")
	return VIEW_LETTERS[side]

## A baked room entry's side `side` (0..3): {"letter": the `sides` letter (F, S, T, C, L; "" where the entry has none), "family": the face
## family ("" where no face), "variant": the face's variant (-1 where no face), "fact": the `side_facts` entry [way, height, got] or null,
## "closed": the letter is the cliff's, "climb": the letter is the climb's (passable and steep, never closed)}.
static func side_in(entry: Dictionary, side: int) -> Dictionary:
	LapSpy_height_story.lap("height_story:43")
	var compass: String = VIEW_LETTERS[side]
	LapSpy_height_story.lap("height_story:44")
	var letters: String = str(entry.get("sides", ""))
	LapSpy_height_story.lap("height_story:45")
	var out: Dictionary = {"letter": "", "family": "", "variant": -1, "fact": null, "closed": false, "climb": false}
	LapSpy_height_story.lap("height_story:46")
	if letters.length() == 4:
		LapSpy_height_story.lap("height_story:47")
		out["letter"] = letters[BAKE_ORDER.find(compass)]
		LapSpy_height_story.lap("height_story:48")
		out["closed"] = out["letter"] == CLIFF_LETTER
		LapSpy_height_story.lap("height_story:49")
		out["climb"] = out["letter"] == CLIMB_LETTER
	LapSpy_height_story.lap("height_story:50")
	var word: String = str(entry.get("faces", ""))
	LapSpy_height_story.lap("height_story:51")
	var at: int = 0
	LapSpy_height_story.lap("height_story:52")
	while at + 3 <= word.length():
		LapSpy_height_story.lap("height_story:53")
		if word[at] == compass:
			LapSpy_height_story.lap("height_story:54")
			out["family"] = str(FAMILY_OF_LETTER.get(word[at + 1], ""))
			LapSpy_height_story.lap("height_story:55")
			out["variant"] = int(word[at + 2])
			LapSpy_height_story.lap("height_story:56")
			break
		LapSpy_height_story.lap("height_story:57")
		at += 3
	LapSpy_height_story.lap("height_story:58")
	var facts: Variant = entry.get("side_facts")
	LapSpy_height_story.lap("height_story:59")
	if facts is Dictionary:
		LapSpy_height_story.lap("height_story:60")
		var fact: Variant = (facts as Dictionary).get(compass)
		LapSpy_height_story.lap("height_story:61")
		if fact is Array and (fact as Array).size() == 3:
			LapSpy_height_story.lap("height_story:62")
			out["fact"] = fact
	LapSpy_height_story.lap("height_story:63")
	return out

## Side `side` (0..3) of room `id` as the bake wrote it (side_in() of baked(id)).
func side(id: String, side: int) -> Dictionary:
	LapSpy_height_story.lap("height_story:67")
	return HeightStory.side_in(baked(id), side)

## What the bake baked for a room: {"floor", "sides", "core", "inset"} for a room on the grid, {"floor", "storey", "reason", "origin",
## "was"} for a room off storey 0; {} where the file has nothing for it.
func baked(id: String) -> Dictionary:
	LapSpy_height_story.lap("height_story:72")
	var rooms: Variant = data.get("rooms", {})
	LapSpy_height_story.lap("height_story:73")
	if rooms is Dictionary and (rooms as Dictionary).get(id) is Dictionary:
		LapSpy_height_story.lap("height_story:74")
		return rooms[id]
	LapSpy_height_story.lap("height_story:75")
	return {}

## The four sides' kinds in words, "north slope, east flat, south cliff, west steep", from a room's baked letters (n, e, s, w).
static func sides_words(letters: String) -> String:
	LapSpy_height_story.lap("height_story:79")
	var kinds: Dictionary = {"F": "flat", "S": "slope", "T": "steep", "C": "cliff", "L": "climb"}
	LapSpy_height_story.lap("height_story:80")
	var names: PackedStringArray = ["north", "east", "south", "west"]
	LapSpy_height_story.lap("height_story:81")
	var parts: PackedStringArray = []
	LapSpy_height_story.lap("height_story:82")
	for index: int in range(mini(letters.length(), 4)):
		LapSpy_height_story.lap("height_story:83")
		parts.append("%s %s" % [names[index], kinds.get(letters[index], letters[index])])
	LapSpy_height_story.lap("height_story:84")
	return ", ".join(parts)

## The room's storey as the story has it: {"storey", "reason", "origin", "was"}; for a room put on storey 0 {"storey": 0, "reason":
## "no reason for storey N", "origin": "bake rule", "was": N}; {} for a room the story says nothing of.
func storey_of(id: String) -> Dictionary:
	LapSpy_height_story.lap("height_story:89")
	var entry: Dictionary = baked(id)
	LapSpy_height_story.lap("height_story:90")
	if entry.has("reason"):
		LapSpy_height_story.lap("height_story:91")
		return {"storey": int(entry["storey"]), "reason": str(entry["reason"]), "origin": str(entry.get("origin", "")), "was": int(entry.get("was", entry["storey"]))}
	LapSpy_height_story.lap("height_story:92")
	for dropped: Variant in data.get("storeys_dropped", []):
		LapSpy_height_story.lap("height_story:93")
		if dropped is Dictionary and str((dropped as Dictionary).get("room", "")) == id:
			LapSpy_height_story.lap("height_story:94")
			return {"storey": 0, "reason": "no reason for storey %d" % int(dropped["was"]), "origin": "bake rule", "was": int(dropped["was"])}
	LapSpy_height_story.lap("height_story:95")
	return {}

## Every hand statement that names the room (heights.json `statements`, as the bake read and judged them).
func statements_of(id: String) -> Array[Dictionary]:
	LapSpy_height_story.lap("height_story:99")
	var found: Array[Dictionary] = []
	LapSpy_height_story.lap("height_story:100")
	for statement: Variant in data.get("statements", []):
		LapSpy_height_story.lap("height_story:101")
		if statement is Dictionary and id in (statement as Dictionary).get("rooms", []):
			LapSpy_height_story.lap("height_story:102")
			found.append(statement)
	LapSpy_height_story.lap("height_story:103")
	return found

## Every up or down the bake could not keep that has the room at either end.
func unmet_of(id: String) -> Array[Dictionary]:
	LapSpy_height_story.lap("height_story:107")
	var found: Array[Dictionary] = []
	LapSpy_height_story.lap("height_story:108")
	for row: Variant in data.get("unmet", []):
		LapSpy_height_story.lap("height_story:109")
		if row is Dictionary and (str((row as Dictionary).get("a", "")) == id or str((row as Dictionary).get("b", "")) == id):
			LapSpy_height_story.lap("height_story:110")
			found.append(row)
	LapSpy_height_story.lap("height_story:111")
	return found
