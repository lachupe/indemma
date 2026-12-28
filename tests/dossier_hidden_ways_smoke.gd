# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")

const RAW_SECTIONS: Array[String] = ["Overlay", "Sources"]
const RAW_LINE: String = "shown with discovery off."
const PAIR_EVERY: int = 40
const VIEW_EVERY: int = 200
const SHOWN: int = 4
const LEARNT_EVERY: int = 100

var failed: bool = false
var app: MapExplorer
var leaks: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func tally(kind: String, example: String) -> void:
	var entry: Dictionary = leaks.get_or_add(kind, {"n": 0, "first": []})
	entry["n"] += 1
	if (entry["first"] as Array).size() < SHOWN:
		(entry["first"] as Array).append(example)

func rows_of(sections: Array) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for section: Dictionary in sections:
		for row: Dictionary in section["rows"]:
			rows.append(PackedStringArray([str(section["title"]), str(row["label"]),
				("%s | %s | %s" % [row["value"], row.get("why", ""), row.get("source", "")]).to_lower()]))
	return rows

func names_room(text: String, id: String) -> bool:
	var lead: String = "" if id.length() > 2 else "(?:[(\\[]|(?:room|rooms|anchor|to|into|at|with|from|north|east|south|west|up|down) |house-)(?:[0-9]+, )*"
	return RegEx.create_from_string(lead + "(?<![0-9.])" + id + "(?![0-9]|\\.[0-9])").search(text) != null

func raw_lines(catalogue: MapCatalogue, id: String, rows: Array[PackedStringArray]) -> void:
	for title: String in RAW_SECTIONS:
		var said: PackedStringArray = []
		for row: PackedStringArray in rows:
			if row[0] == title:
				said.append(row[2].get_slice(" | ", 0))
		if said.size() != 1 or said[0] != RAW_LINE:
			tally("not the one fixed line, " + title, "%s: %d rows (%s)" % [id, said.size(), OverlayKeys.stable_key(catalogue, id)])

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
	DiscoveryPolicy.of(catalogue).visit(id)
	var rows: Array[PackedStringArray] = rows_of(RoomDossier.build(app.dossier_sources(), id).get("sections", []))
	raw_lines(catalogue, id, rows)
	var behind: PackedStringArray = []
	for direction: String in hidden:
		for far: String in catalogue.room_table.leads(id, direction):
			if far != id and not far in behind and not open_between(catalogue, id, far, hidden):
				behind.append(far)
	for row: PackedStringArray in rows:
		for far: String in behind:
			if names_room(row[2], far) or row[2].contains(OverlayKeys.stable_key(catalogue, far) + " "):
				tally("far room, %s/%s" % [row[0], row[1].get_slice(" ", 0)], "%s: %s (%s)" % [id, row[2].left(150), far])
	var known_names: PackedStringArray = []
	for direction: String in catalogue.room_table.exits(id):
		if not direction in hidden:
			known_names.append_array(door_names(catalogue, id, direction))
	for row: PackedStringArray in rows:
		var group: String = "%s/%s" % [row[0], row[1].get_slice(" ", 0)]
		var said: String = "%s: %s" % [id, row[2].left(150)]
		for direction: String in hidden:
			if direction in row[1].to_lower().split(" "):
				tally("row for the way, " + group, said)
				continue
			for door: String in door_names(catalogue, id, direction):
				var named: String = door.to_lower()
				if not door in known_names and (row[2].contains("door \"%s\"" % named) or row[2].contains("name \"%s\"" % named)):
					tally("door name, " + group, "%s (%s)" % [said, door])

func found_shows(catalogue: MapCatalogue, id: String, direction: String) -> void:
	var sources: RoomDossier.Sources = app.dossier_sources()
	var labels: Array = rows_of([RoomDossier.exits(sources, id), RoomDossier.ways(sources, id), RoomDossier.edges(sources, id)]).map(
		func(row: PackedStringArray) -> String: return "%s/%s" % [row[0], row[1]])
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
			tally("found, but no row " + label.get_slice(" ", 0), "%s %s" % [id, direction])

func far_end_pairs(catalogue: MapCatalogue, rooms: Dictionary[String, PackedStringArray]) -> Array[PackedStringArray]:
	var pairs: Array[PackedStringArray] = []
	for id: String in rooms:
		for direction: String in rooms[id]:
			var targets: Array[String] = catalogue.room_table.leads(id, direction)
			if targets.size() != 1 or targets[0] == id:
				continue
			var back: String = BakedRooms.opposite(direction)
			var reverse: Array[String] = catalogue.room_table.leads(targets[0], back)
			if reverse.size() == 1 and reverse[0] == id and back in rooms.get(targets[0], PackedStringArray()):
				pairs.append(PackedStringArray([id, direction, targets[0], back]))
	return pairs

func found_elsewhere(catalogue: MapCatalogue, pair: PackedStringArray, evidence: String, rooms: Dictionary[String, PackedStringArray]) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	forget(catalogue)
	app.discovery.learn_discovery_secret(pair[2], pair[3], evidence, pair[0] if evidence == "traversed" else "")
	if RoomDossier.hidden_way(catalogue, pair[0], pair[1], policy):
		tally("still hidden at the other end after " + evidence, "%s %s" % [pair[0], pair[1]])
		return
	found_shows(catalogue, pair[0], pair[1])
	var left: PackedStringArray = []
	for direction: String in rooms[pair[0]]:
		if RoomDossier.hidden_way(catalogue, pair[0], direction, policy):
			left.append(direction)
	read_room(catalogue, pair[0], left)

func said_leaks(title: String) -> void:
	var kinds: Array = leaks.keys()
	kinds.sort()
	print(title)
	for kind: String in kinds:
		print("  %s: %d, %s" % [kind, leaks[kind]["n"], leaks[kind]["first"]])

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
			if RoomDossier.hidden_way(catalogue, id, direction, policy):
				rooms[id] = rooms.get(id, PackedStringArray()) + PackedStringArray([direction])
				ways[direction] = ways.get(direction, 0) + 1
	print("Hidden ways not found: %s in %d rooms" % [ways, rooms.size()])
	check(not rooms.is_empty(), "There are hidden ways to count")
	for id: String in rooms:
		read_room(catalogue, id, rooms[id])
	var every: PackedStringArray = catalogue.room_table.ids()
	for index: int in range(0, every.size(), LEARNT_EVERY):
		if not rooms.has(every[index]):
			read_room(catalogue, every[index], PackedStringArray())
	var viewed: int = 0
	var listed: Array[String] = rooms.keys()
	for index: int in range(0, listed.size(), VIEW_EVERY):
		app.navigator.confirm_room(listed[index], true)
		if not await await_window(app.window):
			end_test(1)
			return
		if app.window.view_of(listed[index]) != null:
			viewed += 1
			read_room(catalogue, listed[index], rooms[listed[index]])
	print("Rooms read again with their built view: %d" % viewed)
	check(viewed > 0, "Rooms are read with their built view too")
	said_leaks("Named to a player who has not found them:")
	check(leaks.is_empty(), "No row names a hidden way not found: %d kinds do" % leaks.size())
	leaks = {}
	var walked: int = 0
	for id: String in rooms:
		walked += 1
		if walked % LEARNT_EVERY == 0:
			app.discovery.learn_discovery_secret(id, rooms[id][0], "searched")
			found_shows(catalogue, id, rooms[id][0])
	var pairs: Array[PackedStringArray] = far_end_pairs(catalogue, rooms)
	var tried: Dictionary = {"searched": 0, "traversed": 0}
	for index: int in range(0, pairs.size(), PAIR_EVERY):
		var pair: PackedStringArray = pairs[index]
		found_elsewhere(catalogue, pair, "traversed", rooms)
		tried["traversed"] += 1
		if ExitRule.map_door(TypedRead.dict(catalogue.room_table.exits(pair[2]), pair[3])):
			found_elsewhere(catalogue, pair, "searched", rooms)
			tried["searched"] += 1
	print("Ways found from the far end: %s of %d two-ended" % [tried, pairs.size()])
	check(tried["searched"] > 0 and tried["traversed"] > 0, "Ways are found from the far end, searched and walked")
	said_leaks("Told or missing after a find at the far end:")
	check(leaks.is_empty(), "A way found or walked from the far end is told here: %d kinds are not" % leaks.size())
	leaks = {}
	forget(catalogue)
	policy.enabled = false
	for id: String in rooms:
		for direction: String in rooms[id]:
			found_shows(catalogue, id, direction)
	said_leaks("Missing once found:")
	check(leaks.is_empty(), "A found way has its rows: %d kinds are missing" % leaks.size())
	check(rooms.keys().slice(0, LEARNT_EVERY).any(func(id: String) -> bool: return RoomDossier.overlay_section(app.dossier_sources(), id)["rows"].any(func(row: Dictionary) -> bool: return str(row["value"]).to_lower() != RAW_LINE)),
		"With nothing hidden the raw records are back")
	policy.enabled = fog
	print("Dossier hidden ways smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
