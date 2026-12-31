# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const Tool = preload("res://tools/room_mobs.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, fields: Dictionary = {}) -> void:
	var record: Dictionary = {"room_id": id, "server_id": str(1000 + int(id)), "name": str(fields.get("name", "Room " + id)),
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}}
	for key: String in fields:
		if key == "name":
			continue
		var value: Variant = fields[key]
		record["fields"][key] = value if value is Array else [value]
	map.index_room(record)

func link(map: MapCatalogue, a: String, direction: String, b: String, back: String) -> void:
	map.room_table.set_exit(a, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [b]})
	map.room_table.set_exit(b, back, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [a]})

func fixture_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 1, 0), "INDOORS", {"name": "The General Store", "mobflag": ["SHOP"],
		"contents": "A shopkeeper is here, counting his coins.\nA small oaken table has been set here."})
	add_room(map, "2", Vector3i(0, 0, 0), "CITY", {"name": "Market Street"})
	add_room(map, "3", Vector3i(1, 0, 0), "FIELD", {"name": "A Meadow",
		"contents": "A grey wolf is here, snarling.\nA grey wolf is here, snarling.\nAn old, strong cave troll is standing here.\nThe corpse of a rabbit is lying here."})
	add_room(map, "4", Vector3i(1, 1, 0), "INDOORS", {"name": "Guard Room"})
	add_room(map, "5", Vector3i(2, 0, 0), "WATER", {"name": "A Lake", "contents": "A grey wolf is here, snarling.\nA trout swims here."})
	add_room(map, "6", Vector3i(0, -1, 0), "FIELD", {"name": "An Empty Field"})
	add_room(map, "9", Vector3i(0, -2, 0), "INDOORS", {"name": "The Stables", "loadflag": ["HORSE"]})
	add_room(map, "10", Vector3i(60, 60, 0), "FOREST", {"name": "Dark Thicket", "mobflag": ["AGGRESSIVE_MOB"]})
	add_room(map, "11", Vector3i(62, 60, 0), "CAVERN", {"name": "A Crack", "mobflag": ["ELITE_MOB"]})
	add_room(map, "12", Vector3i(64, 60, 0), "CAVERN", {"name": "A Low Passage", "mobflag": ["AGGRESSIVE_MOB"], "area": "Moria"})
	add_room(map, "13", Vector3i(66, 60, 0), "FIELD", {"name": "A Quiet Lawn", "mobflag": ["AGGRESSIVE_MOB"]})
	add_room(map, "8", Vector3i(5, 5, 0), "CAVERN", {"name": "A Mine", "area": "Goblin-town",
		"contents": "Guthblug the Foreman is here, scowling at you furiously.\nA cook is here, stirring a pot."})
	add_room(map, "7", Vector3i(-1, 0, 0), "INDOORS", {"name": "The Old Inn", "mobflag": ["RENT"]})
	link(map, "1", "south", "2", "north")
	link(map, "2", "east", "3", "west")
	link(map, "3", "north", "4", "south")
	link(map, "3", "east", "5", "west")
	link(map, "2", "south", "6", "north")
	link(map, "2", "west", "7", "east")
	link(map, "6", "south", "9", "north")
	return map

const FIXTURE_MOBS: Dictionary = {
	"grey wolf": {"names": ["A grey wolf"], "room": ["A grey wolf is here, snarling."], "sources": {}},
	"trout": {"names": ["A trout"], "room": ["A trout swims here."], "sources": {}},
	"guthblug the foreman": {"names": ["Guthblug the Foreman"], "room": ["Guthblug the Foreman is here, scowling at you furiously."], "sources": {}},
	"cook": {"names": ["A cook"], "race": "dwarf", "room": ["A cook is here, stirring a pot."], "sources": {}},
	"shopkeeper": {"names": ["A shopkeeper"], "room": ["A shopkeeper is here, counting his coins."],
		"sources": {"mobs.yml": [{"flags": ["shop"]}]}},
}

func check_rules(map: MapCatalogue) -> Dictionary:
	check(Tool.subject_of("An old, strong cave troll is standing here.") == "An old, strong cave troll", "A line's subject, commas inside it: " + Tool.subject_of("An old, strong cave troll is standing here."))
	check(Tool.subject_of("A small, mean earth troll is standing here, thinking of something hideous.") == "A small, mean earth troll", "A comma after the verb is none of the name's: " + Tool.subject_of("A small, mean earth troll is standing here, thinking of something hideous."))
	check(Tool.subject_of("A big, brown, angry-looking bear is here.") == "A big, brown, angry-looking bear", "Describing words between commas are the name's: " + Tool.subject_of("A big, brown, angry-looking bear is here."))
	check(Tool.subject_of("Aghuk the smith, wielding a hammer, is standing here by his forge.") == "Aghuk the smith", "A name ends at its comma: " + Tool.subject_of("Aghuk the smith, wielding a hammer, is standing here by his forge."))
	check(Tool.subject_of("A pack horse (Rood) is standing here, ridden by you.").is_empty(), "A mount ridden is no mob of the room")
	check(Tool.subject_of("Bulg (pukespy), wielding a great warsword, is standing here.").is_empty(), "A player is no mob of the room")
	check(Tool.subject_of("The corpse of a huge, poisonous spider is lying here.").is_empty(), "A corpse is no mob of the room")
	check(Tool.subject_of("A small oaken table has been set here.").is_empty(), "A thing set here is no mob")
	check(Tool.names_object("A horse trough") and Tool.names_object("a giant brick forge") and not Tool.names_object("a grey wolf"), "Things named after creatures are things")
	check(Tool.role_of("a Bree guard", "soldier", false, [], []) == "guard", "A guard by its name")
	check(Tool.role_of("a shopkeeper", "civilian", false, ["SHOP"], []) == "keeper", "A keeper by its trade in a shop")
	check(Tool.role_of("a shopkeeper", "civilian", false, [], []) == "person", "A shopkeeper in the street is a person")
	check(Tool.role_of("a pony", "pony", true, [], []) == "mount" and Tool.role_of("a wolf", "wolf", true, [], []) == "animal", "Mounts and animals")
	check(Tool.of_people("a {people} shopkeeper", "the Shire", "A Shop") == "a hobbit shopkeeper", "The Shire's keepers are hobbits: " + Tool.of_people("a {people} shopkeeper", "the Shire", "A Shop"))
	check(Tool.of_people("a {people} innkeeper", "Rivendell", "An Inn") == "an elven innkeeper", "Rivendell's are elves")
	check(Tool.of_people("a {people} guard", "", "Guard Room") == "a guard", "Plain where the area names no people")
	var looks: CreatureCatalogue = CreatureCatalogue.load_default()
	var h: Callable = func(name: String) -> float: return float(looks.resolve(name)["height"])
	check(h.call("a wolf cub") < h.call("a wolf") * 0.7, "A cub is small: %.2f against %.2f" % [h.call("a wolf cub"), h.call("a wolf")])
	check(h.call("a huge, black wolf") > h.call("a wolf"), "A beast's huge is larger")
	check(h.call("a young troll") < h.call("a troll") and h.call("an old man") < h.call("a man"), "Young and old scale a person")
	check(h.call("a huge stone giant") > h.call("a giant") and is_equal_approx(h.call("a giant"), float(looks.archetypes["giant"]["height"])),
		"A giant is not a giant giant")
	var flat := AABB(Vector3.ZERO, Vector3(0.155, 0.026, 0.1))
	check(is_equal_approx(maxf(0.155, 0.1) * BodyModel.fit_factor(flat, 0.05), maxf(0.155 * 0.05 / 0.026, CreatureCatalogue.SMALLEST)),
		"A flat body is sized by its height, its longest side never under the smallest size")
	var speck := AABB(Vector3.ZERO, Vector3(0.05, 0.02, 0.05))
	check(is_equal_approx(0.05 * BodyModel.fit_factor(speck, 0.02), CreatureCatalogue.SMALLEST),
		"Nothing is drawn with its longest side under the smallest size")
	for name: String in ["elven boy", "elven guard", "elf", "Rhudaurian guard", "guard", "Bree guard", "Dunadan soldier"]:
		var model: String = str(looks.resolve(name).get("model", "")).get_file()
		check(not "Fire_" in model and not "Ice_" in model and not "_Red" in model, "%s is not drawn all red or blue: %s" % [name, model])
	var resolve: Callable = func(name: String, _line: String, _room: String) -> Dictionary: return looks.resolve(MobDatabase.key_of(name))
	check(Tool.with_article("hairy black spider") == "a hairy black spider" and Tool.with_article("an orc") == "an orc" and Tool.with_article("Sharku") == "Sharku", "A reading's name takes its article")
	check_player_lines(looks, resolve)
	var readings: Dictionary = {
		"mume:1010": {"mobs": [["hairy black spider", "monster", 2, "hairy black spider wraps up"], ["oaken table", "monster", 1, "a table"]], "used_by": "beasts"},
		"mume:1011": {"used_by": "trollish"},
		"mume:1003": {"mobs": [["a giant", "monster", 1, "A giant looms"]]}}
	var data: Dictionary = Tool.build(map, FIXTURE_MOBS, looks, resolve, Callable(), readings)
	var rooms: Dictionary = data["rooms"]
	var shop: Array = rooms.get("mume:1001", [])
	check(shop.size() == 1 and str(shop[0]["source"]) == "contents" and str(shop[0]["role"]) == "keeper",
		"The shop holds its keeper, from the contents, and not its table: " + str(shop))
	var meadow: Array = rooms.get("mume:1003", [])
	check(meadow.size() == 2 and int(meadow[0]["n"]) == 2 and str(meadow[0]["kind"]) == "wolf" and str(meadow[1]["source"]) == "line"
		and str(meadow[1]["kind"]) == "troll", "The meadow holds two wolves and a troll read from its line, no corpse: " + str(meadow))
	var guards: Array = rooms.get("mume:1004", [])
	check(guards.size() == 1 and str(guards[0]["source"]) == "name" and str(guards[0]["role"]) == "guard" and int(guards[0]["n"]) == 2,
		"A guard room with no contents holds two guards by its name: " + str(guards))
	var lake: Array = rooms.get("mume:1005", [])
	check(lake.size() == 1 and str(lake[0]["kind"]) == "fish", "A lake keeps its trout and not the wolf: " + str(lake))
	var inn: Array = rooms.get("mume:1007", [])
	check(inn.size() == 1 and str(inn[0]["source"]) == "flag" and str(inn[0]["role"]) == "keeper" and str(inn[0]["name"]) == "an innkeeper",
		"An inn with no contents has an innkeeper by its flag: " + str(inn))
	check(not rooms.has("mume:1002") and not rooms.has("mume:1006"), "Rooms no source names a mob in have none")
	var thicket: Array = rooms.get("mume:1010", [])
	check(thicket.size() == 1 and str(thicket[0]["source"]) == "reading" and int(thicket[0]["n"]) == 2 and str(thicket[0]["kind"]) == "spider"
		and "a guess for MMapper's flag AGGRESSIVE_MOB" in str(thicket[0]["evidence"]) and "hairy black spider wraps up" in str(thicket[0]["evidence"]),
		"A flagged room with no contents takes its reading's spiders, said to be a guess, and not its table: " + str(thicket))
	var crack: Array = rooms.get("mume:1011", [])
	check(crack.size() == 1 and str(crack[0]["source"]) == "people" and str(crack[0]["kind"]) == "troll" and "a guess" in str(crack[0]["evidence"]),
		"An elite flag where trolls use the room is guessed a troll: " + str(crack))
	var passage: Array = rooms.get("mume:1012", [])
	check(passage.size() == 1 and str(passage[0]["source"]) == "people" and str(passage[0]["kind"]) == "orc" and "Moria" in str(passage[0]["evidence"]),
		"An aggressive flag in Moria with nothing else is guessed an orc: " + str(passage))
	check(not rooms.has("mume:1013") and int(data["generated"]["flags_unanswered"].get("AGGRESSIVE_MOB", 0)) == 1, "A flag nothing can guess at places nothing and is counted")
	check(int(data["generated"]["flags_guessed"].get("reading", 0)) == 1 and int(data["generated"]["flags_guessed"].get("used_by", 0)) == 1
		and int(data["generated"]["flags_guessed"].get("area", 0)) == 1, "The guesses are counted by what made them: " + str(data["generated"]["flags_guessed"]))
	var mine: Array = rooms.get("mume:1008", [])
	check(mine.size() == 2 and str(mine[0]["kind"]) == "orc" and str(mine[0].get("kind_from", "")) == "area",
		"A foreman whose name says no people is of the area's: an orc in Goblin-town: " + str(mine))
	check(mine.size() == 2 and str(mine[1]["kind"]) == "dwarf" and str(mine[1].get("kind_from", "")) == "race",
		"and a cook the mob database files as a dwarf is a dwarf there: " + str(mine))
	var mobs := RoomMobs.new()
	var drawn: Dictionary = mobs.appearance_of({"name": "Guthblug the Foreman", "desc": "", "type": "npc", "kind": "orc"})
	check(str(drawn.get("archetype", "")) == "orc", "The game draws him as an orc: " + str(drawn.get("model", "")))
	check(str(mobs.appearance_of({"name": "Guthblug the Foreman", "desc": "", "type": "npc"}).get("archetype", "")) != "orc", "and by his name alone where the layer says no kind")
	var cub: Dictionary = mobs.appearance_of({"name": "a wolf cub", "desc": "", "type": "npc"})
	check(float(cub["height"]) < float(looks.resolve("wolf")["height"]) * 0.7, "A wolf cub is drawn small: %.2f" % float(cub["height"]))
	mobs.free()
	check(int(data["generated"]["dropped_in_water"]) == 1, "The wolf in the lake is counted as dropped")
	for key: String in rooms:
		for entry: Variant in rooms[key]:
			check(not (entry as Dictionary).has("_model") and not (entry as Dictionary).has("_borrowed"), "No working field is written")
	return rooms

func check_player_lines(looks: CreatureCatalogue, resolve: Callable) -> void:
	var player_races := ProfileRaces.new()
	var player_names: Array[String] = [
		"Alcion the Elf", "Alexia the Half-Elf", "Ambaal the Dwarf", "Antar the Man", "Armscor the Woman",
		"Aramarth the Sinda", "Ithildir the Noldo", "Dreux the Hobbit", "Kaniivel the Tarkhnarb Orc",
		"Nightbird the Morruhk Orc", "Murkling the Orc", "Ashnazg the Cave Troll", "Cromdreath the Mountain Troll",
		"Skynd the Hill Troll", "Smiles the Troll", "Gravy the Black Numenorean"
	]
	for name: String in player_names:
		check(Tool.is_player_name(name, looks, player_races), "Player-form name is recognized: " + name)
	var mob_names: Array[String] = [
		"X the shaman", "Aghuk the smith", "Bruzhor the Olog-hai", "Gumak the Uruk-hai",
		"an elf of the Galadhrim", "One of the citizens of Tharbad", "Quenaire, the Elven master of tales",
		"a grey wolf", "The Elf"
	]
	for name: String in mob_names:
		check(not Tool.is_player_name(name, looks, player_races), "Mob or phrase is not a player-form name: " + name)
	var player_map := MapCatalogue.new()
	add_room(player_map, "1", Vector3i(0, 0, 0), "CITY", {"name": "Market",
		"contents": "\n".join([
			"Alcion the Elf is standing here.",
			"Dan the Half-Elf, wielding a sword, is standing here.",
			"Armscor the Woman is standing here.",
			"Gravy the Black Numenorean is standing here.",
			"Kaniivel the Tarkhnarb Orc is standing here.",
			"Aghuk the smith, wielding a hammer, is standing here by his forge.",
			"Nob the Hobbit is standing here.",
			"Ham the hobbit is standing here, serving drinks."
		])})
	add_room(player_map, "2", Vector3i(1, 0, 0), "CAVERN", {"name": "Cave"})
	var mobs_fixture: Dictionary = {"nob the hobbit": {"names": ["Nob the Hobbit"], "race": "hobbit", "room": [], "sources": {}}}
	var notable_names: Dictionary[String, bool] = Tool.exact_notable_names({
		"ham": {"names": ["ham the hobbit"]},
		"noc-mountain-troll": {"names": ["mountain troll"]}
	})
	var readings_fixture: Dictionary = {
		"mume:1002": {"mobs": [
			["Cromdreath the Mountain Troll", "monster", 1, "Cromdreath the Mountain Troll"],
			["Murkling the Orc", "monster", 1, "Murkling the Orc"],
			["Brolg the orkish shaman", "monster", 1, "Brolg the orkish shaman"]
		]}
	}
	var built: Dictionary = Tool.build(player_map, mobs_fixture, looks, resolve, Callable(), readings_fixture, player_races, notable_names)
	var built_rooms: Dictionary = TypedRead.dict(built, "rooms")
	var room_one_names: Array[String] = []
	for entry: Variant in TypedRead.arr(built_rooms, "mume:1001"):
		room_one_names.append(str(TypedRead.dict_of(entry).get("name", "")))
	room_one_names.sort()
	check(room_one_names == ["Aghuk the smith", "Ham the hobbit", "Nob the Hobbit"],
		"Line source drops player lines and keeps titled, database and exact notable mobs: " + str(room_one_names))
	var room_two_names: Array[String] = []
	for entry: Variant in TypedRead.arr(built_rooms, "mume:1002"):
		room_two_names.append(str(TypedRead.dict_of(entry).get("name", "")))
	check(room_two_names == ["Brolg the orkish shaman"],
		"Reading source drops player names even when a subrace matches a notable: " + str(room_two_names))

func check_view(view: MapRoomView, label: String) -> int:
	var group := view.get_node_or_null(RoomMobs.GROUP_NAME) as Node3D
	if group == null:
		return 0
	var half: float = Grid.SIZE / 2
	var holders: Array[Node3D] = []
	var prints: Array = []
	for child: Node in group.get_children():
		var holder := child as Node3D
		holders.append(holder)
		var flat := Vector3(holder.position.x, 0.0, holder.position.z)
		prints.append(RoomMobs.footprint(flat, float(holder.get_meta("yaw", 0.0)), float(holder.get_meta("radius", 0.4)), float(holder.get_meta("length", 0.0))))
	var props: Array[Vector3] = FigureFloor.taken(view, view)
	var bad: int = 0
	for index: int in range(holders.size()):
		var holder: Node3D = holders[index]
		var at: Vector3 = holder.position
		var radius: float = float(holder.get_meta("radius", 0.4))
		var keeper_at_counter: bool = str(holder.get_meta("role", "")) == "keeper" and not FigureFloor.anchors(view, RoomMobs.KEEPER_ROLE, view).is_empty()
		var floor_here: float = DrawnGround.in_room(view, at)
		if absf(at.y - floor_here) > 0.001:
			bad += 1
			print("FAILED CHECK: " + "%s: mob %d does not stand on the ground: %.3f for %.3f" % [label, index, at.y, floor_here])
		for circle: Vector3 in prints[index]:
			if absf(circle.x) > half or absf(circle.z) > half:
				bad += 1
				print("FAILED CHECK: " + "%s: mob %d stands outside its room's box at %s" % [label, index, circle])
			if RoomExits.in_stairwell(view, circle, 0.25):
				bad += 1
				print("FAILED CHECK: " + "%s: mob %d stands in a way up or down at %s" % [label, index, circle])
			if not FigureFloor.allows(view, circle, radius, props, FigureFloor.doorways(view), Transform3D.IDENTITY, not keeper_at_counter):
				bad += 1
				print("FAILED CHECK: " + "%s: mob %d stands where the floor rule refuses a figure at %s" % [label, index, circle])
			if keeper_at_counter:
				continue
			if absf(circle.x) + radius > half - RoomOccupants.WALL_MARGIN + 0.01 or absf(circle.z) + radius > half - RoomOccupants.WALL_MARGIN + 0.01:
				bad += 1
				print("FAILED CHECK: " + "%s: mob %d stands in the wall margin at %s" % [label, index, circle])
			if not PropSlots.unoccupied(circle, radius, props):
				bad += 1
				print("FAILED CHECK: " + "%s: mob %d stands in a prop or a piece along a side at %s" % [label, index, circle])
			for other: int in range(index):
				for theirs: Vector3 in prints[other]:
					var gap: float = Vector2(circle.x - theirs.x, circle.z - theirs.z).length()
					if gap < radius + float(holders[other].get_meta("radius", 0.4)) - 0.001:
						bad += 1
						print("FAILED CHECK: " + "%s: mobs %d and %d stand in each other, %.2f apart" % [label, other, index, gap])
	checks_run += 1
	if bad > 0:
		failed = true
	return holders.size()

func check_beside_pick() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1280, 800)
	root.add_child(view)
	var camera := Camera3D.new()
	camera.fov = 72.0
	view.add_child(camera)
	var figure := Node3D.new()
	figure.scale = Vector3.ONE * 1.9 / EntityView.HEIGHT
	view.add_child(figure)
	var eye := Vector3(0.0, 1.55, 0.0)
	var mark := Vector2(view.size) * 0.5
	figure.position = Vector3(-2.5, 0.0, 1.08)
	camera.look_at_from_position(eye, Vector3(0.46, 0.16, 1.95))
	var beside: float = FigurePick.score(figure, mark, camera)
	check(beside >= 1.0, "a figure beside the eye and out of the picture is not under the mark: %.2f" % beside)
	figure.position = Vector3(0.0, 0.0, 3.0)
	camera.look_at_from_position(eye, Vector3(0.0, 0.95, 3.0))
	var ahead: float = FigurePick.score(figure, mark + Vector2(40.0, 0.0), camera)
	check(ahead < 1.0, "a figure in front keeps its width: %.2f" % ahead)
	view.queue_free()

func check_sizes(mobs: RoomMobs) -> void:
	for node: Node in app.get_tree().get_nodes_in_group(RoomMobs.TREE_GROUP):
		for holder: Node in node.get_children():
			if holder.get_child_count() != 1 or not holder.get_child(0) is EntityView:
				continue
			var figure := holder.get_child(0) as EntityView
			var mob: Dictionary = holder.get_meta("mob", {})
			var table: float = float(mobs.appearance_of(mob).get("height", 0.0))
			check(is_equal_approx(figure.figure_height(), table) and is_equal_approx(FigurePick.drawn_height(figure), table),
				"%s is built and picked at the catalogue's height %.2f: %.2f" % [mob.get("name", ""), table, figure.figure_height()])
			var box := AABB()
			var first: bool = true
			var inverse: Transform3D = figure.global_transform.affine_inverse()
			for found: Node in figure.find_children("*", "MeshInstance3D", true, false):
				var mesh := found as MeshInstance3D
				if mesh.mesh == null or not mesh.is_visible_in_tree():
					continue
				var placed: AABB = (inverse * mesh.global_transform) * mesh.get_aabb()
				box = placed if first else box.merge(placed)
				first = false
			if first or table < CreatureCatalogue.SMALLEST * 2.0:
				continue
			check(box.size.y > table * 0.7 and box.size.y < table * 1.35,
				"%s is drawn about as tall as the table says, %.2f: %.2f" % [mob.get("name", ""), table, box.size.y])

func mobs_node_count() -> int:
	return app.get_tree().get_nodes_in_group(RoomMobs.TREE_GROUP).size()

func run() -> void:
	var map: MapCatalogue = fixture_map()
	var layer: Dictionary = check_rules(map)
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	var explorer: MapExplorer = app
	check(not explorer.theory_mobs() and explorer.window.mobs == null, "The switch is off as shipped: no RoomMobs")
	explorer.window.configure(map, overlay, "2")
	explorer.navigator.confirm_room("2", true)
	for frame: int in range(20):
		await process_frame
	explorer.window.settle_now()
	check(explorer.window.views.size() >= 7, "The fixture's rooms are drawn: %d" % explorer.window.views.size())
	check(mobs_node_count() == 0, "With the switch off no room has mobs")
	for id: String in explorer.window.views:
		check(not explorer.window.views[id].has_node(RoomMobs.GROUP_NAME), "Room %s has no Mobs node with the switch off" % id)

	explorer.set_theory_mobs(true)
	var mobs: RoomMobs = explorer.window.mobs
	check(mobs != null and explorer.theory_mobs(), "The switch on makes the RoomMobs")
	if mobs == null:
		end_test(1)
		return
	check(mobs.resolver.is_valid() and mobs.yields.is_valid(), "The explorer hands it the live game's looks and the real list's word")
	mobs.rooms = {OverlayKeys.stable_key(map, "2"): [{"name": "Something"}, {"name": "Someone"}, {"name": "a wolf"}]}
	check(mobs.entries_of(map, "2").size() == 1, "A remembered Something or Someone is no map mob")
	mobs.rooms = layer
	explorer.window.reload_visuals()
	for frame: int in range(20):
		await process_frame
	explorer.window.settle_now()
	mobs.settle()
	var expected: Dictionary[String, int] = {"1": 1, "3": 3, "4": 2, "5": 1, "7": 1, "8": 2, "9": 1, "2": 0, "6": 0}
	for id: String in expected:
		var view: MapRoomView = explorer.window.views.get(id)
		check(view != null, "Room %s is drawn" % id)
		if view == null:
			continue
		var group := view.get_node_or_null(RoomMobs.GROUP_NAME) as Node3D
		check((group != null) == (expected[id] > 0), "Room %s has a Mobs node only where the layer names mobs" % id)
		if group == null:
			continue
		check(group.get_child_count() == expected[id] and int(group.get_meta("unplaced", -1)) == 0,
			"Room %s holds %d mobs, all stood: %d, unplaced %s" % [id, expected[id], group.get_child_count(), str(group.get_meta("unplaced", -1))])
		check(check_view(view, "room " + id) == expected[id], "Room %s's mobs are checked" % id)
	var shop: MapRoomView = explorer.window.views.get("1")
	if shop != null and shop.has_node(RoomMobs.GROUP_NAME):
		var anchors: Array[Dictionary] = FigureFloor.anchors(shop, RoomMobs.KEEPER_ROLE, shop)
		var holding: int = 0
		for other: MapRoomView in explorer.window.views.values():
			var other_props := other.get_node_or_null("Props") as Node3D
			if other_props == null:
				continue
			var placed_counters: int = 0
			for prop: Node in other_props.get_children():
				if str(prop.get_meta("kind", "")) in FigureFloor.KEEPER_ANCHORS[RoomMobs.KEEPER_ROLE]:
					placed_counters += 1
			if placed_counters > 0:
				holding += 1
			check(FigureFloor.anchors(other, RoomMobs.KEEPER_ROLE, other).size() == placed_counters, "Room %s: FigureFloor.anchors() finds the %d counter props its Props hold" % [other.id, placed_counters])
		print("  %d drawn rooms hold a counter prop" % holding)
		var keeper := shop.get_node(RoomMobs.GROUP_NAME).get_child(0) as Node3D
		check(str(keeper.get_meta("role", "")) == "keeper" and str(keeper.get_meta("source", "")) == "contents"
			and not str(keeper.get_meta("evidence", "")).is_empty(), "The keeper carries its role, source and evidence")
		if not anchors.is_empty():
			var front: Vector3 = (anchors[0]["front"] as Vector3).normalized()
			var live: Vector3 = RoomSpots.counter_spot(anchors[0], keeper.position)
			check(Vector2(keeper.position.x - live.x, keeper.position.z - live.z).length() < 0.01,
				"The keeper stands at the counter where the live keeper does: %s for %s" % [keeper.position, live])
			check(keeper.basis.z.normalized().dot(front) > 0.9, "and faces the room as the counter does")
	var post: MapRoomView = explorer.window.views.get("4")
	if post != null and post.has_node(RoomMobs.GROUP_NAME):
		for child: Node in post.get_node(RoomMobs.GROUP_NAME).get_children():
			var guard := child as Node3D
			var south: int = Grid.SIDES.find("south")
			var door: Vector3 = post.normals[south] * (Grid.SIZE / 2)
			check(guard.position.distance_to(door) < Grid.SIZE * 0.55, "A guard stands by the way in: %s, the door at %s" % [guard.position, door])
			check(guard.basis.z.normalized().dot(-post.normals[south]) > 0.9, "and faces into the room")
	var stable: MapRoomView = explorer.window.views.get("9")
	if stable != null and stable.has_node(RoomMobs.GROUP_NAME) and stable.get_node(RoomMobs.GROUP_NAME).get_child_count() == 1:
		var horse := stable.get_node(RoomMobs.GROUP_NAME).get_child(0) as Node3D
		check(float(horse.get_meta("length", 0.0)) > float(horse.get_meta("radius", 1.0)) * 2.0, "A horse is longer than it is wide: %s by %s" % [horse.get_meta("length"), horse.get_meta("radius")])
		var turn: float = fposmod(float(horse.get_meta("yaw", 0.3)), PI * 0.5)
		check(turn < 0.01 or turn > PI * 0.5 - 0.01, "and stands along a side of the room, not askew: %.2f" % float(horse.get_meta("yaw", 0.0)))
	check(RoomMobs.footprint(Vector3.ZERO, 0.0, 0.45, 1.2).size() >= 3 and RoomMobs.footprint(Vector3.ZERO, 0.0, 0.5, 0.0).size() == 1, "A long body's footprint is several circles")
	var meadow: MapRoomView = explorer.window.views.get("3")
	if meadow != null and meadow.has_node(RoomMobs.GROUP_NAME):
		var widths: Dictionary[String, float] = {}
		for child: Node in meadow.get_node(RoomMobs.GROUP_NAME).get_children():
			widths[str(child.get_meta("kind", ""))] = float(child.get_meta("radius", 0.0))
		check(float(widths.get("troll", 0.0)) > float(widths.get("wolf", 1.0)), "A troll keeps more floor than a wolf: " + str(widths))
	var holders: int = int(mobs.counters["holders"])
	check(holders >= 8, "Eight holders were made: %d" % holders)
	var bodied: Callable = func() -> int:
		var count: int = 0
		for node: Node in app.get_tree().get_nodes_in_group(RoomMobs.TREE_GROUP):
			if (node as Node3D).is_visible_in_tree():
				for holder: Node in node.get_children():
					count += 1 if holder.get_child_count() == 1 and holder.get_child(0) is EntityView else 0
		return count
	var shown: Callable = func() -> int:
		var count: int = 0
		for node: Node in app.get_tree().get_nodes_in_group(RoomMobs.TREE_GROUP):
			count += node.get_child_count() if (node as Node3D).is_visible_in_tree() else 0
		return count
	check(int(shown.call()) == 11, "The eleven mobs of the rooms drawn are in view: %d" % int(shown.call()))
	await await_frames_until(func() -> bool: return int(bodied.call()) >= int(shown.call()) and mobs.waiting() == 0, 60.0)
	check(int(bodied.call()) == int(shown.call()) and int(shown.call()) > 0, "Every mob in view has its one figure: %d of %d, %d waiting" % [int(bodied.call()), int(shown.call()), mobs.waiting()])
	check(int(mobs.counters["bodies"]) == int(bodied.call()), "As many bodies as figures: %d" % int(mobs.counters["bodies"]))
	check_sizes(mobs)
	check_beside_pick()
	if meadow != null and meadow.has_node(RoomMobs.GROUP_NAME):
		var tallest: Dictionary[String, float] = {}
		for child: Node in meadow.get_node(RoomMobs.GROUP_NAME).get_children():
			if child.get_child_count() == 1:
				tallest[str(child.get_meta("kind", ""))] = (child.get_child(0) as EntityView).figure_height()
		check(float(tallest.get("troll", 0.0)) > 2.0 and float(tallest.get("wolf", 9.0)) < 1.3, "A troll stands tall and a wolf low, by the kind's height: " + str(tallest))
	var told: Array[bool] = [true]
	mobs.yields = func() -> bool: return told[0]
	for frame: int in range(3):
		await process_frame
	check(int(shown.call()) == 0, "While MUME says who is in the room no theoretical mob is shown: %d" % int(shown.call()))
	told[0] = false
	for frame: int in range(3):
		await process_frame
	check(int(shown.call()) == 11, "They are back when it stops: %d" % int(shown.call()))
	explorer.set_theory_mobs(false)
	for frame: int in range(20):
		await process_frame
	explorer.window.settle_now()
	for frame: int in range(4):
		await process_frame
	check(explorer.window.mobs == null and mobs_node_count() == 0, "The switch off takes every mob away: %d left" % mobs_node_count())

	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		app.queue_free()
		await process_frame
		await process_frame
		await check_map(map_path)
	print("room mobs smoke %s (%d checks)" % ["FAILED" if failed else "OK", checks_run])
	end_test(1 if failed else 0)

func check_map(map_path: String) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	for frame: int in range(4):
		await process_frame
	var explorer: MapExplorer = app
	explorer.set_theory_mobs(true)
	explorer.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not explorer.loading, 300.0, "the map load"):
		return
	var mobs: RoomMobs = explorer.window.mobs
	check(mobs != null and not mobs.rooms.is_empty(), "The shipped layer names rooms: %d" % (mobs.rooms.size() if mobs != null else 0))
	if mobs == null:
		return
	var catalogue: MapCatalogue = explorer.catalogue
	var looks: CreatureCatalogue = mobs.looks
	var player_races := ProfileRaces.new()
	var mobs_data: Variant = JsonFile.read(Tool.MOBS_PATH)
	var known_mobs: Dictionary[String, String] = Tool.known_mob_names(TypedRead.dict(TypedRead.dict_of(mobs_data), "mobs"))
	var notables_data: Variant = JsonFile.read("res://data/mobs/notables.json")
	var notable_names: Dictionary[String, bool] = Tool.exact_notable_names(TypedRead.dict(TypedRead.dict_of(notables_data), "notables"))
	var unknown: int = 0
	var broken: int = 0
	var players: int = 0
	var total: int = 0
	for key: String in mobs.rooms:
		var room: String = catalogue.room_table.by_server(key.trim_prefix("mume:")) if key.begins_with("mume:") else catalogue.room_of_key(key)
		if room.is_empty() or OverlayKeys.stable_key(catalogue, room) != key:
			unknown += 1
		var count: int = 0
		for entry: Variant in mobs.rooms[key]:
			var record: Dictionary = entry
			var n: int = int(record.get("n", 0))
			count += n
			var kind: String = str(record.get("kind", ""))
			var entry_name: String = str(record.get("name", ""))
			if Tool.is_player_name(entry_name, looks, player_races) and not Tool.is_known_named(entry_name, known_mobs, notable_names):
				players += 1
			if entry_name.is_empty() or n < 1 or n > Tool.ENTRY_MOST or not str(record.get("role", "")) in RoomMobs.ROLE_ORDER \
					or not str(record.get("source", "")) in ["contents", "line", "seen", "mark", "reading", "flag", "loadflag", "name", "people"] \
					or (not kind.is_empty() and not looks.archetypes.has(kind)) \
					or (str(record.get("evidence", "")).is_empty() and str(record.get("line", "")).is_empty()):
				broken += 1
		if count < 1 or count > Tool.ROOM_MOST:
			broken += 1
		total += count
	check(unknown == 0, "Every room the layer names is a room of the map: %d are not" % unknown)
	check(broken == 0, "Every entry has a name, a count within the caps, a role, a source and its evidence: %d do not" % broken)
	check(players == 0, "No entry is a player character absent from mobs.json and notables.json: %d are" % players)
	print("room mobs: the layer has %d rooms, %d mobs" % [mobs.rooms.size(), total])
	var places: Array[String] = []
	for wanted: Array in [["Bree", "The Prancing Pony"], ["Bree", ""], ["Moria", ""], ["the Shire", ""], ["Fangorn", ""], ["Rivendell", ""]]:
		for id: String in catalogue.room_table.ids():
			if catalogue.field(id, "area") == str(wanted[0]) and (str(wanted[1]).is_empty() or catalogue.room_table.name_of(id) == str(wanted[1])) \
					and not mobs.entries_of(catalogue, id).is_empty() and not id in places:
				places.append(id)
				break
	check(places.size() >= 4, "Places with mobs are found on the map: " + str(places))
	var checked: int = 0
	var rooms_with: int = 0
	for id: String in places:
		explorer.navigator.confirm_room(id, true)
		for frame: int in range(10):
			await process_frame
		explorer.window.settle_now()
		mobs.settle()
		for frame: int in range(4):
			await process_frame
		var here: int = 0
		for room: String in explorer.window.views:
			var view: MapRoomView = explorer.window.views[room]
			var group := view.get_node_or_null(RoomMobs.GROUP_NAME) as Node3D
			var layer_count: int = 0
			for entry: Variant in mobs.entries_of(catalogue, room):
				layer_count += int((entry as Dictionary).get("n", 1))
			if group == null:
				check(layer_count == 0, "Room %s, which the layer gives %d mobs, has its Mobs node" % [room, layer_count])
				continue
			check(group.get_child_count() + int(group.get_meta("unplaced", 0)) == layer_count,
				"Room %s holds what the layer gives it: %d stood and %d not, of %d" % [room, group.get_child_count(), int(group.get_meta("unplaced", 0)), layer_count])
			here += check_view(view, "room %s (%s)" % [room, catalogue.room_table.name_of(room)])
			rooms_with += 1
		check(explorer.window.views.has(id) and explorer.window.views[id].has_node(RoomMobs.GROUP_NAME), "The place %s itself has its mobs" % id)
		print("room mobs: round %s (%s, %s): %d mobs checked in %d rooms drawn" % [id, catalogue.room_table.name_of(id),
			catalogue.field(id, "area"), here, explorer.window.views.size()])
		checked += here
	check(checked > 0, "Mobs were placed and checked in the windows: %d in %d rooms" % [checked, rooms_with])
	print("room mobs: %d mobs checked in %d rooms; counters %s" % [checked, rooms_with, str(mobs.counters)])
	check(int(mobs.counters["holders"]) > 0 and float(mobs.counters["unplaced"]) <= float(mobs.counters["holders"]) * 0.1,
		"Nine in ten of the layer's mobs find a spot: %s" % str(mobs.counters))
