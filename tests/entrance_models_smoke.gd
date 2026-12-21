# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	look_checks()
	piece_checks()
	choice_checks()
	icon_checks()
	dark_keep_checks()
	place_model_checks()
	in_place_checks()
	parity_checks()
	drawn_checks()
	end_test(1 if failed else 0)

func look_checks() -> void:
	var evidence_path := "res://tests/fixtures/house_evidence.json"
	var evidence_rows: Array = TypedRead.arr(TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string(evidence_path))), "rows")
	check(not evidence_rows.is_empty(), "House evidence fixtures load")
	for evidence: Dictionary in evidence_rows:
		var facts: Dictionary = evidence.merged({"front_way": true, "icon": "house", "kind": "house"})
		check(DoorLook.entrance_model_of(facts) == str(evidence["want"]), "house selection from %s" % [evidence])
	var cases: Array[Array] = [
		["door", "temple", false, false, "eriador", "Ruined Temple", "", "ruin"],
		["stair", "stair", false, false, "", "Steps", "the crumbling steps lead down", "ruin"],
		["house", "house", false, false, "bree", "An Old House", "Ruins of a House", "ruined_house"],
		["gate", "keep", false, false, "rohan", "The Keep", "", ""],
		["gate", "keep", false, false, "eriador", "The Last Fortress", "ruins of a fortress", "ruin"],
		["gate", "gate", false, false, "eriador", "Fortress of the Hills", "", ""],
		["gate", "gate", false, false, "bree", "Bree", "", ""],
		["tower", "tower", false, false, "eriador", "A Tower", "", "tower"],
		["tower", "tower", false, false, "eriador", "A Ruined Tower", "", "ruined_tower"],
		["tower", "tower", false, false, "lorien", "A Tower", "", "white_tower"],
		["tower", "tower", false, false, "eriador", "Elostirion", "", "white_tower"],
		["house", "house", false, false, "bree", "The Guard House", "", "guardpost"],
		["gate", "gate", false, false, "eriador", "Old Outpost", "", "guardpost"],
		["hut", "house", false, false, "rohan", "Guards Post", "", "guardpost"],
		["house", "house", false, false, "bree", "A House", "", "cottage"],
		["house", "house", false, false, "eriador", "A Small Barn", "", "barn"],
		["house", "house", false, false, "anduin", "A Burnt Down House", "", "ruined_house"],
		["gate", "gate", false, false, "mirkwood", "Orkish Outpost", "", "evil"],
		["house", "house", false, false, "shire", "A House", "", "hobbit_house"],
		["tower", "tower", false, false, "shire", "Living Room", "", "cottage"],
		["gate", "gate", false, false, "shire", "The Guard House", "", "cottage"],
		["house", "house", false, false, "rivendell", "A House", "", "elven_house"],
		["hut", "house", false, false, "bree", "A Hut", "", "cabin"],
		["tower", "tower", true, false, "eriador", "Black Tower", "", ""],
		["tower", "tower", false, false, "grey_havens", "The Lighthouse", "", ""],
		["dark_tower", "dark tower", true, false, "angmar", "Dark Tower", "", ""],
		["gate", "keep", false, false, "angmar", "Carn Dum Keep", "", "evil"],
		["door", "temple", false, false, "eriador", "A Shrine", "Orcs have defiled it", "evil"],
		["gate", "gate", false, true, "eriador", "Gate", "", "evil"],
		["gate", "gate", true, false, "eriador", "Dark Entryway", "", ""],
		["door", "temple", true, false, "anduin", "A Dark Forest Chapel", "", ""],
		["door", "temple", false, false, "dol_guldur", "Ruined Temple", "ruins", "evil"],
		["gate", "gate", false, false, "rivendell", "Rivendell", "", ""],
		["house", "house", false, false, "angmar", "A Ruined House", "", ""],
		["cave", "cave", false, false, "angmar", "Ruined Cave", "ruins of orcs", ""],
		["door", "barrow", false, false, "barrow_downs", "Ruined Tomb", "", ""],
		["cave", "mine", false, false, "moria", "Old Mine", "ruins", ""],
		["town", "gate", false, false, "eriador", "Ruined Town", "ruins", ""],
		["path", "path", false, false, "eriador", "Ruined Road", "ruins", ""],
		["chapel", "", false, false, "eriador", "The Dark Hall", "", "chapel"],
		["chapel", "", true, true, "angmar", "Entrance to the Dark Chapel", "", "chapel"],
	]
	for each: Array in cases:
		var got: String = DoorLook.entrance_model(each[0], each[1], each[2], each[3], each[4], each[5], each[6])
		check(got == each[7], "%s %s (dark %s, evil %s) in %s, \"%s\" / \"%s\": %s, wanted %s" % [
			each[0], each[1], each[2], each[3], each[4], each[5], each[6], got if not got.is_empty() else "its own shape",
			each[7] if not str(each[7]).is_empty() else "its own shape"])
	check(DoorLook.entrance_model("house", "house", false, false, "bree", "A House", "black hill market square", "a house") == "cottage",
		"a house in a market square is the town's house, by its own words")
	check(DoorLook.entrance_model("hut", "house", false, false, "eriador", "A Hut", "path along the stream", "a rotten hut") == "ruined_house",
		"a rotten hut is a ruined house, by its own words")
	var families: Array = [
		["house", "house", false, false, "eriador", "Large Tent", "", "tent"],
		["house", "house", false, false, "eriador", "Inside the Belly of an Old Tree", "", "tree"],
		["house", "house", false, false, "eriador", "Cosy Smial", "", "smial"],
		["house", "house", false, false, "eriador", "An Old Mill", "", "mill"],
		["house", "house", false, false, "lorien", "Hythe on the Celebrant", "", "boathouse"],
		["house", "house", false, false, "eriador", "An Old Farmhouse", "", "farm"],
		["house", "house", false, false, "eriador", "The Pony Stall", "", "barn"],
		["house", "house", false, false, "eriador", "The Seven Stars Inn", "", "inn"],
		["house", "house", false, false, "eriador", "Trapper's Lodge", "", "cabin"],
		["house", "house", false, false, "eriador", "Warehouse", "", "shelter"],
		["house", "house", false, false, "eriador", "A Great, Dirty Cave", "", "cave_door"],
		["house", "house", false, false, "eriador", "Cobblestone Road", "", ""],
		["house", "house", false, false, "dunland", "Inside", "", "dunland_house"],
		["house", "house", false, false, "eriador", "Inside", "", "cabin"],
		["house", "house", false, false, "bree", "Inside", "", "cottage"],
	]
	for each: Array in families:
		var look: String = DoorLook.entrance_model(each[0], each[1], each[2], each[3], each[4], each[5], each[6])
		check(look == each[7], "%s in %s: %s, wanted %s" % [each[5], each[4], look, each[7]])
	for region: String in ["eriador", "anduin", "rohan", "dunland", "lorien", "misty_mountains", ""]:
		for name: String in ["A House", "Inside", "Humble Home", "Hunter's Cot", "The Hall"]:
			check(DoorLook.entrance_model("house", "house", false, false, region, name, "") != "cottage", "%s in %s is no town cottage" % [name, region])
	for family: Array in DoorLook.HOUSE_FAMILIES:
		check(not DoorLook.pieces_of(str(family[1])).is_empty() or str(family[1]) == "cave_door", "the look %s has a piece" % family[1])
	for look: String in ["cabin", "dunland_house", "elven_house", "cottage", "ruined_house"]:
		check(not DoorLook.pieces_of(look).is_empty(), "the look %s has a piece" % look)
	check(not "entrance_tudor_cottage" in DoorLook.pieces_of("cottage"), "the Tudor cottage is never chosen")
	var house_facts: Dictionary = {"front_way": true, "icon": "house", "kind": "house", "name": "A House", "region": "eriador"}
	check(DoorLook.entrance_model_of(house_facts) == "cabin", "a house out of a town and a city: a Mannish cabin, never the town cottage")
	check(DoorLook.entrance_model_of(house_facts.merged({"city": true})).is_empty(), "a house in a city: its own shape, no cottage")
	check(DoorLook.entrance_model_of(house_facts.merged({"hobbit_house": true})).is_empty(), "a hobbit's house: its own hill or small model, no entrance")
	check(DoorLook.entrance_model_of(house_facts.merged({"city": true, "name": "An Old House", "inside_name": "Ruins of a House"})) == "ruined_house", "a ruin in a city keeps its ruin: a ruined house")
	var map := MapCatalogue.new()
	for n: int in range(MapCatalogue.CITY_MIN + 5):
		var id: String = str(n)
		var big: bool = n < MapCatalogue.CITY_MIN
		var next: String = str(n + 1) if (big and n + 1 < MapCatalogue.CITY_MIN) or (not big and n + 1 < MapCatalogue.CITY_MIN + 5) else ""
		map.rooms[id] = {"fields": {"terrain": ["CITY"]}, "exits": {"east": {"flags": ["EXIT"], "outgoing": [next]}} if not next.is_empty() else {}}
	check(map.city_street("0") and map.city_street(str(MapCatalogue.CITY_MIN - 1)), "a city of CITY_MIN joined street rooms")
	check(not map.city_street(str(MapCatalogue.CITY_MIN + 1)), "five joined street rooms are no city")
	var outside: Array[String] = []
	for icon: String in MapLayout.ICONS:
		for kind: String in OverlaySchema.SPACE_KINDS:
			if kind == "dark tower":
				continue
			for region: String in ["", "shire", "bree", "rivendell", "rohan", "moria", "trollshaws"]:
				for name: String in ["A Place", "Ruined Keep", "Castle", "Tower of Stone"]:
					if DoorLook.entrance_model(icon, kind, true, false, region, name, "old stones") == "evil":
						outside.append("%s %s %s %s" % [icon, kind, region, name])
	check(outside.is_empty(), "the evil gate stands in no place that is not evil: %s" % [outside])

func piece_checks() -> void:
	var ruin: Array[String] = DoorLook.pieces_of("ruin")
	var evil: Array[String] = DoorLook.pieces_of("evil")
	var tower: Array[String] = DoorLook.pieces_of("tower")
	check(ruin == (["entrance_stone_archway", "single_arch_stone_mossy", "single_gate_ruined_carved", "single_ruin_stairs_arched", "stair_passageway_ruin"] as Array[String]), "the ruins: %s" % [ruin])
	check(evil == (["orc_skull_arch"] as Array[String]), "the evil gate: %s" % [evil])
	check(DoorLook.pieces_of("castle").is_empty(), "no castle look: %s" % [DoorLook.pieces_of("castle")])
	check(tower == (["entrance_stone_watchtower", "entrance_stonewatch_tower"] as Array[String]), "the towers: %s" % [tower])
	check(DoorLook.pieces_of("white_tower") == (["ks2_tower_small_elven"] as Array[String]), "the white tower is the small elven tower (FIX.562): %s" % [DoorLook.pieces_of("white_tower")])
	check(DoorLook.pieces_of("ruined_tower") == (["entrance_overgrown_watchtower"] as Array[String]), "the ruined tower: %s" % [DoorLook.pieces_of("ruined_tower")])
	check(DoorLook.pieces_of("guardpost") == (["entrance_gatehouse_door", "entrance_timber_gatehouse"] as Array[String]), "the guardposts: %s" % [DoorLook.pieces_of("guardpost")])
	var cottages: Array[String] = ["entrance_cozy_cottage", "entrance_gabled_timber_house", "entrance_medieval_cottage", "entrance_timbered_house"]
	check(DoorLook.pieces_of("cottage") == cottages,
		"the town cottages (no Tudor, no bare doorway: the entrance review, 2026-12-02): %s" % [DoorLook.pieces_of("cottage")])
	check(DoorLook.pieces_of("named_house") == (["entrance_cozy_cottage"] as Array[String]), "the moss cottage for named places: %s" % [DoorLook.pieces_of("named_house")])
	check(DoorLook.pieces_of("cave_door") == (["entrance_cave_door"] as Array[String]), "the cave door: %s" % [DoorLook.pieces_of("cave_door")])
	var elsewhere: bool = false
	for look: String in ["ruin", "tower", "white_tower", "ruined_tower", "guardpost", "cottage", "cave_door"]:
		elsewhere = elsewhere or "orc_skull_arch" in DoorLook.pieces_of(look)
	check(not elsewhere, "the skull arch is of no other look")
	for piece: String in ruin + evil + tower + DoorLook.pieces_of("guardpost") + DoorLook.pieces_of("cottage") \
			+ DoorLook.pieces_of("ruined_tower") + DoorLook.pieces_of("white_tower") + DoorLook.pieces_of("cave_door"):
		check(ResourceLoader.exists(NatureKit.path_of(piece)), "%s is installed: %s" % [piece, NatureKit.path_of(piece)])
	check(DoorLook.pieces_of("nothing").is_empty(), "no look, no piece")
	NatureKit.entry_of("entrance_stone_watchtower")
	check(ResourceLoader.has_cached(ImportedPieces.PATH) and not ImportedPieces.rows().is_empty(),
		"the imported pieces' file stays held between two questions (%d pieces)" % ImportedPieces.rows().size())

func choice_checks() -> void:
	for seed: String in ["space:test:1", "space:a-small-stall", "238"]:
		check(seed.hash() == {"space:test:1": 4283141494, "space:a-small-stall": 217860255, "238": 193433186}[seed], "String.hash() of \"%s\" is the bake's: %d" % [seed, seed.hash()])
	var ruin: Dictionary = {"id": &"space:test:1", "icon": "door", "kind": "temple", "name": "Ruined Temple"}
	var hand: Dictionary = ruin.duplicate()
	hand["model"] = EntranceModels.BUILT
	check(built(hand).get_meta("entrance", "").is_empty(), "a hand's \"built\" keeps the icon's shape")
	var stair: Dictionary = ruin.duplicate()
	stair["stairwell"] = {"way": "down"}
	stair[PortalIcon.ENTRANCE_PIECE] = "entrance_stone_archway"
	check(not built(stair).has_meta("entrance"), "the head of a stair keeps its shape")

func id_for(look: String, piece: String) -> StringName:
	return StringName("fit:%s:%s" % [look, piece])

func built(record: Dictionary) -> PortalIcon:
	var icon := PortalIcon.new()
	root.add_child(icon)
	icon.build(record, {})
	return icon

func built_entrance(piece: String, record: Dictionary) -> PortalIcon:
	var icon := PortalIcon.new()
	root.add_child(icon)
	icon.space = record.get("id", &"")
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
	var quarter: bool = posmod(roundi(SpaceSchema.fit_facing(record) / 90.0), 2) == 1
	var box: Dictionary = record.get("box", {})
	var levels: int = (box["high"] as Vector3i).z - (box["low"] as Vector3i).z + 1 if box.has("low") else 1
	icon.build_entrance(piece, record, size.y if quarter else size.x, size.x if quarter else size.y, levels)
	icon.refresh_extent()
	return icon

func icon_checks() -> void:
	var size := Vector2(32.0, 16.0)
	var footprint: Dictionary = SpaceSchema.spot_fit(Vector2(0.0, 24.0), size, 0.0)
	for piece: String in ["stair_passageway_ruin", "orc_skull_arch", "entrance_stone_archway", "entrance_timber_gatehouse", "entrance_gatehouse_door", "entrance_cozy_cottage",
			"entrance_timbered_house", "entrance_medieval_cottage", "entrance_tudor_cottage",
			"entrance_gabled_timber_house"]:
		var look: String = EntranceModels.look_of_piece(piece)
		var record: Dictionary = {"id": id_for(look, piece), "front_fit": footprint,
			"box": {"low": Vector3i.ZERO, "high": Vector3i.ZERO}}
		match look:
			"ruin": record.merge({"icon": "door", "kind": "temple", "name": "Ruined Temple"})
			"evil": record.merge({"icon": "gate", "kind": "gate", "name": "The Orcs' Gate"})
			"guardpost": record.merge({"icon": "gate", "kind": "gate", "name": "The Old Guardpost"})
			"cottage": record.merge({"icon": "house", "kind": "house", "name": "A House"})
		var icon: PortalIcon = built_entrance(piece, record)
		var names: Array = icon.pieces.map(func(each: MeshInstance3D) -> String: return str(each.name))
		check(str(icon.get_meta("entrance", "")) == piece and not names.is_empty()
			and names.all(func(label: String) -> bool: return label == "Entrance"),
			"%s: its model whole and nothing of the icon's shape: %s %s" % [piece, icon.get_meta("entrance", ""), names])
		var box: AABB = icon.extent
		var tallest: float = EntranceModels.tallest_of(piece)
		check(box.size.x <= size.x + 0.001 and box.size.z <= size.y + 0.001 and box.size.y <= tallest + 0.001,
			"%s: within its footprint and %.1f tall at the most: %s" % [piece, tallest, box])
		check(absf(box.size.y - tallest) < 0.01 or absf(box.size.z - size.y) < 0.01 or absf(box.size.x - size.x) < 0.01,
			"%s: as large as the footprint and its height let it be: %s" % [piece, box.size])
		check(absf(box.position.y) < 0.001, "%s: its lowest point on the ground: %.3f" % [piece, box.position.y])
		check(absf(box.position.z + size.y * 0.5) < 0.001, "%s: its front on the footprint's front, towards the anchor: %.3f" % [
			piece, box.position.z])
		check(absf(box.get_center().x) < 0.001, "%s: across, at the anchor's side (straight ahead here): %.3f" % [piece, box.get_center().x])
		var front: Vector3 = icon.pieces[0].transform.basis * Vector3.BACK
		check(front.z < 0.0, "%s: the file's front (+Z) faces -Z, the anchor: %s" % [piece, front])
		var scale: Vector3 = icon.pieces[0].transform.basis.get_scale()
		check(is_equal_approx(scale.x, scale.y) and is_equal_approx(scale.y, scale.z), "%s: scaled alike on every axis: %s" % [piece, scale])
		var again: PortalIcon = built_entrance(piece, record)
		check(str(again.get_meta("entrance", "")) == piece and again.extent.is_equal_approx(box), "%s: the same again: %s" % [
			piece, again.extent])
		icon.free()
		again.free()
	var door_icon := PortalIcon.new()
	door_icon.space = &"cave:test"
	root.add_child(door_icon)
	check(door_icon.build_entrance("entrance_cave_door", {"id": &"cave:test", "icon": "cave", "kind": "cave"}, 16.0, 16.0, 1),
		"the cave's door is built")
	var door_names: Array = door_icon.pieces.map(func(each: MeshInstance3D) -> String: return str(each.name))
	var door_box := AABB()
	for each: MeshInstance3D in door_icon.pieces:
		if str(each.name) == "Entrance":
			var part: AABB = each.transform * each.mesh.get_aabb()
			door_box = part if door_box.size == Vector3.ZERO else door_box.merge(part)
	check("Entrance" in door_names and ("Rock" in door_names or "Hill" in door_names) and not "Mouth" in door_names,
		"it stands in the rock of a cave's mouth, the mouth's hole left out: %s" % [door_names])
	check(door_box.size.y <= PortalIcon.CAVE_DOOR_TALL + 0.01 and door_box.position.y < -0.1,
		"no taller than %.1f, its foot sunk into the ground: %s" % [PortalIcon.CAVE_DOOR_TALL, door_box])
	door_icon.free()
	var aside: Dictionary = {"id": id_for("ruin", "entrance_stone_archway"), "icon": "door", "kind": "temple", "name": "Ruined Temple",
		"front_fit": SpaceSchema.spot_fit(Vector2(8.0, 16.0), size, 0.0), "placement": Transform3D.IDENTITY}
	var off: PortalIcon = built_entrance("entrance_stone_archway", aside)
	check(off.extent.get_center().x < -1.0, "with the anchor to one side, the arch stands at that side: %.2f" % off.extent.get_center().x)
	off.free()
	var tower_id: StringName = id_for("tower", "entrance_stone_watchtower")
	var levels: int = 3
	var tower: Dictionary = {"id": tower_id, "icon": "tower", "kind": "tower", "name": "A Tower",
		"front_fit": SpaceSchema.spot_fit(Vector2(0.0, 16.0), Vector2(16.0, 16.0), 0.0),
		"box": {"low": Vector3i.ZERO, "high": Vector3i(0, 0, levels - 1)}}
	var standing: PortalIcon = built_entrance("entrance_stone_watchtower", tower)
	var height: float = PortalIcon.tower_size(16.0, 16.0, levels, false).y
	check(str(standing.get_meta("entrance", "")) == "entrance_stone_watchtower", "the tower is the stone watchtower: %s" % standing.get_meta("entrance", ""))
	check(standing.extent.size.y <= height + 0.001 and absf(standing.extent.size.y - height) < 0.01,
		"as tall as the kit's tower would be: %.2f of %.2f" % [standing.extent.size.y, height])
	check(absf(standing.extent.get_center().x) < 0.001 and absf(standing.extent.position.z + 8.0) < 0.1,
		"across the middle of its footprint, its front on the footprint's front: %s" % standing.extent)
	standing.free()
	tower["model"] = EntranceModels.BUILT
	var kit: PortalIcon = built(tower)
	var kit_names: Array = kit.pieces.map(func(each: MeshInstance3D) -> String: return str(each.name))
	check("Shaft" in kit_names and not kit.has_meta("entrance"), "a tower a hand said \"built\" keeps the kit's shape: %s" % [kit_names])
	kit.free()
	var cave: PortalIcon = built({"id": &"fit:1", "icon": "cave", "kind": "cave", "name": "Ruined Cave", "front_fit": footprint})
	check(not cave.has_meta("entrance") and (cave.has_node("Mouth") or cave.has_node("Pit")), "a cave's mouth stays a hole in the rock: %s" % [
		cave.pieces.map(func(each: MeshInstance3D) -> String: return str(each.name))])
	cave.free()
	var kept: PortalIcon = built({"id": id_for("ruin", "entrance_stone_archway"), "icon": "door", "kind": "temple",
		"name": "Ruined Temple", "front_fit": footprint, "model": EntranceModels.BUILT})
	check(not kept.has_meta("entrance") and not kept.has_meta("model") and not kept.pieces.is_empty(),
		"a hand's \"built\" draws the door as it was")
	kept.free()

func dark_tower(size: Vector2, facing: float = 0.0) -> Dictionary:
	return {"id": &"tower:test:1", "icon": "dark_tower", "kind": "dark tower", "dark": true, "name": "Barracks",
		"front_fit": SpaceSchema.spot_fit(Vector2(0.0, 32.0), size, facing), "footprint_by": "fit",
		"box": {"low": Vector3i.ZERO, "high": Vector3i(0, 0, 2)}}

func dark_keep_checks() -> void:
	var keep: String = "entrance_dark_keep"
	check(DoorLook.pieces_of("dark_keep") == ([keep] as Array[String]) and ResourceLoader.exists(NatureKit.path_of(keep)),
		"the dark keep is installed, the one piece of its look: %s" % [DoorLook.pieces_of("dark_keep")])
	var elsewhere: bool = false
	for look: String in ["ruin", "tower", "evil"]:
		elsewhere = elsewhere or keep in DoorLook.pieces_of(look)
	check(not elsewhere, "the dark keep is of no other look")
	var wide := Vector2(48.0, 48.0)
	check(DoorLook.dark_keep(dark_tower(wide)), "a dark tower on 3 x 3 cells takes the dark keep (the bake's rule)")
	check(DoorLook.dark_keep(dark_tower(wide, 90.0)), "and so it is turned a quarter")
	var small: Array[Dictionary] = [dark_tower(Vector2(16.0, 16.0)), dark_tower(Vector2(48.0, 16.0)), dark_tower(Vector2(32.0, 48.0))]
	var bare: Dictionary = dark_tower(wide)
	bare.erase("front_fit")
	small.append(bare)
	var unfitted: Dictionary = dark_tower(wide)
	unfitted["footprint_by"] = "none"
	small.append(unfitted)
	var inside: Dictionary = dark_tower(wide)
	inside["inside"] = true
	small.append(inside)
	var hand: Dictionary = dark_tower(wide)
	hand["model"] = EntranceModels.BUILT
	small.append(hand)
	for record: Dictionary in small:
		check(not DoorLook.dark_keep(record) or record.has("model"), "a dark tower keeps the slim built tower: footprint %s, by %s, inside %s, model %s" % [
			record.get("front_fit", "none"), record["footprint_by"], record.get("inside", false), record.get("model", "")])
	var icon: PortalIcon = built_entrance(keep, dark_tower(wide))
	var names: Array = icon.pieces.map(func(each: MeshInstance3D) -> String: return str(each.name))
	check(str(icon.get_meta("entrance", "")) == keep and not names.is_empty()
		and names.all(func(label: String) -> bool: return label == "Entrance"),
		"the dark keep is drawn whole, with nothing of the slim tower: %s %s" % [icon.get_meta("entrance", ""), names])
	var box: AABB = icon.extent
	var tallest: float = EntranceModels.tallest_of(keep)
	check(box.size.x <= wide.x + 0.001 and box.size.z <= wide.y + 0.001 and box.size.y <= tallest + 0.001,
		"within its footprint and %.1f tall at the most: %s" % [tallest, box])
	check(box.size.x >= wide.x * 0.3 and box.size.z >= wide.y * 0.3 and box.size.x <= wide.x * 0.4
			and box.size.x >= 1.3 * PortalIcon.tower_size(wide.x, wide.y, 3, false).x,
		"it fills a third of the square, %.1f x %.1f of %s (the slim tower: %.1f across)" % [
		box.size.x, box.size.z, wide, PortalIcon.tower_size(wide.x, wide.y, 3, false).x])
	check(absf(box.position.y) < 0.001, "its lowest point on the ground: %.3f" % box.position.y)
	check(absf(box.position.z + wide.y * 0.5) < 0.001, "its front, the gate's steps, on the footprint's front edge at the anchor: %.3f" % box.position.z)
	check(absf(box.get_center().x) < 0.001, "in the middle across: %.3f" % box.get_center().x)
	var front: Vector3 = icon.pieces[0].transform.basis * Vector3.BACK
	check(front.z < 0.0, "the file's front (+Z, the gate with the steps) faces -Z, the anchor: %s" % front)
	var scale: Vector3 = icon.pieces[0].transform.basis.get_scale()
	check(is_equal_approx(scale.x, scale.y) and is_equal_approx(scale.y, scale.z), "scaled alike on every axis: %s" % scale)
	icon.free()
	var mesh: Mesh = NatureMeshes.mesh(keep)
	var foremost := Vector3(0.0, 0.0, -INF)
	if mesh != null:
		for point: Vector3 in mesh.get_faces():
			if point.z > foremost.z:
				foremost = point
		var size: Vector3 = mesh.get_aabb().size
		check(absf(foremost.x - mesh.get_aabb().get_center().x) < size.x * 0.2 and foremost.y - mesh.get_aabb().position.y < size.y * 0.2,
			"the model's foremost point is the foot of the gate's steps, low in the middle of its front: %s of %s" % [foremost, size])
	else:
		check(false, "the dark keep's mesh loads")
	var slim: PortalIcon = built(dark_tower(Vector2(16.0, 16.0)))
	check(not slim.has_meta("entrance") and not slim.pieces.is_empty() and slim.pieces.all(func(each: MeshInstance3D) -> bool: return str(each.name) != "Entrance"),
		"a dark tower of one cell is drawn as the slim built tower: %s" % [slim.pieces.map(func(each: MeshInstance3D) -> String: return str(each.name))])
	slim.free()

const PLACE_MODELS: Dictionary = {
	"res://assets/town/meshy-elven/Grey_Havens_City.glb": ["town", 3.0, 8.0],
	"res://assets/town/meshy-elven/Ost_in_Edhil_Ruins.glb": ["town", 4.0, 10.0],
	"res://assets/town/meshy-elven/Valinor_Swan_Haven.glb": ["village", 3.0, 8.0],
	"res://assets/town/meshy-elven/Rivendell_House.glb": ["gate", 5.0, 12.0],
	"res://assets/town/meshy-elven/Caras_Galadhon.glb": ["gate", 12.0, 22.0],
	"res://assets/town/meshy-dwarven/Blue_Mountains_Hold.glb": ["town", 12.0, 22.0],
	"res://assets/town/meshy-mannish/Bree_Village.glb": ["town", 3.0, 8.0],
}

func place_model_checks() -> void:
	var size := Vector2(Grid.SIZE, Grid.SIZE)
	for path: String in PLACE_MODELS:
		var row: Array = PLACE_MODELS[path]
		check(OverlaySchema.valid_model(path), "%s is a model a space may name" % path.get_file())
		var icon: PortalIcon = built({"id": &"place:test", "icon": row[0], "kind": "gate", "model": path, "name": "A Place",
			"front_fit": SpaceSchema.spot_fit(Vector2(0.0, 16.0), size, 0.0), "box": {"low": Vector3i.ZERO, "high": Vector3i.ZERO}})
		var names: Array = icon.pieces.map(func(each: MeshInstance3D) -> String: return str(each.name))
		check(str(icon.get_meta("model", "")) == path and not names.is_empty() and names.all(func(label: String) -> bool: return label == "Model"),
			"%s is drawn as its model alone, not as a %s: %s" % [path.get_file(), row[0], names.slice(0, 4)])
		var box: AABB = icon.extent
		check(box.size.x <= size.x + 0.05 and box.size.z <= size.y + 0.05 and maxf(box.size.x, box.size.z) > size.x * 0.8,
			"it fits a cell and fills most of it: %s" % str(box.size))
		check(absf(box.position.y) < 0.05, "it stands on the ground: %.2f" % box.position.y)
		check(box.size.y >= float(row[1]) and box.size.y <= float(row[2]), "it stands %.1f tall (%.0f to %.0f)" % [box.size.y, row[1], row[2]])
		icon.free()
	var plain := PortalIcon.new()
	root.add_child(plain)
	plain.build({"id": &"place:plain", "icon": "town", "model": "res://assets/town/meshy-mannish/Bree_Village.glb",
		"front_fit": SpaceSchema.spot_fit(Vector2(0.0, 16.0), Vector2(Grid.SIZE, Grid.SIZE), 0.0), "box": {"low": Vector3i.ZERO, "high": Vector3i.ZERO}}, {})
	var toned := PortalIcon.new()
	root.add_child(toned)
	toned.build({"id": &"place:toned", "icon": "town", "model": "res://assets/town/meshy-mannish/Bree_Village.glb",
		"front_fit": SpaceSchema.spot_fit(Vector2(0.0, 16.0), Vector2(Grid.SIZE, Grid.SIZE), 0.0), "box": {"low": Vector3i.ZERO, "high": Vector3i.ZERO}},
		{"tint": Color(0.69, 0.67, 0.6), "saturation": 0.2})
	check(not plain.pieces.is_empty() and plain.pieces[0].material_override is StandardMaterial3D, "A model built with no look keeps its file's material")
	var shaded := toned.pieces[0].material_override as ShaderMaterial if not toned.pieces.is_empty() else null
	check(shaded != null and is_equal_approx(float(shaded.get_shader_parameter("saturation")), 0.6),
		"With a place's look it is drawn half way into the land's palette: saturation %s" % [shaded.get_shader_parameter("saturation") if shaded != null else "none"])
	plain.free()
	toned.free()

func in_place_checks() -> void:
	for case: Array in [["Bag End", "a hobbit hole dug into the hill", "smial"], ["A Burrow", "", "smial"], ["Under the Green Bank", "", "smial"],
			["A House", "", "hobbit_house"], ["A Hobbit Cottage", "", "hobbit_house"], ["The Green Dragon Inn", "", "hobbit_house"],
			["The Old Mill", "", "mill"], ["A Barn", "", "barn"], ["A Path", "", ""]]:
		var got: String = DoorLook.house_look("shire", (str(case[0]) + " " + str(case[1])).to_lower())
		check(got == str(case[2]), "Shire %s: %s, not %s" % [case[0], case[2], got])
	check(DoorLook.house_look("eriador", "a hobbit hole") == "smial", "out of the Shire a hobbit's word is still a smial")
	var houses: Array[String] = DoorLook.pieces_of("hobbit_house")
	check(not houses.is_empty(), "the hobbit house has installed pieces")
	for piece: String in houses:
		check(not piece in DoorLook.pieces_of("smial"), "%s is a house above ground, no hole" % piece)
	var one: String = DoorLook.in_place_model("house", "eriador", "A Small Farmhouse", "", "mume:1")
	check(one.begins_with("res://") and ResourceLoader.exists(one), "a building in place takes an installed model: %s" % one)
	check(DoorLook.in_place_model("house", "eriador", "A Small Farmhouse", "", "mume:1") == one, "one building, one model, every time")
	check(DoorLook.path_of_piece(DoorLook.pieces_of("farm")[0]).begins_with("res://"), "a piece's file")
	var farms: Array[String] = []
	for piece: String in DoorLook.pieces_of("farm"):
		farms.append(DoorLook.path_of_piece(piece))
	check(one in farms, "its words name a farm, so a farm's piece: %s" % one)
	check(not DoorLook.in_place_model("house", "eriador", "A Path", "", "mume:1").is_empty(), "a building in place named for its path still takes a model")
	check(DoorLook.in_place_model("house", "eriador", "A Small Farmhouse", "a muddy road runs past the field", "mume:1") == one,
		"its rooms' descriptions do not unmake it: its name's farm")
	var tower: String = DoorLook.in_place_model("tower", "eriador", "An Old Watchtower", "", "mume:2")
	check(tower in DoorLook.pieces_of("tower").map(func(p: String) -> String: return DoorLook.path_of_piece(p)), "a tower in place is a tower: %s" % tower)

func parity_checks() -> void:
	var rows: Array = TypedRead.arr(TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/pool_pick.json"))), "rows")
	check(not rows.is_empty(), "the mirror's rows are read")
	var wrong: Array[String] = []
	for each: Variant in rows:
		var row: Dictionary = TypedRead.dict_of(each)
		var pool: Array[String] = []
		pool.assign(TypedRead.arr(row, "pool"))
		if DoorLook.pool_pick(pool, str(row.get("key", ""))) != str(row.get("pick", "")):
			wrong.append("%s -> %s, not %s" % [row.get("key", ""), DoorLook.pool_pick(pool, str(row.get("key", ""))), row.get("pick", "")])
	check(wrong.is_empty(), "DoorLook.pool_pick() gives the mirror's %d rows as model_pool.pool_pick() does: %s" % [rows.size(), wrong])
	var fits: Array = TypedRead.arr(TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/pool_fitting.json"))), "rows")
	check(not fits.is_empty(), "the storeys filter's rows are read")
	var off: Array[String] = []
	for each: Variant in fits:
		var row: Dictionary = TypedRead.dict_of(each)
		var pool: Array[String] = []
		pool.assign(TypedRead.arr(row, "pool"))
		var want: Array[String] = []
		want.assign(TypedRead.arr(row, "fit"))
		var got: Array[String] = DoorLook.fit_by(pool, int(row.get("storeys", 0)), TypedRead.dict(row, "heights"))
		if got != want:
			off.append("%s at %d -> %s, not %s" % [pool, int(row.get("storeys", 0)), got, want])
	check(off.is_empty(), "DoorLook.fit_by() gives the storeys filter's %d rows as model_pool.fitting() does: %s" % [fits.size(), off])

const HAND_LAYER: String = "res://data/overlays/layout_hand.json"
const MapSource = preload("res://tests/map_source.gd")
const RATCHET: String = "res://tests/drawn_models_ratchet.json"

class MapHolder extends Node3D:
	var catalogue: MapCatalogue
	var overlay: MapOverlay

static func model_lines() -> Dictionary:
	var out: Dictionary = {"rooms": {}, "spaces": {}}
	for layer: Array in [[OverlaySchema.HOUSE_CENSUS_LAYER, "census"], [HAND_LAYER, "hand"]]:
		var data: Dictionary = TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string(str(layer[0]))))
		for section: String in ["rooms", "spaces"]:
			var field: String = "house_model" if section == "rooms" else "model"
			var lines: Dictionary = TypedRead.dict(data, section)
			for key: Variant in lines:
				var path: Variant = TypedRead.dict_of(lines[key]).get(field, "")
				if path is String and (path as String).begins_with("res://"):
					(out[section] as Dictionary)[str(key)] = [path, layer[1]]
	return out

func drawn_checks() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path)
	check(laid.error.is_empty(), "the map is laid out: " + laid.error)
	if not laid.error.is_empty():
		return
	var catalogue: MapCatalogue = laid.catalogue
	var index := BuildingIndex.new()
	index.configure(catalogue)
	var holder := MapHolder.new()
	holder.catalogue = catalogue
	holder.overlay = laid.overlay
	root.add_child(holder)
	var lines: Dictionary = model_lines()
	var started: int = Time.get_ticks_msec()
	var wanted: Dictionary = {}
	for key: String in TypedRead.dict(lines, "rooms"):
		var id: String = RoomKey.resolve(catalogue, key)
		var line: Array = (lines["rooms"] as Dictionary)[key]
		if id.is_empty() or not catalogue.rooms.has(id) or index.key_of(id).is_empty():
			continue
		var building_key: String = index.key_of(id)
		var entry: Dictionary = wanted.get(building_key, {"paths": {}, "by": {}, "label": "%s %s" % [key, catalogue.rooms[id].get("name", "")]})
		(entry["paths"] as Dictionary)[str(line[0])] = true
		(entry["by"] as Dictionary)[str(line[1])] = true
		wanted[building_key] = entry
	var wrong: Array[String] = []
	var drawn: Dictionary = {"hand": 0, "census": 0}
	var reported: Array[String] = []
	for hand_first: bool in [true, false]:
		for building_key: String in wanted:
			var entry: Dictionary = wanted[building_key]
			if (entry["by"] as Dictionary).has("hand") != hand_first:
				continue
			var roof := MapRoof.new()
			roof.map_catalogue = catalogue
			roof.map_overlay = laid.overlay
			holder.add_child(roof)
			roof.build(index.building(building_key), {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY})
			var got: String = str(roof.get_meta("turf_model", "")) if roof.has_meta("turf_model") else ""
			if roof.has_meta(MapRoof.CAPPED_BY):
				reported.append("%s: model over a building capped by rooms not its own, cappers %s" % [entry["label"], roof.get_meta(MapRoof.CAPPED_BY)])
			if roof.has_meta(MapRoof.FRONT_GUESSED):
				reported.append("%s: no way out, the model faces its first open side" % entry["label"])
			if not (entry["paths"] as Dictionary).has(got):
				wrong.append("%s (%s): drawn %s, its lines %s" % [entry["label"], "hand" if hand_first else "census", got if not got.is_empty() else "nothing",
					(entry["paths"] as Dictionary).keys()])
			else:
				drawn["hand" if hand_first else "census"] += 1
			roof.free()
	var ceiling: Dictionary = TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string(RATCHET)))
	print("room models standing by a fallback (%d, reported, FIX.851): %s" % [reported.size(), reported])
	print("room model lines drawn nowhere (%d): %s" % [wrong.size(), wrong])
	check(wrong.size() <= TypedRead.int_of(ceiling, "rooms_not_drawn"), "every room model line stands drawn over its building (hand %d, census %d); drawn nowhere %d, the ceiling %d (%s): %s" % [
		drawn["hand"], drawn["census"], wrong.size(), TypedRead.int_of(ceiling, "rooms_not_drawn"), RATCHET, wrong.slice(0, 12)])
	var layout: MapLayout = catalogue.layout
	var space_wrong: Array[String] = []
	var spaces_drawn: Dictionary = {"hand": 0, "census": 0}
	var not_on_land: int = 0
	var superseded: Array[String] = []
	for hand_first: bool in [true, false]:
		for id: String in TypedRead.dict(lines, "spaces"):
			var line: Array = (lines["spaces"] as Dictionary)[id]
			if (str(line[1]) == "hand") != hand_first:
				continue
			var record: Dictionary = layout.space(StringName(id))
			if record.is_empty() or str(record.get("display", "")) != "portal" or StringName(str(record.get("parent", ""))) != MapLayout.WORLD:
				not_on_land += 1
				continue
			if GemStand.fronts(layout, id):
				var gem: Dictionary = layout.ground.land.surface.socket_of_space(id)
				var view := MapRoomView.new()
				holder.add_child(view)
				view.build_map_room(catalogue, laid.overlay, GemStand.carrier(gem))
				var stood: Node3D = GemStand.stand(view, catalogue)
				if stood == null:
					space_wrong.append("%s (%s): its gem %s stands nothing" % [id, line[1], gem.get("id", "")])
				else:
					spaces_drawn[str(line[1])] += 1
					var files: Array[String] = [NatureKit.path_of(GemStand.piece_of(gem)).get_file().to_lower()]
					for part: Variant in gem.get("parts", []) as Array:
						files.append(NatureKit.path_of(str((part as Dictionary).get("piece", ""))).get_file().to_lower())
					if not str(line[0]).get_file().to_lower() in files:
						superseded.append("%s: %s (gem %s)" % [id, str(line[0]).get_file(), gem.get("id", "")])
				view.free()
				continue
			var made := LocalSpaceRoot.new()
			holder.add_child(made)
			made.configure(catalogue, laid.overlay, StringName(id), index, Vector3i.ZERO, MapLayout.WORLD)
			made.follow("")
			var got: String = drawn_model(made, str(line[0]))
			if got != str(line[0]):
				space_wrong.append("%s (%s): drawn %s, its line %s" % [id, line[1], got if not got.is_empty() else "nothing", str(line[0]).get_file()])
			else:
				spaces_drawn[str(line[1])] += 1
			made.free()
	print("place model superseded by its hand gem (%d, a warning: the line stays the gem's fallback): %s" % [superseded.size(), superseded])
	print("place model lines drawn nowhere (%d): %s" % [space_wrong.size(), space_wrong])
	check(space_wrong.size() <= TypedRead.int_of(ceiling, "places_not_drawn"),
		"every place's model line stands drawn at its world front (hand %d, census %d; %d not world fronts); drawn nowhere %d, the ceiling %d: %s" % [
		spaces_drawn["hand"], spaces_drawn["census"], not_on_land, space_wrong.size(), TypedRead.int_of(ceiling, "places_not_drawn"), space_wrong.slice(0, 12)])
	print("entrance_models_smoke drawn: rooms hand %d census %d, places hand %d census %d, %d ms" % [drawn["hand"], drawn["census"],
		spaces_drawn["hand"], spaces_drawn["census"], Time.get_ticks_msec() - started])
	holder.free()

static func drawn_model(made: Node, want: String) -> String:
	var first: String = ""
	var stack: Array[Node] = [made]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node.has_meta("model"):
			var said: String = str(node.get_meta("model"))
			if said == want:
				return said
			if first.is_empty():
				first = said
		for child: Node in node.get_children():
			stack.append(child)
	return first
