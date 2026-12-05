extends RefCounted

# A made-up hand layer's spaces in the shape the files have (overlay schema 4, FEAT.83, docs/tasks/archive/space-model/DESIGN.md
# 2.1): `front` the way in, "<outside room> <direction>", `portals` what a hand set (the front's `at`, absolute, and `size`,
# in cells of the frame the space stands in), `display` "instance" for a drawn instance, no `anchor`, `entrances` or
# `footprint`; a room's place in a space its `local`, a size there "in": "local". A test says its spaces so and has them
# read as the loader reads a layer (SpaceSchema.file_from_v4(), which holds it as written), never a dictionary of the old
# shape written out by hand.
#
#   LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"space:hut": {"rooms": ["20"], "front": "4 south", "origin": "hand"}}))
#   AtomicFile.write_text(path, OverlayIO.layout(SpaceFixture.file({...})))   # a layer file; the loader reads it back

const SCHEMA: int = 4

## A layer file of schema 4 holding `spaces` (and `rooms`, the room lines, where a test gives them): what the loader reads.
## The records are copied, so that a test may go on using its own.
static func file(spaces: Dictionary, rooms: Dictionary = {}) -> Dictionary:
	var layer: Dictionary = {"schema": SCHEMA, "world": "mume", "spaces": spaces.duplicate(true)}
	if not rooms.is_empty():
		layer["rooms"] = rooms.duplicate(true)
	return layer

## The spaces as `apply_spaces()` takes them: `spaces` read as a layer of schema 4 is read. A record the reader refuses
## stops the test (the reader's own problem is in the error).
static func section(spaces: Dictionary) -> Dictionary:
	var layer: Dictionary = file(spaces)
	var problem: String = SpaceSchema.file_from_v4(layer)
	assert(problem.is_empty(), "a made-up space of schema 4 does not read: " + problem)
	if not problem.is_empty():
		push_error("SpaceFixture: a made-up space of schema 4 does not read: " + problem)
	return layer["spaces"]
