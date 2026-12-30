# tier: fast
extends "res://tests/test_support.gd"

#   ./run.sh --headless --script tests/connected_profile_smoke.gd

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const AVATAR: String = "man--cleric--male--02"
const ROOMS: int = 7
const NAME: String = "name"
const ROOM: String = "room"
const POSITION: String = "position"
const FRAME: String = "frame"

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func connect_as(character: String, sex: String = "") -> void:
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true, "game": "playing"})
	link.package_received.emit("Char.Name", {"name": character, "fullname": character + " the Brave"})
	var status: Dictionary = {"name": character, "race": "Man", "subrace": "Eriadorian", "level": 2}
	if not sex.is_empty():
		status["sex"] = sex
	link.package_received.emit("Char.StatusVars", status)
	await settle(4)

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	app.profiles = ProfileStoreScript.new(test_path("connected-profile"), false)
	var idwar: Dictionary = app.profiles.create({"name": "Idwar", "race": "man", "subrace": "eriadorian",
		"side": "free", "sex": "male", "class": "warrior", "avatar_id": AVATAR})
	var ennor: Dictionary = app.profiles.create({"name": "Ennor", "race": "numenorean", "side": "free", "sex": "male",
		"class": "mage", "avatar_id": "numenorean--mage--male--02"})
	check(not idwar.is_empty() and not ennor.is_empty(), "the store holds Idwar's and Ennor's profiles")
	check(app.profile.is_empty(), "the run starts playing no profile")
	var portrait: Variant = app.hud.frame.portrait
	check(portrait.avatar_id.is_empty(), "with no profile the player's frame shows the silhouette")

	app.profiles_controller._no_profile = true
	await connect_as("Idwar")
	check(app.profile.is_empty() and portrait.avatar_id.is_empty(), "under --no-profile the character MUME names plays no profile")
	app.profiles_controller._no_profile = false

	await connect_as("Gimli")
	var gimli: Dictionary = app.profiles.find_character("Gimli")
	check(str(app.profile.get("name", "")) == "Gimli" and str(gimli.get("race", "")) == "man" and str(gimli.get("side", "")) == "free",
		"a character no profile plays gets one from what MUME says, and it is played: %s" % str(gimli))

	await connect_as("Eowyn", "Female")
	var eowyn: Dictionary = app.profiles.find_character("Eowyn")
	check(str(eowyn.get("sex", "")) == "female", "a profile made from MUME's data takes the sex MUME says: %s" % str(eowyn.get("sex", "")))
	await connect_as("Gimli", "female")
	check(str(app.profiles.find_character("Gimli").get("sex", "")) == "female", "a stored profile takes the sex MUME says for its character")
	await connect_as("Gimli")
	check(str(app.profiles.find_character("Gimli").get("sex", "")) == "female", "where MUME says none, the profile's sex stays")

	await connect_as("Idwar")
	check(str(app.profile.get("slug", "")) == str(idwar.get("slug", "")),
		"logged in straight into the game as Idwar, Idwar's profile is played: '%s'" % str(app.profile.get("slug", "")))
	check(portrait.avatar_id == AVATAR and portrait.texture != null and portrait._image.visible,
		"the player's frame draws Idwar's chosen portrait: '%s'" % portrait.avatar_id)
	check(portrait._image.size.x > 0.0, "the portrait has room to be drawn: %s" % str(portrait._image.size))

	await connect_as("Ennor")
	check(str(app.profile.get("slug", "")) == str(ennor.get("slug", "")),
		"another character named in the game plays its own profile: '%s'" % str(app.profile.get("slug", "")))
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true, "game": "menu"})
	await settle(2)
	app.profiles_controller.apply_profile(app.profiles.load_profile(str(idwar.get("slug", ""))))
	await settle(2)
	check(str(app.profile.get("slug", "")) == str(idwar.get("slug", "")),
		"at the account menu the name of the character before switches nothing")
	link.session_state_changed.emit({"upstream": "disconnected", "role": "driving", "echo": true})
	await settle(2)
	await first_room_checks()
	end_test(1 if failed else 0)

func row_of_rooms(overlay: MapOverlay) -> MapCatalogue:
	var rooms := MapCatalogue.new()
	for number: int in range(1, ROOMS + 1):
		rooms.index_room({"room_id": str(number), "server_id": str(100 + number), "name": "Room " + str(number),
			"description": "A plain chamber numbered " + str(number) + ".", "map_position_enu": [number * 3, 0, 0],
			"fields": {"terrain": ["CAVERN"]}, "exits": {}})
	check_eq(BakedFixture.layout(rooms, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(rooms, overlay), "", "the made-up map's edges are baked")
	return rooms

func game(state: String) -> void:
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true, "game": state})

func logs_in(number: int, order: Array[String], who: String = "Explorer", untouched: String = "") -> void:
	var before: int = app.knowledge.room_count()
	game("playing")
	for step: String in order:
		match step:
			NAME:
				unchanged(untouched, before)
				link.package_received.emit("Char.Name", {"name": who, "fullname": who + " the Brave"})
				unchanged(untouched, before)
			ROOM:
				link.package_received.emit("Room.Info", {"id": 100 + number, "exits": {}})
			POSITION:
				link.position_changed.emit({"serverId": 100 + number})
			FRAME:
				await settle(4)
	await settle(4)

func unchanged(slug: String, rooms: int) -> void:
	if str(app.profile.get("slug", "")) == slug:
		check(app.knowledge.room_count() == rooms, "a character not yet named gives %s no room: %d rooms, %d before" % [slug, app.knowledge.room_count(), rooms])

func other_is_played(other: Dictionary) -> void:
	game("menu")
	await settle(2)
	app.profiles_controller.apply_profile(app.profiles.load_profile(str(other["slug"])))
	await settle(2)

func first_room_checks() -> void:
	var overlay := MapOverlay.new()
	var map: MapCatalogue = row_of_rooms(overlay)
	var other: Dictionary = app.profiles.create({"name": "Other", "race": "man", "mode": "explorer"})
	var explorer: Dictionary = app.profiles.create({"name": "Explorer", "race": "man", "mode": "explorer"})
	check(not other.is_empty() and not explorer.is_empty(), "the store holds both profiles")
	app.profiles_controller.apply_profile(other)
	app.startup_watch.finish_load(StartupWatch.load_result(map, overlay, "synthetic.xml", ""))
	await settle(4)

	var orders: Dictionary[String, Array] = {
		"name, Room.Info, position in one frame": [NAME, ROOM, POSITION],
		"Room.Info, position, name": [ROOM, POSITION, FRAME, NAME],
		"Room.Info, name, position a frame later": [ROOM, NAME, FRAME, POSITION],
		"position, name, Room.Info in one frame": [POSITION, NAME, ROOM],
		"position, Room.Info, name": [POSITION, ROOM, FRAME, NAME],
		"name, Room.Info, position a frame apart": [NAME, FRAME, ROOM, FRAME, POSITION],
	}
	var number: int = 0
	for said: String in orders:
		number += 1
		await other_is_played(other)
		check(app.knowledge.room_count() == 0, "%s: the other character was given no room" % said)
		var order: Array[String] = []
		order.assign(orders[said])
		await logs_in(number, order)
		check(str(app.profile.get("slug", "")) == str(explorer["slug"]), "%s: the character's own profile is played" % said)
		check(app.knowledge.room_count() == 1 and map.mapped(str(number)),
			"%s: the room logged into is discovered with no look: %d rooms" % [said, app.knowledge.room_count()])
		check(app.hud.info.title.text == "Room " + str(number), "%s: the room panel names it: %s" % [said, app.hud.info.title.text])

	await change_of_character_checks(map, orders)

	await other_is_played(other)
	await logs_in(number, [NAME, ROOM, POSITION])
	app.profiles_controller.apply_profile(app.profiles.load_profile(str(explorer["slug"])))
	await settle(4)
	check(app.knowledge.room_count() == 1, "the same profile taken up again has the room the character stands in")
	app.profiles_controller.apply_profile(app.profiles.load_profile(str(other["slug"])))
	await settle(4)
	check(str(app.profile.get("slug", "")) == str(explorer["slug"]) and app.knowledge.room_count() == 1,
		"another profile taken up in the game gives way to the character's own, with its room")
	link.package_received.emit("Char.Name", {"name": "Stranger", "fullname": "Stranger the Brave"})
	await settle(4)
	app.profiles_controller.apply_profile(app.profiles.load_profile(str(other["slug"])))
	await settle(4)
	check(str(app.profile.get("slug", "")) == str(other["slug"]), "a character no profile plays leaves the chosen one in play")
	check(app.knowledge.room_count() == 0, "another character's profile is given no room: %d" % app.knowledge.room_count())

func made(character: String) -> Dictionary:
	return app.profiles.create({"name": character, "race": "man", "mode": "explorer"})

func leaves(how: String) -> void:
	if how == "disconnected":
		link.session_state_changed.emit({"upstream": "disconnected", "role": "driving", "echo": true})
	else:
		game(how)
	await settle(2)

func change_of_character_checks(map: MapCatalogue, orders: Dictionary[String, Array]) -> void:
	var run_number: int = 0
	for how: String in ["menu", "disconnected"]:
		for chosen: bool in [false, true]:
			for said: String in orders:
				run_number += 1
				var tail: String = char("a".unicode_at(0) + run_number / 26) + char("a".unicode_at(0) + run_number % 26)
				var leaver: Dictionary = made("Leaver" + tail)
				var comer: Dictionary = made("Comer" + tail)
				var what: String = "%s after %s, %s" % [said, how, "the profile chosen first" if chosen else "the other profile still up"]
				var order: Array[String] = []
				order.assign(orders[said])
				await leaves("menu")
				app.profiles_controller.apply_profile(app.profiles.load_profile(str(leaver["slug"])))
				await settle(2)
				await logs_in(1, [NAME, ROOM, POSITION], str(leaver["name"]))
				check(app.knowledge.room_count() == 1, "%s: the first character's room is counted: %d" % [what, app.knowledge.room_count()])
				await leaves(how)
				if chosen:
					app.profiles_controller.apply_profile(app.profiles.load_profile(str(comer["slug"])))
					await settle(2)
				await logs_in(2, order, str(comer["name"]), str(leaver["slug"]))
				check(str(app.profile.get("slug", "")) == str(comer["slug"]), "%s: the new character's profile is played" % what)
				check(app.knowledge.room_count() == 1 and map.mapped("2"),
					"%s: the new character's first room is counted with no look: %d rooms" % [what, app.knowledge.room_count()])

	for said: String in orders:
		var order: Array[String] = []
		order.assign(orders[said])
		var back: Dictionary = made("Again" + char("a".unicode_at(0) + orders.keys().find(said)))
		await leaves("menu")
		app.profiles_controller.apply_profile(app.profiles.load_profile(str(back["slug"])))
		await settle(2)
		await logs_in(1, [NAME, ROOM, POSITION], str(back["name"]))
		await leaves("menu")
		await logs_in(3, order, str(back["name"]))
		check(app.knowledge.room_count() == 2 and map.mapped("3"),
			"%s: the same character back in the game is given the room: %d rooms" % [said, app.knowledge.room_count()])
