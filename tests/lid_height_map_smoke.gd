# tier: map
extends "res://tests/test_support.gd"

# FIX.710 (the user, 2026-11-29: "there is often a gap between the roof and the walls, when a smaller or squeezed house stands in
# a row with normal sized houses. The roof then takes the same height as other homes and down scaled house walls are lowered").
# A rule over the whole map, not a room list: a lid sits on its own building's walls. Of every building of the map, as the window
# lays its lid (LidPlacement.lid_transform(): its height is the tallest of its rooms'), each room's walls stand as high as the lid
# the rooms are under needs -- no room is drawn lower than the lid's eaves by more than the clearance and a small tolerance. The
# walls of a room drawn at scale s stand at s times the kits' wall; the lid's eaves at its own scale times eave_height().
#
#   ./run.sh --headless --script tests/lid_height_map_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")

## How far over its walls' top a lid's eaves may stand: MapRoof.CLEARANCE and the arch over a doorway (0.25), and a little for
## the heights a rounded scale gives.
const TOLERANCE: float = 0.1

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var options := LayoutPipeline.Options.new()
	options.seeding = RoomSeeding.seeded_items
	options.check_edits = false
	LayoutPipeline.warm()
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.stack([MapSource.OVERLAY]), options)
	check(laid.error.is_empty(), "the map is laid out: " + laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	LayoutPipeline.commit(laid)
	var layout: MapLayout = laid.catalogue.layout
	var index := MapBuildings.new()
	index.configure(laid.catalogue, laid.overlay)
	var eaves: float = MapRoof.eave_height()
	var seen: Dictionary = {}
	var lids: int = 0
	var low: int = 0
	var floating: Array[String] = []
	for id: String in laid.catalogue.rooms:
		var key: String = index.key_of(id)
		if key.is_empty() or seen.has(key):
			continue
		seen[key] = true
		var building: Dictionary = index.building(key)
		var levels: Dictionary = {}
		for cell: Variant in building["cells"]:
			levels[(cell as Vector3i).z] = true
		for level: int in levels:
			var cluster: Dictionary = BuildingIndex.on_level(building, level, level, layout)
			if cluster.is_empty():
				continue
			lids += 1
			var placed: Transform3D = LidPlacement.lid_transform(layout, cluster, layout.frame_of(str(cluster["anchor"])), Vector3i.ZERO)
			var lid_scale: float = placed.basis.get_scale().y
			for room: Variant in cluster["rooms"]:
				var own: float = minf(layout.scale_of(str(room)), 1.0)
				# Over its walls: the eaves' height, less the walls' own (the eaves clear them by the clearance).
				var gap: float = lid_scale * eaves - own * (eaves - MapRoof.CLEARANCE)
				if own < 1.0 - 0.001:
					low += 1
				if gap > MapRoof.CLEARANCE + TOLERANCE:
					floating.append("%s %s: room %s %s drawn at %.2f under a lid at %.2f, %.2f over its walls" % [key,
						laid.catalogue.rooms[key].get("name", ""), room, laid.catalogue.rooms[str(room)].get("name", ""), own, lid_scale, gap])
					break
	print("lids: %d; rooms drawn lower than full size under them: %d; floating over a room's walls: %d" % [lids, low, floating.size()])
	for line: String in floating:
		print("  " + line)
	check(lids > 500, "the map's lids are measured: %d" % lids)
	check(floating.is_empty(), "no lid floats over its own building's walls (%d do): %s" % [floating.size(), floating.slice(0, 8)])
	end_test(0)
