# tier: fast
extends "res://tests/test_support.gd"

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var store := ProfileStoreScript.new(test_path("offline_kind_profiles"), false)
	var idwar: Dictionary = store.create({"name": "Idwar", "race": "elf", "class": "warrior"})
	check(store.create({"name": ""}).is_empty(), "a MUME profile needs a name")
	var nameless: Dictionary = store.create_offline({"race": "elf", "class": "mage"})
	var twin: Dictionary = store.create_offline({"name": "idwar", "race": "elf", "class": "warrior"})
	var second_nameless: Dictionary = store.create_offline({})
	check(not nameless.is_empty() and not twin.is_empty() and not second_nameless.is_empty(), "offline characters are made, nameless or named: %s" % store.error)
	check(store.create_offline({"name": "Idwar"}).is_empty(), "two offline characters may not share a name")
	check(ProfileStoreScript.label_of(nameless) == ProfileStoreScript.NAMELESS and str(nameless.get("name", "x")).is_empty(), "nameless keeps no name and shows Nameless")
	var mume: PackedStringArray = []
	for entry: Dictionary in store.list():
		mume.append(str(entry.get("slug", "")))
	var offline: PackedStringArray = []
	for entry: Dictionary in store.list_offline():
		offline.append(str(entry.get("slug", "")))
	check(mume == PackedStringArray(["idwar"]), "the MUME list holds MUME profiles only: %s" % [mume])
	check(offline.size() == 3, "the offline list holds the offline characters: %s" % [offline])
	for slug: String in offline:
		check(slug not in mume and ProfileStoreScript.offline_only(store.row(slug)), "%s is offline-only and never a MUME row" % slug)
	check(not ProfileStoreScript.offline_only(idwar), "a MUME profile is not offline-only")
	check(str(store.find_character("Idwar").get("slug", "")) == "idwar", "a MUME login finds the MUME profile, never the offline twin")
	check(ProfileStoreScript.plays_of(twin) != ProfileStoreScript.plays_of(idwar), "the offline twin's config and slots key is its own: %s" % ProfileStoreScript.plays_of(twin))
	check(ConfigTree.valid(ProfileStoreScript.plays_of(nameless)), "a nameless character still has a config file name")
	store.touch(nameless)
	check(store.last_slug() == "idwar" and store.last_slug(true) == str(nameless.get("slug", "")), "the last played is kept per kind")
	check(not store.name_problem("Idwar").is_empty() and store.offline_name_problem("Idwar").contains("offline"), "names are checked within their own kind")
	end_test(0)
