class_name RoomEmit
extends RefCounted

const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const GROUND: String = "ground"
const TREES: String = "trees."
const PROPS: String = "props"

static func entry(catalogue: MapCatalogue, overlay: MapOverlay, id: String, knowledge: RecordingKnowledge, stored: Dictionary, floors: Dictionary, courses: Dictionary = {}) -> Dictionary:
	knowledge.take()
	var own: PackedByteArray = RoomTileKeys.overlay_digest(catalogue, overlay, id)
	var ground: RoomFloor = RoomFloor.of(catalogue, overlay, id, knowledge)
	var ground_asks: Array = knowledge.peek()
	var families: Dictionary = {}
	var payload: PackedByteArray = prop_payload(catalogue, overlay, id, ground, courses)
	if not payload.is_empty():
		var hash_props := HashingContext.new()
		hash_props.start(HashingContext.HASH_SHA256)
		hash_props.update(payload)
		var prop_stamp: String = hash_props.finish().hex_encode()
		families[PROPS] = {"stamp": prop_stamp}
		if str(stored.get(id + "|" + PROPS, "")) != prop_stamp:
			families[PROPS]["emit"] = payload
	if ground.laid:
		var stamp: String = RoomTileKeys.with_own(ground.stamp(), own)
		families[GROUND] = {"stamp": stamp}
		if str(stored.get(id + "|" + GROUND, "")) != stamp:
			var sink: RoomSink = ground.produce()
			families[GROUND]["emit"] = var_to_bytes(sink.to_emit())
	if DressingStore.dressed(catalogue, id, ground.dressed):
		var site: DressingSite = DressingSite.of(catalogue, overlay, id, ground.facts, false)
		var appearance: PackedByteArray = var_to_bytes(DressingStore.appearance(site))
		for kit: String in DressingStore.TREE_KITS:
			var family: String = TREES + kit
			site.relight(kit == "light")
			families[family] = dressing_family(site, own, str(stored.get(id + "|" + family, "")), appearance)
	if families.is_empty():
		return {}
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = layout.cell_of(id)
	for direction: String in ["up", "down"]:
		if BakedRooms.visible(catalogue, id, direction) and KnownWays.secret_of(catalogue, id, direction):
			knowledge.vertical_way_hidden(catalogue, id, direction)
	var made: Dictionary = {"id": id, "frame": String(layout.frame_of(id)), "storey": layout.storey_of(id), "cell": [cell.x, cell.y],
		"asks": knowledge.take(), "overlay": own, "families": families}
	if families.has(PROPS) and not courses.is_empty():
		made["tiles"] = PropPlan.course_tiles(layout, id, courses["size"])
	var held: Dictionary = floor_numbers(catalogue, overlay, id, ground, ground_asks, str(floors.get(id, "")))
	if not held.is_empty():
		made["numbers"] = held
	return made

static func can_differ(catalogue: MapCatalogue, ask: Array) -> bool:
	match int(ask[0]):
		RecordingKnowledge.UNKNOWN, RecordingKnowledge.HIDDEN:
			return KnownWays.secret_of(catalogue, str(ask[3]), str(ask[2]))
		RecordingKnowledge.SHOWN:
			return true
	return false

static func floor_numbers(catalogue: MapCatalogue, overlay: MapOverlay, id: String, ground: RoomFloor, ground_asks: Array, floor_name: String) -> Dictionary:
	var held: Dictionary = FloorNumbers.entry(ground, floor_name)
	if held.is_empty():
		return {}
	held["asks"] = ground_asks
	var others: Array = []
	var told: Dictionary = {held["digest"]: true}
	var tried: Dictionary = {"": true}
	var queue: Array = [[]]
	var at: int = 0
	var open_asks: Callable = func(ask: Array) -> bool: return can_differ(catalogue, ask)
	var asked: int = 0
	while at < queue.size():
		var flips: Array = queue[at]
		at += 1
		var raised: Array = ground_asks.filter(open_asks)
		if not flips.is_empty():
			var knowledge: FlippedKnowledge = FlippedKnowledge.of_all(flips)
			var other: Dictionary = FloorNumbers.entry(RoomFloor.of(catalogue, overlay, id, knowledge), floor_name)
			raised = knowledge.peek().filter(open_asks)
			if not other.is_empty() and not told.has(other["digest"]):
				told[other["digest"]] = true
				other["asks"] = flips
				others.append(other)
		asked = maxi(asked, raised.size())
		for ask: Array in raised:
			var keys: PackedStringArray = PackedStringArray()
			for had: Array in flips:
				keys.append(RecordingKnowledge.key_of(had))
			if keys.has(RecordingKnowledge.key_of(ask)):
				continue
			keys.append(RecordingKnowledge.key_of(ask))
			keys.sort()
			var combined: String = "\n".join(keys)
			if tried.has(combined):
				continue
			tried[combined] = true
			var more: Array = flips.duplicate()
			more.append(ask)
			queue.append(more)
	held["others"] = others
	held["asked"] = asked
	return held

static func dressing_family(site: DressingSite, own: PackedByteArray, stored_stamp: String, appearance: PackedByteArray = PackedByteArray()) -> Dictionary:
	var stamp: String = ""
	if site.land:
		var prev_reach: Variant = DressingSite.stored_reach(stored_stamp)
		if prev_reach != null:
			var kept_stamp: String = RoomTileKeys.with_own(site.stamp_at(int(prev_reach)), own)
			if stored_stamp == kept_stamp:
				return {"stamp": kept_stamp}
	else:
		stamp = RoomTileKeys.with_own(site.stamp(), own)
		if stored_stamp == stamp:
			return {"stamp": stamp}
	var dumped: Dictionary = DressingStore.dump(site, site.place())
	if site.land:
		stamp = RoomTileKeys.with_own(site.stamp(), own)
	if appearance.is_empty():
		appearance = var_to_bytes(DressingStore.appearance(site))
	var record: PackedByteArray = var_to_bytes({"models": dumped["models"], "marks": dumped["marks"]})
	return {"stamp": stamp,
		"emit": var_to_bytes({"record": record, "rows": dumped["rows"], "appearance": appearance})}

static func prop_payload(catalogue: MapCatalogue, overlay: MapOverlay, id: String, ground: RoomFloor, courses: Dictionary = {}) -> PackedByteArray:
	if overlay == null:
		return PackedByteArray()
	var items: Array[Dictionary] = overlay.room_items(catalogue, id, false)
	var portal: bool = not catalogue.layout.portals_from(id).is_empty()
	if items.is_empty() and not portal:
		return PackedByteArray()
	var plan: Dictionary = _poses_of(catalogue, overlay, id, items, ground, courses)
	var demand: PackedStringArray = RoomTileKeys.prop_demand(items)
	var by_room: bool = portal
	for name: String in demand:
		if PropNames.kind_of(name) in PropNames.BRIDGE_KINDS:
			by_room = true
			break
	return var_to_bytes({"poses": var_to_bytes(plan) if not plan.is_empty() else PackedByteArray(),
		"demand": null if portal else demand, "by_room": by_room})

static func prop_plan(catalogue: MapCatalogue, overlay: MapOverlay, id: String, ground: RoomFloor = null) -> Dictionary:
	return _poses_of(catalogue, overlay, id, overlay.room_items(catalogue, id, false), ground) if overlay != null else {}

static func _poses_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, items: Array[Dictionary], ground: RoomFloor, courses: Dictionary = {}) -> Dictionary:
	if items.is_empty():
		return {}
	var plan: Dictionary = {}
	var taken: Array[Vector3] = []
	var loose: Array[Dictionary] = []
	for item: Dictionary in items:
		if item.has("anchor"):
			if item["anchor"] in ["wall", "floor"]:
				var exact: Dictionary = PropPlan.anchored(item)
				plan[item["id"]] = {"anchor": PropPlan.anchor_key(item), "slot": exact}
				taken.append_array(PropPlan.footprints(PropNames.kind_row(PropNames.kind_of(str(item["prop"]))), exact))
			continue
		if not item.has("at"):
			loose.append(item)
			continue
		var fixed: Dictionary = PropPlan.pinned_slot(item["at"])
		plan[item["id"]] = {"at": item["at"], "slot": fixed}
		var kind: String = PropNames.kind_of(str(item["prop"]))
		taken.append_array(PropPlan.footprints(PropNames.kind_row(kind), fixed))
	if loose.is_empty():
		return plan
	if ground == null:
		ground = RoomFloor.of(catalogue, overlay, id, RecordingKnowledge.new())
	if ground.bridge:
		return plan
	var area: ActiveArea = null
	var near: Dictionary = {}
	var sides: Array[Dictionary] = []
	var key: String = OverlayKeys.stable_key(catalogue, id)
	var read: Callable = TreeWords.reader(catalogue, id)
	for item: Dictionary in NamedTrees.middle_first(PropPlan.spaced_first(loose), read):
		var name: String = str(item["prop"])
		var spec: Dictionary = PropNames.kind_row(PropNames.kind_of(name))
		if spec.is_empty() or bool(spec.get("floats", false)) or item.has("on") or not PropNames.side_of(name).is_empty() or NamedTrees.names_none(item, read):
			continue
		spec = PropPlan.under_roof(spec, ground.sky, PropNames.appearance_of(name))
		if sides.is_empty() and (str(spec.get("place", "edge")) in ["approach", "wall"] or TreeWords.is_one(item)):
			for side: int in range(4):
				sides.append(BakedEdges.closure_on(catalogue, id, side))
		if TreeWords.is_one(item):
			spec = NamedTrees.spec_of(spec, read.call(item), sides, NamedTrees.grown_by(catalogue.layout, id), NamedTrees.on_open_ground(catalogue, id))
		var place: String = str(spec.get("place", "edge"))
		if place not in ["approach", "corner", "quadrant", "edge", "wall"] and place not in NamedTrees.PLACES:
			continue
		if place == "wall" and BakedRooms.flag(catalogue, id, "cave"):
			continue
		if area == null:
			var vertical: Array[String] = []
			for direction: String in ["up", "down"]:
				if BakedRooms.visible(catalogue, id, direction):
					vertical.append(direction)
			var anchors: Dictionary = RoomAnchors.resolve(catalogue, overlay, id, vertical)
			area = ActiveArea.of_room(PlayZone.of(catalogue, id), anchors, ground.facts.road_lines, BakedRooms.all_side_facts(catalogue, id),
				ground.indoor and ground.terrain == "INDOORS", catalogue, id).laid()
		var course: Array[Vector3] = []
		if not courses.is_empty() and place not in NamedTrees.PLACES and PropNames.kind_of(name) != "tree":
			var made: bool = PropPlan.made(item)
			if not near.has(made):
				near[made] = PropPlan.course_circles(courses, catalogue.layout, id, made)
			course = near[made]
		var rng := RandomNumberGenerator.new()
		rng.seed = PropPlan.slot_seed(key, item)
		var start: int = rng.state
		var pose: Dictionary = PropPlan.placement(spec, sides, area, taken, rng, PropPlan.wall_faces(catalogue.layout, id), course)
		if not pose.is_empty():
			plan[start] = pose
			taken.append_array(PropPlan.footprints(spec, pose["slot"]))
	return plan

static func produced(entry_made: Dictionary) -> int:
	var count: int = 0
	for family: String in entry_made.get("families", {}):
		if (entry_made["families"][family] as Dictionary).has("emit"):
			count += 1
	return count
