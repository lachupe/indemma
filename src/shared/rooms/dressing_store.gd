class_name DressingStore
extends RefCounted

const TREE_KITS: Array[String] = ["full", "light"]
const OWN: String = "own"
const FEATURES: String = "features"
const PLANS: Array[String] = [OWN, FEATURES]
const JOIN: String = "|"

static func dressed(catalogue: MapCatalogue, id: String, floor_dressed: bool) -> bool:
	return floor_dressed and not BakedRooms.flag(catalogue, id, "cave") and not BakedRooms.indoor(catalogue, id) \
		and not BakedRooms.flag(catalogue, id, "aloft")

static func marks_of(site: DressingSite) -> Dictionary:
	return {"counted": points_of(site.counted), "fixed": points_of(site.fixed), "drawn": site.drawn, "asked": site.asked,
		"stood": site.stood}

static func points_of(poses: Array) -> Array:
	var out: Array = []
	for pose: Transform3D in poses:
		out.append([pose.origin.x, pose.origin.y, pose.origin.z])
	return out

static func poses_of(points: Array) -> Array:
	var out: Array = []
	for point: Variant in points:
		var at: Array = point
		out.append(Transform3D(Basis(), Vector3(float(at[0]), float(at[1]), float(at[2]))))
	return out

static func kind_name(kit: String, plan: String, kind: String) -> String:
	return JOIN.join([kit, plan, kind])

static func dump(site: DressingSite, placed: Dictionary) -> Dictionary:
	var rows: Array = []
	var models: Dictionary = {}
	for plan: String in PLANS:
		var made: DressingPlan = placed.get(plan)
		if made == null:
			continue
		var counts: Dictionary = {}
		for kind_class: int in made.models:
			counts[str(kind_class)] = made.models[kind_class]
		models[plan] = counts
		for out: DressingRows in made.rows:
			var row: Dictionary = out.to_p(0, 0)
			row["kind"] = kind_name(site.kit_word(), plan, out.kind)
			rows.append(row)
	return {"stamp": site.stamp(), "models": models, "marks": marks_of(site), "rows": rows}

static func read(record: Dictionary, groups: Array, kinds: Array, kit: String) -> Dictionary:
	var plans: Dictionary = {}
	var stored: Dictionary = record.get("models", {})
	for plan: String in stored:
		var counts: Dictionary[int, int] = {}
		for kind_class: Variant in stored[plan]:
			counts[int(str(kind_class))] = int(stored[plan][kind_class])
		plans[plan] = {"counts": counts, "rows": [] as Array[DressingRows]}
	for group: Dictionary in groups:
		var index: int = int(group["kind"])
		if index < 0 or index >= kinds.size():
			continue
		var parts: PackedStringArray = str(kinds[index]).split(JOIN)
		if parts.size() != 3 or parts[0] != kit or not plans.has(parts[1]):
			continue
		(plans[parts[1]]["rows"] as Array[DressingRows]).append(DressingRows.from_p(group, parts[2]))
	var out: Dictionary = {"marks": record.get("marks", {}), OWN: null, FEATURES: null}
	for plan: String in plans:
		out[plan] = DressingPlan.of_rows(plans[plan]["rows"], plans[plan]["counts"])
	if out[OWN] == null:
		return {}
	return out
