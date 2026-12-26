# tier: map
extends "res://tests/test_support.gd"

const HUNG_KINDS: Array[String] = ["lamp", "torch", "vine", "shackles"]

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty():
		print("no --map= given: the whole-map check was skipped")
		end_test(0)
		return
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	var loaded: BakedMapLoad.Loaded = open_baked_map(map_path)
	if loaded.error.is_empty():
		check_ways(loaded.catalogue, loaded.overlay)
	end_test(1 if failed else 0)

func check_ways(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var ids: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if overlay.room_props(catalogue, id).any(func(name: String) -> bool: return PropNames.kind_of(name) in HUNG_KINDS):
			ids.append(id)
	var found: Dictionary = {"pieces": 0, "rooms": {}, "reaching": 0, "unplaced": 0}
	for id: String in ids:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		MapProps.build(view, catalogue, overlay)
		check_room(catalogue, view, id, found)
		view.free()
	print("hung pieces on the map: %d rooms asked, %d pieces, %d reach into a way in %d rooms, %d of their props found no place" % [
		ids.size(), found["pieces"], found["reaching"], (found["rooms"] as Dictionary).size(), found["unplaced"]])
	check(int(found["pieces"]) > ids.size() / 3, "The rooms hang their pieces: %d in %d rooms" % [found["pieces"], ids.size()])
	check(int(found["reaching"]) == 0, "No hung piece reaches into the way through a side: %d do, in rooms %s" % [
		found["reaching"], str((found["rooms"] as Dictionary).keys())])

func check_room(catalogue: MapCatalogue, view: MapRoomView, id: String, found: Dictionary) -> void:
	if not view.has_node("Props"):
		return
	var props: Node = view.get_node("Props")
	for name: Variant in props.get_meta("unplaced", []):
		found["unplaced"] += int(PropNames.kind_of(str(name)) in HUNG_KINDS)
	for child: Node in props.get_children():
		if bool(child.get_meta("pinned", false)):
			continue
		var hung: int = child.find_children("*", "MeshInstance3D", true, false).filter(func(node: Node) -> bool: return node.has_meta("hung")).size()
		found["pieces"] += hung
		if hung > 0 and PropSlots.reaches_way(catalogue, view, child as Node3D):
			found["reaching"] += 1
			found["rooms"][id] = true
			print("in a way: room %s %s at %s" % [id, child.get_meta("kind", ""), str((child as Node3D).position)])
