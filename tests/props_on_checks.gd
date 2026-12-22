## FIX.786's checks of things standing on another (a baked prop's `on`), run by tests/props_smoke.gd on its fixture and on the
## map: `t` is the running test (test_support.gd), whose check() each finding goes to.
extends RefCounted

## FIX.786: the fixture's kitchen (96): a table its words name, and a lantern the props layer puts on it (`on`; fixture() reads it).
static func seed_kitchen(t, map: MapCatalogue, overlay: MapOverlay) -> void:
	t.add_room(map, "96", Vector3i(3, 5, 0), "INDOORS", {"name": "A Kitchen", "contents": "A small table stands here."})
	for held: Dictionary in [overlay.data, overlay.base]:
		(held["rooms"] as Dictionary)["96"] = {"baked_props": [
			{"prop": "table", "origin": "reading", "builder": "props", "evidence": "reading: table \"a small table\""},
			{"prop": "lamp", "origin": "reading", "builder": "props", "evidence": "reading: lamp \"a lantern on the table\"",
				"where": "on the table", "on": "table"}]}
	overlay.forget_resolved()

## FIX.786: the fixture's kitchen (96): its lantern, which the layer puts `on` the table, stands on the table's top, hanging nothing,
## not set along the walls.
static func fixture(t, view: MapRoomView) -> void:
	t.check(view != null and view.has_node("Props"), "The kitchen (96) is built with its props")
	if view == null or not view.has_node("Props"):
		return
	var table: Node3D = null
	var lamp: Node3D = null
	for child: Node in view.get_node("Props").get_children():
		if str(child.get_meta("kind", "")) == "table":
			table = child as Node3D
		elif str(child.get_meta("kind", "")) == "lamp":
			lamp = child as Node3D
	t.check(table != null and lamp != null, "The kitchen stands its table and its lantern")
	if table == null or lamp == null:
		return
	var top: AABB = table.transform * MapProps.extent_of(table)
	var box: AABB = lamp.transform * MapProps.extent_of(lamp)
	t.check(str(lamp.get_meta("on", "")) == "table", "The lantern is marked as standing on the table")
	t.check(box.get_center().x >= top.position.x and box.get_center().x <= top.end.x and box.get_center().z >= top.position.z
		and box.get_center().z <= top.end.z and absf(box.position.y - top.end.y) < 0.05,
		"The lantern stands on the table's top: %s on %s" % [box, top])
	var hung: bool = false
	for drawn: Node in lamp.find_children("*", "MeshInstance3D", true, false):
		hung = hung or drawn.has_meta("hung")
	t.check(not hung and box.size.y < 1.0, "and it is the lantern's on_top form, hung from nothing: %.2f tall" % box.size.y)

## FIX.786 (the user, 2026-12-02, at 116785: "I do not see a lamp"; its words: "on the cart, there is a hooded brass lantern"): every
## room whose props layer puts a thing on another (a baked prop's `on`, tools/props_bake.py stand_on()) built with its props: each such
## thing of a kind with an `on_top` form whose host stood stands ON it, read from the drawn nodes: its holder marked `on`, its middle
## within the host's top, its foot at the top's height, no piece of it hung. The registry row prop.on's drawn check.
static func on_map(t, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var kinds: Dictionary = PropNames.kinds()
	var rooms: int = 0
	var stood: int = 0
	for id: String in catalogue.room_table.ids():
		var asked: Array[Dictionary] = []
		for item: Dictionary in overlay.room_items(catalogue, id, false):
			if item.has("on") and not item.has("at") and (kinds.get(PropNames.kind_of(str(item["prop"])), {}) as Dictionary).get("on_top") is Dictionary:
				asked.append(item)
		if asked.is_empty():
			continue
		var view := MapRoomView.new()
		t.root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		MapProps.build(view, catalogue, overlay)
		rooms += 1
		var group: Node3D = view.get_node_or_null("Props") as Node3D
		for item: Dictionary in asked:
			var label: String = "%s on %s in room %s (%s)" % [item["prop"], item["on"], id, catalogue.room_table.name_of(id)]
			var host: Node3D = null
			var guest: Node3D = null
			for child: Node in (group.get_children() if group != null else []):
				if str(child.get_meta("name", "")) == str(item["on"]) and not child.has_meta("on") and host == null:
					host = child as Node3D
				if str(child.get_meta("item", "")) == str(item["id"]):
					guest = child as Node3D
			if host == null or guest == null:
				continue      # its host or itself left out by the room's own rules (a fate): nothing to stand on
			var top: AABB = host.transform * MapProps.extent_of(host)
			var box: AABB = guest.transform * MapProps.extent_of(guest)
			var middle: Vector3 = box.get_center()
			var fits: bool = top.size.x >= 2.0 * float((kinds[PropNames.kind_of(str(item["prop"]))]["on_top"] as Dictionary).get("footprint", 0.2)) \
				and top.size.z >= 2.0 * float((kinds[PropNames.kind_of(str(item["prop"]))]["on_top"] as Dictionary).get("footprint", 0.2))
			if not fits:
				continue      # a top too small: placed as its kind is (MapProps.top_slot())
			stood += 1
			t.check(str(guest.get_meta("on", "")) == str(item["on"]), "%s: its holder is marked as standing on its host" % label)
			t.check(middle.x >= top.position.x and middle.x <= top.end.x and middle.z >= top.position.z and middle.z <= top.end.z,
				"%s stands within its host's top: %s in %s" % [label, middle, top])
			t.check(absf(box.position.y - top.end.y) < 0.05, "%s stands at its host's top: its foot %.2f, the top %.2f" % [label, box.position.y, top.end.y])
			var hung: bool = false
			for drawn: Node in guest.find_children("*", "MeshInstance3D", true, false):
				hung = hung or drawn.has_meta("hung")
			t.check(not hung, "%s hangs nothing" % label)
		view.free()
	print("on another thing: %d rooms built, %d things stood on their hosts" % [rooms, stood])
	if rooms == 0:
		print("  note: the props layer holds no `on` yet (it predates FIX.786's bake); nothing to stand")
	else:
		t.check(stood > 0, "Things the words put on another stand on it: %d in %d rooms" % [stood, rooms])
