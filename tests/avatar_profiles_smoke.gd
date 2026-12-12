# tier: fast
extends "res://tests/test_support.gd"

const Catalogue = preload("res://src/runtime/profile/avatar_catalogue.gd")
const Portrait = preload("res://src/runtime/hud/avatar_portrait.gd")
const Picker = preload("res://src/runtime/hud/avatar_picker.gd")
const Store = preload("res://src/runtime/profile/profile_store.gd")
const Screen = preload("res://src/runtime/hud/profile_screen.gd")
const Races = preload("res://src/runtime/profile/profile_races.gd")
var failed: bool = false

func run() -> void:
	var catalogue := Catalogue.new()
	check(not catalogue.entries.is_empty(), "catalogue lists the delivered portraits")
	var identity := {"race": "elf", "sex": "male", "class": "healer", "subrace": "sinda"}
	var choices: Array[Dictionary] = catalogue.choices(identity)
	check(not choices.is_empty() and choices[0]["class"] == "cleric", "healers prefer cleric portraits")
	check(choices[0]["subrace"] == "sindarin", "Sinda prefers Sindarin artwork")
	var zaugurz: Array[Dictionary] = catalogue.choices({"race": "orc", "subrace": "zaugurz", "sex": "male"})
	check(not zaugurz.is_empty() and zaugurz.all(func(item: Dictionary) -> bool: return item["race"] == "zaugurz"), "Zaugurz selects its delivered subrace artwork instead of generic orcs")
	var linked: Array = catalogue.entries.filter(func(item: Dictionary) -> bool: return not str(item.get("body", "")).is_empty())
	for item: Dictionary in linked:
		check(catalogue.for_body(str(item["body"]), {"race": item["race"], "subrace": item.get("subrace", ""), "sex": item["sex"]}) == str(item["id"]), "%s is the portrait of its body (the shared bear: by sex)" % item["id"])
	check(catalogue.for_body("res://no/such/body.glb").is_empty() and catalogue.for_body("").is_empty(), "a body without a portrait has none")
	var id: String = str(choices[0]["id"])
	var portrait := Portrait.new()
	root.add_child(portrait)
	portrait.size = Vector2(100, 140)
	identity["avatar_id"] = id
	portrait.set_profile(identity)
	check(portrait.avatar_id == id and portrait.texture != null, "saved portrait loads into independent control")
	check(portrait._image.size == Vector2(100, 100) and portrait._image.position == Vector2(0, 20), "complete square image fits circular portrait without stretching or zoom cropping")
	portrait.set_profile({"race": "dwarf", "sex": "female", "avatar_id": id})
	check(portrait.avatar_id != id and (portrait.avatar_id.is_empty() or portrait.catalogue.compatible(portrait.catalogue.entry(portrait.avatar_id), {"race": "dwarf", "sex": "female"})), "incompatible saved portrait is not shown; the catalogue's match for the identity or the silhouette stands in (the user, 2026-10-17)")
	portrait.set_profile({"race": "elf", "sex": "female", "avatar_id": "missing"})
	check(portrait.avatar_id != "missing" and portrait.texture != null, "missing portrait falls back safely")
	var picker := Picker.new()
	root.add_child(picker)
	picker.configure(identity, id)
	check(picker.selected_id == id, "picker restores selected portrait")
	await process_frame
	var thumbnail: Control = picker._buttons[0].get_child(0)
	check(thumbnail._image.size == Vector2(76, 76), "picker thumbnails receive a visible image rectangle when entering the tree")
	picker.configure({"race": "elf", "sex": "female"}, id)
	check(picker.selected_id == picker.card_ids()[0] and catalogue.compatible(catalogue.entry(picker.selected_id), {"race": "elf", "sex": "female"}),
		"changing sex selects that sex's first portrait")
	picker.configure(identity)
	check(not picker.selected_id.is_empty() and picker.selected_id == picker.card_ids()[0], "with no saved portrait the first one is selected")
	var at: String = "user://avatar-profile-smoke-%d" % OS.get_process_id()
	var store := Store.new(at)
	var profile: Dictionary = store.create({"name": "Avatartest", "race": "elf", "sex": "male", "class": "healer", "avatar_id": id})
	check(not profile.is_empty(), "profile creation saves selected portrait")
	profile["prefs"] = {"first_person": true, "other_setting": "keep"}
	profile["xp_floors"] = {"10": 12345}
	profile["future_field"] = ["keep", 7]
	store.save_profile(profile)
	var saved: Dictionary = store.update_identity(str(profile["slug"]), {"avatar_id": "", "class": "mage", "prefs": {}, "name": "Overwrite"})
	check(saved["name"] == "Avatartest" and saved["future_field"] == ["keep", 7] and saved["prefs"]["first_person"], "editing preserves stable name, preferences and unknown data")
	check(saved["xp_floors"] == {"10": 12345}, "editing preserves XP data")
	var reopened := Store.new(at)
	var loaded: Dictionary = reopened.load_profile(str(profile["slug"]))
	check(loaded["class"] == "mage" and loaded["avatar_id"] == "", "edits survive reopening the store")
	var fixed: Dictionary = store.update_identity(str(profile["slug"]), {"race": "orc", "sex": "female", "side": "shadow", "subrace": "x"})
	check(fixed["race"] == "elf" and fixed["sex"] == "male" and str(fixed.get("side", "")) == str(profile.get("side", "")),
		"an edit never changes race, sex or side (they stay as the profile was made)")
	var renamed: Dictionary = store.update_identity(str(profile["slug"]), {"name": "Othername", "character": "Othername"})
	check(renamed["name"] == profile["name"] and not renamed.has("character"), "an edit never changes the name: one name, the character's in MUME")
	var frame := UnitFrame.new()
	frame.set_profile("elf", "Avatartest", "male", "healer", identity)
	check(frame.portrait.avatar_id == id, "unit frame receives explicit saved portrait through small integration hook")
	frame.free()
	var screen := Screen.new()
	root.add_child(screen)
	var memory_store := Store.new(test_path("avatar-screen-unused"), false)
	var editable: Dictionary = memory_store.create({"name": "Editme", "race": "elf", "side": "free", "subrace": "sinda", "sex": "male", "class": "healer", "avatar_id": id})
	screen.bind(memory_store, Races.new())
	screen.show_picker()
	screen.edit_selected()
	check(screen.editing_slug == editable["slug"] and screen.create_button.text == "Save profile" and not screen.name_field.editable, "profile picker offers editing through existing identity form")
	check(screen.avatar_picker.selected_id == id, "edit form restores persisted avatar")
	check(screen.identity_line.visible and not screen.race.visible and not screen.sex.visible
		and not screen.side.visible, "editing shows race, sex and side as words, not pickers")
	check(screen.identity_line.text.contains("Male"), "the fixed identity line names the sex: %s" % screen.identity_line.text)
	screen.back()
	check(memory_store.load_profile(str(editable["slug"]))["avatar_id"] == id, "cancelled edit does not save changes")
	screen.edit_selected()
	screen.visible = true
	screen.avatar_picker.browse(1)
	var browsed: String = screen.avatar_picker.selected_id
	var edits: Array[Dictionary] = []
	var switches: Array[Dictionary] = []
	screen.edited.connect(func(value: Dictionary) -> void: edits.append(value))
	screen.chosen.connect(func(value: Dictionary) -> void: switches.append(value))
	screen.create_profile()
	check(edits.size() == 1 and switches.is_empty(), "Save emits an edit rather than switching the played profile")
	var changed: Dictionary = memory_store.load_profile(str(editable["slug"]))
	check(not screen.name_field.editable and changed["name"] == editable["name"] and changed["avatar_id"] == browsed and browsed != id
		and changed["model"] == str(catalogue.entry(browsed).get("body", "")), "the edit form keeps the name and saves the portrait browsed to, with its body")
	body_portraits(linked)
	screen.queue_free()
	picker.queue_free()
	portrait.queue_free()
	await process_frame
	remove_tree(at)
	end_test(1 if failed else 0)

func body_portraits(linked: Array) -> void:
	var screen := Screen.new()
	root.add_child(screen)
	screen.bind(Store.new(test_path("avatar-body-unused"), false), Races.new())
	check(not Catalogue.CLASS_FILTERS and not screen.avatar_picker._filter.visible, "the portrait class filter is hidden")
	var offered: int = 0
	var strays: Array[String] = []
	for entry: Dictionary in screen.races.races:
		var race: String = str(entry.get("id", ""))
		var subraces: Array[String] = [""]
		for sub: Dictionary in screen.races.subraces(race):
			subraces.append(str(sub.get("id", "")))
		for sex: String in ["male", "female"]:
			for sub: String in subraces:
				screen.show_creation()
				if not (screen.pick("side", str(entry.get("side", ""))) and screen.pick("race", race) and screen.pick("sex", sex)):
					continue
				if not sub.is_empty() and not screen.pick("subrace", sub):
					continue
				var picker: Picker = screen.avatar_picker
				var cards: int = picker.card_ids().size()
				for step: int in cards:
					if step > 0:
						picker.browse(1)
					var shown: Dictionary = picker.catalogue.entry(picker.shown_id())
					if picker.selected_id != str(shown.get("id", "")):
						strays.append("%s %s %s: browsing did not select %s" % [race, sub, sex, shown.get("id", "")])
					var body: String = screen.chosen_body()
					offered += 1
					if body != str(shown.get("body", "")) or not ResourceLoader.exists(body) or not picker.catalogue.compatible(shown, screen.values()) \
							or screen.values()["model"] != body:
						strays.append("%s %s %s: %s" % [race, sub, sex, body.get_file()])
	check(offered >= linked.size(), "every portrait of every race, subrace and sex was browsed (%d)" % offered)
	check(strays.is_empty(), "browsing the portraits selects each one and the body drawn from it, an installed body of that race: %s" % [strays.slice(0, 8)])
	screen.show_creation()
	var first: String = screen.avatar_picker.selected_id
	screen.avatar_picker.browse(1)
	screen.show_creation()
	check(not first.is_empty() and screen.avatar_picker.selected_id == first and screen.values()["avatar_id"] == first,
		"a new profile opens on the first portrait, selected, whatever the last one browsed")
	var before: String = screen.chosen_body()
	var portrait_before: String = screen.avatar_picker.selected_id
	screen.pick("class", "mage")
	check(screen.chosen_body() == before and screen.avatar_picker.selected_id == portrait_before, "a class change keeps the body and portrait")
	screen.queue_free()

static func remove_tree(path: String) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	for child: String in directory.get_directories():
		remove_tree(path.path_join(child))
	for file: String in directory.get_files():
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
