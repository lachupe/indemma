extends SceneTree

# How every Portal's model sits on the land (MAPEDIT.90 C, the user, 2026-10-23, of the dolmen over the way down at the Old
# Cemetery 12904: "The model needs to be dipped into the ground, so that at least its lower plane touches the ground"): for
# each space drawn as an instance in the world, its model built as the window builds it (LocalSpaceRoot, ModelFooting.seat()),
# the lowest face of the model (its pieces but the foot) against the land under its footprint on ModelFooting's 5 x 5 grid.
# A model is listed when its lowest face stands over the land somewhere under it by more than --air with no foot of rock
# under it (a foot fills the air down to the lowest land). Also every model set INTO a rock wall behind its way in
# (ModelFooting.inset(), MAPEDIT.90 round 3), at a space's main way and at its other ways (side doors), as `insets`.
# Headless; writes only --out.
#
#   ./run.sh --headless --script tools/entrance_seating.gd -- --map=MAP.xml --out=FILE [--air=0.1]

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var map_path: String = HeadlessWorld.require()
	var out: String = ""
	var air: float = 0.1
	out = HeadlessWorld.argument("out", out)
	air = float(HeadlessWorld.argument("air", str(air)))
	if map_path.is_empty() or out.is_empty():
		push_error("entrance_seating: --map= and --out= are needed")
		quit(2)
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(arguments)))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var layout: MapLayout = catalogue.layout
	var buildings := MapBuildings.new()
	buildings.configure(catalogue, overlay)
	var listed: Array[Dictionary] = []
	var seen: int = 0
	var insets: Array[Dictionary] = []
	var doors_seen: int = 0
	for id: StringName in SpaceNesting.space_ids(layout):
		if str(layout.space(id).get("display", "")) != "portal" or StringName(str(layout.space(id).get("parent", ""))) != MapLayout.WORLD:
			continue
		var made := LocalSpaceRoot.new()
		root.add_child(made)
		made.configure(catalogue, overlay, id, buildings, Vector3i.ZERO, MapLayout.WORLD)
		made.follow("")
		var icon: PortalIcon = made.icon
		if icon != null and icon.has_meta("inset"):
			insets.append({"space": str(id), "from": str(layout.front_way(id).get("room", "")), "dir": str(layout.front_way(id).get("dir", "")),
				"icon": icon.kind, "back": snappedf(float(icon.get_meta("inset")), 0.01), "leaf": inset_leaf(icon), "way": "main"})
		if icon != null and not icon.pieces.is_empty() and ModelFooting.applies(made):
			seen += 1
			var box: AABB = ModelFooting.bounds(icon)
			var placed: Transform3D = made.transform * icon.transform
			var bottom: float = INF
			for corner: int in range(8):
				bottom = minf(bottom, (placed * box.get_endpoint(corner)).y)
			var under: Vector2 = ModelFooting.ground_under(layout, box, placed, Vector3i.ZERO)
			var footing: Dictionary = icon.get_meta("footing", {})
			var foot: float = float(footing.get("foot", 0.0))
			# A foot of rock under it fills the air down to the lowest land (ModelFooting.add_foot()).
			if foot <= 0.0 and bottom - under.x > air:
				listed.append({"space": str(id), "from": str(layout.front_way(id).get("room", "")), "icon": icon.kind,
					"entrance": str(icon.get_meta("entrance", "")), "bottom": snappedf(bottom, 0.01), "low": snappedf(under.x, 0.01),
					"high": snappedf(under.y, 0.01), "foot": snappedf(foot, 0.01), "footing": int(footing.get("footing", -1)),
					"model": str(made.record.get("model", made.record.get("stairwell_model", "")))})
		made.free()
	# The models at the portals' other ways in (MapLayout.side_doors_of(), as LocalSpaces.build_side_door() builds them).
	for room: String in catalogue.rooms:
		if layout.frame_of(room) != MapLayout.WORLD:
			continue
		for side: int in layout.side_doors_of(room):
			var door := LocalSpaceRoot.new()
			root.add_child(door)
			door.configure_portal(catalogue, overlay, layout.side_portal(room, side), buildings, Vector3i.ZERO, MapLayout.WORLD)
			doors_seen += 1
			if door.icon != null and door.icon.has_meta("inset"):
				insets.append({"space": str(layout.side_portal(room, side).get("space", "")), "from": room, "dir": MapPresentation.SIDES[side],
					"icon": door.icon.kind, "back": snappedf(float(door.icon.get_meta("inset")), 0.01), "leaf": inset_leaf(door.icon), "way": "side"})
			door.free()
	listed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["bottom"]) - float(a["low"]) > float(b["bottom"]) - float(b["low"]))
	var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"models": seen, "air": air, "listed": listed, "side_doors": doors_seen, "insets": insets}, "\t", true) + "\n")
	file.close()
	print("entrance_seating: %d models seated by ModelFooting, %d with their lowest face over the land (more than %.2f, no foot)" % [seen, listed.size(), air])
	for row: Dictionary in listed.slice(0, 25):
		print("  %-44s from %-7s %-10s %-24s bottom %.2f over land %.2f..%.2f, foot %.2f" % [row["space"], row["from"], row["icon"],
			row["entrance"], row["bottom"], row["low"], row["high"], row["foot"]])
	var mains: int = insets.filter(func(row: Dictionary) -> bool: return row["way"] == "main").size()
	print("entrance_seating: set into a rock wall (insets): %d of %d main-way models, %d of %d side doors" % [mains, seen,
		insets.size() - mains, doors_seen])
	for row: Dictionary in insets:
		print("  inset %-44s from %-7s %-5s %-5s back %.2f leaf %s" % [row["space"], row["from"], row["dir"], row["icon"], row["back"], row["leaf"]])
	quit(0)

## The leaf an inset holds, by its pieces (PortalIcon.inset_leaf()): "roots", "stone", "timber" or "" for the dark.
static func inset_leaf(icon: PortalIcon) -> String:
	var leaves: int = 0
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.get_meta("label", "")) == "DoorLeaf":
			leaves += 1
	return "" if leaves == 0 else ("roots" if leaves > 8 else ("timber" if leaves > 1 else "stone"))
