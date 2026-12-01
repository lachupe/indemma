# tier: map
extends "res://tests/test_support.gd"

# The HUD's player frame shows the catalogue picture of the profile's chosen avatar when a stored profile is played
# offline (the user, 2026-10-17: only the race silhouette showed, also offline). The world scene with no map, a link
# that is never open, a profile store in memory.
#
#   ./run.sh --headless --script tests/offline_avatar_smoke.gd

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const Catalogue = preload("res://src/runtime/profile/avatar_catalogue.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	link.attached = false
	link.driving = false
	link.open_state = ""
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	app.profiles = ProfileStoreScript.new("user://offline_avatar_smoke_nowhere", false)
	var identity := {"name": "Avatar", "side": "free", "race": "dwarf", "subrace": "firebeard", "sex": "male", "class": "warrior"}
	var pick: Dictionary = Catalogue.new().choices(identity)[0]
	identity["avatar_id"] = str(pick["id"])
	var made: Dictionary = app.profiles.create(identity)
	check(str(made.get("avatar_id", "")) == str(pick["id"]), "the store keeps the chosen avatar: %s" % made.get("avatar_id", ""))
	var start: StartController = app.start_controller
	start.open_start()
	await settle()
	start.screen.offline_button.pressed.emit()
	await settle()
	start.play_profile_offline("avatar")
	await settle(5)
	check(not app.profile.is_empty() and str(app.profile.get("avatar_id", "")) == str(pick["id"]), "the played profile carries the avatar")
	var portrait: Control = app.hud.frame.portrait
	check(portrait.avatar_id == str(pick["id"]), "the player frame's portrait holds the chosen avatar: '%s'" % portrait.avatar_id)
	check(portrait._image.visible and portrait._image.texture != null and portrait._image.size.x > 0.0,
		"the catalogue picture is shown (visible %s, size %s)" % [portrait._image.visible, portrait._image.size])
	check(portrait.texture == portrait.catalogue.texture(str(pick["id"])), "the frame's texture is the catalogue's picture, not the race silhouette")
	# Re-applying the appearance (a profile edit, a rebody) keeps the picture.
	app.profiles_controller.apply_appearance(false)
	await settle()
	check(portrait.avatar_id == str(pick["id"]) and portrait._image.visible, "apply_appearance keeps the picture")
	# The whole way a player takes: a profile without a picture, Edit, a click on a picture, Save.
	var plain: Dictionary = app.profiles.create({"name": "Plain", "side": "free", "race": "dwarf", "subrace": "firebeard", "sex": "male", "class": "warrior"})
	app.profiles_controller.apply_profile(plain)
	await settle()
	check(portrait.avatar_id == str(pick["id"]), "a profile with no choice gets the catalogue's first match (the user, 2026-10-17)")
	app.profiles_controller.open_profiles()
	await settle()
	var screen: ProfileScreen = app.profile_screen
	screen.list.select(screen._slugs.find("plain"))
	screen.edit_selected()
	await settle()
	var button: Button = screen.avatar_picker._buttons[0]
	button.pressed.emit()
	var wanted: String = screen.avatar_picker.selected_id
	check(not wanted.is_empty(), "a click on a picture selects it: %s" % wanted)
	screen.create_profile()
	await settle(5)
	check(str(app.profiles.load_profile("plain").get("avatar_id", "")) == wanted, "Save writes the picture into the stored profile")
	check(str(app.profile.get("avatar_id", "")) == wanted and portrait.avatar_id == wanted and portrait._image.visible,
		"the player frame shows the picture at once after Save: '%s'" % portrait.avatar_id)
	print("offline_avatar_smoke: ", "FAILED" if failed else "ok")
	end_test(1 if failed else 0)
