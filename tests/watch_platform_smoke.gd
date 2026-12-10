# tier: fast
extends "res://tests/test_support.gd"

# An open timber watch platform (MapPresentation.watch_platform(), WatchPlatform; the user at Up in the Outlook Post,
# 98356, 2026-10-25: "98356 is an outlook, there must be some windows at least. Rather it should be open with roof and
# some half walls"). The rule, on a made-up catalogue: a built room (INDOORS) under the open sky whose words name a timber
# lookout is one; a lookout with windows, a stone tower's crenellations, a lookout up a tree, one under a roof the sun does
# not reach, and a lookout on open ground (not built) are not. Its closed stone sides are the parapet side kind made of
# timber, a rail built here waist to chest high (LowWallRun); its roof stands on four corner posts with the eaves high
# over the rail, open between, and the roof is the part that comes off over the character (WatchPlatform.roof_of()).
# Synthetic, headless; no map.
#
#   ./run.sh --headless --script tests/watch_platform_smoke.gd

var failed: bool = false

const POST_WORDS: String = "This outlook post has been constructed of old timbers which seem sturdy enough to endure the years of standing on this open hilltop. Wide planks make up the floor of the platform. There is no ceiling. However, it seems to be well suited for serving as a watchtower: the view over the surrounding landscape is remarkable."

func _initialize() -> void:
	call_deferred("run")

func room(id: String, name: String, words: String, terrain: String, sun: String, x: int) -> Dictionary:
	var fields: Dictionary = {"terrain": [terrain], "description": [words]}
	if not sun.is_empty():
		fields["sundeath"] = [sun]
	return {"room_id": id, "server_id": "", "name": name, "attributes": {}, "map_position_enu": [x, 0, 1], "fields": fields,
		"exits": {}}

func run() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(room("post", "Up in the Outlook Post", POST_WORDS, "INDOORS", "SUNDEATH", 0))
	catalogue.index_room(room("thatch", "In a Watchtower", "This small watchtower has a thatched roof and its walls are made of thick planks.", "INDOORS", "SUNDEATH", 2))
	catalogue.index_room(room("windows", "Watchtower", "A wooden watchtower with large window frames in all directions.", "INDOORS", "SUNDEATH", 4))
	catalogue.index_room(room("stone", "The Roof of the Tower", "The roof has always been used as a lookout, with small crenellations and old wooden posts.", "INDOORS", "SUNDEATH", 6))
	catalogue.index_room(room("tree", "Watchtower", "Up the branches of an elm, a wooden watchtower hidden in leaves.", "INDOORS", "SUNDEATH", 8))
	catalogue.index_room(room("roofed", "Rickety Watchtower", "Small cracks litter the boards of this makeshift watchtower.", "INDOORS", "NO_SUNDEATH", 10))
	catalogue.index_room(room("field", "Outlook in the Plains", "This crude outlook built of logs and long planks.", "FIELD", "SUNDEATH", 12))
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	for id: String in ["post", "thatch"]:
		check(MapPresentation.watch_platform(catalogue, overlay, id), "%s is an open timber watch platform" % id)
		var style: Dictionary = MapPresentation.side_style(catalogue, overlay, id, 1, [], "stone")
		check(str(style.get("kind", "")) == "parapet" and LowWallRun.piece_of(style) == "parapet_timber",
			"%s: a closed stone side is the timber parapet: %s" % [id, style])
	for id: String in ["windows", "stone", "tree", "roofed", "field"]:
		check(not MapPresentation.watch_platform(catalogue, overlay, id), "%s is no open watch platform" % id)
	check(str(MapPresentation.side_style(catalogue, overlay, "roofed", 1, [], "stone").get("kind", "")) != "parapet",
		"and a roofed watchtower keeps its wall")

	# The rail: waist to chest high, a built piece (no Meshy file), the length of a kit segment.
	var rail: Mesh = LowWallRun.mesh("parapet_timber")
	var box: AABB = rail.get_aabb() if rail != null else AABB()
	check(rail != null and absf(box.end.y - LowWallRun.RAIL_HEIGHT) < 0.01 and box.position.y > -0.01
		and LowWallRun.RAIL_HEIGHT >= 1.0 and LowWallRun.RAIL_HEIGHT <= 1.5 and absf(box.size.x - CaveKit.SEGMENT) < 0.01,
		"The timber rail stands %.2f high, %.2f long" % [box.end.y, box.size.x])

	# The roof on its posts, high over the rail.
	var platform := RoomObjectView.new()
	platform.name = WatchPlatform.NODE
	var holder := Node3D.new()
	holder.add_child(platform)
	root.add_child(holder)
	WatchPlatform.build_roof(platform)
	var roof: Node3D = WatchPlatform.roof_of(holder)
	var posts: int = 0
	for child: Node in platform.get_children():
		var piece := child as MeshInstance3D
		if piece != null and piece.position.y < WatchPlatform.EAVE:
			posts += 1
	check(posts == 4, "Four corner posts stand on the floor: %d" % posts)
	var lowest: float = INF
	if roof != null:
		for child: Node in roof.get_children():
			var piece := child as MeshInstance3D
			var bounds: AABB = piece.transform * piece.mesh.get_aabb()
			lowest = minf(lowest, bounds.position.y)
	check(roof != null and roof.get_child_count() > 0 and lowest > LowWallRun.RAIL_HEIGHT + 2.0,
		"The roof is its own node, all of it over %.2f, well over the rail" % lowest)
	holder.queue_free()
	await process_frame
	print("watch_platform_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)
