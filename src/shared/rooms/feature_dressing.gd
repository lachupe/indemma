class_name FeatureDressing
extends RefCounted
const LapSpy_feature_dressing = preload("res://tools/lap_spy.gd")

const BATCH_PREFIX: String = "Feature_"
const DRAWN: StringName = &"feature_dressing"

const KINDS: Array[String] = ["boulder", "boulder_field", "scree", "outcrop", "spire", "ruined_wall", "standing_stones",
	"thicket", "lone_tree", "overhang", "arch"]
const COUNTS: Dictionary = {
	"boulder": {"MOUNTAINS": [3, 7], "HILLS": [2, 4], "": [1, 3]},
	"boulder_field": {"MOUNTAINS": [6, 10], "HILLS": [4, 7], "": [3, 5]},
	"scree": {"MOUNTAINS": [12, 18], "HILLS": [8, 12], "": [5, 8]},
	"outcrop": {"MOUNTAINS": [2, 3], "HILLS": [1, 2], "": [1, 1]},
	"standing_stones": {"": [3, 5]},
	"thicket": {"FOREST": [6, 9], "BRUSH": [6, 9], "": [4, 6]},
	"ruined_wall": {"": [3, 5]},
}
const DEFAULT_COUNTS: Array = [1, 1]
const SLOPES: Array[String] = ["MOUNTAINS", "HILLS"]
const SIDE_BAND: Vector2 = Vector2(4.4, 7.3)
const FACE_OUT: float = 6.6
const OFF_MASSIFS: Array[String] = ["boulder", "boulder_field", "scree"]
const FACE_RISE: float = 2.0
const FACE_SAMPLE: Vector2 = Vector2(5.0, 10.5)
const FACE_ALONG: float = 4.0
const TRIES: int = 6
const DIRECTIONS: Dictionary = {
	"west": Vector2(-1, 0), "north": Vector2(0, -1), "east": Vector2(1, 0), "south": Vector2(0, 1),
	"northwest": Vector2(-1, -1), "northeast": Vector2(1, -1), "southeast": Vector2(1, 1), "southwest": Vector2(-1, 1),
}

static func entries_for(catalogue: MapCatalogue, overlay: MapOverlay, id: String, terrain: String, flat: bool) -> Array[Dictionary]:
	LapSpy_feature_dressing.lap("feature_dressing:33")
	var chosen: Array[Dictionary] = []
	LapSpy_feature_dressing.lap("feature_dressing:34")
	if overlay == null or catalogue == null or not catalogue.room_table.has(id) or not catalogue.drawn(id):
		LapSpy_feature_dressing.lap("feature_dressing:35")
		return chosen
	LapSpy_feature_dressing.lap("feature_dressing:36")
	var layer: FeatureLayer = FeatureLayer.of(catalogue)
	LapSpy_feature_dressing.lap("feature_dressing:37")
	if not layer.loaded:
		LapSpy_feature_dressing.lap("feature_dressing:38")
		return chosen
	LapSpy_feature_dressing.lap("feature_dressing:39")
	var entries: Array = layer.entries_of(OverlayKeys.stable_key(catalogue, id))
	LapSpy_feature_dressing.lap("feature_dressing:40")
	if entries.is_empty():
		LapSpy_feature_dressing.lap("feature_dressing:41")
		return chosen
	LapSpy_feature_dressing.lap("feature_dressing:42")
	var patch: Dictionary = overlay.resolve(catalogue, id)
	LapSpy_feature_dressing.lap("feature_dressing:43")
	var banded: Dictionary = patch.get("side_kinds", {}) if patch.get("side_kinds") is Dictionary else {}
	LapSpy_feature_dressing.lap("feature_dressing:44")
	var fall: Variant = patch.get("waterfall")
	LapSpy_feature_dressing.lap("feature_dressing:45")
	var fall_side: String = str((fall as Dictionary).get("side", "")) if fall is Dictionary else "-"
	LapSpy_feature_dressing.lap("feature_dressing:46")
	var massif: bool = catalogue.layout != null and catalogue.layout.ground != null and not catalogue.layout.ground.massif_style(id).is_empty()
	LapSpy_feature_dressing.lap("feature_dressing:47")
	for value: Variant in entries:
		LapSpy_feature_dressing.lap("feature_dressing:48")
		if not value is Dictionary:
			LapSpy_feature_dressing.lap("feature_dressing:49")
			continue
		LapSpy_feature_dressing.lap("feature_dressing:50")
		var entry: Dictionary = value
		LapSpy_feature_dressing.lap("feature_dressing:51")
		if str(entry.get("layer", "")) != "dressing" or not str(entry.get("kind", "")) in KINDS:
			LapSpy_feature_dressing.lap("feature_dressing:52")
			continue
		LapSpy_feature_dressing.lap("feature_dressing:53")
		if str(entry.get("trust", "")) == "doubted" or drawn_by_props(entry):
			LapSpy_feature_dressing.lap("feature_dressing:54")
			continue
		LapSpy_feature_dressing.lap("feature_dressing:55")
		if str(entry["kind"]) == "arch" and bridge_is_the_arch(catalogue, overlay, id):
			LapSpy_feature_dressing.lap("feature_dressing:56")
			continue
		LapSpy_feature_dressing.lap("feature_dressing:57")
		if massif and str(entry["kind"]) in OFF_MASSIFS:
			LapSpy_feature_dressing.lap("feature_dressing:58")
			continue
		LapSpy_feature_dressing.lap("feature_dressing:59")
		var side: String = str(entry.get("side", "here"))
		LapSpy_feature_dressing.lap("feature_dressing:60")
		if banded.has(side) or (fall is Dictionary and (fall_side == side or (fall_side.is_empty() and DIRECTIONS.has(side)))):
			LapSpy_feature_dressing.lap("feature_dressing:61")
			continue
		LapSpy_feature_dressing.lap("feature_dressing:62")
		if str(entry["kind"]) == "scree" and not terrain in SLOPES and flat:
			LapSpy_feature_dressing.lap("feature_dressing:63")
			continue
		LapSpy_feature_dressing.lap("feature_dressing:64")
		if str(entry["kind"]) == "thicket" and terrain == "ROAD":
			LapSpy_feature_dressing.lap("feature_dressing:65")
			continue
		LapSpy_feature_dressing.lap("feature_dressing:66")
		chosen.append(entry)
	LapSpy_feature_dressing.lap("feature_dressing:67")
	return chosen

static func bridge_is_the_arch(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	LapSpy_feature_dressing.lap("feature_dressing:70")
	if catalogue.layout != null and not catalogue.layout.ground.deck_over(id).is_empty():
		LapSpy_feature_dressing.lap("feature_dressing:71")
		return true
	LapSpy_feature_dressing.lap("feature_dressing:72")
	for item: Dictionary in overlay.room_items(catalogue, id, false):
		LapSpy_feature_dressing.lap("feature_dressing:73")
		if PropNames.kind_of(str(item["prop"])) == "bridge":
			LapSpy_feature_dressing.lap("feature_dressing:74")
			return true
	LapSpy_feature_dressing.lap("feature_dressing:75")
	return false

static func drawn_by_props(entry: Dictionary) -> bool:
	LapSpy_feature_dressing.lap("feature_dressing:78")
	var value: Variant = entry.get("prop_drawn")
	LapSpy_feature_dressing.lap("feature_dressing:79")
	if value is Array:
		LapSpy_feature_dressing.lap("feature_dressing:80")
		return not (value as Array).is_empty()
	LapSpy_feature_dressing.lap("feature_dressing:81")
	return value != null and value != false and str(value) != ""

static func dress(groups: Dictionary[String, Array], site: DressingSite) -> int:
	LapSpy_feature_dressing.lap("feature_dressing:84")
	var total: int = 0
	LapSpy_feature_dressing.lap("feature_dressing:85")
	for entry: Dictionary in site.features:
		LapSpy_feature_dressing.lap("feature_dressing:86")
		var kind: String = str(entry["kind"])
		LapSpy_feature_dressing.lap("feature_dressing:87")
		var side: String = str(entry.get("side", "here"))
		LapSpy_feature_dressing.lap("feature_dressing:88")
		if bool(entry.get("needs_face", false)) or kind in ["overhang", "arch"]:
			LapSpy_feature_dressing.lap("feature_dressing:89")
			side = face_side(site.face_rises, side, kind)
			LapSpy_feature_dressing.lap("feature_dressing:90")
			if side.is_empty():
				LapSpy_feature_dressing.lap("feature_dressing:91")
				continue
		LapSpy_feature_dressing.lap("feature_dressing:92")
		var rng := RandomNumberGenerator.new()
		LapSpy_feature_dressing.lap("feature_dressing:93")
		rng.seed = int(entry.get("seed", 0))
		LapSpy_feature_dressing.lap("feature_dressing:94")
		var before: Dictionary = sizes_of(groups)
		LapSpy_feature_dressing.lap("feature_dressing:95")
		draw_entry(groups, site, rng, entry, kind, side)
		LapSpy_feature_dressing.lap("feature_dressing:96")
		keep_clear(groups, site, before)
		LapSpy_feature_dressing.lap("feature_dressing:97")
		if kind in ["overhang", "arch"]:
			LapSpy_feature_dressing.lap("feature_dressing:98")
			for piece: String in groups:
				LapSpy_feature_dressing.lap("feature_dressing:99")
				site.fixed.append_array((groups[piece] as Array).slice(int(before.get(piece, 0))))
		LapSpy_feature_dressing.lap("feature_dressing:100")
		var planted: int = count_of(groups) - count_of_sizes(before)
		LapSpy_feature_dressing.lap("feature_dressing:101")
		total += planted
		LapSpy_feature_dressing.lap("feature_dressing:102")
		site.drawn.append({"kind": kind, "side": side, "seed": int(entry.get("seed", 0)), "trust": str(entry.get("trust", "")),
			"source": str(entry.get("source", "")), "quote": str(entry.get("quote", "")), "pieces": planted})
	LapSpy_feature_dressing.lap("feature_dressing:104")
	return total

static func face_rises(ground: Callable) -> Vector4:
	LapSpy_feature_dressing.lap("feature_dressing:107")
	var rises := Vector4.ZERO
	LapSpy_feature_dressing.lap("feature_dressing:108")
	if not ground.is_valid():
		LapSpy_feature_dressing.lap("feature_dressing:109")
		return rises
	LapSpy_feature_dressing.lap("feature_dressing:110")
	for side: int in range(4):
		LapSpy_feature_dressing.lap("feature_dressing:111")
		var toward: Vector2 = DIRECTIONS[Grid.SIDES[side]]
		LapSpy_feature_dressing.lap("feature_dressing:112")
		var inside: float = 0.0
		LapSpy_feature_dressing.lap("feature_dressing:113")
		var beyond: float = 0.0
		LapSpy_feature_dressing.lap("feature_dressing:114")
		for along: float in [-FACE_ALONG, 0.0, FACE_ALONG]:
			LapSpy_feature_dressing.lap("feature_dressing:115")
			var across := Vector2(-toward.y, toward.x) * along
			LapSpy_feature_dressing.lap("feature_dressing:116")
			inside += float(ground.call(Vector3(toward.x * FACE_SAMPLE.x + across.x, 0.0, toward.y * FACE_SAMPLE.x + across.y)))
			LapSpy_feature_dressing.lap("feature_dressing:117")
			beyond += float(ground.call(Vector3(toward.x * FACE_SAMPLE.y + across.x, 0.0, toward.y * FACE_SAMPLE.y + across.y)))
		LapSpy_feature_dressing.lap("feature_dressing:118")
		rises[side] = (beyond - inside) / 3.0
	LapSpy_feature_dressing.lap("feature_dressing:119")
	return rises

static func face_side(rises: Vector4, side: String, kind: String) -> String:
	LapSpy_feature_dressing.lap("feature_dressing:122")
	var at: int = Grid.SIDES.find(side)
	LapSpy_feature_dressing.lap("feature_dressing:123")
	if at >= 0:
		LapSpy_feature_dressing.lap("feature_dressing:124")
		return side if face_fits(rises[at], kind) else ""
	LapSpy_feature_dressing.lap("feature_dressing:125")
	if side == "here" or side == "up":
		LapSpy_feature_dressing.lap("feature_dressing:126")
		var best: int = -1
		LapSpy_feature_dressing.lap("feature_dressing:127")
		for index: int in range(4):
			LapSpy_feature_dressing.lap("feature_dressing:128")
			if face_fits(rises[index], kind) and (best < 0 or absf(rises[index]) > absf(rises[best])):
				LapSpy_feature_dressing.lap("feature_dressing:129")
				best = index
		LapSpy_feature_dressing.lap("feature_dressing:130")
		return Grid.SIDES[best] if best >= 0 else ""
	LapSpy_feature_dressing.lap("feature_dressing:131")
	return ""

static func face_fits(rise: float, kind: String) -> bool:
	LapSpy_feature_dressing.lap("feature_dressing:134")
	return absf(rise) >= FACE_RISE if kind == "arch" else rise >= FACE_RISE

static func sizes_of(groups: Dictionary[String, Array]) -> Dictionary:
	LapSpy_feature_dressing.lap("feature_dressing:137")
	var sizes: Dictionary = {}
	LapSpy_feature_dressing.lap("feature_dressing:138")
	for group: String in groups:
		LapSpy_feature_dressing.lap("feature_dressing:139")
		sizes[group] = (groups[group] as Array).size()
	LapSpy_feature_dressing.lap("feature_dressing:140")
	return sizes

static func count_of_sizes(sizes: Dictionary) -> int:
	LapSpy_feature_dressing.lap("feature_dressing:143")
	var count: int = 0
	LapSpy_feature_dressing.lap("feature_dressing:144")
	for group: Variant in sizes:
		LapSpy_feature_dressing.lap("feature_dressing:145")
		count += int(sizes[group])
	LapSpy_feature_dressing.lap("feature_dressing:146")
	return count

static func keep_clear(groups: Dictionary[String, Array], site: DressingSite, before: Dictionary) -> void:
	LapSpy_feature_dressing.lap("feature_dressing:149")
	for group: String in groups:
		LapSpy_feature_dressing.lap("feature_dressing:150")
		var placed: Array = groups[group]
		LapSpy_feature_dressing.lap("feature_dressing:151")
		var first: int = int(before.get(group, 0))
		LapSpy_feature_dressing.lap("feature_dressing:152")
		var reach_of: float = NatureKit.radius_of(group, site.light) if NatureKit.has(group) else 1.0
		LapSpy_feature_dressing.lap("feature_dressing:153")
		var kept: Array = placed.slice(0, first)
		LapSpy_feature_dressing.lap("feature_dressing:154")
		for index: int in range(first, placed.size()):
			LapSpy_feature_dressing.lap("feature_dressing:155")
			var pose: Transform3D = placed[index]
			LapSpy_feature_dressing.lap("feature_dressing:156")
			var reach: float = minf(reach_of * pose.basis.get_scale().x, TerrainPlacing.MAX_FOOTPRINT)
			LapSpy_feature_dressing.lap("feature_dressing:157")
			if group.begins_with("tree"):
				LapSpy_feature_dressing.lap("feature_dressing:158")
				reach *= TerrainPlacing.TRUNK_SHARE
			LapSpy_feature_dressing.lap("feature_dressing:159")
			if KeptClear.in_wells(site.wells, pose.origin, reach) or absf(pose.origin.x) > 7.8 or absf(pose.origin.z) > 7.8:
				LapSpy_feature_dressing.lap("feature_dressing:160")
				continue
			LapSpy_feature_dressing.lap("feature_dressing:161")
			kept.append(pose)
		LapSpy_feature_dressing.lap("feature_dressing:162")
		groups[group] = kept

static func count_of(groups: Dictionary[String, Array]) -> int:
	LapSpy_feature_dressing.lap("feature_dressing:165")
	var count: int = 0
	LapSpy_feature_dressing.lap("feature_dressing:166")
	for group: String in groups:
		LapSpy_feature_dressing.lap("feature_dressing:167")
		count += (groups[group] as Array).size()
	LapSpy_feature_dressing.lap("feature_dressing:168")
	return count

static func pieces_of(kind: String, terrain: String, entry: Dictionary, rng: RandomNumberGenerator) -> int:
	LapSpy_feature_dressing.lap("feature_dressing:171")
	var bounds: Array = DEFAULT_COUNTS
	LapSpy_feature_dressing.lap("feature_dressing:172")
	var by_class: Dictionary = COUNTS.get(kind, {})
	LapSpy_feature_dressing.lap("feature_dressing:173")
	if not by_class.is_empty():
		LapSpy_feature_dressing.lap("feature_dressing:174")
		bounds = by_class.get(terrain, by_class.get("", DEFAULT_COUNTS))
	LapSpy_feature_dressing.lap("feature_dressing:175")
	if str(entry.get("count", "")) == "one":
		LapSpy_feature_dressing.lap("feature_dressing:176")
		return 1 if kind in ["boulder", "outcrop", "lone_tree", "spire"] else int(bounds[0])
	LapSpy_feature_dressing.lap("feature_dressing:177")
	var most: int = int(bounds[1]) + (1 if str(entry.get("count", "")) == "many" else 0)
	LapSpy_feature_dressing.lap("feature_dressing:178")
	return rng.randi_range(int(bounds[0]), most)

static func point_for(site: DressingSite, rng: RandomNumberGenerator, side: String) -> Vector3:
	LapSpy_feature_dressing.lap("feature_dressing:181")
	if DIRECTIONS.has(side):
		LapSpy_feature_dressing.lap("feature_dressing:182")
		var toward: Vector2 = DIRECTIONS[side]
		LapSpy_feature_dressing.lap("feature_dressing:183")
		var out: float = rng.randf_range(SIDE_BAND.x, SIDE_BAND.y)
		LapSpy_feature_dressing.lap("feature_dressing:184")
		var along: float = rng.randf_range(-SIDE_BAND.y, SIDE_BAND.y)
		LapSpy_feature_dressing.lap("feature_dressing:185")
		if toward.x != 0.0 and toward.y != 0.0:
			LapSpy_feature_dressing.lap("feature_dressing:186")
			return Vector3(toward.x * out, 0.0, toward.y * rng.randf_range(SIDE_BAND.x, SIDE_BAND.y))
		LapSpy_feature_dressing.lap("feature_dressing:187")
		return Vector3(toward.x * out + toward.y * along, 0.0, toward.y * out + toward.x * along)
	LapSpy_feature_dressing.lap("feature_dressing:188")
	return TerrainPlacing.lean_point(site.border_open, rng, 7.2)

static func free_point(site: DressingSite, rng: RandomNumberGenerator, side: String, radius: float) -> Vector3:
	LapSpy_feature_dressing.lap("feature_dressing:191")
	for draw: int in range(TRIES):
		LapSpy_feature_dressing.lap("feature_dressing:192")
		var point: Vector3 = point_for(site, rng, side)
		LapSpy_feature_dressing.lap("feature_dressing:193")
		if TerrainPlacing.fits(site.area, point, radius) and not KeptClear.in_wells(site.wells, point, radius):
			LapSpy_feature_dressing.lap("feature_dressing:194")
			return point
	LapSpy_feature_dressing.lap("feature_dressing:195")
	return Vector3.INF

static func cluster(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator, centre: Vector3,
		spread: float, count: int, pool: Array[String], height: float) -> void:
	LapSpy_feature_dressing.lap("feature_dressing:199")
	for i: int in range(count):
		LapSpy_feature_dressing.lap("feature_dressing:200")
		for draw: int in range(TRIES):
			LapSpy_feature_dressing.lap("feature_dressing:201")
			var angle: float = rng.randf_range(0.0, TAU)
			LapSpy_feature_dressing.lap("feature_dressing:202")
			var reach: float = spread * sqrt(rng.randf())
			LapSpy_feature_dressing.lap("feature_dressing:203")
			var point: Vector3 = centre + Vector3(cos(angle) * reach, 0.0, sin(angle) * reach)
			LapSpy_feature_dressing.lap("feature_dressing:204")
			var width: float = 2.0 * height * rng.randf_range(0.7, 1.3) * (1.0 - 0.4 * reach / maxf(spread, 0.01))
			LapSpy_feature_dressing.lap("feature_dressing:205")
			if absf(point.x) > 7.6 or absf(point.z) > 7.6 or not TerrainPlacing.fits(site.area, point, width * 0.5) \
					or KeptClear.in_wells(site.wells, point, width * 0.5):
				LapSpy_feature_dressing.lap("feature_dressing:207")
				continue
			LapSpy_feature_dressing.lap("feature_dressing:208")
			TerrainPlacing.strew(groups, site, pool[rng.randi() % pool.size()], point, width, rng.randf_range(0.0, TAU))
			LapSpy_feature_dressing.lap("feature_dressing:209")
			break

static func size_of(entry: Dictionary, field: String, otherwise: float, least: float, most: float) -> float:
	LapSpy_feature_dressing.lap("feature_dressing:212")
	var size: Variant = entry.get("size", {})
	LapSpy_feature_dressing.lap("feature_dressing:213")
	var value: Variant = (size as Dictionary).get(field) if size is Dictionary else null
	LapSpy_feature_dressing.lap("feature_dressing:214")
	return clampf(float(value) if OverlaySchema.finite_number(value) else otherwise, least, most)

static func lone_tree_height(entry: Dictionary, native: float) -> float:
	LapSpy_feature_dressing.lap("feature_dressing:217")
	var span: Vector2 = TreeHeights.span("lone_in_words")
	LapSpy_feature_dressing.lap("feature_dressing:218")
	var steps: float = TileStore.ROW_SCALE_STEPS
	LapSpy_feature_dressing.lap("feature_dressing:219")
	var first: float = ceilf(log(span.x / native) / log(2.0) * steps)
	LapSpy_feature_dressing.lap("feature_dressing:220")
	var last: float = floorf(log(span.y / native) / log(2.0) * steps)
	LapSpy_feature_dressing.lap("feature_dressing:221")
	return size_of(entry, "h", TreeHeights.usual("lone_in_words"), native * pow(2.0, first / steps), native * pow(2.0, last / steps))

static func present(pieces: Array[String], otherwise: String) -> Array[String]:
	LapSpy_feature_dressing.lap("feature_dressing:224")
	var found: Array[String] = NatureKit.present(pieces)
	LapSpy_feature_dressing.lap("feature_dressing:225")
	return found if not found.is_empty() else ([otherwise] as Array[String])

const CRAG_MOST: float = 7.5
const SPIRE_PIECES: Array[String] = ["towers_rock_spire_narrow", "towers_rock_spire_slender", "towers_rock_spire_tall_single",
	"towers_rock_spire_needle"]
const RUINED_WALL_PIECES: Array[String] = ["mossy_wall_fragment_low", "mossy_wall_fragment_stepped", "mossy_wall_fragment_high"]
const STANDING_STONE_PIECES: Array[String] = ["menhir"]
const POOLS: Array[String] = ["boulders", "scree", "crags"]

static func warm_pieces() -> Array[String]:
	LapSpy_feature_dressing.lap("feature_dressing:235")
	var found: Array[String] = []
	LapSpy_feature_dressing.lap("feature_dressing:236")
	found.append_array(SPIRE_PIECES)
	LapSpy_feature_dressing.lap("feature_dressing:237")
	found.append_array(RUINED_WALL_PIECES)
	LapSpy_feature_dressing.lap("feature_dressing:238")
	found.append_array(STANDING_STONE_PIECES)
	LapSpy_feature_dressing.lap("feature_dressing:239")
	for name: String in POOLS:
		LapSpy_feature_dressing.lap("feature_dressing:240")
		found.append_array(NatureKit.pool(name))
	LapSpy_feature_dressing.lap("feature_dressing:241")
	return found

static func draw_entry(groups: Dictionary[String, Array], site: DressingSite, rng: RandomNumberGenerator, entry: Dictionary,
		kind: String, side: String) -> void:
	LapSpy_feature_dressing.lap("feature_dressing:245")
	var terrain: String = site.terrain
	LapSpy_feature_dressing.lap("feature_dressing:246")
	var count: int = pieces_of(kind, terrain, entry, rng)
	LapSpy_feature_dressing.lap("feature_dressing:247")
	match kind:
		"boulder":
			LapSpy_feature_dressing.lap("feature_dressing:249")
			var pool: Array[String] = TerrainPlacing.pool_or(NatureKit.pick("boulders", rng, 3), ["boulder", "rock"])
			LapSpy_feature_dressing.lap("feature_dressing:250")
			var width: float = size_of(entry, "w", size_of(entry, "h", 1.2, 0.5, 2.0) * 1.3, 0.6, 2.4)
			LapSpy_feature_dressing.lap("feature_dressing:251")
			for i: int in range(count):
				LapSpy_feature_dressing.lap("feature_dressing:252")
				var size: float = width * rng.randf_range(0.7, 1.15)
				LapSpy_feature_dressing.lap("feature_dressing:253")
				var at: Vector3 = free_point(site, rng, side, size * 0.5)
				LapSpy_feature_dressing.lap("feature_dressing:254")
				if at != Vector3.INF:
					LapSpy_feature_dressing.lap("feature_dressing:255")
					TerrainPlacing.strew(groups, site, pool[rng.randi() % pool.size()], at, size, rng.randf_range(0.0, TAU))
		"boulder_field", "scree":
			LapSpy_feature_dressing.lap("feature_dressing:257")
			var field: bool = kind == "boulder_field"
			LapSpy_feature_dressing.lap("feature_dressing:258")
			var pool: Array[String] = TerrainPlacing.pool_or(NatureKit.pick("boulders" if field else "scree", rng, 3),
				["boulder", "rock"] if field else NatureKit.UNDERGROWTH["stones"])
			LapSpy_feature_dressing.lap("feature_dressing:260")
			var height: float = size_of(entry, "h", 1.2, 0.5, 1.6) * 0.5 if field else 0.36
			LapSpy_feature_dressing.lap("feature_dressing:261")
			var patches: int = 2 if count >= 8 else 1
			LapSpy_feature_dressing.lap("feature_dressing:262")
			for patch: int in range(patches):
				LapSpy_feature_dressing.lap("feature_dressing:263")
				var spread: float = 3.2 if field else 2.6
				LapSpy_feature_dressing.lap("feature_dressing:264")
				var centre: Vector3 = free_point(site, rng, side, spread * 0.5)
				LapSpy_feature_dressing.lap("feature_dressing:265")
				if centre == Vector3.INF:
					LapSpy_feature_dressing.lap("feature_dressing:266")
					continue
				LapSpy_feature_dressing.lap("feature_dressing:267")
				cluster(groups, site, rng, centre, spread, ceili(float(count) / float(patches)), pool, height)
		"outcrop", "spire":
			LapSpy_feature_dressing.lap("feature_dressing:269")
			var spire: bool = kind == "spire"
			LapSpy_feature_dressing.lap("feature_dressing:270")
			var tall: float = size_of(entry, "h", 6.0 if spire else 3.0, 2.0, CRAG_MOST)
			LapSpy_feature_dressing.lap("feature_dressing:271")
			var width: float = size_of(entry, "w", tall * (0.35 if spire else 0.7), 1.0, 3.0)
			LapSpy_feature_dressing.lap("feature_dressing:272")
			var crags: Array[String] = present(SPIRE_PIECES, "outcrop") if spire \
				else TerrainPlacing.pool_or(NatureKit.pick("crags", rng, 3), ["outcrop", "outcrop_b", "outcrop_c"])
			LapSpy_feature_dressing.lap("feature_dressing:274")
			for i: int in range(count):
				LapSpy_feature_dressing.lap("feature_dressing:275")
				var at: Vector3 = free_point(site, rng, side, width * 0.5)
				LapSpy_feature_dressing.lap("feature_dressing:276")
				if at == Vector3.INF:
					LapSpy_feature_dressing.lap("feature_dressing:277")
					continue
				LapSpy_feature_dressing.lap("feature_dressing:278")
				var yaw: float = rng.randf_range(0.0, TAU)
				LapSpy_feature_dressing.lap("feature_dressing:279")
				for piece: int in range(1 if spire else 3):
					LapSpy_feature_dressing.lap("feature_dressing:280")
					var lean := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * width * 0.45 * float(piece)
					LapSpy_feature_dressing.lap("feature_dressing:281")
					TerrainPlacing.crag(groups, site, crags[rng.randi() % crags.size()], at + lean, width * rng.randf_range(0.7, 1.1),
						tall * (1.0 - 0.3 * piece) * rng.randf_range(0.85, 1.15), yaw + piece * 1.9)
		"ruined_wall":
			LapSpy_feature_dressing.lap("feature_dressing:284")
			var pieces: Array[String] = present(RUINED_WALL_PIECES, "rock_flat")
			LapSpy_feature_dressing.lap("feature_dressing:285")
			var start: Vector3 = free_point(site, rng, side, 0.6)
			LapSpy_feature_dressing.lap("feature_dressing:286")
			if start == Vector3.INF:
				LapSpy_feature_dressing.lap("feature_dressing:287")
				return
			LapSpy_feature_dressing.lap("feature_dressing:288")
			var by_x_edge: bool = absf(start.x) > absf(start.z)
			LapSpy_feature_dressing.lap("feature_dressing:289")
			var run: Vector2 = Vector2(0.0, signf(start.z)) if by_x_edge else Vector2(signf(start.x), 0.0)
			LapSpy_feature_dressing.lap("feature_dressing:290")
			var near: float = rng.randf_range(3.2, 4.2)
			LapSpy_feature_dressing.lap("feature_dressing:291")
			if by_x_edge:
				LapSpy_feature_dressing.lap("feature_dressing:292")
				start.z = signf(start.z) * minf(absf(start.z), near)
			else:
				LapSpy_feature_dressing.lap("feature_dressing:294")
				start.x = signf(start.x) * minf(absf(start.x), near)
			LapSpy_feature_dressing.lap("feature_dressing:295")
			var heading: float = atan2(run.x, run.y) + rng.randf_range(-0.2, 0.2)
			LapSpy_feature_dressing.lap("feature_dressing:296")
			var height: float = size_of(entry, "h", 1.9, 0.9, 2.8)
			LapSpy_feature_dressing.lap("feature_dressing:297")
			var at: Vector3 = start
			LapSpy_feature_dressing.lap("feature_dressing:298")
			for i: int in range(count):
				LapSpy_feature_dressing.lap("feature_dressing:299")
				if absf(at.x) > 7.4 or absf(at.z) > 7.4:
					LapSpy_feature_dressing.lap("feature_dressing:300")
					break
				LapSpy_feature_dressing.lap("feature_dressing:301")
				if rng.randf() > 0.2:
					LapSpy_feature_dressing.lap("feature_dressing:302")
					var piece: String = pieces[rng.randi() % pieces.size()]
					LapSpy_feature_dressing.lap("feature_dressing:303")
					var scale: float = NatureKit.scale_for(piece, height * rng.randf_range(0.55, 1.0), site.light)
					LapSpy_feature_dressing.lap("feature_dressing:304")
					TerrainPlacing.add(groups, site, piece, at, Vector3.ONE * scale, heading - PI * 0.5 + rng.randf_range(-0.12, 0.12),
						minf(NatureKit.radius_of(piece, site.light) * scale * 0.5, 1.2))
				LapSpy_feature_dressing.lap("feature_dressing:306")
				heading += rng.randf_range(-0.15, 0.15)
				LapSpy_feature_dressing.lap("feature_dressing:307")
				at += Vector3(sin(heading), 0.0, cos(heading)) * rng.randf_range(1.4, 1.9)
		"standing_stones":
			LapSpy_feature_dressing.lap("feature_dressing:309")
			var stones: Array[String] = present(STANDING_STONE_PIECES, "outcrop")
			LapSpy_feature_dressing.lap("feature_dressing:310")
			var centre: Vector3 = free_point(site, rng, side, 1.8)
			LapSpy_feature_dressing.lap("feature_dressing:311")
			if centre == Vector3.INF:
				LapSpy_feature_dressing.lap("feature_dressing:312")
				return
			LapSpy_feature_dressing.lap("feature_dressing:313")
			var height: float = size_of(entry, "h", 2.2, 1.2, 3.5)
			LapSpy_feature_dressing.lap("feature_dressing:314")
			var ring: float = rng.randf_range(1.2, 1.8) if count > 1 else 0.0
			LapSpy_feature_dressing.lap("feature_dressing:315")
			var turn: float = rng.randf_range(0.0, TAU)
			LapSpy_feature_dressing.lap("feature_dressing:316")
			for i: int in range(count):
				LapSpy_feature_dressing.lap("feature_dressing:317")
				var angle: float = turn + TAU * float(i) / float(count) + rng.randf_range(-0.25, 0.25)
				LapSpy_feature_dressing.lap("feature_dressing:318")
				var at: Vector3 = centre + Vector3(cos(angle), 0.0, sin(angle)) * ring
				LapSpy_feature_dressing.lap("feature_dressing:319")
				var tall: float = height * rng.randf_range(0.7, 1.1)
				LapSpy_feature_dressing.lap("feature_dressing:320")
				TerrainPlacing.crag(groups, site, stones[0], at, tall * 0.45, tall, rng.randf_range(0.0, TAU))
		"thicket":
			LapSpy_feature_dressing.lap("feature_dressing:322")
			var centre: Vector3 = free_point(site, rng, side, 1.0)
			LapSpy_feature_dressing.lap("feature_dressing:323")
			if centre != Vector3.INF:
				LapSpy_feature_dressing.lap("feature_dressing:324")
				TerrainPlacing.thicket(groups, site, rng, centre, 2.2, count, ["bush", "bush_small", "fern", "plant"],
					size_of(entry, "h", 0.9, 0.4, 1.8))
		"lone_tree":
			LapSpy_feature_dressing.lap("feature_dressing:327")
			var trees: Array[String] = ["tree_broadleaf", "tree_broadleaf_d"]
			LapSpy_feature_dressing.lap("feature_dressing:328")
			if terrain in SLOPES:
				LapSpy_feature_dressing.lap("feature_dressing:329")
				trees = ["tree_conifer", "tree_conifer_b"]
			LapSpy_feature_dressing.lap("feature_dressing:330")
			var piece: String = NatureKit.trial_swap(NatureKit.trial_looks(), trees[rng.randi() % trees.size()], rng.randi())
			LapSpy_feature_dressing.lap("feature_dressing:331")
			var height: float = lone_tree_height(entry, NatureKit.height_of(piece, site.light))
			LapSpy_feature_dressing.lap("feature_dressing:332")
			var at: Vector3 = free_point(site, rng, side, NatureKit.radius_of(piece, site.light) * NatureKit.scale_for(piece, height, site.light) * TerrainPlacing.TRUNK_SHARE)
			LapSpy_feature_dressing.lap("feature_dressing:333")
			if at != Vector3.INF:
				LapSpy_feature_dressing.lap("feature_dressing:334")
				TerrainPlacing.plant(groups, site, piece, at, height, rng.randf_range(0.0, TAU))
		"overhang":
			LapSpy_feature_dressing.lap("feature_dressing:336")
			var toward: Vector2 = DIRECTIONS[side]
			LapSpy_feature_dressing.lap("feature_dressing:337")
			var crags: Array[String] = TerrainPlacing.pool_or(NatureKit.pick("crags", rng, 2), ["outcrop", "outcrop_b"])
			LapSpy_feature_dressing.lap("feature_dressing:338")
			var tall: float = size_of(entry, "h", 3.4, 2.4, 5.0)
			LapSpy_feature_dressing.lap("feature_dressing:339")
			var width: float = size_of(entry, "w", 2.6, 1.8, 3.4)
			LapSpy_feature_dressing.lap("feature_dressing:340")
			var along: float = rng.randf_range(ActiveArea.WAY_HALF + width * 0.6, SIDE_BAND.y - width * 0.5) \
				* (1.0 if rng.randf() < 0.5 else -1.0)
			LapSpy_feature_dressing.lap("feature_dressing:342")
			var at := Vector3(toward.x * FACE_OUT + toward.y * along, 0.0, toward.y * FACE_OUT + toward.x * along)
			LapSpy_feature_dressing.lap("feature_dressing:343")
			var inward := Vector3(-toward.x, 0.0, -toward.y)
			LapSpy_feature_dressing.lap("feature_dressing:344")
			var yaw: float = atan2(-toward.x, -toward.y)
			LapSpy_feature_dressing.lap("feature_dressing:345")
			TerrainPlacing.crag(groups, site, crags[0], at, width, tall, yaw)
			LapSpy_feature_dressing.lap("feature_dressing:346")
			TerrainPlacing.crag(groups, site, crags[crags.size() - 1], at + inward * width * 0.35, width * 0.8, tall * 0.7, yaw + 1.9)
			LapSpy_feature_dressing.lap("feature_dressing:347")
			var slab: String = "rock_flat" if NatureKit.has("rock_flat") else crags[0]
			LapSpy_feature_dressing.lap("feature_dressing:348")
			var across: float = width / maxf(NatureKit.radius_of(slab, site.light) * 2.0, 0.01)
			LapSpy_feature_dressing.lap("feature_dressing:349")
			TerrainPlacing.add(groups, site, slab, at + inward * width * 0.55 + Vector3.UP * tall * 0.62,
				Vector3(across, 0.6 / maxf(NatureKit.height_of(slab, site.light), 0.01), across), yaw, minf(width * 0.5, TerrainPlacing.MAX_FOOTPRINT))
		"arch":
			LapSpy_feature_dressing.lap("feature_dressing:352")
			if not NatureKit.has("arch"):
				LapSpy_feature_dressing.lap("feature_dressing:353")
				return
			LapSpy_feature_dressing.lap("feature_dressing:354")
			var toward: Vector2 = DIRECTIONS[side]
			LapSpy_feature_dressing.lap("feature_dressing:355")
			var width: float = size_of(entry, "w", 3.0, 2.0, 4.0)
			LapSpy_feature_dressing.lap("feature_dressing:356")
			var along: float = rng.randf_range(ActiveArea.WAY_HALF + width * 0.5, SIDE_BAND.y - width * 0.5) \
				* (1.0 if rng.randf() < 0.5 else -1.0)
			LapSpy_feature_dressing.lap("feature_dressing:358")
			var at := Vector3(toward.x * FACE_OUT + toward.y * along, 0.0, toward.y * FACE_OUT + toward.x * along)
			LapSpy_feature_dressing.lap("feature_dressing:359")
			var scale: float = width / maxf(NatureKit.radius_of("arch", site.light) * 2.0, 0.001)
			LapSpy_feature_dressing.lap("feature_dressing:360")
			TerrainPlacing.add(groups, site, "arch", at, Vector3.ONE * scale, atan2(-toward.x, -toward.y),
				minf(width * 0.25, TerrainPlacing.MAX_FOOTPRINT))
