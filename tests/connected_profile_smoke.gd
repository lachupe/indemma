# tier: fast
extends "res://tests/test_support.gd"

#   ./run.sh --headless --script tests/connected_profile_smoke.gd

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const AVATAR: String = "man--cleric--male--02"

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
	end_test(1 if failed else 0)
