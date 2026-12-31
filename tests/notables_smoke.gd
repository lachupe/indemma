# tier: map
extends "res://tests/test_support.gd"

# MUME's named NPCs and the keepers of its shops, guilds and inns (src/runtime/features/notable_mobs.gd,
# data/mobs/notables.json, docs/current/assets-and-models.md, "Notables").
#
# Sample MUME names resolve to the notable they are -- body, tint, height, accessories, title --
# whatever their article, accents, hyphens or titles, and a player who shares a notable's name is
# still a player. The keepers' words are recognised as roles. A shop's, a guild's and an inn's
# flags give the room panel its words and the room its derived props, each with its evidence, and
# a guild's banner is dyed its guild's colour. A keeper in a flagged room stands in front of the
# player whichever way they face, and a hand's spot still wins. Ordinary creatures are drawn as
# before. The map's MOB infomarks are filed under the rooms they name.
#
#   ./run.sh --headless --script tests/notables_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const NotableMobs = preload("res://src/runtime/features/notable_mobs.gd")

var app: Node3D
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func npc(name: String, desc: String = "") -> Dictionary:
	var mob: Dictionary = {"name": name, "type": "npc", "position": "standing"}
	if not desc.is_empty():
		mob["desc"] = desc
	return mob

func run() -> void:
	table_checks()
	role_checks()
	spot_checks()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await settle()
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	if app.catalogue == null:
		check(false, "the map loads")
		end_test(1)
		return
	await settle()
	service_checks()
	prop_checks()
	await keeper_checks()
	mark_checks()
	if failed:
		end_test(1)
		return
	print("Notables smoke OK")
	end_test(0)

# -- The table and matching ----------------------------------------------------------------------

func table_checks() -> void:
	var notables := NotableMobs.new()
	check(notables.load_table(), "the notable table loads: " + notables.error)
	check(notables.notables.size() >= 60, "the table holds the named NPCs and keepers: %d" % notables.notables.size())
	for key: String in notables.notables:
		var entry: Dictionary = notables.notables[key]
		check(not str(entry.get("evidence", "")).is_empty(), "%s says why it is in the table" % key)
		for path: Variant in entry.get("models", []):
			check(str(path).begins_with("res://"), "%s names its model by a res:// path" % key)
		var title: String = str(entry.get("title", ""))
		check(title.length() <= RoomChars.TITLE_LIMIT, "%s has a short title: %s" % [key, title])

	var gandalf: Dictionary = notables.look_of(notables.match_key(npc("Gandalf the Grey")))
	check(gandalf.get("notable") == "gandalf", "Gandalf the Grey is Gandalf")
	check(str(gandalf.get("model", "")).get_file().contains("Wizard"), "Gandalf is a wizard: " + str(gandalf.get("model", "")))
	check(gandalf.get("body_tint") is Color and (gandalf["body_tint"] as Color).s < 0.1, "in grey")
	check(gandalf.get("title") == "Gandalf" and str(gandalf.get("archetype", "")) == "man", "titled Gandalf, a man underneath")
	var staffed: bool = false
	for piece: Dictionary in gandalf.get("accessories", []):
		staffed = staffed or (piece.get("kind") == "staff" and piece.get("tint") is Color)
	check(staffed, "with a staff whose colour is a Color")
	check(notables.match_key({"name": "Gandalf", "type": "ally"}).is_empty(), "a player called Gandalf is a player")
	check(notables.match_key({"name": "*Gandalf*"}).is_empty(), "and so is one known only by the asterisks")

	# The super mobs' looks the user adopted from the demo studio (data/demo/smob_proposals.json, 2026-09-30).
	var proposals: Node = NotableMobs.new()
	check(proposals.load_table("res://data/demo/smob_proposals.json"), "the demo's proposals load: " + proposals.error)
	for key: String in proposals.notables:
		check(notables.notables.has(key), "the adopted super mob %s is in notables.json" % key)
		check(notables.look_of(key).get("model") == proposals.look_of(key).get("model"), "%s wears its proposed body" % key)
	proposals.free()
	var broghha: Dictionary = notables.look_of(notables.match_key(npc("Broghha the Dunlending chieftain")))
	check(str(broghha.get("model", "")).get_file().begins_with("Broghha"), "Broghha wears the body made for him: " + str(broghha.get("model", "")))
	check(notables.match_key(npc("Mithnaur the Dragon")) == "mithnaur", "Mithnaur keeps his row, now with the dragon's look")

	var cases: Dictionary = {
		"Elrond the Master of Rivendell": "elrond",
		"Elladan, son of Elrond": "elladan",
		"Tom Bombadil": "tom-bombadil",
		"Tom the stone-troll": "tom-troll",
		"Bert the stone-troll": "bert",
		"Muranog, the High Lieutenant of Durin's Bane": "muranog",
		"the Balrog": "balrog",
		"The Witch-King of Angmar": "witch-king",
		"a black rider": "nazgul",
		"Huor of Dor-lómin": "huor",
		"Huor of Dor-lomin": "huor",
		"Ecthelion the Elven-smith": "ecthelion-smith",
		"Glorfindel the chief of the Guardians of Rivendell": "glorfindel",
		"Galadriel the Lady of Lórien": "galadriel",
		"Barliman Butterbur": "barliman-butterbur",
		"Farmer Maggot": "farmer-maggot",
		"The Great Goblin": "great-goblin",
		"a mother eagle": "mother-eagle",
		"Shelob": "shelob",
		"King Thorin II, Oakenshield": "thorin",
		"Vig the Dwarven smelter": "vig",
		"Kraksh, the Scoutmaster": "kraksh",
		"a tall, slender hornbeam Ent": "ent",
		"Treebeard": "treebeard",
		# Names that only look like a notable's.
		"Gildor Inglorion": "",
		"a Beorning captain": "",
		"Anarwen": "",
		"a dirty uruk": "",
		"a huge, poisonous spider": "",
		"a thief": "",
		"Thorin's guard": "",
	}
	for name: String in cases:
		var found: String = notables.match_key(npc(name))
		check(found == cases[name], "%s is %s, not %s" % [name, cases[name] if not str(cases[name]).is_empty() else "nobody in the table", found])

	var balrog: Dictionary = notables.look_of("balrog")
	check(is_equal_approx(float(balrog.get("height", 0.0)), 3.5), "the Balrog stands 3.5")
	# A Tripo body of its own (Durin's Bane 2026-10-06, Flame of Udûn 2026-11-19), the orc kept as the fallback; its colours are the model's own.
	check(str(balrog.get("model", "")).begins_with("res://assets/creatures/tripo/") and not balrog.has("body_tint"),
		"on its Tripo body, in its own colours: %s" % balrog.get("model", ""))
	var troll: Dictionary = notables.look_of("tom-troll")
	check(is_equal_approx(float(troll.get("height", 0.0)), 2.8) and troll.get("title") == "Tom", "Tom the troll stands 2.8, titled Tom")
	var witch: Dictionary = notables.look_of("witch-king")
	check(str(witch.get("model", "")).ends_with("Witch_King_Tripo.glb") and not witch.has("accessories"),
		"the Witch-king is the body made for him, which wears its own crown and cloak: %s" % witch.get("model", ""))
	var shelob: Dictionary = notables.look_of("shelob")
	check(str(shelob.get("archetype", "")) == "spider" and str(shelob.get("model", "")).begins_with("res://assets/creatures/tripo/"),
		"Shelob is a Tripo spider, scaled up: %s" % shelob.get("model", ""))
	check(float(shelob.get("height", 0.0)) > 2.0, "and huge")
	check(notables.look_of("barliman-butterbur").get("role") == "innkeeper", "Butterbur keeps the inn")
	check(notables.look_of("faldor").get("role") == "shopkeeper" and notables.look_of("frag").get("role") == "guildmaster",
		"Faldor keeps a shop and Frag a guild")
	check((notables.look_of("vig").get("clips", {}) as Dictionary).get("idle") == "Idle_FoldArms", "Vig folds his arms behind his counter")
	# Every row has an installed body since the super mobs' looks were adopted; a row whose model is not installed.
	notables.notables["test-bodiless"] = {"names": ["bodiless"], "title": "Bodiless", "models": ["res://assets/none/Nobody.glb"], "evidence": "test"}
	var missing: Dictionary = notables.look_of("test-bodiless")
	notables.notables.erase("test-bodiless")
	check(not missing.has("model") and missing.get("title") == "Bodiless", "a notable with no body keeps the catalogue's and gives its title")

	# Generic names count only by their room line, or only in their own rooms.
	var goldberry: Dictionary = npc("a fine young woman")
	check(notables.match_key(goldberry, "mume:8908382") == "goldberry", "the fine young woman in Tom's house is Goldberry")
	check(notables.match_key(goldberry, "mume:1").is_empty(), "and nobody in the table anywhere else")
	check(notables.match_key(npc("a young woman", "A fine young woman is sitting on a big armchair (glowing)."), "mume:1") == "goldberry",
		"her own room line is hers anywhere")
	check(notables.match_key(npc("a bearded man", "A bearded man towers above you, the noble look of the First Edain in his face (glowing).")) == "beorn",
		"the bearded man with the look of the First Edain is Beorn")
	check(notables.match_key(npc("a mighty brown bear", "A mighty brown bear, huge among his kin, growls threateningly.")) == "beorn-bear",
		"the bear huge among his kin is Beorn")
	check(notables.match_key(npc("a brown bear", "A brown bear is sleeping here.")).is_empty(), "an ordinary bear is not")
	check(notables.match_key(npc("a bearded man")).is_empty(), "nor is a bearded man away from the beehives")
	notables.free()

func role_checks() -> void:
	var notables := NotableMobs.new()
	notables.load_table()
	notables.remember_keepers(null)
	var roles: Dictionary = {
		"the guildmaster": "guildmaster",
		"a shopkeeper": "shopkeeper",
		"the innkeeper": "innkeeper",
		"Faldor the weaponsmith": "shopkeeper",
		"an armourer": "shopkeeper",
		"Curundil the master fletcher": "shopkeeper",
		"Ecthelion the Elven-smith": "shopkeeper",
		"Barliman Butterbur": "innkeeper",
		"Erienal, the host to guests of Imladris": "innkeeper",
		"a ranger": "guildmaster",
		"Huor of Dor-lomin": "guildmaster",
		"Kraksh, the Scoutmaster": "guildmaster",
		"Frag the dwarven warrior-master": "guildmaster",
		"a smith's apprentice": "",
		"the guildmaster's apprentice": "",
		"a hobbit": "",
		"a dirty uruk": "",
	}
	for name: String in roles:
		var role: String = KeeperRoles.role_of(name)
		check(role == roles[name], "%s keeps the role %s, not %s" % [name, roles[name] if not str(roles[name]).is_empty() else "none", role])
	KeeperRoles.remember("old hobbit", "innkeeper")
	KeeperRoles.remember("old hobbit cook", "shopkeeper")
	KeeperRoles.remember("the cook", "guildmaster")
	check(KeeperRoles.role_of("a very old hobbit cook") == "shopkeeper", "of two known names that start together the longer counts")
	check(KeeperRoles.role_of("a very old hobbit and cook") == "innkeeper", "else the one that starts first")
	for phrase: String in ["old hobbit", "old hobbit cook", "the cook"]:
		KeeperRoles.remember(phrase, "")
	check(KeeperRoles.role_of("a very old hobbit cook").is_empty(), "and none once they are taken back")
	notables.free()

## The default spot is ahead of the player whichever way they face and wherever they stand.
func spot_checks() -> void:
	var floor_rect := Rect2(-8.0, -8.0, 16.0, 16.0)
	var limit: float = cos(deg_to_rad(RoomSpots.KEEPER_VIEW)) - 0.001
	for facing: Vector3 in [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0.6, 0, -0.8)]:
		for viewer: Vector3 in [-facing * 6.0, Vector3.ZERO, -facing * 6.0 + Vector3(-facing.z, 0, facing.x) * 4.0]:
			var spot: Vector3 = RoomSpots.keeper_spot(viewer, facing, floor_rect)
			var towards: Vector3 = spot - viewer
			check(towards.length() >= RoomSpots.KEEPER_NEAREST and towards.normalized().dot(facing) >= limit,
				"the far-side spot %s is ahead of a player at %s facing %s" % [spot, viewer, facing])
			check(floor_rect.grow(-1.0).has_point(Vector2(spot.x, spot.z)), "and inside the room")
	# A counter behind the player is passed over; one ahead of them is stood at.
	var viewer := Vector3(0, 0, 6)
	var behind: Dictionary = {"at": Vector3(0, 0, 7.4), "front": Vector3(0, 0, -1), "reach": 1.2}
	var ahead: Dictionary = {"at": Vector3(3, 0, -7.2), "front": Vector3(0, 0, 1), "reach": 1.2}
	var spot: Vector3 = RoomSpots.keeper_spot(viewer, Vector3(0, 0, -1), floor_rect, [behind])
	check(spot.z < viewer.z - RoomSpots.KEEPER_NEAREST, "a counter behind the player is not stood at: " + str(spot))
	spot = RoomSpots.keeper_spot(viewer, Vector3(0, 0, -1), floor_rect, [behind, ahead])
	check(spot.distance_to(Vector3(3, 0, -6.0)) < 0.01, "the keeper stands at the counter ahead: " + str(spot))
	# Something standing on the far-side spot moves the keeper along, still in view.
	var free: Vector3 = RoomSpots.keeper_spot(viewer, Vector3(0, 0, -1), floor_rect)
	var crate: Array[Vector3] = [Vector3(free.x, free.z, 1.0)]
	spot = RoomSpots.keeper_spot(viewer, Vector3(0, 0, -1), floor_rect, [], 0.0, crate)
	check(RoomSpots.clear(spot, crate) and RoomSpots.in_view(viewer, Vector3(0, 0, -1), spot),
		"a keeper is not stood inside what already stands there: %s beside %s" % [spot, free])
	# FIX.874: the floor rule (`stands`: FigureFloor.allows()) wins over being seen. Where every spot in view is a doorway, the keeper stands
	# at an allowed spot out of view, never on a forbidden one; the far side as it is only where the floor allows nothing.
	# Here what is seen is the room's east half from its middle line on (x >= 0), and a doorway takes all of it (the floor forbids x >= 0):
	# the old last fallback stood him at the far spot, x 0, in the doorway; now he stands west of it, unseen but allowed.
	var east_seen: Callable = func(point: Vector3, _at_anchor: bool) -> bool: return point.x >= 0.0
	var off_doorway: Callable = func(point: Vector3) -> bool: return point.x < 0.0
	var kept: Vector3 = RoomSpots.keeper_spot(viewer, Vector3(0, 0, -1), floor_rect, [], 0.0, [] as Array[Vector3], east_seen, off_doorway)
	check(bool(off_doorway.call(kept)), "a keeper never stands where the floor rule forbids, even to be seen: %s" % kept)
	# FIX.347: two names in a row never print over each other, however long they are.
	var row: Array[Dictionary] = [{"short": "fireplace"}, {"short": "bulletin board"}, {"short": "bag"}]
	var centres: PackedFloat32Array = GroundItemsView.icon_centres(row)
	check(centres.size() == 3 and absf(centres[0] + centres[2]) < 0.001, "a row stays centred: %s" % str(centres))
	for place: int in range(1, row.size()):
		var apart: float = centres[place] - centres[place - 1]
		var needed: float = 0.5 * (GroundItemsView.name_width(row[place - 1]) + GroundItemsView.name_width(row[place]))
		check(apart >= needed - 0.001, "names %d and %d are %.2f apart, they need %.2f" % [place - 1, place, apart, needed])
	# FIX.347: the ground's heap and herb patch stand off the player, their pictures never over the player's figure as the
	# camera sees it, wherever the player stands about the room's middle, the camera's look and the room's scale; and a
	# keeper is kept off both.
	for centre: Vector3 in [Vector3.ZERO, Vector3(12.0, 0.0, -7.0)]:
		for room_scale: float in [1.0, 0.5]:
			for look: Vector3 in [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0.6, 0, -0.8)]:
				for offset: Vector3 in [Vector3.ZERO, Vector3(0.8, 0, -0.6), Vector3(-1.5, 0, 1.0), Vector3(1.35, 0, 0)]:
					var player: Vector3 = centre + offset * room_scale
					var places: Array[Vector3] = GroundItemsView.marker_places(centre, room_scale, player, look)
					check(places.size() == 2, "two markers")
					for place: Vector3 in places:
						check(GroundItemsView.clear_of_player(place, player, look, room_scale) and place.distance_to(centre) <= 2.7 * room_scale,
							"a marker at %s keeps off the player at %s, the camera looking %s, near the middle" % [place, player, look])
					for place: Vector3 in places:
						var wanted: Array[Vector3] = [Vector3(place.x, place.z, GroundItemsView.MARKER_RADIUS * room_scale)]
						var stands: Vector3 = RoomSpots.keeper_spot(Vector3(place.x, 0.0, place.z + 8.0), Vector3(0, 0, -1), floor_rect, [], 0.0, wanted)
						check(RoomSpots.clear(stands, wanted), "a keeper does not stand on the ground's marker: %s beside %s" % [stands, place])
	# FIX.347: a keeper stands where the view shows: ahead along the camera's look in the map view, in the upper middle of
	# its picture (RoomOccupantsFloor.keeper_seen()), whichever way the player faces -- the innkeeper of the Crown of
	# Arnor Inn stood ahead of a player facing the camera, under the hotbar.
	var occupants := RoomOccupants.new()
	for eyes: bool in [false, true]:
		for look: Vector3 in [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0.6, 0, -0.8)]:
			for facing: Vector3 in [look, -look, Vector3(-look.z, 0, look.x)]:
				# Near the wall the view looks at only on the map: from the eyes nobody can stand KEEPER_NEAREST ahead there.
				for at: Vector3 in [Vector3.ZERO, -look * 5.0] + ([] if eyes else [look * 5.0 + Vector3(-look.z, 0, look.x) * 4.0]):
					occupants.viewer = at
					occupants.viewer_facing = facing
					occupants.look = look
					occupants.eyes = eyes
					for lateral: float in [0.0, -1.8, 1.8]:
						var keeper: Vector3 = RoomSpots.keeper_spot(at, look, floor_rect, [], lateral, [], RoomOccupantsFloor.keeper_seer(occupants))
						check(RoomOccupantsFloor.keeper_seen(occupants, keeper) and floor_rect.grow(-1.0).has_point(Vector2(keeper.x, keeper.z)),
							"a keeper at %s is seen by a player at %s facing %s, looking %s%s" % [keeper, at, facing, look, " (eyes)" if eyes else ""])
						var along: float = (keeper - at).dot(look)
						check(eyes or (along >= RoomOccupants.MAP_AHEAD and along <= RoomOccupantsFloor.KEEPER_MAP_FAR), "on the map, beyond the player along the look: %.2f" % along)
	occupants.free()

# -- The map's flags ----------------------------------------------------------------------------

func room_named(name: String, flag: String = "") -> String:
	for id: String in app.catalogue.room_table.ids():
		if app.catalogue.room_table.name_of(id) != name:
			continue
		if flag.is_empty() or flag in app.catalogue.room_table.values(id, "mobflag") \
				or flag in app.catalogue.room_table.values(id, "loadflag"):
			return id
	return ""

func service_checks() -> void:
	var cases: Array = [
		["Faldor's Fine Weapons", "WEAPON_SHOP", "weapon shop"],
		["Kevlar's Fine Armour", "ARMOUR_SHOP", "armour shop"],
		["Frar's Bread Forge", "FOOD_SHOP", "food shop"],
		["Nordri's Treasure Chest", "SHOP", "shop"],
		["Lodging Foyer", "RENT", "inn"],
		["The Great Library", "MAGE_GUILD", "mage guild"],
		["The Guild of Assassins", "GUILD", "scout guild"],
		["The Illusionist's Laboratory", "GUILD", "mage guild"],
		["Ranger's Home", "GUILD", "ranger guild"],
		["Home of a Hardened Warrior", "GUILD", "warrior guild"],
		["Warg Kennels", "PET_SHOP", "pet shop"],
	]
	for case: Array in cases:
		var id: String = room_named(case[0], case[1])
		check(not id.is_empty(), "the map has a room named %s with %s" % [case[0], case[1]])
		if id.is_empty():
			continue
		var flags: PackedStringArray = app.room_flags(id)
		check(str(case[2]) in flags, "%s says %s among its flags: %s" % [case[0], case[2], flags])
	var gildor: String = room_named("Gildor's Weapons and Armour")
	check(not gildor.is_empty(), "the map has a room named %s" % "Gildor's Weapons and Armour")
	if not gildor.is_empty():
		var words: PackedStringArray = MapPresentation.services(app.catalogue, gildor)
		check("weapon shop" in words and "armour shop" in words and not "shop" in words, "a smithy of both says both trades and no plain shop: %s" % [str(words)])
	var kennels: String = room_named("Warg Kennels")
	check(not kennels.is_empty(), "the map has a room named %s" % "Warg Kennels")
	if not kennels.is_empty():
		check("guild" in MapPresentation.services(app.catalogue, kennels), "a guild nothing names is just a guild")
	var mail: String = ""
	var stable: String = ""
	for id: String in app.catalogue.room_table.ids():
		var loads: Array = app.catalogue.room_table.values(id, "loadflag")
		if mail.is_empty() and "MAIL" in loads:
			mail = id
		if stable.is_empty() and "STABLE" in loads:
			stable = id
	check(not mail.is_empty() and "post" in app.room_flags(mail), "a room with the MAIL flag says post")
	check(not stable.is_empty() and "stable" in app.room_flags(stable), "a room with the STABLE flag says stable")
	var plain: String = room_named("Kizdin Crafts")
	check(not plain.is_empty(), "the map has a room named %s" % "Kizdin Crafts")
	if not plain.is_empty():
		var words: PackedStringArray = MapPresentation.services(app.catalogue, plain)
		check(words.is_empty(), "a room the map flags for nothing says nothing more: %s" % [str(words)])
	var faldor: String = room_named("Faldor's Fine Weapons")
	check(not faldor.is_empty(), "the map has a room named %s" % "Faldor's Fine Weapons")
	if not faldor.is_empty() and app.navigator.request_room(faldor, true):
		app.update_room_details()
		check("weapon shop" in app.hud.info.flag_words() and app.hud.info.flags.tooltip_text.contains("weapon shop"),
			"the words reach the room panel, on the name's hover and in Details: " + app.hud.info.flags.tooltip_text)

func record_of(records: Array[Dictionary], kind: String) -> Dictionary:
	for record: Dictionary in records:
		if record["kind"] == kind:
			return record
	return {}

func prop_checks() -> void:
	var cases: Array = [
		# room, flag, kind, appearance, source, words in the evidence
		["Faldor's Fine Weapons", "WEAPON_SHOP", "counter", "", "mobflag", "WEAPON_SHOP"],
		["Faldor's Fine Weapons", "WEAPON_SHOP", "sign_trade", "sword", "mobflag", "WEAPON_SHOP"],
		["Kevlar's Fine Armour", "ARMOUR_SHOP", "sign_trade", "shield", "mobflag", "ARMOUR_SHOP"],
		["Frar's Bread Forge", "FOOD_SHOP", "barrel", "", "mobflag", "FOOD_SHOP"],
		["Lodging Foyer", "RENT", "counter", "", "mobflag", "RENT"],
		["The Great Library", "MAGE_GUILD", "guild_banner", "mage", "mobflag", "MAGE_GUILD"],
		["The Guild of Assassins", "GUILD", "guild_banner", "scout", "name", "guild of assassins"],
		["Home of a Hardened Warrior", "GUILD", "guild_banner", "warrior", "contents", "warriors' guild board"],
	]
	for case: Array in cases:
		var id: String = room_named(case[0], case[1])
		check(not id.is_empty(), "the map has a room named %s with %s" % [case[0], case[1]])
		if id.is_empty():
			continue
		var records: Array[Dictionary] = RoomProps.derive(app.catalogue, id)
		var record: Dictionary = record_of(records, case[2])
		check(not record.is_empty(), "%s earns a %s: %s" % [case[0], case[2], PropNames.names(records)])
		if record.is_empty():
			continue
		check(str(record["appearance"]) == case[3], "%s's %s is %s: %s" % [case[0], case[2], case[3], record["appearance"]])
		check(record["source"] == case[4] and str(record["evidence"]).contains(case[5]),
			"%s's %s is derived with its evidence: %s · %s" % [case[0], case[2], record["source"], record["evidence"]])
	var kennels: String = room_named("Warg Kennels")
	check(not kennels.is_empty(), "the map has a room named %s" % "Warg Kennels")
	if not kennels.is_empty():
		var kinds: Array[String] = PropNames.names(RoomProps.derive(app.catalogue, kennels))
		check(not "target" in kinds or not "weapon_rack" in kinds, "a guild nothing names is not furnished as a warriors' guild: %s" % [str(kinds)])
	var room := MapRoomView.new()
	var dyed: MeshInstance3D = MapProps.kit_piece({"piece": "night_banner_pole", "height": 2.4, "tint": "#3b4f9a"}, room)
	var plain: MeshInstance3D = MapProps.kit_piece({"piece": "night_banner_pole", "height": 2.4}, room)
	check(dyed != null and plain != null, "the banner piece builds")
	if dyed != null and plain != null:
		var colour: Color = (dyed.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("tint")
		var undyed: Color = (plain.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("tint")
		check(colour.is_equal_approx(undyed * Color("#3b4f9a")), "a guild banner is dyed its colour: %s" % colour)
		dyed.free()
		plain.free()
	room.free()

# -- Keepers in the explorer --------------------------------------------------------------------

func keeper_checks() -> void:
	var occupants: RoomOccupants = app.occupants
	var faldor: String = room_named("Faldor's Fine Weapons", "WEAPON_SHOP")
	check(not faldor.is_empty(), "the map has Faldor's Fine Weapons, a weapon shop: the keepers are checked there")
	if faldor.is_empty():
		return
	app.navigator.request_room(faldor, true)
	await settle()
	app.room_chars.apply_set([
		{"id": 60, "name": "a dirty uruk", "type": "npc", "position": "standing"},
		{"id": 61, "name": "Faldor the weaponsmith", "type": "npc", "position": "standing"},
		{"id": 62, "name": "Gandalf", "type": "ally", "position": "standing"},
	])
	await settle(4)
	check(occupants.role_spots.has("shopkeeper"), "a weapon shop has a shopkeeper's spot with no hand setting one")
	var keeper: EntityView = occupants.views.get(61)
	check(keeper != null, "Faldor is drawn")
	if keeper == null:
		return
	var limit: float = cos(deg_to_rad(RoomSpots.KEEPER_VIEW)) - 0.01
	var towards: Vector3 = keeper.position - occupants.viewer
	towards.y = 0.0
	# Where the view shows him (FIX.347): on the map, ahead along the camera's look, whichever way the player faces.
	check(RoomOccupantsFloor.keeper_seen(occupants, keeper.position),
		"Faldor stands where the view shows him: %s from %s looking %s" % [keeper.position, occupants.viewer, occupants.look])
	check(keeper.position.distance_to(occupants.role_spots["shopkeeper"]) < 0.05, "on the shopkeeper's spot")
	check(keeper.plate.label.text == "Faldor", "his plate says Faldor: " + keeper.plate.label.text)
	var look: Dictionary = RoomOccupantsBodies.appearance_for(occupants, occupants.chars.occupants[61])
	var bound: String = occupants.database.made_for.model_of_mob([MobDatabase.key_of("Faldor the weaponsmith")])
	check(not bound.is_empty() and str(look.get("model", "")) == bound, "he is drawn with the model made for him, %s: %s" % [bound, look.get("model", "")])
	var fletcher: Dictionary = RoomOccupantsBodies.appearance_for(occupants, npc("Curundil the master fletcher"))
	check(occupants.database.assignment(MobDatabase.key_of("Curundil the master fletcher")).is_empty(), "no mob row and no binding names Curundil: only the table does")
	check(fletcher.get("notable") == "curundil" and str(fletcher.get("model", "")) == MadeFor.load_default().model_of_notable("curundil"),
		"Curundil is drawn from the table: " + str(fletcher.get("model", "")))
	var uruk: EntityView = occupants.views.get(60)
	check(uruk != null and uruk.position.distance_to(keeper.position) > 0.5, "the uruk stands in the rows, not on the keeper's spot")
	var player: EntityView = occupants.views.get(62)
	check(player != null and player.plate.label.text == "Gandalf", "a player called Gandalf keeps his own plate")
	check(not RoomOccupantsBodies.appearance_for(occupants, occupants.chars.occupants[62]).has("notable"), "and his own body")

	# The Witch-king is a wraith, and walks like one, not like the zombies of the undead.
	var witch_king: Dictionary = RoomOccupantsBodies.appearance_for(occupants, npc("The Witch-King of Angmar"))
	check(witch_king.get("archetype") == "wraith" and not "Zombie" in str(witch_king.get("clips", {})),
		"the Witch-king does not walk like a zombie: " + str(witch_king.get("clips", {})))
	var eagle_look: Dictionary = RoomOccupantsBodies.appearance_for(occupants, npc("a great eagle"))
	var eagle_scene: PackedScene = load(str(eagle_look.get("model", ""))) as PackedScene
	var eagle_body: Node3D = eagle_scene.instantiate() as Node3D if eagle_scene != null else Node3D.new()
	var eagle_bounds: AABB = BodyModel.measure(eagle_body)
	var span: float = maxf(eagle_bounds.size.x, eagle_bounds.size.z) * BodyModel.fit_factor(eagle_bounds, float(eagle_look.get("height", EntityView.HEIGHT))) \
		if eagle_bounds.size.y > 0.0 else 0.0
	eagle_body.free()
	var eagle_room: Rect2 = occupants.room_rect
	check(eagle_look.get("notable") == "great-eagle" and span > 0.0 and span < minf(eagle_room.size.x, eagle_room.size.y),
		"a great eagle is not drawn as wide as a room: its wings %.2f across a floor of %s" % [span, eagle_room.size])

	# Whichever way the player faces, with the camera looking the same way, the keeper stays in front of them.
	var rect: Rect2 = occupants.room_rect
	var centre := Vector3(rect.get_center().x, occupants.viewer.y, rect.get_center().y)
	for facing: Vector3 in [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]:
		occupants.set_viewer(centre - facing * 6.0, facing, true, rect)
		await settle(2)
		towards = keeper.position - occupants.viewer
		towards.y = 0.0
		check(towards.length() >= RoomSpots.KEEPER_NEAREST - 0.01 and towards.normalized().dot(facing) >= limit,
			"facing %s the keeper is ahead: %s from %s" % [facing, keeper.position, occupants.viewer])

	# A spot a hand set wins over the default.
	var hand := centre + Vector3(-5.0, 0.0, -5.0)
	occupants.set_spots({"shopkeeper": hand}, occupants.group_anchor)
	await settle(2)
	check(occupants.role_spots.get("shopkeeper") == hand and keeper.position.distance_to(hand) < 0.05, "a hand's spot for the keeper wins")

	# Ordinary creatures are drawn as they were.
	for name: String in ["an animated uruk", "an elven cook", "a hunting warg", "a Beorning captain"]:
		var mob: Dictionary = npc(name)
		var drawn: Dictionary = RoomOccupantsBodies.appearance_for(occupants, mob)
		var catalogue: Dictionary = occupants.catalogue.resolve(RoomChars.identity(mob))
		check(not drawn.has("notable") and drawn.get("model") == catalogue.get("model") and drawn.get("height") == catalogue.get("height"),
			"%s is drawn as the catalogue has it" % name)

	# A room with no keeper's flags has no keeper's spot.
	var plain: String = room_named("Kizdin Crafts")
	check(not plain.is_empty(), "the map has a room named %s" % "Kizdin Crafts")
	if not plain.is_empty():
		app.navigator.request_room(plain, true)
		await settle(3)
		check(occupants.role_spots.is_empty(), "a room flagged for nothing has no keeper's spot: %s" % [str(occupants.role_spots)])
	app.room_chars.apply_set([])

# -- Infomarks ----------------------------------------------------------------------------------

func mark_checks() -> void:
	var catalogue: MapCatalogue = app.catalogue
	var mobs: int = 0
	for marker: Dictionary in catalogue.markers:
		if marker["class"] == "MOB":
			mobs += 1
	var filed: int = 0
	for room: String in catalogue.mob_marks:
		filed += catalogue.mob_marks[room].size()
	print("infomarks: %d, %d of them MOB, %d filed under a room" % [catalogue.markers.size(), mobs, filed])
	check(mobs >= 100 and filed >= mobs * 0.9, "the MOB infomarks are read and filed under rooms")
	var notables := NotableMobs.new()
	notables.load_table()
	var lairs: Array[String] = notables.usual_rooms(catalogue, "balrog")
	check(not lairs.is_empty(), "the Balrog's infomark names a room")
	var hall: String = room_named("Hall of the Valarauko")
	if not lairs.is_empty() and not hall.is_empty():
		var distance: float = Vector3(catalogue.room_table.coordinate(lairs[0]) - catalogue.room_table.coordinate(hall)).length()
		check(distance <= 4.0, "beside the Hall of the Valarauko: %s is %.1f rooms away" % [catalogue.room_table.name_of(lairs[0]), distance])
	check(not notables.usual_rooms(catalogue, "witch-king").is_empty(), "and the Witch-king's too")
	notables.free()
