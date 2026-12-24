# ticket: FIX.1653
extends SceneTree

# What the roof rule (DressingKeepOuts.roofed) does to the trees of every room that has a roofed room within reach, per kit: trees
# left, crowns still under a roof (always 0), and the lone-tree fallback fired (CanopyStand.nearest_free). Then the rooms whose words
# flag trees (one_tree, gnarled, a named species or a stand) that end with none (expected: none), the birches of 113198, 104736 free
# of crowns, and the time of the dressing step for these rooms with the roofs ignored (before) and with them (after). Read-only.
#
#   ./run.sh --headless --script tools/roofed_trees_census.gd -- --map=$(tools/store_paths.py map) [--rooms=ID,ID ...]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const HUT: String = "104736"
const BIRCH_ROOM: String = "113198"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	var world: BakedWorld = BakedWorld.open(map_path)
	if not world.error.is_empty():
		push_error(world.error)
		quit(1)
		return
	var catalogue: MapCatalogue = world.catalogue
	var only: PackedStringArray = HeadlessWorld.list("rooms")
	var ids: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if (only.is_empty() or id in only) and catalogue.drawn(id):
			ids.append(id)
	ids.sort()
	var hut: Rect2 = catalogue.layout.rect_of(HUT) if catalogue.room_table.has(HUT) else Rect2()
	var totals: Dictionary = {"fell_back": 0, "under": 0, "rooms": 0}
	var bare_rooms: Array[String] = []
	var before_ms: int = 0
	var after_ms: int = 0
	var hut_crowns: int = 0
	var knowledge := RecordingKnowledge.new()
	for id: String in ids:
		if DressingKeepOuts.roofed_near(catalogue, id).is_empty():
			continue
		var ground: RoomFloor = RoomFloor.of(catalogue, world.overlay, id, knowledge)
		if not DressingStore.dressed(catalogue, id, ground.dressed):
			continue
		totals["rooms"] += 1
		for kit: String in DressingStore.TREE_KITS:
			var light: bool = kit == "light"
			var bare: DressingSite = DressingSite.of(catalogue, world.overlay, id, ground.facts, light)
			bare.keep_outs.roofed = []
			var began: int = Time.get_ticks_usec()
			bare.place()
			before_ms += Time.get_ticks_usec() - began
			var site: DressingSite = DressingSite.of(catalogue, world.overlay, id, ground.facts, light)
			began = Time.get_ticks_usec()
			var plan: DressingPlan = site.place()["own"]
			after_ms += Time.get_ticks_usec() - began
			var keep: DressingKeepOuts = site.keep_outs
			var left: int = 0
			var under: int = 0
			var birches: int = 0
			var probe := DressingKeepOuts.new()
			probe.middle = keep.middle
			probe.drawn = keep.drawn
			probe.roofed = keep.roofed
			var near_hut := DressingKeepOuts.new()
			near_hut.middle = keep.middle
			near_hut.drawn = keep.drawn
			near_hut.roofed.append(hut)
			for group: String in plan.settled:
				if not DressingKeepOuts.is_tree(group, light):
					continue
				for pose: Variant in plan.settled[group]:
					left += 1
					birches += 1 if group.contains("birch") else 0
					under += 1 if probe.under_a_roof(group, pose, light) else 0
					hut_crowns += 1 if hut.size != Vector2.ZERO and near_hut.under_a_roof(group, pose, light) else 0
			totals["fell_back"] += keep.fell_back
			totals["under"] += under
			print("%s %s left %d fell_back %d under %d" % [id, kit, left, keep.fell_back, under])
			if left == 0 and (site.one_tree or site.gnarled or not site.species.is_empty() or not site.stand.is_empty()):
				bare_rooms.append("%s %s" % [id, kit])
			if id == BIRCH_ROOM:
				print("  %s: birches standing %d (%s)" % [BIRCH_ROOM, birches, kit])
	print("rooms with a roof near: %d" % totals["rooms"])
	print("fell back %d, crowns still under a roof %d" % [totals["fell_back"], totals["under"]])
	print("rooms flagging trees that end with none (expected none): %s" % [bare_rooms])
	print("%s: crowns under its roof %d (always 0)" % [HUT, hut_crowns])
	print("dressing time of these rooms: roofs ignored %.1f ms, roofs kept %.1f ms" % [before_ms / 1000.0, after_ms / 1000.0])
	quit(0)
