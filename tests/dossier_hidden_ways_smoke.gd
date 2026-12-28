# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")

const OWN_WORDS: Array[String] = ["Description", "Contents"]
const SHOWN: int = 4
const LEARNT_EVERY: int = 100

var failed: bool = false
var app: MapExplorer
var leaks: Dictionary = {}
var mentions: Dictionary = {}
var built: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func tally(into: Dictionary, kind: String, example: String) -> void:
	var entry: Dictionary = into.get_or_add(kind, {"n": 0, "first": []})
	entry["n"] += 1
	if (entry["first"] as Array).size() < SHOWN:
		(entry["first"] as Array).append(example)

func whole_word(word: String) -> RegEx:
	var escaped: String = ""
	for letter: String in word.to_lower():
		escaped += letter if letter == " " or letter.to_lower() != letter.to_upper() or letter.is_valid_int() else "\\" + letter
	return RegEx.create_from_string("(?<![a-z0-9.])" + escaped + "(?![a-z0-9]|\\.[0-9])")

func rows_of(id: String) -> Array[PackedStringArray]:
	if not built.has(id):
		built[id] = read_rows(id)
	return built[id]

func read_rows(id: String) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for section: Dictionary in RoomDossier.build(app.dossier_sources(), id).get("sections", []):
		for row: Dictionary in section["rows"]:
			rows.append(PackedStringArray([str(section["title"]), str(row["label"]),
				("%s | %s" % [row["value"], row.get("why", "")]).to_lower()]))
	return rows

func forget(catalogue: MapCatalogue) -> void:
	var knowledge: ProfileKnowledge = app.discovery.ports.session.knowledge()
	knowledge.data["exits"] = {}
	DiscoveryPolicy.of(catalogue).configure(catalogue, knowledge.data, true)

func open_between(catalogue: MapCatalogue, id: String, far: String, hidden: PackedStringArray) -> bool:
	for direction: String in catalogue.room_table.exits(id):
		if not direction in hidden and far in catalogue.room_table.leads(id, direction):
			return true
	return false

func door_names(catalogue: MapCatalogue, id: String, direction: String) -> PackedStringArray:
	var names: PackedStringArray = []
	var own: String = str(catalogue.room_table.exit_of(id, direction).get("door_name", ""))
	if not own.is_empty():
		names.append(own)
	var owner: BakedEdges = BakedEdges.of(catalogue)
	if owner != null:
		var called: String = str(owner.door(id, direction).get("named", ""))
		if not called.is_empty() and not called in names:
			names.append(called)
	return names

func read_room(catalogue: MapCatalogue, id: String, hidden: PackedStringArray) -> void:
	var rows: Array[PackedStringArray] = rows_of(id)
	for direction: String in hidden:
		var names: PackedStringArray = door_names(catalogue, id, direction)
		var fars: PackedStringArray = []
		for far: String in catalogue.room_table.leads(id, direction):
			if not open_between(catalogue, id, far, hidden) and not far == id:
				fars.append(far)
		for row: PackedStringArray in rows:
			if row[0] in OWN_WORDS:
				continue
			var label: String = row[1].to_lower()
			var said: String = "%s %s: %s" % [id, direction, row[2].left(150)]
			var group: String = "%s/%s" % [row[0], row[1].get_slice(" ", 0)]
			if direction in label.split(" "):
				tally(leaks, "row for the way, " + group, said)
				continue
			for door: String in names:
				if whole_word(door).search(row[2]) != null:
					tally(leaks, "door name, " + group, "%s (%s)" % [said, door])
			for far: String in fars:
				if whole_word(far).search(row[2]) != null:
					tally(mentions, "far room id, " + group, "%s (%s)" % [said, far])
			if whole_word(direction).search(row[2]) != null:
				tally(mentions, "direction word, " + group, said)

func found_shows(catalogue: MapCatalogue, id: String, direction: String) -> void:
	var labels: Array = rows_of(id).map(func(row: PackedStringArray) -> String: return "%s/%s" % [row[0], row[1]])
	var wanted: PackedStringArray = []
	if catalogue.room_table.leads(id, direction).size() > 0:
		wanted.append("Exits/" + direction.capitalize())
	if direction in ["up", "down"] and BakedRooms.visible(catalogue, id, direction):
		wanted.append("Ways/Way " + direction)
	var owner: BakedEdges = BakedEdges.of(catalogue)
	if owner != null and owner.of_room(id).has(direction):
		wanted.append("Edges/Edge " + direction)
	for label: String in wanted:
		if not label in labels:
			tally(leaks, "found, but no row " + label.get_slice(" ", 0), "%s %s" % [id, direction])

func said(title: String, found: Dictionary) -> void:
	var kinds: Array = found.keys()
	kinds.sort()
	print(title)
	for kind: String in kinds:
		print("  %s: %d, %s" % [kind, found[kind]["n"], found[kind]["first"]])

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var fog: bool = policy.enabled
	policy.enabled = true
	forget(catalogue)
	var rooms: Dictionary[String, PackedStringArray] = {}
	var ways: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		for direction: String in catalogue.room_table.exits(id):
			if KnownWays.hidden_way(catalogue, id, direction, policy):
				rooms[id] = rooms.get(id, PackedStringArray()) + PackedStringArray([direction])
				ways[direction] = ways.get(direction, 0) + 1
	print("Hidden ways not found: %s in %d rooms" % [ways, rooms.size()])
	check(not rooms.is_empty(), "There are hidden ways to count")
	var cost: Dictionary = {}
	for id: String in rooms.keys().slice(0, 20):
		var sources: RoomDossier.Sources = app.dossier_sources()
		for part: String in ["identity", "nature", "features", "exits", "where", "who", "discovery", "look", "overlay_section",
				"placement", "height", "props", "ways", "edges", "provenance", "live"]:
			var from: int = Time.get_ticks_usec()
			Callable(RoomDossier, part).call(sources, id)
			cost[part] = cost.get(part, 0) + (Time.get_ticks_usec() - from) / 1000
	print("Cost over 20 rooms in ms: ", cost)
	var began: int = Time.get_ticks_msec()
	var done: int = 0
	for id: String in rooms:
		read_room(catalogue, id, rooms[id])
		done += 1
		if done % 200 == 0:
			print("  %d rooms read in %d ms" % [done, Time.get_ticks_msec() - began])
			said("So far:", leaks)
	said("Named to a player who has not found them:", leaks)
	said("Rows that speak of the direction or the far room, to read:", mentions)
	check(leaks.is_empty(), "No row names a hidden way not found: %d kinds do" % leaks.size())
	leaks = {}
	var walked: int = 0
	for id: String in rooms:
		walked += 1
		if walked % LEARNT_EVERY == 0:
			app.discovery.learn_discovery_secret(id, rooms[id][0], "searched")
			built.erase(id)
			found_shows(catalogue, id, rooms[id][0])
	forget(catalogue)
	policy.enabled = false
	built.clear()
	for id: String in rooms:
		for direction: String in rooms[id]:
			found_shows(catalogue, id, direction)
	said("Missing once found:", leaks)
	check(leaks.is_empty(), "A found way has its rows: %d kinds are missing" % leaks.size())
	policy.enabled = fog
	print("Dossier hidden ways smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
