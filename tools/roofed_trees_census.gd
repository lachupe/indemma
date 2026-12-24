# ticket: FIX.1653
extends SceneTree

# Does the roof rule (DressingKeepOuts.roofed) hold, and what does it cost? Every room with a ROOFED-sky room within reach (found by
# a plain cell scan, not by the rule's own list) is dressed twice, roofs ignored and roofs kept, both kits, own and feature plans, all
# rows (own and extra). It prints: trees dropped per room and kit and in total; every crown still meeting a roofed room's rectangle
# with the reason it stands (own room, frame, storey, tree room, height with both heights, or a failure of the rule); 104736 with its
# neighbours; pairs refused by at_height; rooms read at floor 0 for want of a ground record on high land; words-flagged tree rooms
# that had a tree before and end with none; the birches of 113198; and the time of DressingSite.of plus place() per pass, the order
# alternating from room to room. Read-only.
#
#   ./run.sh --headless --script tools/roofed_trees_census.gd -- --map=$(tools/store_paths.py map) [--rooms=ID,ID ...]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const HUT: String = "104736"
const BIRCH_ROOM: String = "113198"
const LISTED: int = 20

var catalogue: MapCatalogue
var world: BakedWorld
var layout: MapLayout
var standing: Dictionary = {}
var shown_standing: int = 0
var refused: Dictionary = {}
var no_record: Dictionary = {}
var hut_before: int = 0
var hut_after: int = 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	world = BakedWorld.open(map_path)
	if not world.error.is_empty():
		push_error(world.error)
		quit(1)
		return
	catalogue = world.catalogue
	layout = catalogue.layout
	var only: PackedStringArray = HeadlessWorld.list("rooms")
	var ids: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if (only.is_empty() or id in only) and catalogue.drawn(id):
			ids.append(id)
	ids.sort()
	report_hut()
	var totals: Dictionary = {"rooms": 0, "before": 0, "after": 0, "fell_back": 0, "full": 0, "light": 0, "ignored_us": 0, "kept_us": 0}
	var lost_rooms: Array[String] = []
	var knowledge := RecordingKnowledge.new()
	var turn: int = 0
	for id: String in ids:
		if layout.frame_of(id) != MapLayout.WORLD:
			continue
		var roofs: Array[String] = roofs_of(id)
		if roofs.is_empty() and not (HUT in neighbours(id)):
			continue
		var ground: RoomFloor = RoomFloor.of(catalogue, world.overlay, id, knowledge)
		if not DressingStore.dressed(catalogue, id, ground.dressed):
			continue
		totals["rooms"] += 1
		note_refused(id, roofs)
		turn += 1
		for kit: String in DressingStore.TREE_KITS:
			var light: bool = kit == "light"
			var ignored: Dictionary = {}
			var kept: Dictionary = {}
			if turn % 2 == 0:
				ignored = dress(id, ground, light, false)
				kept = dress(id, ground, light, true)
			else:
				kept = dress(id, ground, light, true)
				ignored = dress(id, ground, light, false)
			totals["ignored_us"] += int(ignored["usec"])
			totals["kept_us"] += int(kept["usec"])
			var before: Array[Dictionary] = crowns_of(ignored["plans"], light)
			var after: Array[Dictionary] = crowns_of(kept["plans"], light)
			var site: DressingSite = kept["site"]
			var hits_before: int = count_hits(id, site, before, roofs, null)
			var hits_after: int = count_hits(id, site, after, roofs, site.keep_outs.roofed)
			totals["before"] += before.size()
			totals["after"] += after.size()
			totals[kit] += before.size() - after.size()
			totals["fell_back"] += site.keep_outs.fell_back
			if before.size() != after.size() or hits_after > 0:
				print("%s %s trees %d -> %d (dropped %d), crowns still meeting a roofed room %d (was %d), fell_back %d" % [
					id, kit, before.size(), after.size(), before.size() - after.size(), hits_after, hits_before, site.keep_outs.fell_back])
			var flagged: bool = site.one_tree or site.gnarled or not site.species.is_empty() or not site.stand.is_empty()
			if flagged and not before.is_empty() and after.is_empty():
				lost_rooms.append("%s %s (%d -> 0)" % [id, kit, before.size()])
			if id == BIRCH_ROOM:
				print("  %s %s: birches before %d, after %d, fell_back %d" % [BIRCH_ROOM, kit, birches(before), birches(after), site.keep_outs.fell_back])
	print("rooms dressed: %d" % totals["rooms"])
	print("tree rows, roofs ignored %d, roofs kept %d, dropped %d (full %d, light %d); lone-tree fallback fired %d" % [
		totals["before"], totals["after"], totals["before"] - totals["after"], totals["full"], totals["light"], totals["fell_back"]])
	print("crowns still meeting a roofed room, by reason:")
	for reason: String in standing:
		print("  %s: %d" % [reason, standing[reason]])
	if standing.is_empty():
		print("  none")
	print("%s crowns meeting its rectangle: roofs ignored %d, roofs kept %d" % [HUT, hut_before, hut_after])
	print("roofed rooms not counted as a roof for a room beside them: %d" % refused.size())
	var shown: int = 0
	for key: String in refused:
		if shown >= LISTED:
			break
		shown += 1
		print("  %s" % refused[key])
	print("rooms read at floor 0 without a ground record on land at or above half a level: %d" % no_record.size())
	shown = 0
	for room: String in no_record:
		if shown >= LISTED:
			break
		shown += 1
		print("  %s land %.2f" % [room, no_record[room]])
	print("words-flagged tree rooms that had a tree and end with none (expected none): %s" % [lost_rooms])
	print("time (DressingSite.of + place, alternating order): roofs ignored %.1f ms, roofs kept %.1f ms" % [
		totals["ignored_us"] / 1000.0, totals["kept_us"] / 1000.0])
	quit(0)

func dress(id: String, ground: RoomFloor, light: bool, with_roofs: bool) -> Dictionary:
	var began: int = Time.get_ticks_usec()
	var site: DressingSite = DressingSite.of(catalogue, world.overlay, id, ground.facts, light)
	if not with_roofs:
		site.keep_outs.roofed = []
	var plans: Dictionary = site.place()
	return {"site": site, "plans": plans, "usec": Time.get_ticks_usec() - began}

func neighbours(id: String) -> Array[String]:
	var out: Array[String] = []
	var cell: Vector3i = layout.cell_of(id)
	for dx: int in range(-DressingKeepOuts.ROOF_SEARCH, DressingKeepOuts.ROOF_SEARCH + 1):
		for dy: int in range(-DressingKeepOuts.ROOF_SEARCH, DressingKeepOuts.ROOF_SEARCH + 1):
			for other: String in layout.rooms_at(MapLayout.WORLD, Vector3i(cell.x + dx, cell.y + dy, cell.z)):
				if other != id and not out.has(other):
					out.append(other)
	return out

func roofs_of(id: String) -> Array[String]:
	var out: Array[String] = []
	if BakedRooms.sky(catalogue, id) == BakedRooms.ROOFED:
		out.append(id)
	for other: String in neighbours(id):
		if BakedRooms.sky(catalogue, other) == BakedRooms.ROOFED:
			out.append(other)
	return out

func crowns_of(plans: Dictionary, light: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for name: String in ["own", "features"]:
		var plan: DressingPlan = plans.get(name)
		if plan == null:
			continue
		for row: DressingRows in plan.rows:
			if not DressingKeepOuts.is_tree(row.kind, light):
				continue
			for i: int in range(row.size()):
				var pose: Transform3D = row.pose(i)
				out.append({"kind": row.kind, "pose": pose, "crown": PiecePlacer.footprint(row.kind, maxf(pose.basis.x.length(), pose.basis.z.length()), light)})
	return out

func birches(crowns: Array[Dictionary]) -> int:
	var count: int = 0
	for crown: Dictionary in crowns:
		count += 1 if str(crown["kind"]).contains("birch") else 0
	return count

func meets(id: String, site: DressingSite, crown: Dictionary, roof: String) -> bool:
	var drawn: Vector2 = layout.dims_of(id) * site.relief_scale
	var middle: Vector2 = layout.centre_of(id)
	var at: Vector3 = (crown["pose"] as Transform3D).origin
	var point := Vector2(middle.x + at.x / Grid.SIZE * drawn.x, middle.y - at.z / Grid.SIZE * drawn.y)
	var rect: Rect2 = layout.rect_of(roof)
	var gap := Vector2(maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0), maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0))
	gap *= Vector2(Grid.SIZE / maxf(drawn.x, 0.001), Grid.SIZE / maxf(drawn.y, 0.001))
	return gap.length_squared() < float(crown["crown"]) * float(crown["crown"])

func count_hits(id: String, site: DressingSite, crowns: Array[Dictionary], roofs: Array[String], listed: Variant) -> int:
	var hits: int = 0
	for crown: Dictionary in crowns:
		for roof: String in roofs:
			if not meets(id, site, crown, roof):
				continue
			if roof == HUT:
				if listed == null:
					hut_before += 1
				else:
					hut_after += 1
			hits += 1
			if listed != null:
				note_standing(id, roof, crown, listed)
	return hits

func why(id: String, roof: String, listed: Array[Rect2]) -> String:
	if roof == id:
		return "own room"
	if layout.frame_of(id) != layout.frame_of(roof):
		return "frame"
	if layout.storey_of(id) != layout.storey_of(roof):
		return "storey"
	if str(layout.elevation_record(roof).get("kind", "")) == "tree":
		return "tree room"
	var gap: float = absf(layout.ground.stand_height(id) - layout.ground.stand_height(roof))
	if gap >= Grid.LEVEL_HEIGHT * 0.5:
		return "height"
	if layout.rect_of(roof) in listed:
		return "LISTED AND STILL STANDING"
	return "NOT LISTED, SAME HEIGHT"

func note_standing(id: String, roof: String, crown: Dictionary, listed: Array[Rect2]) -> void:
	var reason: String = why(id, roof, listed)
	standing[reason] = int(standing.get(reason, 0)) + 1
	if shown_standing < LISTED:
		shown_standing += 1
		print("  stands %s in %s under roof %s (%s): heights %.2f / %.2f, floors %.2f / %.2f, storeys %d / %d" % [
			crown["kind"], id, roof, reason, layout.ground.stand_height(id), layout.ground.stand_height(roof),
			layout.ground.room_floor(id), layout.ground.room_floor(roof), layout.storey_of(id), layout.storey_of(roof)])

func note_refused(id: String, roofs: Array[String]) -> void:
	for roof: String in roofs:
		if roof == id or DressingKeepOuts.at_height(layout, id, roof):
			continue
		var key: String = "%s|%s" % [id, roof]
		refused[key] = "%s beside %s: stand_height %.2f / %.2f, floors %.2f / %.2f, storeys %d / %d, tree room %s" % [
			id, roof, layout.ground.stand_height(id), layout.ground.stand_height(roof), layout.ground.room_floor(id), layout.ground.room_floor(roof),
			layout.storey_of(id), layout.storey_of(roof), str(layout.elevation_record(roof).get("kind", "")) == "tree"]
	for room: String in [id] + roofs:
		if layout.has_ground_record(room) or not layout.ground.has_land():
			continue
		var land: float = layout.ground.land_under(room)
		if land >= Grid.LEVEL_HEIGHT * 0.5:
			no_record[room] = land

func report_hut() -> void:
	if not catalogue.room_table.has(HUT):
		print("%s: not in this map" % HUT)
		return
	var sky: Variant = BakedRooms.sky(catalogue, HUT)
	print("%s: sky %s (roofed %s), rect %s, ground record %s, floor %.2f, storey %d, stand_height %.2f, kind '%s'" % [
		HUT, sky, sky == BakedRooms.ROOFED, layout.rect_of(HUT), layout.has_ground_record(HUT), layout.ground.room_floor(HUT),
		layout.storey_of(HUT), layout.ground.stand_height(HUT), str(layout.elevation_record(HUT).get("kind", ""))])
	for other: String in neighbours(HUT):
		var listed: bool = layout.rect_of(HUT) in DressingKeepOuts.roofed_near(catalogue, other)
		print("  beside %s: sky %s, rect %s, ground record %s, floor %.2f, storey %d, stand_height %.2f, at_height %s, lists the hut %s" % [
			other, BakedRooms.sky(catalogue, other), layout.rect_of(other), layout.has_ground_record(other), layout.ground.room_floor(other),
			layout.storey_of(other), layout.ground.stand_height(other), DressingKeepOuts.at_height(layout, other, HUT), listed])
