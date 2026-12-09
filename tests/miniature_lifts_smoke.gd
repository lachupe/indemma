# tier: fast
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")

# A miniature standing on the land, on a made-up map and a made-up land the surface owns (MAPEDIT.120-124, 2026-10-25):
#
# - A room of it lifted off its ground (a storey of the miniature over its entrance's) is not the land's: it lays its own
#   floor (GroundHeight.land_holds() false, lifted_off_land()), and the land still draws under it, no hole cut for it
#   (land_draws(), land_under_lift()). Held, the land drew its ground a storey under the body (7811 Top of Kiln, 7812 Rocky
#   Hillock: "the floor is not rendered at all").
# - It stands on the level the bake gave it (heights.json `level`, LayoutLand.space_level(), FIX.366), the game working out
#   none of its own: every room of it at that level and its offset (Alley 1.56 under the land, the body sinking, 7793;
#   A Steep Slope 2.69 over it, the body in the air, 8173, were the client's own arithmetic).
#
#   ./run.sh --headless --script tests/miniature_lifts_smoke.gd

const Maps = preload("res://tests/local_spaces_maps.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## A street of three rooms, the yard north of its middle drawn far off: the Yard and the Lane on its ground, the Ledge a
## storey over the Yard, the Crag a storey over the Lane. At half its size (a hand's scale) its rooms take half a cell each,
## so the land under their middles is not the land at its footprint's cells'.
static func yard_map() -> String:
	var rooms: PackedStringArray = []
	rooms.append(Maps.room_xml("1", "", "Street", Vector3i(0, 0, 0), "ROAD", {"east": "2"}))
	rooms.append(Maps.room_xml("2", "", "Street", Vector3i(1, 0, 0), "ROAD", {"west": "1", "east": "3", "north": "10"}))
	rooms.append(Maps.room_xml("3", "", "Street", Vector3i(2, 0, 0), "ROAD", {"west": "2"}))
	rooms.append(Maps.room_xml("10", "", "Yard", Vector3i(40, 40, 0), "FIELD", {"south": "2", "east": "12", "up": "11"}))
	rooms.append(Maps.room_xml("11", "", "Ledge", Vector3i(40, 40, 1), "MOUNTAINS", {"down": "10"}))
	rooms.append(Maps.room_xml("12", "", "Lane", Vector3i(41, 40, 0), "FIELD", {"west": "10", "up": "13"}))
	rooms.append(Maps.room_xml("13", "", "Crag", Vector3i(41, 41, 1), "MOUNTAINS", {"down": "12"}))
	return SeedMaps.join(rooms)

## A land of `wide` x `deep` cells from (west, north) the surface owns whole, its fine grid a slope with a ripple: the land
## under a room's middle is not the mean of the cells round it.
static func made_land(west: int, north: int, wide: int, deep: int) -> WorldSurfaceScript:
	var surface := WorldSurfaceScript.new()
	surface.west = west
	surface.north = north
	surface.east = west + wide - 1
	surface.south = north - deep + 1
	surface.width = wide
	surface.height = deep
	surface.texels = 2
	var per: int = WorldSurfaceScript.FINE_PER_CELL
	var fine := Image.create(wide * per, deep * per, false, Image.FORMAT_RH)
	for j: int in range(deep * per):
		for i: int in range(wide * per):
			fine.set_pixel(i, j, Color(20.0 + 0.4 * i + 0.002 * j * j + 1.5 * sin(i * 0.5 + j * 0.3), 0.0, 0.0))
	surface.fine = fine
	var coarse := Image.create(wide * 2, deep * 2, false, Image.FORMAT_RH)
	coarse.fill(Color(20.0, 0.0, 0.0))
	surface.baked = coarse
	surface.heights = coarse
	surface.owned = PackedByteArray()
	surface.owned.resize(wide * deep)
	surface.owned.fill(1)
	surface.owned_cells = wide * deep
	surface.loaded = true
	return surface

func run() -> void:
	var xml_path: String = test_path("miniature-lifts.xml")
	var overlay_path: String = test_path("miniature-lifts.json")
	SeedMaps.write(xml_path, yard_map())
	var spaces: Dictionary = SpaceFixture.file({"yard:test": {"rooms": ["10", "11", "12", "13"], "front": "2 north", "origin": "hand",
		"display": "miniature", "scale": 0.5}})
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(spaces)) == OK, "The made-up overlay is written")
	var map := MapCatalogue.new()
	check(map.load_map(xml_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, OverlayMerge.stack(overlay_path), map), "The made-up overlay loads: " + overlay.error)
	var layout: MapLayout = map.layout
	LayoutSpaces.apply_spaces(layout, overlay.spaces())
	var yard: StringName = &"yard:test"
	check(layout.miniature_space(yard) and LayoutLand.miniature_on_land(layout, yard),
		"The yard is a miniature standing on the land: %s" % layout.space(yard).get("display"))
	check(layout.realised("10") and layout.realised("11") and layout.frame_of("11") == MapLayout.WORLD, "Its rooms are drawn in the world")
	check(layout.ground.band_lift("11") > GroundHeight.LIFT_OFF_LAND and absf(layout.ground.band_lift("10")) < 0.001,
		"The Ledge stands a storey off the yard's ground, the Yard on it: %s %s" % [layout.ground.band_lift("11"), layout.ground.band_lift("10")])
	check(GroundHeight.lifted_off_land(layout, "11") and not GroundHeight.lifted_off_land(layout, "10")
		and not GroundHeight.lifted_off_land(layout, "12") and not GroundHeight.lifted_off_land(layout, "2"),
		"Only the Ledge is lifted off the land")

	# The land, owned whole.
	layout.ground.attach(made_land(-10, 60, 80, 80))
	check(layout.ground.owns_any(), "The made-up land is owned")
	var level: Dictionary = layout.space(yard)["level"]
	check(str(level["floor"]) == "cells", "The yard stands on the land of its footprint's cells: %s" % level["floor"])
	# Its ground is the bake's word (FIX.366): the level in heights.json for every room of it, and each room's floor that level and its
	# offset. Without it the game works out none of its own: the yard stands on no ground.
	var lands: Array[float] = []
	for id: String in ["10", "12"]:
		var middle: Vector2 = layout.rect_of(id).get_center()
		lands.append(layout.ground.at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE))
	var under: float = (lands[0] + lands[1]) * 0.5
	check(is_nan(LayoutLand.space_level(layout.ground, yard)), "Without the bake's word the yard has no level")
	var baked: Dictionary = {}
	for id: String in ["10", "11", "12", "13"]:
		# a room lifted off the ground keeps the ground's plane as its `floor` (the land does not rise to it) and says where it `stand`s
		var lift: float = layout.ground.band_lift(id)
		baked[id] = {"floor": under if absf(lift) > GroundHeight.LIFT_OFF_LAND else under + lift, "stand": under + lift, "level": under, "sides": "FFFF", "core": [0, 0, 0, 0], "inset": [0, 0, 0, 0]}
	layout.ground.land.surface.room_heights = baked
	layout.ground.land.surface.space_heights = {str(yard): {"level": under}}
	LayoutLand.apply_elevation(layout, {})
	check(absf(LayoutLand.space_level(layout.ground, yard) - under) < 0.001 and absf(float(layout.space(yard)["land"]) - under) < 0.001
		and absf(layout.ground.room_floor("10") - under) < 0.001 and absf(layout.ground.room_floor("12") - under) < 0.001,
		"It stands on the bake's level %.3f, the Yard %.3f, the Lane %.3f" % [under, layout.ground.room_floor("10"), layout.ground.room_floor("12")])
	check(absf(layout.ground.room_floor("11") - under - layout.ground.band_lift("11")) < 0.001
		and absf(layout.ground.ground_under("11") - under) < 0.001,
		"and the Ledge its storey over that: %.3f" % layout.ground.room_floor("11"))

	# The land holds the rooms on the yard's ground; under the Ledge it runs on, the Ledge laying its own floor.
	check(layout.ground.land_holds("10") and layout.ground.land_holds("12"), "The land holds the Yard and the Lane")
	check(not layout.ground.land_holds("11") and layout.ground.land_under_lift("11") and layout.ground.land_draws("11"),
		"The Ledge is not the land's, and the land runs on under it")
	check(not layout.ground.land_under_lift("10"), "nor under a room on the ground")
	end_test(1 if failed else 0)
