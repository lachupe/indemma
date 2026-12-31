# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")

const CLIMB_LOOKS: Array[String] = ["ladder", "holds", "crack", "scramble", "rope", "iron"]
const WALK_LOOKS: Array[String] = ["cut", "boulders", "stones", "ledge"]
const AREA_LEAST: int = 20
const SHARE_MOST: float = 0.5
const WORDS_EXEMPT: float = 0.8
const SAME_SAMPLE: int = 300
const BUCKET_KEYS: int = 400
const BUCKET_SLACK: float = 0.05
const WILD_LOOKS: Array[String] = ["holds", "crack", "scramble"]

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func rules() -> void:
	var cases: Array = [
		["ladder", "", "A wooden ladder leads up to the ledge.", "ladder", "words"],
		["ladder", "", "A rope hangs down the rock face.", "rope", "words"],
		["ladder", "", "A stair of wicked-looking iron pitons driven into the rock.", "iron", "words"],
		["ladder", "", "A chain of hills runs north; the rock face is steep.", "holds", "wild"],
		["ladder", "", "You see a steep cliff to the north.", "holds", "wild"],
		["ladder", "", "A narrow crevice splits the wall.", "crack", "words"],
		["ladder", "climb", "A rope hangs here.", "holds", "hand"],
		["ladder", "ladder", "A rope hangs here.", "ladder", "hand"],
		["steps", "", "A long series of steps is carved into the eastern cliff.", "cut", "words"],
		["steps", "", "The only way is to scramble from rock to rock among the boulders.", "boulders", "words"],
		["steps", "stairs", "Boulders lie all around.", "cut", "hand"],
		["path", "", "A gentle slope.", "stones", "piece"],
		["ledge", "", "A narrow path zigzags up the ledge.", "ledge", "piece"],
	]
	for case: Array in cases:
		var way: Dictionary = {"piece": case[0], "rise": 8.0}
		var look: String = GroundWays.look_of(way, str(case[1]), str(case[2]), "1|2")
		var want: String = str(case[3])
		var want_by: String = str(case[4])
		if want_by == "wild" and GroundWays.seeded("1|2", 4) < GroundWays.LOOK_CRACK_SHARE:
			want = "crack"
			want_by = "seed"
		check(look == want and str(way["look_by"]) == want_by,
			"RULES: %s, hand '%s', \"%s\": %s by %s (wanted %s by %s)" % [case[0], case[1], case[2], look, way["look_by"], want, want_by])
	var seeded: Array[String] = []
	for k: int in range(40):
		var way: Dictionary = {"piece": "steps"}
		seeded.append(GroundWays.look_of(way, "", "", "%d|%d" % [k, k + 1]))
	check("cut" in seeded and "boulders" in seeded, "RULES: the wild's steps seeded both ways over 40 pairs: %s" % [seeded])
	var low: Array[String] = []
	for k: int in range(40):
		var way: Dictionary = {"piece": "ladder", "rise": 2.0}
		low.append(GroundWays.look_of(way, "", "", "%d|%d" % [k, k + 1]))
	check("scramble" in low and "holds" in low and not "ladder" in low, "RULES: the wild's low climbs scramble or holds, never a ladder: %s" % [low])
	check(GroundWays.seeded("7|8", 1) == GroundWays.seeded("7|8", 1), "RULES: the seed is the pair's")
	var buckets: Dictionary = {
		"low": {"piece": "ladder", "rise": 2.0},
		"tall": {"piece": "ladder", "rise": 8.0},
		"sheer": {"piece": "ladder", "profile": PackedVector3Array([Vector3.ZERO, Vector3(0.0, 8.0, 0.0)]), "faces": [[0, 1]]},
	}
	for bucket: String in buckets:
		var counts: Dictionary = {}
		for k: int in range(BUCKET_KEYS):
			var way: Dictionary = (buckets[bucket] as Dictionary).duplicate()
			var look: String = GroundWays.look_of(way, "", "", "%d|%d" % [1000 + k, 2000 + k])
			counts[look] = int(counts.get(look, 0)) + 1
		var most: String = ""
		for look: String in counts:
			if most.is_empty() or int(counts[look]) > int(counts[most]):
				most = look
		check(float(counts[most]) / BUCKET_KEYS <= SHARE_MOST + BUCKET_SLACK,
			"RULES: the wild's %s climbs: no look over %d%% by design: %s" % [bucket, roundi(SHARE_MOST * 100.0), counts])
	check(GroundWays.climb_measure(buckets["sheer"]).y > GroundWays.SHEER_GRADE, "RULES: the sheer bucket is sheer")

func run() -> void:
	rules()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var rows: Array[Dictionary] = GroundWayBuilder.looks(catalogue)
	check(not rows.is_empty(), "the map draws ways over the ground: %d" % rows.size())
	var wrong_kind: Array[String] = []
	var unasked: Array[String] = []
	var areas: Dictionary = {}
	for row: Dictionary in rows:
		var piece: String = str(row["piece"])
		var look: String = str(row["look"])
		if piece == HillLaneBuilder.PIECE:
			if not look.is_empty():
				wrong_kind.append("%s %s %s" % [row["pair"], piece, look])
			continue
		if (piece == "ladder") != (look in CLIMB_LOOKS) or not (look in CLIMB_LOOKS or look in WALK_LOOKS):
			wrong_kind.append("%s %s %s" % [row["pair"], piece, look])
		var allowed: Array = ["words", "hand", "seed"] if str(row["planned"]) == "rope" else ["words", "hand"]
		if str(row["planned"]) in ["ladder", "rope", "iron"] and not str(row["look_by"]) in allowed:
			unasked.append("%s %s by %s" % [row["pair"], row["planned"], row["look_by"]])
		var area: String = str(row["area"])
		if not areas.has(area):
			areas[area] = []
		(areas[area] as Array).append(row)
	check(wrong_kind.is_empty(), "KINDS: a climbed piece with a walk's look or the reverse: %d %s" % [wrong_kind.size(), wrong_kind.slice(0, 8)])
	check(unasked.is_empty(), "BUILT: a ladder, rope or iron rungs no words or hand asked for: %d %s" % [unasked.size(), unasked.slice(0, 8)])
	var over: Array[String] = []
	var wild_over: Array[String] = []
	for area: String in areas:
		var list: Array = areas[area]
		if list.size() < AREA_LEAST:
			continue
		var counts: Dictionary = {}
		for row: Dictionary in list:
			counts[row["look"]] = int(counts.get(row["look"], 0)) + 1
		for look: String in counts:
			var n: int = counts[look]
			if float(n) / list.size() <= SHARE_MOST:
				continue
			var asked: int = 0
			for row: Dictionary in list:
				if str(row["look"]) == look and str(row["look_by"]) in ["words", "hand", "piece"]:
					asked += 1
			if float(asked) / n < WORDS_EXEMPT:
				(wild_over if look in WILD_LOOKS else over).append("%s: %s %d of %d (asked %d)" % [area, look, n, list.size(), asked])
	print("way looks: %d ways; areas over %d%% for one look: %s" % [rows.size(), roundi(SHARE_MOST * 100.0), over])
	if not wild_over.is_empty():
		print("WARNING: SHARE: an area's one wild look (the land's and the seed's) over %d%%: %s" % [roundi(SHARE_MOST * 100.0), wild_over])
	check(over.is_empty(), "SHARE: an area's one look over %d%% of its ways, not the words' choice: %d %s" % [roundi(SHARE_MOST * 100.0),
		over.size(), over.slice(0, 8)])
	var differ: Array[String] = []
	var tried: int = 0
	for row: Dictionary in rows:
		if tried >= SAME_SAMPLE:
			break
		var ends: PackedStringArray = str(row["pair"]).split("|")
		var lo: String = ends[0]
		var hi: String = ends[1]
		var direction: String = ""
		for d: String in ["up", "down"]:
			if hi in catalogue.room_table.leads(lo, d):
				direction = d
		if direction.is_empty():
			continue
		tried += 1
		var one: Dictionary = GroundWays.plan(layout, lo, hi, "", "", -1, WayRules.pair_words(catalogue, app.overlay, lo, direction, hi),
			WayRules.pair_text(catalogue, lo, hi))
		var back: String = "down" if direction == "up" else "up"
		var other: Dictionary = GroundWays.plan(layout, hi, lo, "", "", -1, WayRules.pair_words(catalogue, app.overlay, hi, back, lo),
			WayRules.pair_text(catalogue, hi, lo))
		if str(one.get("look", "")) != str(other.get("look", "")):
			differ.append("%s %s/%s" % [row["pair"], one.get("look", ""), other.get("look", "")])
	check(tried > 0 and differ.is_empty(), "SAME: a pair's look the same from either end (%d tried): %d %s" % [tried, differ.size(),
		differ.slice(0, 8)])
	end_test(1 if failed else 0)
