class_name ForestStand
extends RefCounted

const DATA_PATH: String = "res://data/render/forest_density.json"
const ASKED: StringName = &"forest_asked"
const STOOD: StringName = &"forest_stood"

static func numbers() -> Dictionary:
	var parsed: Variant = JsonFile.fixed(DATA_PATH)
	return parsed if parsed is Dictionary else {}

static func kind_of(data: Dictionary, region: String, room_name: String, round_share: float) -> String:
	var kind: String = str((data.get("regions", {}) as Dictionary).get(region, data.get("default", "ordinary")))
	if round_share <= float(data.get("light_edge", 0.25)):
		return "light"
	var words: PackedStringArray = room_name.to_lower().replace(",", " ").split(" ", false)
	for word: Variant in data.get("light_words", []):
		if str(word) in words:
			return "light"
	for phrase: Variant in data.get("deep_names", []):
		if room_name.to_lower().contains(str(phrase)):
			return "deep"
	for word: Variant in data.get("deep_words", []):
		if str(word) in words:
			return "deep"
	return kind

static func asked(data: Dictionary, kind: String, rng: RandomNumberGenerator) -> int:
	var span: Array = ((data.get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("trees", [12, 16])
	return rng.randi_range(int(span[0]), int(span[1]))

static func spacing(data: Dictionary, kind: String) -> float:
	return float(((data.get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("spacing", 0.6))

static func plant(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator, count: int, gap: float,
		species: Array, height_of: Callable, foot_of: Callable) -> Array[Vector3]:
	var stood: Array[Vector3] = []
	var crowd := PiecePlacer.Crowd.new()
	var data: Dictionary = numbers()
	var reach: float = float(data.get("reach", 7.4))
	var draws: int = int(data.get("draws", 14))
	var open: Array = site.border_open
	var thinned: int = 0
	for draw: int in range(count * draws):
		if stood.size() + thinned >= count:
			break
		var point: Vector3 = TerrainPlacing.lean_point(open, rng, reach)
		var kind: String = str(species[0] if stood.is_empty() else species[rng.randi() % species.size()])
		var made: Array = foot_of.call(kind, float(height_of.call(rng)))
		var scale: float = made[0]
		var foot: float = made[1]
		var yaw: float = rng.randf_range(0.0, TAU)
		if KeptClear.in_wells(site.wells, point, 0.6) or crowd.crowded(point, foot, gap) or site.side.in_gap(kind, point):
			continue
		if not site.side.keeps(kind, point):
			thinned += 1
			continue
		if TerrainPlacing.add(groups, site, kind, point, Vector3.ONE * scale, yaw, foot):
			crowd.add(point, foot)
			stood.append(point)
			if site.stand == "scattered":
				site.counted.append(groups[kind].back())
	site.asked = count
	site.stood = stood.size()
	return stood
