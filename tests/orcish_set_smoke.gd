# tier: map
extends "res://tests/test_support.gd"

# The orcish set (docs/current/assets-and-models.md, "Semantic kits"; the user, 2026-10-08: "Do we have a proper set of things for the
# orcish towns, troll places?"): that every piece made for it is installed AND put to use, so that none sits in a
# folder drawn by nothing.
#
# Without a map:
# - the orcs' wall kit (WallKitRule `orcish`, `orcish_hewn`): its pieces are installed, the hacked wall stands in for
#   the cave kit's in natural rock, its variants are the Red Eye wall and the shored one, its doorway leaves the
#   dwarven doorway's opening and its own iron leaf hangs there; a defiled dwarven hall has three more spoiled walls,
#   a daubed doorway and a pillar wound with chain, and hangs the orcs' leaf on a door named for iron;
# - the props: a barricade 3.6 long, the archway of skulls 3.4 high with a way under it a figure passes.
#
# With --map, under the shipped layers: how many rooms wear each kit and stand each prop (printed; held to a floor,
# so that a rule that stops firing fails), the rooms the pieces were made for (Goblin-town's Barricade in a Passage,
# Moria's Cave of Skulls), and how many doors hang the orcs' leaf.
#
#   ./run.sh --headless --script tests/orcish_set_smoke.gd [-- --map=$(tools/store_paths.py map)]

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	check_kits()
	check_props()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		check_map(map_path)
	print("Orcish set smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)

func check_kits() -> void:
	var hewn_wall: Mesh = CaveKit.mesh("wall", WallKits.base("orcish_hewn"), "orcish_hewn")
	var cave_wall: Mesh = CaveKit.mesh("wall", "natural")
	for kit: String in ["orcish", "orcish_hewn"]:
		var family: String = WallKits.base(kit)
		for piece: String in ["wall", "wall_half", "wall_detail", "gate"]:
			var own: Mesh = CaveKit.mesh(piece, family, kit)
			check(own != null and CaveKit.kit_of(own) in ["orcish", "orcish_hewn"], "%s has its own %s" % [kit, piece])
		var seen: Dictionary = {}
		for n: int in range(300):
			seen[WallKits.variant(kit, "wall_detail", "e%d:+:%.1f" % [n, float(n % 4) * 4.0 - 6.0])] = true
		check(seen.has("orcish/wall-eye") and seen.has("orcish/wall-shored") and seen.has(WallKits.PLAIN),
			"%s's varied walls: the Red Eye, the shored one, and plain: %s" % [kit, seen.keys()])
		var leaf: WallKits.Leaf = WallKits.leaf_of(kit, "irondoor")
		var clear: Vector3 = DoorwayOpenings.clear(WallKits.path_of(kit, "gate").trim_prefix("res://assets/").trim_suffix(".glb"))
		check(leaf != null and leaf.path.ends_with("orcish/door-leaf.glb") and CaveKit.kit_leaf(kit) != null, "%s hangs the orcs' iron leaf" % kit)
		check(leaf != null and leaf.size.x <= clear.x * 2.0 and leaf.size.y <= clear.y, "which passes its doorway's opening: %s in %s" % [leaf.size if leaf != null else Vector3.ZERO, clear])
	check(CaveKit.mesh("wall", "natural", "orcish") != cave_wall and CaveKit.family_of(CaveKit.mesh("wall", "natural", "orcish")) == "natural",
		"The hacked wall stands in for the cave kit's boulders")
	check(CaveKit.kit_of(hewn_wall) == "orcish_hewn" and CaveKit.kit_of(CaveKit.mesh("wall", "natural", "orcish")) == "orcish",
		"one file, two kits: each kit's piece is told as its own, whichever loaded first")
	check(WallKitRule.kit_for("orcish", "", "natural", true) == "orcish" and WallKitRule.kit_for("orcish", "", "worked", true, "", "hewn_rock") == "orcish_hewn",
		"and is worn by what orcs built: natural rock, and worked stone said to be hewn")
	# The defiled dwarven hall.
	var walls: Dictionary = {}
	var gates: Dictionary = {}
	var pillars: Dictionary = {}
	for n: int in range(300):
		walls[WallKits.variant("dwarven_defiled", "wall_detail", "e%d:+:%.1f" % [n, float(n % 4) * 4.0 - 6.0])] = true
		gates[WallKits.variant("dwarven_defiled", "gate", "edge%d" % n)] = true
		pillars[CaveKit.mesh("pillar", "worked", "dwarven_defiled", "room%d" % n)] = true
	for file: String in ["dwarven_defiled/wall-frieze", "dwarven_defiled/wall-niche", "dwarven_defiled/wall-chains"]:
		check(walls.has(file) and ResourceLoader.exists(WallKits.kit_path(file)), "A defiled hall has the wall %s" % file)
	check(gates.has("dwarven/gate") and gates.has("dwarven_defiled/gate") and gates.size() == 2, "its doorways are whole or daubed: %s" % [gates.keys()])
	var pillar_files: Dictionary = {}
	for n: int in range(300):
		pillar_files[WallKits.variant("dwarven_defiled", "pillar", "room%d" % n)] = true
	var told: bool = pillars.keys().all(func(found: Mesh) -> bool: return CaveKit.kit_of(found) == "dwarven_defiled" and CaveKit.piece_of(found) == "pillar")
	check(pillars.size() == 2 and pillar_files.has("dwarven/pillar") and pillar_files.has("dwarven_defiled/pillar") and told,
		"and its pillars the dwarven one or the one wound with chain, by the room: %d, %s" % [pillars.size(), pillar_files.keys()])
	var iron: WallKits.Leaf = WallKits.leaf_of("dwarven_defiled", "irondoor")
	var stone: WallKits.Leaf = WallKits.leaf_of("dwarven_defiled", "stonedoor")
	var plain: WallKits.Leaf = WallKits.leaf_of("dwarven_defiled", "door")
	check(iron != null and iron.path.ends_with("orcish/door-leaf.glb") and stone != null and stone.path.ends_with("dwarven/door-leaf.glb")
		and plain != null and plain.path.ends_with("dwarven/door-leaf-iron.glb"),
		"A defiled hall's iron door is the orcs' leaf, its stone door the slab, any other the iron-bound oak")
	check(WallKits.leaf_of("dwarven", "irondoor").path.ends_with("dwarven/door-leaf-iron.glb"), "A kept hall's iron door stays the dwarves'")

func box_of(holder: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var drawn := child as MeshInstance3D
		var to_holder: Transform3D = NatureMeshes.relative_transform(drawn, holder)
		box = to_holder * drawn.mesh.get_aabb() if first else box.merge(to_holder * drawn.mesh.get_aabb())
		first = false
	return box

func stood(kind: String, appearance: String) -> Node3D:
	var group := Node3D.new()
	root.add_child(group)
	return MapProps.place(group, PropNames.kinds()[kind], appearance, {"position": Vector3.ZERO, "yaw": 0.0}, null)

## The models a kind's orcish look may be, its own first: read from the rule itself (rules.json, kinds.<kind>.appearances
## .orcish: `piece`, then `any`), so the test follows the rules when a kit is retired (the old "chest" went with
## FEAT.399 and the rule's chest_wooden failed the copy kept here). `fallback` (the row's list) where the rule names none.
func orcish_pieces(kind: String, fallback: Array) -> Array:
	var row: Variant = PropNames.kinds().get(kind)
	if not row is Dictionary:
		return fallback
	var row_data: Dictionary = row
	var appearances: Variant = row_data.get("appearances")
	if not appearances is Dictionary:
		return fallback
	var looks: Dictionary = appearances
	var look: Variant = looks.get("orcish")
	if not look is Dictionary:
		return fallback
	var orcish: Dictionary = look
	if str(orcish.get("piece", "")).is_empty():
		return fallback
	var pieces: Array = [str(orcish["piece"])]
	var others: Variant = orcish.get("any", [])
	if others is Array:
		for other: Variant in others:
			if not str(other) in pieces:
				pieces.append(str(other))
	return pieces

func draws(holder: Node3D, piece: String) -> bool:
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).mesh == NatureMeshes.mesh(piece):
			return true
	return false

func check_props() -> void:
	if not NatureKit.available():
		return
	check(PropNames.kinds().has("barricade"), "A barricade is a prop kind")
	var barricade: Node3D = stood("barricade", "")
	var box: AABB = box_of(barricade)
	check(draws(barricade, "orc_barricade") and absf(box.size.x - 4.6) < 0.05 and box.size.y > 1.7 and box.size.y < 2.1 and box.size.z < 3.6,
		"The barricade is the model, 4.6 long, a man's height: %s" % box.size)
	barricade.get_parent().free()
	var arch: Node3D = stood("archway", "skulls")
	box = box_of(arch)
	check(draws(arch, "orc_skull_arch") and not draws(arch, "arch") and absf(box.size.y - 3.4) < 0.05 and box.size.x > 3.0 and box.size.x < 3.7,
		"An archway of skulls is the model, 3.4 high: %s" % box.size)
	arch.get_parent().free()
	var plain: Node3D = stood("archway", "")
	check(not draws(plain, "orc_skull_arch"), "and no other archway is")
	plain.get_parent().free()

	# The orcs' things (stage 2): each kind's `orcish` look is its model, at a size a room takes.
	for row: Array in ORC_LOOKS:
		var thing: Node3D = stood(row[0], "orcish")
		var size: Vector3 = box_of(thing).size
		var pieces: Array = orcish_pieces(str(row[0]), row[1])
		var drawn: bool = false
		for piece: String in pieces:
			drawn = drawn or draws(thing, piece)
		check(drawn and NatureMeshes.mesh(pieces[0]) != null, "An orc hold's %s is %s" % [row[0], pieces[0]])
		check(maxf(size.x, size.z) <= float(row[2]) + 0.05 and size.y <= float(row[3]) + 0.05 and size.y > 0.3,
			"%s at most %.1f across and %.1f high: %s" % [row[0], row[2], row[3], size])
		check(thing.find_children("*", "RoomObjectView", true, false).is_empty(), "and no built shape beside it (%s)" % row[0])
		thing.get_parent().free()
	var pyramid: Node3D = stood("bones", "skulls")
	check(draws(pyramid, "orc_skull_heap") and absf(box_of(pyramid).size.y - 0.9) < 0.05, "Skulls the words stack are the pyramid of skulls, 0.9 high")
	pyramid.get_parent().free()
	var plain_fire: Node3D = stood("campfire", "")
	check(not draws(plain_fire, "orc_firepit"), "A fire elsewhere is not the orcs' firepit")
	plain_fire.get_parent().free()

	# The trolls' things (2026-10-09): each kind's `trollish` look is its model, giant by design and within a room.
	for row: Array in TROLL_LOOKS:
		var thing: Node3D = stood(row[0], "trollish")
		var size: Vector3 = box_of(thing).size
		check(draws(thing, row[1]) and thing.find_children("*", "RoomObjectView", true, false).is_empty(), "A troll den's %s is %s alone" % [row[0], row[1]])
		check(maxf(size.x, size.z) <= float(row[2]) + 0.05 and size.y <= float(row[3]) + 0.05 and size.y > 0.5, "%s at most %.1f across and %.1f high: %s" % [row[0], row[2], row[3], size])
		thing.get_parent().free()
	# What hangs on a wall, where there is none (a kind's `standing`): the gibbet with the body in its cage, the torch
	# on its post, the banner on its pole, ivy on the ground; and a gallows by word.
	for row: Array in [["hanged", "night_gibbet", 3.4], ["torch", "night_torch_post", 2.7], ["banner", "night_banner_pole", 3.0], ["vine", "night_ground_ivy", 0.5]]:
		var spec: Dictionary = MapProps.standing(PropNames.kinds()[row[0]], PropNames.kinds()[row[0]])
		var group := Node3D.new()
		root.add_child(group)
		var thing: Node3D = MapProps.place(group, spec, "", {"position": Vector3.ZERO, "yaw": 0.0}, null)
		check(draws(thing, row[1]) and box_of(thing).size.y <= float(row[2]) + 0.06, "A %s with no wall to hang on stands as %s, %.1f high: %s" % [row[0], row[1], row[2], box_of(thing).size])
		if row[0] == "hanged":
			# The body in the cage is the Meshy hanged corpse (MAPEDIT.18, the user, 2026-10-15: "can we get actual
			# corpses?"), no built figure.
			check(draws(thing, "mapedit_hanged_corpse") and thing.find_children("*", "RoomObjectView", true, false).is_empty(), "the corpse in its cage")
		group.free()
	# At a wall the hanged is the corpse under its rope, its feet off the floor.
	var at_wall: Node3D = stood("hanged", "")
	check(draws(at_wall, "mapedit_hanged_corpse") and box_of(at_wall).size.y < 3.2 and box_of(at_wall).size.y > 2.0, "A hanged body at a wall is the corpse model under its rope: %s" % box_of(at_wall))
	at_wall.get_parent().free()
	var gallows: Node3D = stood("gallows", "")
	check(draws(gallows, "night_gallows") and absf(box_of(gallows).size.y - 4.6) < 0.05, "A gallows is the model, 4.6 high (3.6 until 2026-10-15, MAPEDIT.18: room for a body under its noose)")
	gallows.get_parent().free()
	# A gallows carrying the hanged (MapProps.carried()): the corpse in its noose, its feet just over the platform's top
	# (0.196 of the gallows' 4.6, measured in Blender), the whole within the gallows' height.
	var carrying: Dictionary = (PropNames.kinds()["gallows"] as Dictionary).duplicate(true)
	carrying["pieces"] = (carrying["pieces"] as Array) + (carrying["carries"]["hanged"]["pieces"] as Array)
	var carrier_group := Node3D.new()
	root.add_child(carrier_group)
	var hanging: Node3D = MapProps.place(carrier_group, carrying, "", {"position": Vector3.ZERO, "yaw": 0.0}, null)
	var feet: float = INF
	for node: Node in hanging.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		if drawn.mesh == NatureMeshes.mesh("mapedit_hanged_corpse"):
			feet = minf(feet, (NatureMeshes.relative_transform(drawn, hanging) * drawn.mesh.get_aabb()).position.y)
	check(feet > 0.196 * 4.6 + 0.03 and feet < 0.196 * 4.6 + 0.4 and absf(box_of(hanging).size.y - 4.6) < 0.05,
		"The gallows' corpse hangs with its feet just clear of the platform (%.2f over %.2f)" % [feet, 0.196 * 4.6])
	carrier_group.free()
	check(NatureMeshes.mesh("night_crag_foot") != null and NatureKit.height_of("night_crag_foot") > 0.5, "The crag foot is installed (a tower's standing is to take it)")
	var brazier: Node3D = stood("torch", "brazier")
	check(draws(brazier, "night_brazier") or not brazier.find_children("*", "MeshInstance3D", true, false).is_empty(), "A brazier is the large ground brazier or a hanging basket")
	brazier.get_parent().free()

## kind, its trollish model, its widest and tallest in metres.
const TROLL_LOOKS: Array = [["bones", "night_troll_bone_heap", 1.9, 1.0], ["throne", "night_troll_seat", 3.0, 2.6], ["chair", "night_troll_seat", 2.2, 1.9],
	["weapon_rack", "night_troll_clubs", 1.8, 2.2], ["campfire", "night_troll_cooking_pit", 2.3, 1.8], ["cauldron", "night_troll_cooking_pit", 2.1, 1.6],
	["table", "night_troll_table", 3.0, 1.3], ["bed", "night_troll_bed", 2.4, 0.95], ["bedroll", "night_troll_bed", 2.4, 0.95]]

## kind, the models its orcish look may be (the first the orcs' own), its widest and tallest in metres.
const ORC_LOOKS: Array = [["campfire", ["orc_firepit"], 1.7, 1.6], ["bed", ["orc_pallet"], 2.0, 1.0], ["bedroll", ["orc_fur_heap"], 1.7, 0.9],
	["weapon_rack", ["orc_weapon_rack"], 2.0, 1.9], ["banner", ["orc_banner"], 1.2, 2.5], ["pennant", ["orc_banner"], 1.2, 2.3],
	["cauldron", ["orc_cauldron"], 1.2, 1.1], ["cage", ["orc_cage"], 1.5, 1.7], ["altar", ["orc_altar"], 1.2, 1.1],
	["chest", ["orc_junk_heap"], 1.6, 0.8], ["table", ["orc_table"], 2.0, 0.9],
	["bunk", ["orc_bunks"], 2.0, 1.85], ["chair", ["orc_stool"], 0.7, 0.65]]

## The floors under the shipped layers on adra.xml of 2026-10-08, a little under what was counted (the map grows).
## 2026-10-09: the place readings say many orc rooms were cut by hand (`masonry: hewn`), which wear the hacked kit:
## orcish 162 to about 130, orcish_hewn 26 to about 140.
const KIT_FLOORS: Dictionary = {"orcish": 110, "orcish_hewn": 110, "dwarven_defiled": 120}

func check_map(map_path: String) -> void:
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, preload("res://tests/map_source.gd").layers())
	check(result.error.is_empty(), "The map loads: %s" % result.error)
	if not result.error.is_empty():
		return
	var map: MapCatalogue = result.catalogue
	var wearing: Dictionary = {}
	var by_region: Dictionary = {}
	var barricades: PackedStringArray = []
	var skull_arches: PackedStringArray = []
	var orc_leaves: PackedStringArray = []
	var living: int = 0
	var outer_rooms: Dictionary = {}
	var looks: Dictionary = {}
	var pyramids: PackedStringArray = []
	for id: String in map.room_table.ids():
		var patch: Dictionary = result.overlay.resolve(map, id)
		var kit: String = str(patch.get("wall_kit", ""))
		var label: String = "%s %s" % [id, map.room_table.name_of(id)]
		# Rooms with a side no room stands across: their outer face there is bare (WallKits.outside_kit()).
		if not kit.is_empty():
			for side: int in range(4):
				if map.layout.beside(id, side).is_empty():
					outer_rooms[kit] = int(outer_rooms.get(kit, 0)) + 1
					break
		if kit in KIT_FLOORS:
			wearing[kit] = int(wearing.get(kit, 0)) + 1
			var where: String = "%s/%s" % [kit, result.overlay.region_of(map, id)]
			by_region[where] = int(by_region.get(where, 0)) + 1
			for direction: String in map.exits_of(id):
				var called: String = MapPresentation.door_name(map, id, direction)
				var leaf: WallKits.Leaf = WallKits.leaf_of(kit, called) if not called.is_empty() else null
				# A door in a side that says it is one: a crack, a slab of rock or a trapdoor is drawn otherwise.
				var a_door: bool = direction in ["north", "east", "south", "west"] and (called.contains("door") or called.contains("gate") or called.contains("eye"))
				if a_door and leaf != null and leaf.path.ends_with("orcish/door-leaf.glb"):
					orc_leaves.append("%s %s (%s)" % [label, direction, called])
		var said: Variant = patch.get("materials")
		if said is Dictionary and str(said.get("culture", "")) == "orcish" and str(said.get("walls", "")) == "living_rock":
			living += 1
			# Unless its place's reading says the room was cut by hand (`masonry: hewn` in data/overlays/readings_places.json,
			# the user, 2026-10-08: "push all the readings"): the place reading read the whole place and wins, and the orcs'
			# kit for cut rock is what it is drawn in (MapOverlay.resolve()) -- unless the room's own words say its living rock was
			# never cut, which win over the reading's `hewn` (MaterialRule.uncut_masonry(), FIX.476; the user, 2026-11-13: "words decide the look").
			var stated: Variant = result.overlay.data["rooms"].get(id)
			var cut: bool = stated is Dictionary and MaterialRule.uncut_masonry(said, str(map.field(id, "description", "")),
				str((stated as Dictionary).get("masonry", ""))) == "hewn"
			check(kit.begins_with("orcish_hewn") if cut else kit.is_empty(),
				"A cave of living rock orcs live in keeps the cave's walls, or the hacked ones where a reading says it was cut: %s (%s)" % [label, kit])
		var builders: String = PlacePeople.kit_culture(map, id)
		var holds: bool = builders == "orcish" or (said is Dictionary and str(said.get("state", "")) == "defiled" and builders != "trollish")
		for name: String in result.overlay.room_props(map, id):
			var thing_kind: String = PropNames.kind_of(name)
			if holds and PropNames.appearance_of(name).is_empty() and (PropNames.kinds()[thing_kind].get("appearances", {}) as Dictionary).has("orcish"):
				looks[thing_kind] = int(looks.get(thing_kind, 0)) + 1
			if name.begins_with("bones:skulls"):
				pyramids.append(label)
			if PropNames.kind_of(name) == "barricade":
				barricades.append(label)
			elif PropNames.kind_of(name) == "archway" and PropNames.appearance_of(name) == "skulls":
				skull_arches.append(label)
	print("orcish set: props in the orcs' looks, by kind: %s; pyramids of skulls: %s" % [looks, pyramids])
	# How many rooms stand each prop in the orcs' look, how many a barricade and how many an archway of skulls are printed above, no
	# longer checked: the props layer carries the kinds the readings name, without looks (FEAT.126 stage 5 resolves them from
	# the material), so those counts are the data's, not a rule. The pieces themselves are checked on synthetic rooms above.
	print("orcish set: rooms wearing %s; by region %s" % [wearing, by_region])
	print("orcish set: rooms with an outer face nobody stands behind, by kit: %s" % [outer_rooms])
	print("orcish set: %d rooms of living rock keep the cave kit; %d barricades: %s" % [living, barricades.size(), barricades])
	print("orcish set: archways of skulls: %s" % [skull_arches])
	print("orcish set: %d doors hang the orcs' leaf: %s" % [orc_leaves.size(), orc_leaves])
	for kit: String in KIT_FLOORS:
		check(int(wearing.get(kit, 0)) >= int(KIT_FLOORS[kit]), "At least %d rooms wear %s: %d" % [KIT_FLOORS[kit], kit, int(wearing.get(kit, 0))])
	check(orc_leaves.size() >= 5, "Doors of orc holds hang the orcs' iron leaf: %d" % orc_leaves.size())
	for hung: String in orc_leaves:
		check(not hung.contains("wood") and not hung.contains("board") and not hung.contains("rock"), "but no door said to be of wood or rock: %s" % hung)
