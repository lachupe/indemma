class_name RoomEmit
extends RefCounted

const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const GROUND: String = "ground"
const TREES: String = "trees."

static func entry(catalogue: MapCatalogue, overlay: MapOverlay, id: String, knowledge: RecordingKnowledge, stored: Dictionary) -> Dictionary:
	knowledge.take()
	var own: PackedByteArray = RoomTileKeys.overlay_digest(catalogue, overlay, id)
	var ground: RoomFloor = RoomFloor.of(catalogue, overlay, id, knowledge)
	var families: Dictionary = {}
	if ground.laid:
		var plan: Dictionary = PropPlan.produce(catalogue, overlay, id)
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

static func produced(entry_made: Dictionary) -> int:
	var count: int = 0
	for family: String in entry_made.get("families", {}):
		if (entry_made["families"][family] as Dictionary).has("emit"):
			count += 1
	return count
