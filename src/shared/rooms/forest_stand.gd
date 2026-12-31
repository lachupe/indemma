class_name ForestStand
extends RefCounted
const LapSpy_forest_stand = preload("res://tools/lap_spy.gd")

const DATA_PATH: String = "res://data/render/forest_density.json"
const ASKED: StringName = &"forest_asked"
const STOOD: StringName = &"forest_stood"

static func numbers() -> Dictionary:
	LapSpy_forest_stand.lap("forest_stand:9")
	var parsed: Variant = JsonFile.fixed(DATA_PATH)
	LapSpy_forest_stand.lap("forest_stand:10")
	return parsed if parsed is Dictionary else {}

static func kind_of(data: Dictionary, region: String, room_name: String, round_share: float) -> String:
	LapSpy_forest_stand.lap("forest_stand:13")
	var kind: String = str((data.get("regions", {}) as Dictionary).get(region, data.get("default", "ordinary")))
	LapSpy_forest_stand.lap("forest_stand:14")
	if round_share <= float(data.get("light_edge", 0.25)):
		LapSpy_forest_stand.lap("forest_stand:15")
		return "light"
	LapSpy_forest_stand.lap("forest_stand:16")
	var words: PackedStringArray = room_name.to_lower().replace(",", " ").split(" ", false)
	LapSpy_forest_stand.lap("forest_stand:17")
	for word: Variant in data.get("light_words", []):
		LapSpy_forest_stand.lap("forest_stand:18")
		if str(word) in words:
			LapSpy_forest_stand.lap("forest_stand:19")
			return "light"
	LapSpy_forest_stand.lap("forest_stand:20")
	for phrase: Variant in data.get("deep_names", []):
		LapSpy_forest_stand.lap("forest_stand:21")
		if room_name.to_lower().contains(str(phrase)):
			LapSpy_forest_stand.lap("forest_stand:22")
			return "deep"
	LapSpy_forest_stand.lap("forest_stand:23")
	for word: Variant in data.get("deep_words", []):
		LapSpy_forest_stand.lap("forest_stand:24")
		if str(word) in words:
			LapSpy_forest_stand.lap("forest_stand:25")
			return "deep"
	LapSpy_forest_stand.lap("forest_stand:26")
	return kind

static func asked(data: Dictionary, kind: String, rng: RandomNumberGenerator) -> int:
	LapSpy_forest_stand.lap("forest_stand:29")
	var span: Array = ((data.get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("trees", [12, 16])
	LapSpy_forest_stand.lap("forest_stand:30")
	return rng.randi_range(int(span[0]), int(span[1]))

static func spacing(data: Dictionary, kind: String) -> float:
	LapSpy_forest_stand.lap("forest_stand:33")
	return float(((data.get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("spacing", 0.6))

static func plant(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator, count: int, gap: float,
		species: Array, height_of: Callable, foot_of: Callable) -> Array[Vector3]:
	LapSpy_forest_stand.lap("forest_stand:37")
	var stood: Array[Vector3] = []
	LapSpy_forest_stand.lap("forest_stand:38")
	var crowd := PiecePlacer.Crowd.new()
	LapSpy_forest_stand.lap("forest_stand:39")
	var data: Dictionary = numbers()
	LapSpy_forest_stand.lap("forest_stand:40")
	var reach: float = float(data.get("reach", 7.4))
	LapSpy_forest_stand.lap("forest_stand:41")
	var draws: int = int(data.get("draws", 14))
	LapSpy_forest_stand.lap("forest_stand:42")
	var open: Array = site.border_open
	LapSpy_forest_stand.lap("forest_stand:43")
	var thinned: int = 0
	LapSpy_forest_stand.lap("forest_stand:44")
	for draw: int in range(count * draws):
		LapSpy_forest_stand.lap("forest_stand:45")
		if stood.size() + thinned >= count:
			LapSpy_forest_stand.lap("forest_stand:46")
			break
		LapSpy_forest_stand.lap("forest_stand:47")
		var point: Vector3 = TerrainPlacing.lean_point(open, rng, reach)
		LapSpy_forest_stand.lap("forest_stand:48")
		var kind: String = str(species[0] if stood.is_empty() else species[rng.randi() % species.size()])
		LapSpy_forest_stand.lap("forest_stand:49")
		var made: Array = foot_of.call(kind, float(height_of.call(rng)))
		LapSpy_forest_stand.lap("forest_stand:50")
		var scale: float = made[0]
		LapSpy_forest_stand.lap("forest_stand:51")
		var foot: float = made[1]
		LapSpy_forest_stand.lap("forest_stand:52")
		var yaw: float = rng.randf_range(0.0, TAU)
		LapSpy_forest_stand.lap("forest_stand:53")
		if KeptClear.in_wells(site.wells, point, 0.6) or crowd.crowded(point, foot, gap) or site.side.in_gap(kind, point):
			LapSpy_forest_stand.lap("forest_stand:54")
			continue
		LapSpy_forest_stand.lap("forest_stand:55")
		if not site.side.keeps(kind, point):
			LapSpy_forest_stand.lap("forest_stand:56")
			thinned += 1
			LapSpy_forest_stand.lap("forest_stand:57")
			continue
		LapSpy_forest_stand.lap("forest_stand:58")
		if TerrainPlacing.add(groups, site, kind, point, Vector3.ONE * scale, yaw, foot):
			LapSpy_forest_stand.lap("forest_stand:59")
			crowd.add(point, foot)
			LapSpy_forest_stand.lap("forest_stand:60")
			stood.append(point)
			LapSpy_forest_stand.lap("forest_stand:61")
			if site.stand == "scattered":
				LapSpy_forest_stand.lap("forest_stand:62")
				site.counted.append(groups[kind].back())
	LapSpy_forest_stand.lap("forest_stand:63")
	site.asked = count
	LapSpy_forest_stand.lap("forest_stand:64")
	site.stood = stood.size()
	LapSpy_forest_stand.lap("forest_stand:65")
	return stood
