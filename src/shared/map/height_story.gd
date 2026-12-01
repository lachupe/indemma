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

## The storeys the bake decided, put on the world's rooms after the positions: a room the layers put off storey 0 with no reason for
## it (`storeys_dropped`) stands on storey 0 and the land carries it, and a room a hand statement gives a storey (`storey: true`) stands
## on it. Its x and y are untouched. A room off storey 0 for a reason (stacked, its words) stays where the layout has it. Only a room of
## the world's frame whose storey is the one the bake saw (`was`) is moved, so data made for another layout moves nothing. Returns how
## many. SPEC section 4 (LayoutLand.apply_storeys() forwards here).
func apply_storeys(layout: MapLayout) -> int:
	if not loaded:
		return 0
	var moved: int = 0
	for entry: Variant in data.get("storeys_dropped", []):
		if entry is Dictionary:
			if on_rock(layout, str(entry["room"]), int(entry["was"])):
				continue
			moved += _set_storey(layout, str(entry["room"]), 0, int(entry["was"]), "no reason for storey %d (heights.json storeys_dropped)" % int(entry["was"]))
	# A room put on storey 0 onto a cell another room holds is squeezed with it into halves (heights.json `squeezed`, round 3): the rooms
	# keep their cell, the half is their size and centre. Only where both rooms still hold the whole cell the bake saw.
	var halves: Array = []
	for entry: Variant in data.get("squeezed", []):
		if entry is Dictionary:
			halves.append(entry)
	for entry: Dictionary in halves:
		moved += _squeeze(layout, str(entry["room"]), entry["rect"])
	var rooms: Variant = data.get("rooms", {})
	if rooms is Dictionary:
		for id: Variant in rooms:
			var baked_room: Variant = rooms[id]
			if baked_room is Dictionary and str((baked_room as Dictionary).get("origin", "")) == "hand" and (baked_room as Dictionary).has("was"):
				moved += _set_storey(layout, str(id), int(baked_room["storey"]), int(baked_room["was"]), "%s (heights.json)" % str(baked_room.get("reason", "a hand statement")))
	return moved

## apply_storeys() at the end of MapLayout.apply_spaces(), after the spaces are placed (a room put on storey 0 takes a cell the spaces'
## placement searches would otherwise have found taken: the geometry must stay): what is memoised from the land starts over, the
## spaces stood on it again. Returns how many rooms were moved.
func settle_storeys(layout: MapLayout) -> int:
	var moved: int = apply_storeys(layout)
	if moved > 0:
		layout.surface_version += 1      # step 2b: the layout settles nothing, what is memoised from the land starts over
		if not layout.frames.spaces.is_empty():
			LayoutPlacement.stand_spaces(layout, Callable())
			layout.realise()
	return moved

## Whether a room of the world a layer put on storey `was` over storey 0 stands on the rock over a room under rock in its own cell
## (a cave's or a mine's room, TUNNEL or CAVERN, drawn in place): that is its reason for the storey, so the story's drop
## (`storeys_dropped`) does not apply. 745 Woody Slope, which the hand put over the Abandoned Dwarven Mine (545), was dropped onto
## the mine's cell at storey 0, and its open ground opened a crater down through the mine's rock (review 2026-10-18 point 18):
## the room under rock keeps its cover, the room over it stands on it.
static func on_rock(layout: MapLayout, id: String, was: int) -> bool:
	if was <= 0 or not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD:
		return false
	var cell: Vector3i = layout.cell_of(id)
	if cell.z != was:
		return false
	for below: int in range(was - 1, -1, -1):
		for other: Variant in layout.rooms_at(MapLayout.WORLD, Vector3i(cell.x, cell.y, below)):
			if str(other) != id and layout.terrain_of(str(other)) in ["TUNNEL", "CAVERN"]:
				return true
	return false

## Gives a room of the world the half of its cell the bake chose: size and centre, entered again in the cells it covers.
func _squeeze(layout: MapLayout, id: String, rect: Array) -> int:
	if not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD or layout.realised(id) or rect.size() < 4:
		return 0
	var size := Vector2(float(rect[2]), float(rect[3]))
	var centre := Vector2(float(rect[0]) + size.x * 0.5, float(rect[1]) + size.y * 0.5)
	if layout.dims_of(id) != Vector2.ONE or not layout.centre_of(id).is_equal_approx(Vector2(layout.cell_of(id).x, layout.cell_of(id).y)):
		return 0
	var before: Array[Vector3i] = layout.cells_under(id)
	layout.rects.sizes[id] = size
	layout.rects.centres[id] = centre
	var cells: Dictionary = layout.own_world_cells()
	var now: Array[Vector3i] = layout.cells_under(id)
	RectIndex.leave(cells, id, before.filter(func(cell: Vector3i) -> bool: return not cell in now))
	RectIndex.enter(cells, id, now)
	return 1

func _set_storey(layout: MapLayout, id: String, storey: int, was: int, evidence: String) -> int:
	if not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD or layout.realised(id):
		return 0
	var cell: Vector3i = layout.cell_of(id)
	if cell.z != was or cell.z == storey:
		return 0
	RoomPositions.move_world_room(layout, id, Vector3i(cell.x, cell.y, storey),
		{"by": "rule", "rule": "storeys", "evidence": evidence, "from": cell, "anchor": ""}, layout.rects.centres.get(id, Vector2.INF))
	return 1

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
