class_name RoomEmit
extends RefCounted

const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const GROUND: String = "ground"
const TREES: String = "trees."

static func entry(catalogue: MapCatalogue, overlay: MapOverlay, id: String, knowledge: RecordingKnowledge, stored: Dictionary, plans: Dictionary = {}) -> Dictionary:
	knowledge.take()
	var own: PackedByteArray = RoomTileKeys.overlay_digest(catalogue, overlay, id)
	var ground: RoomFloor = RoomFloor.of(catalogue, overlay, id, knowledge)
	var families: Dictionary = {}
	if ground.laid:
		var plan: Dictionary = bytes_to_var(plans[id]).get("prop_plan", {}) if plans.has(id) else prop_plan(catalogue, overlay, id)
		var stamp: String = RoomTileKeys.with_own(ground.stamp(plan), own)
		families[GROUND] = {"stamp": stamp}
		if str(stored.get(id + "|" + GROUND, "")) != stamp:
			var sink: RoomSink = ground.produce()
			sink.prop_plan = plan
			families[GROUND]["emit"] = var_to_bytes(sink.to_emit())
	if DressingStore.dressed(catalogue, id, ground.dressed):
		var kit_was: Variant = ProjectSettings.get_setting(GraphicsWords.KIT_SETTING)
		for kit: String in DressingStore.TREE_KITS:
			ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, kit)
			var site: DressingSite = DressingSite.of(catalogue, overlay, id, knowledge, ground.facts, ground.sides_known, kit == "light")
			var family: String = TREES + kit
			var site_stamp: String = RoomTileKeys.with_own(site.stamp(), own)
			families[family] = {"stamp": site_stamp}
			if str(stored.get(id + "|" + family, "")) != site_stamp:
				var dumped: Dictionary = DressingStore.dump(site, site.place())
				families[family]["emit"] = var_to_bytes({"record": var_to_bytes({"models": dumped["models"], "marks": dumped["marks"]}),
					"rows": dumped["rows"]})
		ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, kit_was)
	if families.is_empty():
		return {}
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = layout.cell_of(id)
	return {"id": id, "frame": String(layout.frame_of(id)), "storey": layout.storey_of(id), "cell": [cell.x, cell.y],
		"asks": knowledge.take(), "overlay": own, "families": families}

static func prop_plan(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	if overlay == null:
		return {}
	var plan: Dictionary = {}
	var mask: int = -1
	var key: String = ""
	for item: Dictionary in overlay.room_items(catalogue, id, false):
		if item.has("at"):
			plan[item["id"]] = {"at": item["at"], "slot": PropPlan.pinned_slot(item["at"])}
			continue
		var kind: String = PropNames.kind_of(str(item["prop"]))
		var spec: Dictionary = PropNames.kinds().get(kind, {})
		var place: String = str(spec.get("place", ""))
		if place not in ["approach", "corner"]:
			continue
		if key.is_empty():
			key = OverlayKeys.stable_key(catalogue, id)
		if place == "approach" and mask < 0:
			mask = 0
			var ways: BakedEdges = BakedEdges.of(catalogue)
			for side: int in range(4):
				var edge: EdgeWay = ways.record_at(id, side) if ways != null else null
				if edge != null and bool(edge.closure_of(id).get("opening", false)):
					mask |= 1 << side
		var openings: int = mask if place == "approach" else -1
		var reach: float = PropPlan.corner_reach(float(spec.get("footprint", 0.5)))
		var rng := RandomNumberGenerator.new()
		rng.seed = PropPlan.slot_seed(key, item)
		var start: int = rng.state
		var slots: Array[Dictionary] = PropPlan.ordered(openings, reach, {}, rng)
		plan[start] = {"openings": openings, "reach": reach, "slots": slots, "end": rng.state}
	return plan

static func produced(entry_made: Dictionary) -> int:
	var count: int = 0
	for family: String in entry_made.get("families", {}):
		if (entry_made["families"][family] as Dictionary).has("emit"):
			count += 1
	return count
