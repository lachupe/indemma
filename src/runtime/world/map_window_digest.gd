class_name MapWindowDigest
extends RefCounted
## What a MapWindow draws, as one hash (frame_digest()), for the tests and probes that compare two windows' builds; moved out of
## MapWindow because only they call it: the bake never does, so an edit here leaves the Godot steps' reach (bake/shared/manifest.py
## godot_reach()) and their stamp as they were. Keep it unnamed by any script the bake reaches.

## What the window draws, as one md5, for telling a frame shown again from the cache from the same frame built
## afresh by another window at the same room (tests/instance_cache_smoke.gd, "cached == fresh"): sorted data, no
## node names and no instance ids. Per room: its id, where it stands, whether it shows, how many nodes it is made of
## and the boxes of its meshes summed, which of its wall shells, grid guides and long sides' pieces show, its exit
## labels, whether a ceiling shows, its lamp and a cave mouth's daylight, and its doors.
## Per lid: its building, level, place and rooms. Per space: its key, what it was built from in
## Discovery mode, its lids, the body's room in it and whether it shows. The masses' cells. The distant map's frame
## and level and the rooms and tiles hidden in it. The frame and storey the surround stands for. The room labelled
## and the room of a miniature lit. Not in it, since they follow the camera: which walls and lids are faded, and
## which lid is taken off over the body, and the bridge seen through over a swimmer; nor a ceiling built and hidden.
## `parts`, where given, is filled with each part's text, for a test to say what differs.
static func frame_digest(window: MapWindow, parts: Dictionary = {}) -> String:
	var lines: PackedStringArray = []
	lines.append(window.digest_head())
	var ids: Array = window.views.keys()
	ids.sort()
	for id: String in ids:
		var view: MapRoomView = window.views[id]
		var shown: PackedStringArray = []
		for side: int in range(view.wall_shells.size()):
			shown.append("%d%d" % [int(view.wall_shells[side].visible), int(window.guides.shows(id, side))])
			for piece: Array in (view.long_sides[side] if side < view.long_sides.size() else []):
				shown.append("p%d" % int((piece[0] as Node3D).visible))
		var labels: int = 0
		for label: Label3D in view.exit_labels:
			labels += int(label.visible)
		var open: PackedStringArray = []
		for direction: String in MapWindow.DOOR_WAYS:
			if WayLid.door_open(view, direction) or WayObject.open_at(view, direction):
				open.append(direction)
		var lights: int = 0
		for child: Node in view.get_children():
			if child.name == "RoomLamp" or str(child.name).begins_with("MouthLight"):
				lights += 1
		var census: Array = [0, Vector3.ZERO]
		count_nodes(view, census, view.ceiling)
		var line: String = "room %s at %s shown %d nodes %d boxes %s walls %s labels %d ceiling %d lights %d doors %s dressing %d" % [id,
			transform_text(view.transform), int(view.visible), int(census[0]) - lights, (census[1] as Vector3).snappedf(0.01),
			",".join(shown), labels, int(view.ceiling != null and view.ceiling.visible), lights, ",".join(open), view.dressing.batches.size()]
		lines.append(line)
		parts["room " + id] = line
	var keys: Array = window.lids_drawn().keys()
	keys.sort()
	for key: String in keys:
		var roof: MapRoof = window.lids_drawn()[key]
		var rooms: Array = roof.rooms.duplicate()
		rooms.sort()
		var line: String = "lid %s level %s at %s rooms %s" % [key, str(roof.get_meta("level", "")), roof.position.snappedf(0.01),
			",".join(PackedStringArray(rooms))]
		lines.append(line)
		parts["lid " + key] = line
	var spaces: Array = window.space_roots_drawn().keys()
	spaces.sort_custom(func(a: StringName, b: StringName) -> bool: return str(a) < str(b))
	for space: StringName in spaces:
		var root: LocalSpaceRoot = window.space_roots_drawn()[space]
		var lids: Array = root.roofs.keys()
		lids.sort()
		var census: Array = [0, Vector3.ZERO]
		count_nodes(root, census)
		var line: String = "space %s signature %d shown %d body %s lids %s nodes %d at %s" % [space, root.drawn_signature, int(root.visible),
			root.body_room, ",".join(PackedStringArray(lids)), int(census[0]), transform_text(root.transform)]
		lines.append(line)
		parts["space " + str(space)] = line
	var cells: Array = window.masses.keys()
	cells.sort()
	for cell: Vector3i in cells:
		lines.append("mass %s shown %d" % [cell, int(window.masses[cell].visible)])
		parts["mass " + str(cell)] = lines[-1]
	var hidden: Array = window.horizon.hidden_ids.keys()
	hidden.sort()
	var tiles: Array = window.horizon.hidden_tiles.keys()
	tiles.sort_custom(func(a: StringName, b: StringName) -> bool: return str(a) < str(b))
	parts["distant"] = "distant %s level %d hidden %s tiles %s" % [window.horizon.frame, window.horizon.level, ",".join(PackedStringArray(hidden)),
		",".join(PackedStringArray(tiles.map(func(tile: StringName) -> String: return str(tile))))]
	lines.append(parts["distant"])
	parts["surround"] = "surround %s level %d shown %d rooms %d" % [window.surround.frame, window.surround.level, int(window.surround.visible), window.surround.kinds.size()] \
		if window.active_frame != MapLayout.WORLD else "surround none"
	lines.append(parts["surround"])
	parts["window"] = lines[0]
	return "\n".join(lines).md5_text()

## Counts the nodes under `node` and sums the sizes of their meshes' boxes into `census` ([nodes, sizes]). The batches
## of a side's band of growth or rock (RoomBands, "Band<n>_<piece>") are counted with the rest since 2026-10-02: which
## plants a band was made of differed between two builds of one room (BandGrowth.band_steep() appended to the list
## NatureKit.present() remembers), and they were left out until that was found.
static func count_nodes(node: Node, census: Array, except: Node = null) -> void:
	for child: Node in node.get_children():
		if child == except:
			continue
		census[0] = int(census[0]) + 1
		var piece := child as MeshInstance3D
		if piece != null and piece.mesh != null:
			census[1] = (census[1] as Vector3) + piece.mesh.get_aabb().size
		count_nodes(child, census)

static func transform_text(place: Transform3D) -> String:
	return "%s|%s|%s|%s" % [place.origin.snappedf(0.001), place.basis.x.snappedf(0.001), place.basis.y.snappedf(0.001), place.basis.z.snappedf(0.001)]
