class_name DressingStore
extends RefCounted

const TREE_KITS: Array[String] = ["full", "light"]
const OWN: String = "own"
const FEATURES: String = "features"
const PLANS: Array[String] = [OWN, FEATURES]
const JOIN: String = "|"

enum Look { REGION, TINT, SATURATION, GROUND, ABOVE, PREFIX, SUFFIX, RAISED, STAND }

static func appearance(site: DressingSite) -> Array:
	var colours: Array = RoomPalette.for_room(site.patch)
	var tint: Color = colours[0]
	var saturation: float = colours[1]
	var ground := Color(str(site.patch.get("ground_color", Vocab.ground_colour(site.terrain))))
	var above: bool = site.deep or site.canopy_tier != Canopy.NONE
	return [site.region, tint, saturation, ground, above, "%s|%.3f|%s|" % [str(tint), saturation, site.region], "|%s|" % str(ground), site.tree_raised, site.stand]

static func appearance_at(geometry: Dictionary, index: int) -> Array:
	var table: Array = TypedRead.arr(TypedRead.dict(geometry, "records"), TileStore.NO_ROOM)
	if table.size() != 2 or not table[0] is PackedInt32Array or not table[1] is Array:
		return []
	var indexes: PackedInt32Array = table[0]
	var appearances: Array = table[1]
	if index < 0 or index >= indexes.size():
		return []
	var which: int = indexes[index]
	if which < 0 or which >= appearances.size() or not appearances[which] is Array:
		return []
	var held: Array = appearances[which]
	return held if held.size() == Look.STAND + 1 else []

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
	return {"models": models, "marks": marks_of(site), "rows": rows}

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
