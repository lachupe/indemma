# ticket: FIX.308
extends SceneTree

# How each town and village icon stands on the land (FIX.308, the user, 2026-10-28: "The city icon sits on this bulky
# thermopaste like glue strip"): for every space drawn as a portal model in the world whose icon is "town" or "village",
# its model built as the window builds it (LocalSpaceRoot, ModelFooting.seat()): its footing, the lowest and the highest
# ground under it, and the foot of rock under it. Headless; prints one line per icon.
#
#   ./run.sh --headless --script tools/town_footing_probe.gd -- --map=MAP.xml

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var map_path: String = HeadlessWorld.require()
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var layout: MapLayout = catalogue.layout
	var buildings := MapBuildings.new()
	buildings.configure(catalogue, overlay)
	for id: StringName in SpaceNesting.space_ids(layout):
		var space: Dictionary = layout.space(id)
		if str(space.get("display", "")) != "portal" or StringName(str(space.get("parent", ""))) != MapLayout.WORLD:
			continue
		var made := LocalSpaceRoot.new()
		root.add_child(made)
		made.configure(catalogue, overlay, id, buildings, Vector3i.ZERO, MapLayout.WORLD)
		made.follow("")
		var icon: PortalIcon = made.icon
		if icon != null and icon.kind in ModelFooting.SETTLED:
			var placed: Dictionary = icon.get_meta(Placement.META, {})
			var feet: int = icon.pieces.filter(func(p: MeshInstance3D) -> bool: return Placement.is_foot(p)).size()
			print("%s icon=%s footing=%s ground=%.2f..%.2f foot=%.2f foot_pieces=%d box=%s" % [id, icon.kind,
				Placement.NAMES[int(placed.get("footing", 0))], float(placed.get("low", NAN)), float(placed.get("high", NAN)),
				float(placed.get("foot", 0.0)), feet, ModelFooting.bounds(icon).size])
		made.queue_free()
	quit(0)
