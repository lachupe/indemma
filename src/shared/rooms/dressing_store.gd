class_name DressingStore
extends RefCounted
const LapSpy_dressing_store = preload("res://tools/lap_spy.gd")

const TREE_KITS: Array[String] = ["full", "light"]
const OWN: String = "own"
const FEATURES: String = "features"
const PLANS: Array[String] = [OWN, FEATURES]
const JOIN: String = "|"

enum Look { REGION, TINT, SATURATION, GROUND, ABOVE, PREFIX, SUFFIX, RAISED, STAND }

static func appearance(site: DressingSite) -> Array:
	LapSpy_dressing_store.lap("dressing_store:13")
	var colours: Array = RoomPalette.for_room(site.patch)
	LapSpy_dressing_store.lap("dressing_store:14")
	var tint: Color = colours[0]
	LapSpy_dressing_store.lap("dressing_store:15")
	var saturation: float = colours[1]
	LapSpy_dressing_store.lap("dressing_store:16")
	var ground := Color(str(site.patch.get("ground_color", Vocab.ground_colour(site.terrain))))
	LapSpy_dressing_store.lap("dressing_store:17")
	var above: bool = site.deep or site.canopy_tier != Canopy.NONE
	LapSpy_dressing_store.lap("dressing_store:18")
	return [site.region, tint, saturation, ground, above, "%s|%.3f|%s|" % [str(tint), saturation, site.region], "|%s|" % str(ground), site.tree_raised, site.stand]

static func appearance_at(geometry: Dictionary, index: int) -> Array:
	LapSpy_dressing_store.lap("dressing_store:21")
	var table: Array = TypedRead.arr(TypedRead.dict(geometry, "records"), TileStore.NO_ROOM)
	LapSpy_dressing_store.lap("dressing_store:22")
	if table.size() != 2 or not table[0] is PackedInt32Array or not table[1] is Array:
		LapSpy_dressing_store.lap("dressing_store:23")
		return []
	LapSpy_dressing_store.lap("dressing_store:24")
	var indexes: PackedInt32Array = table[0]
	LapSpy_dressing_store.lap("dressing_store:25")
	var appearances: Array = table[1]
	LapSpy_dressing_store.lap("dressing_store:26")
	if index < 0 or index >= indexes.size():
		LapSpy_dressing_store.lap("dressing_store:27")
		return []
	LapSpy_dressing_store.lap("dressing_store:28")
	var which: int = indexes[index]
	LapSpy_dressing_store.lap("dressing_store:29")
	if which < 0 or which >= appearances.size() or not appearances[which] is Array:
		LapSpy_dressing_store.lap("dressing_store:30")
		return []
	LapSpy_dressing_store.lap("dressing_store:31")
	var held: Array = appearances[which]
	LapSpy_dressing_store.lap("dressing_store:32")
	return held if held.size() == Look.STAND + 1 else []

static func dressed(catalogue: MapCatalogue, id: String, floor_dressed: bool) -> bool:
	LapSpy_dressing_store.lap("dressing_store:35")
	return floor_dressed and not BakedRooms.flag(catalogue, id, "cave") and not BakedRooms.indoor(catalogue, id) \
		and not BakedRooms.flag(catalogue, id, "aloft")

static func marks_of(site: DressingSite) -> Dictionary:
	LapSpy_dressing_store.lap("dressing_store:39")
	return {"counted": points_of(site.counted), "fixed": points_of(site.fixed), "drawn": site.drawn, "asked": site.asked,
		"stood": site.stood}

static func points_of(poses: Array) -> Array:
	LapSpy_dressing_store.lap("dressing_store:43")
	var out: Array = []
	LapSpy_dressing_store.lap("dressing_store:44")
	for pose: Transform3D in poses:
		LapSpy_dressing_store.lap("dressing_store:45")
		out.append([pose.origin.x, pose.origin.y, pose.origin.z])
	LapSpy_dressing_store.lap("dressing_store:46")
	return out

static func poses_of(points: Array) -> Array:
	LapSpy_dressing_store.lap("dressing_store:49")
	var out: Array = []
	LapSpy_dressing_store.lap("dressing_store:50")
	for point: Variant in points:
		LapSpy_dressing_store.lap("dressing_store:51")
		var at: Array = point
		LapSpy_dressing_store.lap("dressing_store:52")
		out.append(Transform3D(Basis(), Vector3(float(at[0]), float(at[1]), float(at[2]))))
	LapSpy_dressing_store.lap("dressing_store:53")
	return out

static func kind_name(kit: String, plan: String, kind: String) -> String:
	LapSpy_dressing_store.lap("dressing_store:56")
	return JOIN.join([kit, plan, kind])

static func dump(site: DressingSite, placed: Dictionary) -> Dictionary:
	LapSpy_dressing_store.lap("dressing_store:59")
	var rows: Array = []
	LapSpy_dressing_store.lap("dressing_store:60")
	var models: Dictionary = {}
	LapSpy_dressing_store.lap("dressing_store:61")
	for plan: String in PLANS:
		LapSpy_dressing_store.lap("dressing_store:62")
		var made: DressingPlan = placed.get(plan)
		LapSpy_dressing_store.lap("dressing_store:63")
		if made == null:
			LapSpy_dressing_store.lap("dressing_store:64")
			continue
		LapSpy_dressing_store.lap("dressing_store:65")
		var counts: Dictionary = {}
		LapSpy_dressing_store.lap("dressing_store:66")
		for kind_class: int in made.models:
			LapSpy_dressing_store.lap("dressing_store:67")
			counts[str(kind_class)] = made.models[kind_class]
		LapSpy_dressing_store.lap("dressing_store:68")
		models[plan] = counts
		LapSpy_dressing_store.lap("dressing_store:69")
		for out: DressingRows in made.rows:
			LapSpy_dressing_store.lap("dressing_store:70")
			var row: Dictionary = out.to_p(0, 0)
			LapSpy_dressing_store.lap("dressing_store:71")
			row["kind"] = kind_name(site.kit_word(), plan, out.kind)
			LapSpy_dressing_store.lap("dressing_store:72")
			rows.append(row)
	LapSpy_dressing_store.lap("dressing_store:73")
	return {"models": models, "marks": marks_of(site), "rows": rows}

static func read(record: Dictionary, groups: Array, kinds: Array, kit: String) -> Dictionary:
	LapSpy_dressing_store.lap("dressing_store:76")
	var plans: Dictionary = {}
	LapSpy_dressing_store.lap("dressing_store:77")
	var stored: Dictionary = record.get("models", {})
	LapSpy_dressing_store.lap("dressing_store:78")
	for plan: String in stored:
		LapSpy_dressing_store.lap("dressing_store:79")
		var counts: Dictionary[int, int] = {}
		LapSpy_dressing_store.lap("dressing_store:80")
		for kind_class: Variant in stored[plan]:
			LapSpy_dressing_store.lap("dressing_store:81")
			counts[int(str(kind_class))] = int(stored[plan][kind_class])
		LapSpy_dressing_store.lap("dressing_store:82")
		plans[plan] = {"counts": counts, "rows": [] as Array[DressingRows]}
	LapSpy_dressing_store.lap("dressing_store:83")
	for group: Dictionary in groups:
		LapSpy_dressing_store.lap("dressing_store:84")
		var index: int = int(group["kind"])
		LapSpy_dressing_store.lap("dressing_store:85")
		if index < 0 or index >= kinds.size():
			LapSpy_dressing_store.lap("dressing_store:86")
			continue
		LapSpy_dressing_store.lap("dressing_store:87")
		var parts: PackedStringArray = str(kinds[index]).split(JOIN)
		LapSpy_dressing_store.lap("dressing_store:88")
		if parts.size() != 3 or parts[0] != kit or not plans.has(parts[1]):
			LapSpy_dressing_store.lap("dressing_store:89")
			continue
		LapSpy_dressing_store.lap("dressing_store:90")
		(plans[parts[1]]["rows"] as Array[DressingRows]).append(DressingRows.from_p(group, parts[2]))
	LapSpy_dressing_store.lap("dressing_store:91")
	var out: Dictionary = {"marks": record.get("marks", {}), OWN: null, FEATURES: null}
	LapSpy_dressing_store.lap("dressing_store:92")
	for plan: String in plans:
		LapSpy_dressing_store.lap("dressing_store:93")
		out[plan] = DressingPlan.of_rows(plans[plan]["rows"], plans[plan]["counts"])
	LapSpy_dressing_store.lap("dressing_store:94")
	if out[OWN] == null:
		LapSpy_dressing_store.lap("dressing_store:95")
		return {}
	LapSpy_dressing_store.lap("dressing_store:96")
	return out
