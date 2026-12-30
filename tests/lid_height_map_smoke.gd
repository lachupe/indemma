# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const MapSource = preload("res://tests/map_source.gd")

const TOLERANCE: float = 0.1

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path)
	check(laid.error.is_empty(), "the map is laid out: " + laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	var layout: MapLayout = laid.catalogue.layout
	var index := MapBuildings.new()
	index.configure(laid.catalogue, laid.overlay)
	var eaves: float = MapRoof.eave_height()
	var seen: Dictionary = {}
	var lids: int = 0
	var low: int = 0
	var floating: Array[String] = []
	for id: String in laid.catalogue.room_table.ids():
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
			if tower_walls_foot(str(cluster["anchor"])) <= MapRoof.CLEARANCE:
				continue
			var placed: Transform3D = LidPlacement.of_house(laid.catalogue, cluster, layout.frame_of(str(cluster["anchor"])), Vector3i.ZERO)
			var lid_scale: float = placed.basis.get_scale().y
			for room: Variant in cluster["rooms"]:
				var own: float = minf(layout.scale_of(str(room)), 1.0)
				var gap: float = lid_scale * eaves - own * (eaves - MapRoof.CLEARANCE)
				if own < 1.0 - 0.001:
					low += 1
				if gap > MapRoof.CLEARANCE + TOLERANCE:
					floating.append("%s %s: room %s %s drawn at %.2f under a lid at %.2f, %.2f over its walls" % [key,
						laid.catalogue.room_table.name_of(key), room, laid.catalogue.room_table.name_of(str(room)), own, lid_scale, gap])
					break
	print("lids: %d; rooms drawn lower than full size under them: %d; floating over a room's walls: %d" % [lids, low, floating.size()])
	for line: String in floating:
		print("  " + line)
	check(lids > 500, "the map's lids are measured: %d" % lids)
	check(floating.is_empty(), "no lid floats over its own building's walls (%d do): %s" % [floating.size(), floating.slice(0, 8)])
	end_test(0)

func tower_walls_foot(anchor: String) -> float:
	var foot: float = INF
	for part: Variant in TypedRead.arr(TypedRead.dict(BuildingIndex.tower_bodies(), anchor), "placements"):
		var placed: Dictionary = part
		if str(placed.get("layer", "")) == "wall":
			foot = minf(foot, float(str(TypedRead.arr(placed, "origin")[1])) - float(str(TypedRead.arr(placed, "size")[1])) * 0.5)
	return foot
