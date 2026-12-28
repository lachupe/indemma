# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")

const WAY_SECTIONS: Array[String] = ["Exits", "Ways", "Edges", "Height"]
const RAW_SECTIONS: Array[String] = ["Overlay", "Sources"]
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
				("%s | %s" % [row["value"], row.get("why", "")]).to_lower()]))
	return rows

func holds_word(text: String, word: String) -> bool:
	return RegEx.create_from_string("(?<![0-9.])" + word + "(?![0-9]|\\.[0-9])").search(text) != null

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
	var rows: Array[PackedStringArray] = rows_of(RoomDossier.build(app.dossier_sources(), id).get("sections", []))
	var known_names: PackedStringArray = []
	for direction: String in catalogue.room_table.exits(id):
		if not direction in hidden:
			known_names.append_array(door_names(catalogue, id, direction))
	for row: PackedStringArray in rows:
		var group: String = "%s/%s" % [row[0], row[1].get_slice(" ", 0)]
		var said: String = "%s: %s" % [id, row[2].left(150)]
		if row[0] in RAW_SECTIONS:
			tally("a raw record, " + row[0], said)
		for direction: String in hidden:
			if direction in row[1].to_lower().split(" "):
				tally("row for the way, " + group, said)
				continue
			for door: String in door_names(catalogue, id, direction):
				var named: String = door.to_lower()
				if not door in known_names and (row[2].contains("door \"%s\"" % named) or row[2].contains("name \"%s\"" % named)):
					tally("door name, " + group, "%s (%s)" % [said, door])
			if not row[0] in WAY_SECTIONS:
				continue
			for far: String in catalogue.room_table.leads(id, direction):
				if far != id and not open_between(catalogue, id, far, hidden) and holds_word(row[2], far):
					tally("far room, " + group, "%s (%s)" % [said, far])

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
			if KnownWays.hidden_way(catalogue, id, direction, policy):
				rooms[id] = rooms.get(id, PackedStringArray()) + PackedStringArray([direction])
				ways[direction] = ways.get(direction, 0) + 1
	print("Hidden ways not found: %s in %d rooms" % [ways, rooms.size()])
	check(not rooms.is_empty(), "There are hidden ways to count")
	for id: String in rooms:
		read_room(catalogue, id, rooms[id])
	said_leaks("Named to a player who has not found them:")
	check(leaks.is_empty(), "No row names a hidden way not found: %d kinds do" % leaks.size())
	leaks = {}
	var walked: int = 0
	for id: String in rooms:
		walked += 1
		if walked % LEARNT_EVERY == 0:
			app.discovery.learn_discovery_secret(id, rooms[id][0], "searched")
			found_shows(catalogue, id, rooms[id][0])
	forget(catalogue)
	policy.enabled = false
	for id: String in rooms:
		for direction: String in rooms[id]:
			found_shows(catalogue, id, direction)
	said_leaks("Missing once found:")
	check(leaks.is_empty(), "A found way has its rows: %d kinds are missing" % leaks.size())
	check(rooms.keys().slice(0, LEARNT_EVERY).any(func(id: String) -> bool: return not RoomDossier.overlay_section(app.dossier_sources(), id)["rows"].is_empty()),
		"With nothing hidden the raw records are back")
	policy.enabled = fog
	print("Dossier hidden ways smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
