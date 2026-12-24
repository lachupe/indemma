# ticket: FIX.1653
extends SceneTree

# What the roof rule (DressingKeepOuts.roofed) does to the trees of every room that has a roofed room within reach, per room and
# kit: dropped (trees taken from under a roof), moved (the last tree put at the nearest free place), lost (no place found),
# fell back (the one_tree stand placed by CanopyStand.nearest_free), left (trees standing), under (crowns still under a roof, always 0).
# Then the named rooms: 104736 free of crowns, the birch of 113198, the gnarled rooms with a tree, and the time of the dressing step
# for these rooms with the roofs ignored (before) and with them (after). Read-only; opens the baked map and places in memory.
#
#   ./run.sh --headless --script tools/roofed_trees_census.gd -- --map=$(tools/store_paths.py map) [--rooms=ID,ID ...]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const HUT: String = "104736"
const BIRCH_ROOM: String = "113198"
const GNARLED_ROOMS: Array[String] = ["21059", "21107", "106061", "106062", "101648"]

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
	var totals: Dictionary = {"dropped": 0, "moved": 0, "lost": 0, "fell_back": 0, "under": 0, "rooms": 0}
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
			totals["dropped"] += keep.dropped
			totals["moved"] += keep.moved
			totals["lost"] += keep.lost
			totals["fell_back"] += keep.fell_back
			totals["under"] += under
			print("%s %s dropped %d moved %d lost %d fell_back %d left %d under %d" % [id, kit, keep.dropped, keep.moved, keep.lost,
				keep.fell_back, left, under])
			if id == BIRCH_ROOM:
				print("  %s: birches standing %d (%s)" % [BIRCH_ROOM, birches, kit])
			if id in GNARLED_ROOMS:
				print("  %s: gnarled %s, trees standing %d (%s)" % [id, site.gnarled, left, kit])
	print("rooms with a roof near: %d" % totals["rooms"])
	print("dropped %d, moved %d, lost %d, fell back %d, crowns still under a roof %d" % [totals["dropped"], totals["moved"], totals["lost"],
		totals["fell_back"], totals["under"]])
	print("%s: crowns under its roof %d (always 0)" % [HUT, hut_crowns])
	print("dressing time of these rooms: roofs ignored %.1f ms, roofs kept %.1f ms" % [before_ms / 1000.0, after_ms / 1000.0])
	quit(0)
