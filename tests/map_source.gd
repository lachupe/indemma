extends RefCounted

# The tools' half (the command line, the overlay stack, the loader, the boot) is tools/lib/headless_world.gd; this file keeps
# the rules the tests hold themselves to. stack() is the tools' one, for the tests that lay the layers by hand.
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

# Central definition of the map used by the map-dependent smoke tests. There is
# deliberately no default path: exports differ between machines and MMapper
# versions, so a built-in one would silently validate the wrong world.
#   ./run.sh --headless --script tests/map_smoke.gd -- --map=/path/to/arda.xml
#
# And of the overlay they lay over it: the layers that ship with the project (data/overlays/*.json) alone, or a
# committed fixture under tests/fixtures/ over them where a test needs a hand's entries. Never the user's live
# data/world_overlay.json (the user, 2026-10-01): that file changes as the user edits the map, so a number frozen
# against it drifts and a test fails with no change in the code. tests/overlay_source_smoke.gd (fast tier) fails a
# test that names the live file; test_support fails one whose explorer loaded it; layers() refuses it.

## The overlay file a test tells the explorer to load, `app.begin_load(map_path, MapSource.OVERLAY)`: none, which
## is the shipped layers alone (MapOverlay.stack(""), as the tools' --shipped). The explorer's overlay_path is then
## empty and a save is refused; a test that saves names a file of its own under user://.
const OVERLAY: String = HeadlessWorld.OVERLAY

## Where the committed overlays with a hand's entries are (fixture()).
const FIXTURES: String = "res://tests/fixtures/"
## The fixtures the tools read too (the hand's Hobbiton): they live under data/, not tests/ (a tool never reads tests/).
const SHARED_FIXTURES: String = "res://data/fixtures/"

static func require() -> String:
	return HeadlessWorld.require()

## The committed overlay tests/fixtures/NAME.json, to load over the shipped layers where a test checks a hand's
## entries: `app.begin_load(map_path, MapSource.fixture("hobbiton_hand"))`, or layers(fixture(...)). A fixture is
## read, never written: a test that saves writes a file of its own under user://.
static func fixture(name: String) -> String:
	if FileAccess.file_exists(SHARED_FIXTURES + name + ".json"):
		return SHARED_FIXTURES + name + ".json"
	return FIXTURES + name + ".json"

## The layers a test lays over the map without the explorer (LayoutPipeline.load(), MapOverlay.load_files(), the
## map report's load_map()): the shipped ones, then `over` where it is given (a fixture, or a file the test wrote
## under user://). The user's live overlay is refused: a SCRIPT ERROR, which fails the test, and the shipped layers
## alone.
static func layers(over: String = "") -> Array[String]:
	if is_live(over):
		push_error("MapSource.layers(): a test never reads the user's live overlay (%s); the shipped layers or a fixture (tests/fixtures/)" % over)
		assert(false, "a test asked for the user's live overlay")
		over = ""
	var named: Array[String] = []
	if not over.is_empty():
		named.append(over)
	return HeadlessWorld.stack(named)

## Whether `path` is the user's live overlay, by any spelling: res://, relative to the project, absolute.
static func is_live(path: String) -> bool:
	var given: String = HeadlessWorld.project_path(path)
	if given.is_empty():
		return false
	return ProjectSettings.globalize_path(given).simplify_path() == ProjectSettings.globalize_path(OverlaySchema.GAME_OVERLAY).simplify_path()

## The layers the game loads with `overlays` laid over the shipped ones (HeadlessWorld.stack()): a test lays its own.
static func stack(overlays: Array[String]) -> Array[String]:
	return HeadlessWorld.stack(overlays)

## The --overlay= files among `arguments` (HeadlessWorld.overlays()); `fallback` where none is named.
static func overlays(arguments: PackedStringArray, fallback: Array[String] = []) -> Array[String]:
	return HeadlessWorld.overlays(arguments, fallback)
