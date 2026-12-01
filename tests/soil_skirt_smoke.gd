# tier: fast
extends "res://tests/test_support.gd"

# The soil skirt under a floor's edge and the lower-ground rule of the pieces standing on its sides (R.3 P3,
# docs/current/ground-and-ways.md, "Plates, edges and skirts"; SoilSkirt, MapRoomView.foot_ground()). FIX.79: the Small Hut (7730) stood over Base of a
# Cliff's hillside with nothing under its floor's edge, the land's slit open to the sky.
#
# REWRITTEN 2026-10-18 (tests2): since ground part D (c7467767e, 2026-10-17) the surface owns every outdoor cell and a built floor's
# plate meets the land at its sides by the bake's construction; soil skirts are hung only by a miniature drawn in the world
# (SoilSkirt.wanted()). The skirts of world rooms, their colours and their closing of every step are gone, and with them those checks;
# what is left is that none is hung, and the lower-ground rule of the walls.
#
#   ./run.sh --headless --script tests/soil_skirt_smoke.gd
#
# On a made-up map: a hut (7, INDOORS) at 20 whose one way out is south to a hillside (3); west of it, with no way between
# them, a field (2) at 8, twelve under it; east of it a field (4) at 17, three under it; north of it nobody, the land at 6:
#
# - none of the four rooms, all of the world, hangs a soil skirt in its Ground (a miniature's rooms do).
# The lower-ground rule of the hut's walls went with the game's own wall builders: its walls are the bake's (FEAT.67).

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

var failed: bool = false
var scratch: Array[String] = []

func _initialize() -> void: call_deferred("run")

## The skirt's vertices of `view` in its Ground's frame, and its colours.
static func skirt_arrays(view: MapRoomView) -> Array:
	var skirt: MeshInstance3D = view.get_node_or_null("Ground/" + SoilSkirt.NAME) as MeshInstance3D
	if skirt == null or skirt.mesh == null or skirt.mesh.get_surface_count() == 0:
		return []
	return skirt.mesh.surface_get_arrays(0)

# The made-up map and its land, as tests/built_plinth_smoke.gd had them (a hut on a hillside, a field twelve under it west and
# one three under it east; that test went with the plinths, height-field step 2b).
## The land's height at a cell of the made-up world.
static func land(x: int, y: int) -> float:
	match Vector2i(x, y):
		Vector2i(4, 5):
			return 8.0
		Vector2i(6, 5):
			return 17.0
		Vector2i(5, 6), Vector2i(4, 6), Vector2i(6, 6):
			return 6.0
	return 20.0

static func room_xml(id: String, name: String, cell: Vector2i, terrain: String, exits: Dictionary) -> String:
	var text: String = '<room id="%s" name="%s"><coord x="%d" y="%d" z="0"/><terrain>%s</terrain><description>%s</description>' % [
		id, name, cell.x, cell.y, terrain, name]
	for direction: String in exits:
		text += '<exit dir="%s"><to>%s</to></exit>' % [direction, exits[direction]]
	return text + "</room>"

static func made_up_map() -> String:
	var rooms: PackedStringArray = [
		room_xml("7", "Small Hut", Vector2i(5, 5), "INDOORS", {"south": "3"}),
		room_xml("3", "Hillside", Vector2i(5, 4), "HILLS", {"north": "7"}),
		room_xml("2", "Riverside Field", Vector2i(4, 5), "FIELD", {}),
		room_xml("4", "Field", Vector2i(6, 5), "FIELD", {}),
	]
	return '<map type="mmapper2xml" version="1.0.0">' + "".join(rooms) + "</map>"

func run() -> void:
	var xml_path: String = "user://soil-skirt-test-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://soil-skirt-test-%d.json" % OS.get_process_id()
	scratch.append_array([xml_path, overlay_path, overlay_path + ".tmp"])
	var file := FileAccess.open(xml_path, FileAccess.WRITE)
	file.store_string(made_up_map())
	file.close()
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(OverlaySchema.empty())) == OK, "The made-up overlay is written")
	var map := MapCatalogue.new()
	check(map.load_xml(xml_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, OverlayIO.stack(overlay_path), map), "The overlay loads: " + overlay.error)
	map.layout.apply_spaces(overlay.spaces())
	LayoutLand.set_land(map.layout, func(x: int, y: int) -> float: return land(x, y))

	var window := MapWindow.new()
	window.radius = 2
	root.add_child(window)
	window.configure(map, overlay, "7")
	window.build_all_pending()
	window.update_boundaries()
	for room: String in ["7", "2", "3", "4"]:
		check(window.views.has(room), "Room %s is built" % room)
	if not (window.views.has("7") and window.views.has("4") and window.views.has("2")):
		window.queue_free()
		end_test(1)
		return
	for room: String in ["7", "2", "3", "4"]:
		check(window.views[room].get_node_or_null("Ground/" + SoilSkirt.NAME) == null,
			"Room %s, a room of the world, hangs no soil skirt (only a miniature does; the surface is the ground)" % room)
	# The lower-ground rule of the hut's walls went with the game's own wall builders (2026-11-11): its walls are the bake's (SideDraw,
	# FEAT.67) and this made-up map has no bake.
	window.queue_free()
	for path: String in scratch:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Soil skirt smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
