# tier: fast
extends "res://tests/test_support.gd"

# FIX.183, synthetic: the world scene with no map, a link that says it is attached and driving, and a profile store in
# memory holding Idwar's profile (the user's: a man warrior with a chosen portrait) beside another. Logged in straight
# into the game -- MMapper already playing, so MUME's account menu and the client's character select never come --
# nobody chose a profile, and the player's frame kept the empty silhouette. Now:
#
#   - under --no-profile, MUME naming the character plays nothing;
#   - otherwise MUME naming Idwar (Char.Name, then Char.StatusVars, as MMapper sends them once MUME is there) plays
#     Idwar's profile, and the player's frame draws its chosen portrait;
#   - a character no profile plays leaves the run as it is.
#
#   ./run.sh --headless --script tests/connected_profile_smoke.gd

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const AVATAR: String = "man--cleric--male--02"

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func connect_as(character: String) -> void:
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true, "game": "playing"})
	link.package_received.emit("Char.Name", {"name": character, "fullname": character + " the Brave"})
	link.package_received.emit("Char.StatusVars", {"name": character, "race": "Man", "subrace": "Eriadorian", "level": 2})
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
	var idwar: Dictionary = app.profiles.create({"name": "Idwar", "character": "Idwar", "race": "man", "subrace": "eriadorian",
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
	check(app.profile.is_empty(), "a character no profile plays leaves the run playing none")

	await connect_as("Idwar")
	check(str(app.profile.get("slug", "")) == str(idwar.get("slug", "")),
		"logged in straight into the game as Idwar, Idwar's profile is played: '%s'" % str(app.profile.get("slug", "")))
	check(portrait.avatar_id == AVATAR and portrait.texture != null and portrait._image.visible,
		"the player's frame draws Idwar's chosen portrait: '%s'" % portrait.avatar_id)
	check(portrait._image.size.x > 0.0, "the portrait has room to be drawn: %s" % str(portrait._image.size))

	# Another name while Idwar is played switches nothing (the doubt stays a line in the Info tab, as before).
	await connect_as("Ennor")
	check(str(app.profile.get("slug", "")) == str(idwar.get("slug", "")) and portrait.avatar_id == AVATAR,
		"a profile already played is not replaced by another name the game says")
	link.session_state_changed.emit({"upstream": "disconnected", "role": "driving", "echo": true})
	await settle(2)
	end_test(1 if failed else 0)
