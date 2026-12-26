# tier: map
# world: readonly
extends "res://tests/test_support.gd"

var failed: bool = false

class MapHolder extends Node3D:
	var catalogue: MapCatalogue
	var overlay: MapOverlay

func the_homes(laid: BakedMapLoad.Loaded) -> void:
	var homes: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.PATH)), "homes")
	var wrong: Array[String] = []
	for room: String in homes:
		var place := LocalSpaceRoot.new()
		place.configure(laid.catalogue, laid.overlay, laid.catalogue.layout.frame_of(room), null, Vector3i.ZERO)
		var lids: Array = place.get_children().filter(func(child: Node) -> bool: return child is MapRoof)
		var bare := TypedRead.arr(TypedRead.dict(homes, room), "placements").is_empty()
		if lids.size() != (0 if bare else 1) or (not bare and HouseKitRoofs.over(lids[0] as MapRoof).size() != 1):
			wrong.append(room)
		place.free()
	check(not homes.is_empty() and wrong.is_empty(), "every player's home of an elven town wears its planned roof: %d of %d do not: %s" % [wrong.size(), homes.size(), wrong])

func the_place_wears_its_look(laid: BakedMapLoad.Loaded, plans: Dictionary) -> void:
	var places := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MapRoof.ELVEN_LOOKS_PATH)), "places")
	for room: String in plans:
		var place := TypedRead.dict(places, TypedRead.text(TypedRead.dict(plans, room), "frame"))
		var key := RoomKey.of(laid.catalogue, room, RoomKey.Purpose.PORTABLE)
		var own := TypedRead.dict(place, "own")
		for stated: String in OverlaySchema.ELVEN_ROOFS:
			var expected := str(own.get(key, TypedRead.dict(place, "wears").get(stated, stated)))
			check_eq(MapRoof.look_of_place(room, stated, laid.catalogue), expected, "A room's covering takes precedence over its town's")

func wears_shingle(roof: MapRoof) -> bool:
	for child: Node in roof.find_children("Roof*", "MeshInstance3D", true, false):
		var worn := (child as MeshInstance3D).material_override as ShaderMaterial
		if worn == null:
			worn = (child as MeshInstance3D).get_active_material(0) as ShaderMaterial
		if worn != null and worn.get_shader_parameter("roof_courses") == true:
			return true
	return false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		end_test(1)
		return
	var index := BuildingIndex.new()
	index.configure(laid.catalogue)
	var holder := MapHolder.new()
	holder.catalogue = laid.catalogue
	holder.overlay = laid.overlay
	root.add_child(holder)
	var seen: Dictionary = {}
	var elven_buildings: int = 0
	var plans: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.PATH)), "roofs")
	var drawn: Dictionary[String, bool] = {}
	var wrong: Array[String] = []
	var parted: Array[String] = []
	var old_lids := 0
	var unlike: Array[String] = []
	for id: String in laid.catalogue.room_table.ids():
		var key: String = index.key_of(id)
		if key.is_empty() or seen.has(key):
			continue
		seen[key] = true
		var building: Dictionary = index.building(key)
		var in_elven_place: bool = false
		for member: Variant in building["rooms"]:
			if MapRoof.is_elven(laid.catalogue, laid.overlay, str(member)):
				in_elven_place = true
				break
		in_elven_place = in_elven_place or str((building.get("roof", {}) as Dictionary).get("culture_around", "")) in MapRoof.ELVEN_CULTURES
		if not in_elven_place:
			continue
		elven_buildings += 1
		var roof := MapRoof.new()
		roof.map_catalogue = holder.catalogue
		roof.map_overlay = holder.overlay
		holder.add_child(roof)
		roof.build(building, {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY})
		if roof.covering != "elven" and roof.covering != "turf":
			wrong.append("%s (anchor %s %s, area %s): %s" % [key, building["anchor"],
				laid.catalogue.room_table.name_of(str(building["anchor"])), laid.catalogue.field(str(building["anchor"]), "area", ""), roof.covering])
		if roof.elven_look == "weathered_shingle" and not roof.kit.is_empty():
			old_lids += 1
			if not wears_shingle(roof):
				unlike.append(key)
		var over := HouseKitRoofs.over(roof)
		for at: int in over.size():
			var room := roof.rooms[roof.cells.find(roof.covered_cells[at])]
			drawn[room] = true
			var share := TypedRead.dict(TypedRead.dict(plans, room), "joined")
			var crown := TypedRead.dict(over[at], "crown")
			if share.keys().any(func(field: String) -> bool: return crown[field] != share[field]):
				parted.append(room)
		roof.queue_free()
	print("elven buildings: %d; not elven: %d" % [elven_buildings, wrong.size()])
	for line: String in wrong:
		print("  " + line)
	check(elven_buildings > 0, "the map has buildings in elven places")
	check(wrong.is_empty(), "every lid over a building in an elven place is elven: %d are not" % wrong.size())
	var missed: Array = plans.keys().filter(func(room: String) -> bool: return not drawn.has(room))
	check(not plans.is_empty() and missed.is_empty(), "every room with a planned roof draws it: %d of %d do not: %s" % [missed.size(), plans.size(), missed])
	check(old_lids > 0 and unlike.is_empty(), "an older lid of Rivendell wears the shingle of the planned roofs: %d of %d do not: %s" % [unlike.size(), old_lids, unlike])
	check(parted.is_empty(), "with everything known, every room of a joined house draws its share of the one roof: %s" % [parted])
	the_homes(laid)
	the_place_wears_its_look(laid, plans)
	holder.queue_free()
	end_test(1 if failed else 0)
