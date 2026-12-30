class_name DoorLook
extends RefCounted

const LEAVES: Array[String] = ["none", "plank", "pair", "field_gate", "palisade_gate", "timber_gate", "iron_gate", "portcullis", "kit",
	"slab", "furniture", "cloth", "thicket", "branches", "log", "boulder", "heap", "plug", "burrow", "inlay", "rockdoor"]
const VERTICAL_LEAVES: Array[String] = ["hatch", "trapdoor", "carpet", "growth", "boulder", "coffin", "altar"]
const MATERIALS: Array[String] = ["timber", "iron", "stone", "marble", "granite", "rock", "growth", "cloth", "earth"]
const FOUND_LEAVES: Array[String] = ["branches", "boulder", "rock", "stonedoor"]
const MADE_LOOKS: Array[String] = ["growth", "rock", "ground", "fence", "log", "cloth", "barred", OverlaySchema.DOOR_LOOK_INLAY,
	OverlaySchema.DOOR_LOOK_ROCKDOOR]
const HEAP_NAMES: String = "(rocks|boulders|rubble|rockslide|rockfall|debris|scree|stones|pebbles|piles?|garbage|bones|detritus|collapse)$|^(rubble|rockslide|rockfall|loose|crumbled)"
const BANK_LEAVES: Array[String] = ["heap", "boulder"]
const PLANK_LIDS: Array[String] = ["hatch", "trapdoor"]
const GATE_LEAVES: Array[String] = ["field_gate", "palisade_gate"]
const LOG_LENGTH := Vector2(9.0, 11.5)
const LOG_THICK := Vector2(1.0, 1.35)
const IRON_KEY: String = "cave_mouth.IRON_WORDS"
const SEEN_FAMILIES: Array[String] = ["gate", "iron_gate", "grate", "portcullis"]
const NAME_FAMILIES: Array[Array] = [
	["portcullis", "portcullis"],
	["grate", "gra(?:te|ting)|grill"],
	["iron_gate", "iron(?:bar|gate|door|lock)|^bars?$|^barred|iron ?(?:bar|gate|door)|^cages?$"],
	["trapdoor", "trap ?door|hatch"],
	["archway", "^(?:arch|archway|gateway|(?:oaken|stone) ?arch|arched ?(?:opening|doorway))$"],
	["curtain", "curtain|drape|tent ?flap"],
	["gate", "^(?:gates?|(?:iron|wooden|timber|large|big|heavy|great|tall|water|castle|city|main|outer|inner|old) ?gates?)$"],
]
const KIND_FAMILIES: Dictionary = {"gate": "gate", "gate_in_fence": "gate", "wicket": "gate", "grate": "grate", "portcullis": "portcullis",
	"trapdoor": "trapdoor", "hatch": "trapdoor", "archway": "archway", "gap_in_hedge": "gap_in_hedge", "curtain": "curtain",
	"tent_flap": "curtain", "hole_in_fence": "gap_in_hedge"}
const BARS_WORDS: String = "iron|bars|barred|grate|grating|grille|portcullis"

const OPEN_KINDS: Array[String] = ["door", "gate", "gate_in_fence", "wicket", "grate", "portcullis"]

const NAMED_OPENINGS: Array[String] = ["doorway", "curtain"]
const CLOTH_OPENING_WORDS: String = "curtain|drape|flap"

const CITY_PIECES: Array[String] = ["town", "village"]

static func of(facts: Dictionary) -> Dictionary:
	var by: Dictionary = {}
	var door: Dictionary = facts.get("door", {})
	var picked: Dictionary = leaf_of(facts, by)
	var look: Dictionary = {"leaf": str(picked["leaf"])}
	var read: String = str(read_of(facts).get("family", ""))
	if not read.is_empty():
		look["read"] = read
	for extra: String in ["kit", "model"]:
		if not str(picked.get(extra, "")).is_empty():
			look[extra] = str(picked[extra])
	look["material"] = material_of(facts, look["leaf"], by)
	var name: String = str(door.get("named", "")) if str(facts.get("vertical", "")).is_empty() else str(door.get("called", door.get("named", "")))
	if look["leaf"] == "furniture":
		var spec: Dictionary = furniture_of(name)
		look["piece"] = str(spec["piece"])
		look["piece_size"] = {"width": spec["width"], "height": spec["height"], "depth": spec["depth"], "lie": spec["lie"]}
		by["piece"] = "the name's word among FURNITURE_PIECES (%s)" % (str(spec["words"]) if not str(spec["words"]).is_empty() else "none: the crate")
	if look["leaf"] in ["cloth", "carpet"]:
		look["cloth"] = cloth_of(name)
		by["cloth"] = "the name %s: %s (cloth_of(), room_doors.CLOTH_FLAT)" % [name, look["cloth"]]
	var growth: Dictionary = growth_of(facts, look["leaf"], by)
	if not growth.is_empty():
		look["growth"] = growth
	var lying: Dictionary = log_of(facts, look["leaf"], by)
	if not lying.is_empty():
		look["log"] = lying
	look["faces"] = faces_of(facts, by)
	look["walled"] = walled_of(facts, by)
	look["cover"] = cover_of(facts, by)
	look["secret"] = secret_of(facts, by)
	look["hidden"] = hidden_of(facts, by)
	look["described"] = described_openly(facts, by)
	var found: Dictionary = found_of(facts, by, str(look["leaf"])) if opening_leaf(facts).is_empty() else {}
	look["found_leaf"] = str(found.get("leaf", ""))
	look["found_material"] = str(found.get("material", ""))
	look["palisade"] = int(facts.get("palisade", 0))
	by["palisade"] = "Settlements.palisade_gate() of the face: 0 none, 1 a town's palisade gate, 2 one the town names, %d a palisade ring's gate between towers" % Settlements.PALISADE_RING_GATE
	look["named"] = str(door.get("named", ""))
	by["named"] = "EdgeWays.door() named: the name the look is read from (DoorLook.door_named())"
	look["by"] = by
	return look


static func made_of(facts: Dictionary) -> String:
	var door: Dictionary = facts.get("door", {})
	var family: String = str(door.get("family", ""))
	if str(door.get("look", "")) in OverlaySchema.INLAID_LOOKS:
		return str(door["look"])
	if dressed(facts):
		if family.is_empty() and str(door.get("look", "")) in ["cloth", "barred"]:
			return str(door["look"])
		if family == "growth" and str((door.get("growth", {}) as Dictionary).get("style", "")) != "branches":
			return ""
		if family == "rock" and not MapPresentation.door_wall(str(door.get("named", ""))):
			return ""
		return family
	var look: String = str(door.get("look", ""))
	return look if look in MADE_LOOKS else family

static func dressed(facts: Dictionary) -> bool:
	var kind: String = str(facts.get("side_kind", ""))
	return kind == "stone" or (kind == "rock" and not str((facts.get("kit", {}) as Dictionary).get("kit", "")).is_empty())

static func kit_walled(facts: Dictionary, face: String = "kit") -> bool:
	return not (facts.get(face, {}) as Dictionary).is_empty() and not str(facts.get("side_kind", "")) in ["hedge", "fence"]

static func family_in_wall(facts: Dictionary) -> String:
	var made: String = made_of(facts)
	if not kit_walled(facts):
		return made
	var door: Dictionary = facts.get("door", {})
	var entry: Dictionary = facts.get("entry", {})
	var named: String = str(door.get("named", ""))
	if made == "rock" and MapPresentation.door_wall(named):
		return "wall"
	if not made in ["furniture", "cloth"] and not entry.is_empty() \
			and (MapPresentation.seamless_door(entry) or int(entry.get("shown_face", 0)) != 0):
		return "wall"
	return made

static func leaf_of(facts: Dictionary, by: Dictionary) -> Dictionary:
	var door: Dictionary = facts.get("door", {})
	var vertical: String = str(facts.get("vertical", ""))
	if not vertical.is_empty():
		return {"leaf": vertical_leaf(str(door.get("family", "")), str(door.get("called", "")), vertical, by)}
	var made: String = made_of(facts)
	var called: String = str(door.get("called", door.get("named", "")))
	var named: String = str(door.get("named", ""))
	var secret: bool = bool(door.get("secret", false))
	var walled: bool = kit_walled(facts)
	var kind: String = str(facts.get("side_kind", ""))
	if bool(facts.get("city_gate", false)):
		by["leaf"] = "a way into a town or village drawn as its model: the model has a gate in its own wall, no leaf of the side's"
		return {"leaf": "none"}
	if bool(facts.get("stated_open", false)):
		by["leaf"] = "a hand states the hidden door's side open (`boundaries` none): no leaf, the way is walked through"
		return {"leaf": "none"}
	if str(door.get("leaf_said", "")) == "plank":
		by["leaf"] = "a hand's door_leaves: plank (MapPresentation.stated_leaf())"
		return {"leaf": "plank"}
	var opening: String = opening_leaf(facts)
	if not opening.is_empty():
		by["leaf"] = "the room's own words name the opening: %s, no door (named_opening())" % ("a hanging" if opening == "cloth" else "a doorway")
		return {"leaf": opening}
	if made in OverlaySchema.INLAID_LOOKS:
		by["leaf"] = "the look %s: a hidden door in a smooth rock face (MAPEDIT.77 c)" % made
		return {"leaf": made}
	var seen: Dictionary = seen_leaf(facts, kind, by)
	if not seen.is_empty():
		return seen
	var in_wall: String = family_in_wall(facts)
	if walled and in_wall in ["wall", "furniture", "cloth"]:
		var leaf: String = {"wall": "slab", "furniture": "furniture", "cloth": "cloth"}[in_wall]
		by["leaf"] = "in a kit wall, a door that is %s: no arch (RoomDoors.leaf_family())" % in_wall
		return {"leaf": leaf, "model": str(facts.get("model", ""))}
	var said: Dictionary = read_leaf(facts, made, kind, by)
	if not said.is_empty():
		return said
	if walled:
		return arch_leaf(facts, made, called, secret, by)
	var gate_of: int = int(facts.get("palisade", 0))
	var inside: bool = bool(facts.get("inside_fence", false)) and made.is_empty()
	if (made == "fence" or inside) and (kind == "fence" or gate_of > 0):
		var gate_by: String = "the town's model stands on the other face: the gate of this face's own fence" if inside else "a door built in the country in a fence side"
		by["leaf"] = "%s%s" % [gate_by, " (Settlements.palisade_gate() %d)" % gate_of if gate_of > 0 else ""]
		var staked: bool = inside and bool(facts.get("gem_palisade", false))
		if staked:
			by["leaf"] = "%s, of the palisade this space's gem states" % by["leaf"]
		return {"leaf": "palisade_gate" if gate_of > 0 or staked else "field_gate"}
	if kind == "hedge" and bool(facts.get("hedge_gate", false)):
		by["leaf"] = "a door the side's words call a gate in a hedge (MapPresentation.side_style() gate)"
		return {"leaf": "field_gate"}
	match made:
		"ground":
			by["leaf"] = "the mouth of a burrow or a den (look ground)"
			return {"leaf": "burrow"}
		"rock":
			var heap: bool = heap_of(door)
			by["leaf"] = "a door of rock out of doors: %s" % ("a heap of stones by a name of it (HEAP_NAMES)" if heap else "a boulder of the bank")
			return {"leaf": "heap" if heap else "boulder"}
		"log":
			by["leaf"] = "a fallen tree across the way (look log)"
			return {"leaf": "log"}
		"growth":
			var branches: bool = str((door.get("growth", {}) as Dictionary).get("style", "")) == "branches"
			by["leaf"] = "a way through growth: %s (MapPresentation.growth_look() style)" % ("cut branches" if branches else "a thicket")
			return {"leaf": "branches" if branches else "thicket"}
		"cloth":
			by["leaf"] = "a hanging over the gap (look cloth)"
			return {"leaf": "cloth", "model": str(facts.get("model", ""))}
		"barred":
			by["leaf"] = "a door of bars (look barred)"
			return {"leaf": "iron_gate"}
	by["leaf"] = "no kit wall, nothing natural: a plain plank door between posts (WayObject.leaf_node())"
	return {"leaf": "plank"}

const PICTURE_AREAS: Array[String] = ["moria"]

static func pictured(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	if catalogue == null or not catalogue.room_table.has(id):
		return false
	var rooms: Array = [id]
	rooms.append_array(catalogue.known_outgoing(id, direction))
	for room: Variant in rooms:
		var area: String = str(catalogue.field(str(room), "area", "")).to_lower()
		for named: String in PICTURE_AREAS:
			if area.contains(named):
				return true
	return false

static func arch_leaf(facts: Dictionary, made: String, called: String, secret: bool, by: Dictionary) -> Dictionary:
	var door: Dictionary = facts.get("door", {})
	var kit: String = str(facts.get("face_kit", (facts.get("kit", {}) as Dictionary).get("kit", "")))
	if made == "rock" and bool(facts.get("plug", false)):
		by["leaf"] = "a vast place's boulder door in its rock (MapPresentation.boulder_door())"
		return {"leaf": "plug"}
	if made == "growth" and str((door.get("growth", {}) as Dictionary).get("style", "")) == "branches":
		by["leaf"] = "a door named for branches in an arch: cut branches heaped across it (MAPEDIT.133)"
		return {"leaf": "branches"}
	if made in ["growth", "ground"]:
		by["leaf"] = "a tangle of roots or growth in the rock's own arch"
		return {"leaf": "thicket"}
	if made == "rock":
		var heap: bool = heap_of(door)
		by["leaf"] = "%s in the cave's own arch" % ("a heap of stones by a name of it (HEAP_NAMES)" if heap else "a boulder")
		return {"leaf": "heap" if heap else "boulder"}
	if made == "barred":
		by["leaf"] = "a door of iron bars in the arch (look barred)"
		return {"leaf": "iron_gate"}
	if not WallKits.hangs_leaf(kit):
		by["leaf"] = "the kit %s carries its own doors in its doorway: no leaf (WallKits.hangs_leaf())" % kit
		return {"leaf": "none"}
	if not secret and WallKitRule.look_leaf(str(facts.get("wall_look", "")), called) != null:
		by["leaf"] = "the %s walls' own gate (WallKitRule.look_leaf()): the room's look says the door, before its kit's default leaf" % str(facts.get("wall_look", ""))
		return {"leaf": "timber_gate"}
	var own: WallKits.Leaf = WallKits.leaf_of(kit, "" if secret else called)
	if own != null:
		by["leaf"] = "the kit %s's own leaf%s (WallKits.leaf_of())" % [kit, " pair" if own.pair else ""]
		return {"leaf": "pair" if own.pair else "kit", "kit": kit}
	by["leaf"] = "the dungeon kit's plain leaf in the arch (no kit leaf of %s)" % (kit if not kit.is_empty() else "the face")
	return {"leaf": "kit", "kit": kit}

static func read_of(facts: Dictionary) -> Dictionary:
	var door: Dictionary = facts.get("door", {})
	var reading: Dictionary = facts.get("reading", {})
	var vertical: bool = not str(facts.get("vertical", "")).is_empty()
	var name: String = str(door.get("called", door.get("named", ""))) if vertical else str(door.get("named", ""))
	var lowered: String = name.to_lower()
	for row: Array in NAME_FAMILIES:
		if WordLists.compiled(str(row[1])).search(lowered) != null:
			return {"family": str(row[0]), "by": "the door's name \"%s\"" % name, "named": true}
	if not name.is_empty() and lowered != "door" and lowered != "doors" and (MapPresentation.door_family(lowered) != "" \
			or MapPresentation.material_door(lowered) or MapPresentation.stone_door(lowered)):
		return {}
	var kind: String = str(reading.get("kind", ""))
	var family: String = str(KIND_FAMILIES.get(kind, ""))
	if family.is_empty():
		return {}
	var row_words: String = ("%s %s" % [reading.get("look", ""), reading.get("material", "")]).to_lower()
	if family == "gate" and WordLists.compiled(BARS_WORDS).search(row_words) != null:
		family = "iron_gate"
	return {"family": family, "by": "the reading's exit kind %s (%s)" % [kind, row_words.strip_edges()]}

static func seen_leaf(facts: Dictionary, kind: String, by: Dictionary) -> Dictionary:
	var read: Dictionary = read_of(facts)
	var family: String = str(read.get("family", ""))
	if not family in SEEN_FAMILIES:
		return {}
	var leaf: String = ""
	match family:
		"iron_gate", "grate":
			leaf = "iron_gate"
		"portcullis":
			leaf = "portcullis"
		"gate":
			if kind in ["fence", "hedge"] or bool(facts.get("hedge_gate", false)):
				leaf = "palisade_gate" if int(facts.get("palisade", 0)) > 0 else "field_gate"
			elif int(facts.get("palisade", 0)) > 0 and not kit_walled(facts):
				leaf = "palisade_gate"
			elif kit_walled(facts) and bool(read.get("named", false)):
				var door: Dictionary = facts.get("door", {})
				var own: Dictionary = arch_leaf(facts, "", str(door.get("called", door.get("named", ""))), false, by)
				by["leaf"] = "read as a gate: %s; %s" % [str(read.get("by", "")), str(by.get("leaf", ""))]
				return own
			elif kit_walled(facts) or kind == "stone":
				leaf = "timber_gate"
			else:
				leaf = "field_gate"
	by["leaf"] = "read as %s: %s (seen_leaf(), FIX.512)" % [family, str(read.get("by", ""))]
	return {"leaf": leaf}

static func read_leaf(facts: Dictionary, made: String, kind: String, by: Dictionary) -> Dictionary:
	var read: Dictionary = read_of(facts)
	var family: String = str(read.get("family", ""))
	if family.is_empty() or family in SEEN_FAMILIES or (not made.is_empty() and made != "barred") \
			or bool((facts.get("door", {}) as Dictionary).get("secret", false)):
		return {}
	var leaf: String = ""
	match family:
		"trapdoor":
			leaf = "plank"
		"archway", "gap_in_hedge":
			leaf = "none"
		"curtain":
			leaf = "cloth"
	by["leaf"] = "read as %s: %s (read_of())" % [family, str(read.get("by", ""))]
	return {"leaf": leaf}

static func vertical_leaf(family: String, name: String, direction: String, by: Dictionary) -> String:
	var lowered: String = name.to_lower()
	match family:
		"growth":
			by["leaf"] = "a way up or down closed by growth: a clump of it over the hole"
			return "growth"
		"rock":
			by["leaf"] = "a way up or down closed by rock: a boulder over the shaft"
			return "boulder"
		"cloth":
			by["leaf"] = "a way up or down under a carpet or a rug"
			return "carpet"
		"furniture":
			if WordLists.rx("room_exits.COFFIN").search(lowered) != null:
				by["leaf"] = "a way under a coffin (room_exits.COFFIN)"
				return "coffin"
			if lowered.contains("altar"):
				by["leaf"] = "a way under an altar"
				return "altar"
	if WordLists.rx("ground_ways.PATH_NAMES").search(lowered) != null:
		by["leaf"] = "a way up or down the door calls a path: the way itself, no lid over it"
		return "none"
	by["leaf"] = "the plank lid between rails over a way %s" % direction
	return "hatch" if direction == "up" else "trapdoor"

static func heap_of(door: Dictionary) -> bool:
	var names: Array = (door.get("names", []) as Array).duplicate()
	names.append(door.get("named", ""))
	for name: Variant in names:
		if heap_named(str(name if name != null else "")):
			return true
	return false

static func heap_named(name: String) -> bool:
	return not name.is_empty() and WordLists.compiled(HEAP_NAMES).search(name.to_lower()) != null


const FURNITURE_PIECES: Array[Dictionary] = [
	{"words": "bookcase|bookshel|shel|cabinet|cupboard|wardrobe|closet|dresser|(?:wine|weapon)racks?$", "piece": "shelf", "width": 0.9, "height": 3.2, "depth": 0.4, "lie": 0},
	{"words": "barrel|cask|firkin|keg", "piece": "barrel_wood", "width": 0.8, "height": 0.0, "depth": 0.4, "lie": 1},
	{"words": "coffin|sarcophag|tomb", "piece": "coffin", "width": 0.42, "height": 2.3, "depth": 0.4, "lie": 2},
	{"words": "altar", "piece": "altar_stone", "width": 0.75, "height": 1.1, "depth": 0.4, "lie": 0},
	{"words": "desk|table", "piece": "table", "width": 0.8, "height": 0.95, "depth": 0.4, "lie": 0},
	{"words": "statu|sculpt|idol|effigy", "piece": "statue", "width": 0.6, "height": 2.6, "depth": 0.5, "lie": 0},
	{"words": "pillar|column", "piece": "column", "width": 0.6, "height": 3.2, "depth": 0.5, "lie": 0},
	{"words": "fireplace|hearth", "piece": "hearth", "width": 0.9, "height": 1.6, "depth": 0.5, "lie": 0},
	{"words": "", "piece": "crate", "width": 0.45, "height": 1.3, "depth": 0.4, "lie": 0},
]
const CLOTHS: Array[String] = ["web", "woven", "hide", "folded"]

static func furniture_of(name: String) -> Dictionary:
	var lowered: String = RoomWords.normalize(name)
	for spec: Dictionary in FURNITURE_PIECES:
		var words: String = spec["words"]
		if not words.is_empty() and WordLists.compiled(words).search(lowered) != null:
			return spec
	return FURNITURE_PIECES[FURNITURE_PIECES.size() - 1]

static func cloth_of(name: String) -> String:
	var lowered: String = name.to_lower()
	if lowered.contains("web"):
		return "web"
	if WordLists.rx("room_doors.CLOTH_FLAT").search(lowered) != null:
		return "woven"
	if lowered.ends_with("hide") or lowered.ends_with("fur"):
		return "hide"
	return "folded"


static func material_of(facts: Dictionary, leaf: String, by: Dictionary) -> String:
	var door: Dictionary = facts.get("door", {})
	var name: String = str(door.get("named", "")).to_lower()
	var kit: Dictionary = facts.get("kit", {})
	if leaf == "none":
		by["material"] = "no leaf hangs"
		return ""
	if MapPresentation.stone_door(name):
		by["material"] = "the name's stone (map_presentation.STONE_DOOR)"
		return "marble" if name.begins_with("marble") else ("granite" if name.begins_with("granite") else "stone")
	if str(read_of(facts).get("family", "")) in ["iron_gate", "grate", "portcullis"] and leaf in ["iron_gate", "portcullis", "hatch", "trapdoor"]:
		by["material"] = "bars: %s (read_of())" % str(read_of(facts).get("by", ""))
		return "iron"
	if MapPresentation.material_door(name):
		by["material"] = "the name's material (map_presentation.MATERIAL_DOOR)"
		return "timber" if WallKitRule.wooden_name(name) else "iron"
	if leaf in ["iron_gate", "portcullis"] or (not name.is_empty() and WordLists.rx(IRON_KEY).search(name) != null):
		by["material"] = "bars or a metal by the name (%s)" % IRON_KEY
		return "iron"
	var made: String = {"thicket": "growth", "branches": "growth", "log": "growth", "growth": "growth", "boulder": "rock",
		"heap": "rock", "plug": "rock", "inlay": "rock", "rockdoor": "rock", "burrow": "earth", "cloth": "cloth", "carpet": "cloth"}.get(leaf, "")
	if not made.is_empty():
		by["material"] = "the leaf %s" % leaf
		return made
	if leaf in ["slab", "kit", "pair"] and (str(kit.get("family", "")) == "natural" or str(door.get("family", "")) == "rock"):
		by["material"] = "a leaf of the wall's natural rock (the face's kit family)"
		return "rock"
	if leaf == "slab" or (leaf in ["kit", "pair"] and (WallKits.stone_leaf(str(facts.get("face_kit", kit.get("kit", "")))) \
			or str(door.get("family", "")) == "wall")):
		by["material"] = "a leaf of the wall's dressed stone"
		return "stone"
	if str(facts.get("wall_look", "")) == MaterialRule.EARTH and leaf == "plank":
		by["material"] = "a plank door in walls of earth"
		return "timber"
	by["material"] = "a built leaf of wood"
	return "timber"

static func growth_of(facts: Dictionary, leaf: String, by: Dictionary) -> Dictionary:
	var door: Dictionary = facts.get("door", {})
	if not leaf in ["thicket", "branches", "growth"] or not door.has("growth"):
		return {}
	var said: Dictionary = door["growth"]
	by["growth"] = "MapPresentation.growth_look() of the door's name and the rooms' words (%s)" % str(said.get("origin", ""))
	return said

static func log_of(facts: Dictionary, leaf: String, by: Dictionary) -> Dictionary:
	if leaf != "log":
		return {}
	var big: bool = bool(facts.get("log_big", false))
	by["log"] = "the fallen tree's words %s (room_doors.LOG_BIG_WORDS)" % ("call it old or huge" if big else "say nothing of its size")
	return {"length": LOG_LENGTH.y if big else LOG_LENGTH.x, "thick": LOG_THICK.y if big else LOG_THICK.x}

static func faces_of(facts: Dictionary, by: Dictionary) -> int:
	var faces: int = clampi(int(facts.get("faces", 3)), 1, 3)
	by["faces"] = "MapPresentation.door_faces(): %s" % ("both faces" if faces == 3 else "only the face whose words name it")
	return faces

static func walled_of(facts: Dictionary, by: Dictionary) -> bool:
	var walled: bool = kit_walled(facts)
	by["walled"] = "KitFace.of() of the face: %s" % (str((facts.get("kit", {}) as Dictionary).get("cause", "")) if walled else "no kit wall")
	return walled

static func cover_of(facts: Dictionary, by: Dictionary) -> String:
	var cover: String = str((facts.get("door", {}) as Dictionary).get("cover", ""))
	if cover.is_empty() or bool(facts.get("city_gate", false)) or not opening_leaf(facts).is_empty():
		return ""
	by["cover"] = "EdgeRules.cover_of() of the hidden door's look and name%s" % ("; in a kit wall the wall's own leaf stands" if kit_walled(facts) else "")
	return cover

static func secret_of(facts: Dictionary, by: Dictionary) -> bool:
	by["secret"] = "MapPresentation.secret_door() of the face's own exit (EdgeWays.own_door(), FIX.434)"
	return bool((facts.get("door", {}) as Dictionary).get("secret", false))

static func hidden_of(facts: Dictionary, by: Dictionary) -> bool:
	var flags: Array = (facts.get("door", {}) as Dictionary).get("flags", [])
	by["hidden"] = "HIDDEN in the door's flags"
	return "HIDDEN" in flags

static func stated(row: Dictionary, kinds: Array[String]) -> bool:
	return str(row.get("kind", "")) in kinds and str(row.get("said", "")) == "stated"

static func named_opening(facts: Dictionary) -> Dictionary:
	var door: Dictionary = facts.get("door", {})
	var rows: Array = facts.get("words", [])
	var own: Dictionary = rows[0] if not rows.is_empty() else {}
	if not bool(door.get("secret", false)) or not str(facts.get("vertical", "")).is_empty() or not str(door.get("named", "")).is_empty() \
			or not stated(own, NAMED_OPENINGS):
		return {}
	return own

static func opening_leaf(facts: Dictionary) -> String:
	var own: Dictionary = named_opening(facts)
	if own.is_empty() or bool(facts.get("far_door", false)):
		return ""
	for row: Dictionary in facts.get("words", []):
		if stated(row, OPEN_KINDS):
			return ""
	if str(own["kind"]) == "curtain" or WordLists.compiled(CLOTH_OPENING_WORDS).search(str(own.get("look", "")).to_lower()) != null:
		return "cloth"
	return "none"

static func described_openly(facts: Dictionary, by: Dictionary = {}) -> bool:
	if not bool((facts.get("door", {}) as Dictionary).get("secret", false)) or not str(facts.get("vertical", "")).is_empty():
		return false
	if bool(facts.get("seen_gate", false)):
		by["described"] = "ADR 0145: a hand says the gate is in plain sight (MapPresentation.seen_gate())"
		return true
	var rows: Array = facts.get("words", [])
	var row: Dictionary = rows[0] if not rows.is_empty() else {}
	if stated(row, OPEN_KINDS) or not named_opening(facts).is_empty():
		by["described"] = "ADR 0145: the room's words state a %s there (%s)" % [str(row["kind"]), str(row.get("look", "")).strip_edges()]
		return true
	return false

static func found_of(facts: Dictionary, by: Dictionary, leaf: String = "") -> Dictionary:
	var door: Dictionary = facts.get("door", {})
	if leaf == "none" or not bool(door.get("secret", false)) or bool(facts.get("city_gate", false)):
		return {}
	if leaf in BANK_LEAVES:
		by["found_leaf"] = "D4: a %s leaf is of the bank's own rock: found, it stays itself (BANK_LEAVES)" % leaf
		return {}
	if str(read_of(facts).get("family", "")) in SEEN_FAMILIES:
		by["found_leaf"] = "D4: a door the words name as one anyone sees, drawn as itself once found (FIX.475, FIX.512)"
		return {}
	var family: String = str(door.get("family", ""))
	var cover: String = str(door.get("cover", ""))
	var kind: String = str(facts.get("side_kind", ""))
	var kit: Dictionary = facts.get("built_kit", {})
	var named_kit: bool = not str(kit.get("kit", "")).is_empty() and family.is_empty() and cover.is_empty()
	if kit_walled(facts, "built_kit") and (str(kit.get("family", "")) == "worked" or named_kit):
		by["found_leaf"] = "D4: a secret in a built wall shows its own leaf once found (FIX.512)"
		return {}
	if (family == "growth" or cover == "curtain" or kind == "hedge") and leaf != "rockdoor":
		by["found_leaf"] = "D4: cut branches of the growth round it"
		return {"leaf": "branches", "material": "growth"}
	if family == "rock" or cover == "rocks":
		by["found_leaf"] = "D4: a boulder of the bank round it"
		return {"leaf": "boulder", "material": "rock"}
	if leaf in PLANK_LIDS and not bool(facts.get("in_rock", false)):
		by["found_leaf"] = "FIX.1655: a %s in a floor or in the ground is a lid of planks: found, it stays itself (PLANK_LIDS)" % leaf
		return {}
	if leaf in GATE_LEAVES:
		by["found_leaf"] = "D4: a %s is a gate in its fence, no face of rock: found, it stays itself (GATE_LEAVES)" % leaf
		return {}
	by["found_leaf"] = "D4: the rock's own face"
	return {"leaf": "rock", "material": "rock"}


static func door_called(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, entry: Dictionary, leads: Array, all_known: bool = false) -> String:
	var stated: String = MapPresentation.stated_leaf(catalogue, overlay, id, side, leads)
	if not stated.is_empty():
		return stated
	var own: String = str(entry.get("door_name", ""))
	if catalogue == null or not catalogue.room_table.has(id):
		return own
	var direction: String = MapPresentation.SIDES[side]
	var other: String = RoomWays.far_end(catalogue, id, direction, all_known)
	if other.is_empty():
		return own
	var back: Dictionary = RoomWays.exits_of(catalogue, other, all_known).get(PathRules.OPPOSITE.get(direction, ""), {})
	var theirs: String = str(back.get("door_name", "")) if id in RoomWays.outgoing(catalogue, other, PathRules.OPPOSITE.get(direction, ""), all_known) else ""
	if own.is_empty() or theirs.is_empty():
		return own + theirs
	return own if id.naturalnocasecmp_to(other) < 0 else theirs

static func door_named(called: String, names: Array, stated: bool) -> String:
	if stated or MapPresentation.material_door(called):
		return called
	for name: Variant in names:
		if MapPresentation.material_door(str(name)):
			return str(name)
	if says_made(called):
		return called
	for name: Variant in names:
		if says_made(str(name)) and MapPresentation.door_family(str(name)) != "wall":
			return str(name)
	return called

static func says_made(name: String) -> bool:
	return not MapPresentation.door_family(name).is_empty() or MapPresentation.material_door(name)

const WAY_ONLY_NAMES: String = "^passage(?:way)?s?$"

static func vertical_family(name: String, names: Array) -> String:
	var family: String = MapPresentation.door_family(name)
	if family == "rock" and WordLists.compiled(WAY_ONLY_NAMES).search(name.to_lower()) != null:
		return ""
	if family == "rock" and not _lid_name(name):
		for other: Variant in names:
			if _lid_name(str(other)):
				return ""
	return family

static func _lid_name(name: String) -> bool:
	for row: Array in NAME_FAMILIES:
		if str(row[0]) == "trapdoor":
			return not name.is_empty() and WordLists.compiled(str(row[1])).search(name.to_lower()) != null
	return false


const HOLLOW: String = r"\b(?:(?:hollow|hole|opening|cavity|knothole)s? (?:in|of|at the (?:foot|base) of) (?:a|an|the|its)? ?(?:\w+ ){0,3}(?:tree|trunk)s?|hollow (?:tree|trunk)s?|(?:inside|within|into) (?:a|an|the) (?:\w+ ){0,3}(?:tree|trunk))\b"
const TREE: String = r"\b(?:trees?|trunks?|roots)\b"
const HOLE: String = r"\b(?:holes?|knotholes?|cavit(?:y|ies))\b"
const GAP: String = r"\b(?:(?:gap|break|hole|opening) (?:in|through) (?:a|an|the) (?:\w+ ){0,2}(?:hedges?|bush(?:es)?|thickets?|brambles?|undergrowth)|through (?:a|an|the) (?:\w+ ){0,2}(?:hedges?|bush(?:es)?|thickets?|brambles?|undergrowth))\b"
const TRACK: String = r"\b(?:(?:path|track|trail) (?:in)?to (?:a|the) (?:\w+ ){0,2}(?:wood|woods|forest|trees|grove))\b"
const BUILDINGS: Array = [
	["tower", r"\b(?:towers?|turrets?|keeps?|spires?|lighthouses?)\b"],
	["gate", r"\b(?:gates?|gateways?|archways?)\b"],
	["cave", r"\b(?:caves?|caverns?|grottos?|grottoes|burrows?|lairs?)\b"],
	["hut", r"\b(?:huts?|cabins?|shacks?|hovels?|sheds?)\b"],
	["house", r"\b(?:houses?|cottages?|inns?|taverns?|barns?|lodges?|homes?|buildings?)\b"],
	["door", r"\b(?:doors?|doorways?)\b"],
]
const DOWN_INTO: String = r"\b(?:crawl|crawls|crawling|climb|climbs|climbing|squeeze|squeezes|squeezing|scramble|scrambles|slide|slides|slip|slips|wriggle|wriggles) down into\b"

static func front_of(words: String, open: bool) -> String:
	if WordLists.compiled(HOLLOW).search(words) != null or (WordLists.compiled(TREE).search(words) != null \
			and WordLists.compiled(HOLE).search(words) != null):
		return "hollow"
	if WordLists.compiled(GAP).search(words) != null:
		return "gap"
	if WordLists.compiled(TRACK).search(words) != null:
		return ""
	if open:
		for entry: Array in BUILDINGS:
			if WordLists.compiled(str(entry[1])).search(words) != null:
				return str(entry[0])
	return ""

const PORTAL_KEYS: Array[String] = ["front", "leaf", "ramp", "natural", "slab", "entrance_model", "entrance_piece", "entrance_fallback", "mine", "mouth",
	"piece"]

static func portal_of(facts: Dictionary) -> Dictionary:
	var words: String = str(facts.get("words", ""))
	var look: Dictionary = {"front": front_of(words, bool(facts.get("open", false))) if bool(facts.get("front", false)) else "",
		"leaf": portal_leaf(bool(facts.get("door", false)), str(facts.get("named", "")), str(facts.get("family", ""))),
		"ramp": WordLists.compiled(DOWN_INTO).search(words) != null,
		"natural": natural_mouth(bool(facts.get("cave", false)), bool(facts.get("under", false)), str(facts.get("mouth_words", ""))),
		"slab": str(facts.get("hand_look", "")) == "stone", "entrance_model": entrance_model_of(facts),
		"mine": mine_of(str(facts.get("mine_words", "")))}
	look["piece"] = piece_of(facts.merged({"entrance_model": look["entrance_model"]}, true))
	if str(look["piece"]) == "none":
		look["entrance_model"] = ""
	var side_cut: bool = look["piece"] == PIECE_CUT and not bool(facts.get("front_way", false)) and bool(facts.get("outside_open", false))
	look["mouth"] = mouth_of(facts.merged({"ramp": look["ramp"], "side_cut": side_cut, "inset": look["piece"] == PIECE_INSET}, true))
	if str(look["mouth"]) in MOUTH_SEATED and str(look["entrance_model"]) == "cave_door" and not bool(facts.get("hand_icon", false)):
		look["entrance_model"] = ""
	var pool: Array[String] = pieces_of(str(look["entrance_model"]))
	var storeys: int = int(facts.get("storeys", 0))
	var fit: Array[String] = fitting(pool, storeys)
	look["entrance_piece"] = pool_pick(fit, str(facts.get("seed", "")))
	look["entrance_fallback"] = ""
	if not pool.is_empty() and not fit.is_empty() and storeys > 0 and storeys < piece_storeys(fit[0]):
		look["entrance_fallback"] = "no piece of %s stands %d storey%s; the lowest taken" % [look["entrance_model"], storeys, "" if storeys == 1 else "s"]
	return look

const PIECE_CUT: String = "cut"
const PIECE_INSET: String = "inset"
const PIECE_COURSE: String = "course"
const COURSE_GATE_LEAVES: Array[String] = ["field_gate", "palisade_gate"]

static func course_gate(portal: Dictionary, kind: String, door_leaf: String) -> bool:
	return str(portal.get("piece", "")) == "gate" and kind != "keep" and str(portal.get("by", "")) != "hand" \
		and str(portal.get("entrance_model", "")).is_empty() and door_leaf in COURSE_GATE_LEAVES
const MOUTH_KINDS: Array[String] = ["cave", "mine"]

static func piece_of(facts: Dictionary) -> String:
	var look: String = str(facts.get("look", "model"))
	if look != "model":
		return look if not look.is_empty() else "none"
	var icon: String = str(facts.get("icon", ""))
	var way_icon: String = str(facts.get("way_icon", ""))
	if str(facts.get("by", "")) == "hand":
		var said: String = way_icon if not way_icon.is_empty() else icon if not icon.is_empty() else "hut"
		return PIECE_CUT if said == "cave" else said
	var front_way: bool = bool(facts.get("front_way", false))
	if front_way and icon == "cave":
		return PIECE_CUT
	var underground: bool = bool(facts.get("underground", false))
	var cut: bool = bool(facts.get("dug", false)) or (underground and str(facts.get("kind", "")) in MOUTH_KINDS)
	if str(facts.get("hand", "")) in MOUTH_SEATED and not cut:
		return PIECE_INSET
	if front_way:
		return icon if not icon.is_empty() else "hut"
	if cut:
		return PIECE_CUT
	if underground:
		return PIECE_INSET
	if way_icon == "waymark":
		return "waymark"
	if str(facts.get("entrance_model", "")) == FORT_GATE:
		return "gate"
	return "hut"

static func vertical_piece(facts: Dictionary) -> String:
	var look: String = str(facts.get("look", "model"))
	if look != "model":
		return look if not look.is_empty() else "none"
	if str(facts.get("icon", "")).is_empty() and (str(facts.get("by", "")) != "hand" or str(facts.get("way_icon", "")).is_empty()):
		return "stairwell"
	return piece_of(facts.merged({"front_way": true}, true))

const IN_PIECE_PROPS: Array[String] = ["cairn_chamber", "hut", "roofless_watchtower", "timber_outlook"]

static func in_piece_of(facts: Dictionary) -> String:
	for prop: Variant in facts.get("hand_props", []):
		if str(prop).get_slice(":", 0) in IN_PIECE_PROPS:
			return "hand:" + str(prop)
	var pieces: Array = facts.get("pieces", [])
	return str(pieces[0]) if not pieces.is_empty() else ""

static func natural_mouth(cave: bool, under: bool, mouth_words: String) -> bool:
	return cave and not under and WordLists.rx("cave_mouth.NOT_WORDS").search(mouth_words.to_lower()) == null

static func mine_of(words: String) -> bool:
	return not words.is_empty() and WordLists.rx("way_openings.MINE_WORDS").search(words) != null

static func entrance_model_of(facts: Dictionary) -> String:
	if bool(facts.get("hobbit_house", false)):
		return ""
	if bool(facts.get("front_way", false)):
		if bool(facts.get("dark_keep", false)):
			return "dark_keep"
		if bool(facts.get("cave_door", false)):
			return "cave_door"
	var icon: String = str(facts.get("icon", ""))
	var kind: String = str(facts.get("kind", ""))
	var name: String = str(facts.get("name", ""))
	var inside: String = str(facts.get("inside_name", ""))
	var outside: String = str(facts.get("outside_name", ""))
	var words: String = " ".join([inside, outside]).strip_edges()
	var dark: bool = bool(facts.get("dark", false))
	var evil: bool = bool(facts.get("evil", false))
	var region: String = str(facts.get("region", ""))
	if bool(facts.get("front_way", false)):
		var chosen: String = entrance_model(icon, kind, dark, evil, region, name, words, str(facts.get("own_names", "")), facts)
		return "" if chosen in CITY_OWN_SHAPE and bool(facts.get("city", false)) else chosen
	if not icon.is_empty() and fort_gate(kind, name, inside, outside):
		return "evil" if entrance_model("gate", "keep", dark, evil, region, name, words) == "evil" else FORT_GATE
	return ""

const DARK_KEEP_LEAST: float = Grid.SIZE * 2.5

static func dark_keep(record: Dictionary) -> bool:
	if str(record.get("icon", "")) != "dark_tower" or bool(record.get("inside", false)):
		return false
	if str(record.get("footprint_by", "")) in ["none", "inside"]:
		return false
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
	return minf(size.x, size.y) >= DARK_KEEP_LEAST

const FORT_GATE: String = "fort_gate"
const ENTRANCE_ICONS: Dictionary[String, Array] = {
	"ruin": ["door", "gate", "house", "hut", "stair"], "evil": ["door", "gate"], "guardpost": ["gate", "house", "hut"],
	"tower": ["tower"], "cottage": ["house"], "chapel": ["chapel"], "dwarf_portal": ["cave", "door", "gate"], "arch_natural": ["cave"],
	"arch_mannish": ["door", "gate"], "wall_door": ["door"],
}
const OWN_SHAPE_KINDS: Array[String] = ["barrow", "cave", "mine"]
const EVIL_REGIONS: Array[String] = ["angmar", "dol_guldur", "goblin_caves", "isengard", "mordor"]
const WHITE_TOWER_REGIONS: Array[String] = ["grey_havens", "lindon", "rivendell", "lorien", "valinor"]
const HOUSE_ICONS: Array[String] = ["house", "hut"]
const CITY_OWN_SHAPE: Array[String] = ["cottage", "cabin"]
const TOWN_REGIONS: Array[String] = ["bree"]
const DUNLAND_REGIONS: Array[String] = ["dunland"]
const HOUSE_FAMILIES: Array[Array] = [
	["entrance_models.SMIAL_WORDS", "smial"], ["entrance_models.CAVE_WORDS", "cave_door"], ["entrance_models.TENT_WORDS", "tent"],
	["entrance_models.TREE_WORDS", "tree"], ["entrance_models.MILL_WORDS", "mill"], ["entrance_models.BOATHOUSE_WORDS", "boathouse"],
	["entrance_models.FARM_WORDS", "farm"], ["entrance_models.BARN_WORDS", "barn"], ["entrance_models.INN_WORDS", "inn"],
	["entrance_models.SHELTER_WORDS", "shelter"], ["entrance_models.CABIN_WORDS", "cabin"],
]
const SHIRE_REGIONS: Array[String] = ["shire", "buckland"]
const HOBBIT_HOUSE: String = "hobbit_house"
const TEMPLE: String = "temple"
const SHIRE_HOUSE_LOOKS: Array[String] = ["smial", "inn", "cabin"]
const PIECES_FILE: String = "res://data/props/imported_pieces.json"

static func fort_gate(kind: String, name: String, inside_name: String, outside_name: String) -> bool:
	if kind in OWN_SHAPE_KINDS:
		return false
	if kind != "keep" and WordLists.rx("entrance_models.CASTLE_WORDS").search(name.to_lower()) == null:
		return false
	return WordLists.rx("entrance_models.FORT_DOOR_WORDS").search((inside_name + " " + outside_name).to_lower()) != null

static func entrance_model(icon: String, kind: String, dark: bool, evil: bool, region: String, name: String, words: String, own: String = "", evidence: Dictionary = {}) -> String:
	if kind in OWN_SHAPE_KINDS:
		return ""
	if icon in ENTRANCE_ICONS["chapel"]:
		return "chapel"
	var said: String = (name + " " + words).to_lower()
	var home: String = (name + " " + own).to_lower() if not own.is_empty() else said
	if icon in HOUSE_ICONS and not evidence.is_empty():
		said = name.to_lower()
		if named_house(region, said).is_empty():
			said += " " + str(evidence.get("inside_name", "")).to_lower()
		home = said
	if evil or kind == "dark tower" or region in EVIL_REGIONS or _said("entrance_models.EVIL_WORDS", said):
		return "evil" if icon in ENTRANCE_ICONS["evil"] else ""
	if icon in HOUSE_ICONS and (_said("entrance_models.RUIN_WORDS", home) or _said("entrance_models.HOUSE_RUIN_WORDS", home)):
		return "ruined_house"
	if _said("entrance_models.RUIN_WORDS", said) and icon in ENTRANCE_ICONS["ruin"] and not icon in HOUSE_ICONS:
		return "ruin"
	if icon in ENTRANCE_ICONS["dwarf_portal"] and _said("entrance_models.DWARF_WORDS", said):
		return "dwarf_portal"
	if icon in ENTRANCE_ICONS["arch_natural"] and _said("entrance_models.ARCH_WORDS", said):
		return "arch_natural"
	if icon in ENTRANCE_ICONS["arch_mannish"] and _said("entrance_models.ARCH_WORDS", said):
		return "arch_elven" if region in WHITE_TOWER_REGIONS or _said("entrance_models.ELVEN_WORDS", said) else "arch_mannish"
	if icon in ENTRANCE_ICONS["wall_door"] and _said("entrance_models.WALL_DOOR_WORDS", said):
		return "wall_door"
	if region in SHIRE_REGIONS and (icon in ENTRANCE_ICONS["tower"] or (icon in ENTRANCE_ICONS["guardpost"] and _said("entrance_models.GUARD_WORDS", said))):
		return "cottage"
	if icon in ENTRANCE_ICONS["guardpost"] and _said("entrance_models.GUARD_WORDS", said):
		return "guardpost"
	if icon in ENTRANCE_ICONS["tower"] and not dark and not _said("entrance_models.NOT_TOWER_WORDS", said):
		if _said("entrance_models.RUIN_WORDS", said):
			return "ruined_tower"
		return "white_tower" if region in WHITE_TOWER_REGIONS or _said("entrance_models.WHITE_TOWER_WORDS", name.to_lower()) else "tower"
	if icon in HOUSE_ICONS:
		if kind == TEMPLE:
			return TEMPLE
		if evidence.is_empty():
			evidence = {"own_names": own if not own.is_empty() else words}
		return house_look(region, name.to_lower(), bool(evidence.get("in_place", false)), evidence)
	return ""

static func named_house(region: String, said: String) -> String:
	var shire: bool = region in SHIRE_REGIONS
	if shire and WordLists.rx("smial.HOLE_WORDS").search(said) != null:
		return "smial"
	for family: Array in HOUSE_FAMILIES:
		if _said(str(family[0]), said):
			return HOBBIT_HOUSE if shire and str(family[1]) in SHIRE_HOUSE_LOOKS else str(family[1])
	return ""

static func house_look(region: String, said: String, building: bool = false, evidence: Dictionary = {}) -> String:
	var primary: String = named_house(region, said)
	if not primary.is_empty():
		return primary
	var inside: String = str(evidence.get("inside_name", "")).to_lower()
	var subject: RegExMatch = WordLists.rx("entrance_models.BUILDING_SUBJECT").search(str(evidence.get("description", "")))
	for local: String in [inside, subject.get_string(1).to_lower() if subject != null else ""]:
		var family: String = named_house(region, local)
		if not family.is_empty():
			return family
	var instance: String = str(evidence.get("instance_look", ""))
	if not instance.is_empty():
		return HOBBIT_HOUSE if region in SHIRE_REGIONS and instance in SHIRE_HOUSE_LOOKS else instance
	if not building and _said("entrance_models.NOT_BUILDING_WORDS", said):
		return ""
	var members: Array[String] = []
	var ruined: bool = true
	var outdoors: bool = true
	for part: String in str(evidence.get("own_names", "")).to_lower().split(" . "):
		ruined = ruined and (_said("entrance_models.RUIN_WORDS", part) or _said("entrance_models.HOUSE_RUIN_WORDS", part))
		outdoors = outdoors and _said("entrance_models.NOT_BUILDING_WORDS", part)
		var member: String = named_house(region, part)
		if not member in members:
			members.append(member)
	if ruined:
		return "ruined_house"
	if outdoors and not building:
		return ""
	if members.size() == 1 and not members[0].is_empty():
		return members[0]
	var door: String = named_house(region, str(evidence.get("named", "")).to_lower())
	if not door.is_empty() and door != "tree":
		return door
	if region in SHIRE_REGIONS:
		return HOBBIT_HOUSE
	if region in TOWN_REGIONS:
		return "cottage"
	if region in DUNLAND_REGIONS:
		return "dunland_house"
	if region in WHITE_TOWER_REGIONS:
		return "elven_house"
	return "cabin"

static func in_place_model(icon: String, region: String, name: String, words: String, seed: String, storeys: int = 0) -> String:
	var evidence: Dictionary = {"description": words, "in_place": true}
	var look: String = entrance_model(icon, "", false, false, region, name, "", "", evidence)
	if look.is_empty():
		look = house_look(region, name.to_lower(), true, evidence)
	var piece: String = pool_pick(fitting(pieces_of(look), storeys), seed)
	return path_of_piece(piece) if not piece.is_empty() else ""

static func pick_piece(look: String, seed: String) -> String:
	return pool_pick(pieces_of(look), seed)

static func pool_pick(pool: Array[String], key: String) -> String:
	if pool.is_empty():
		return ""
	var sorted: Array[String] = pool.duplicate()
	sorted.sort()
	return sorted[absi(key.hash()) % sorted.size()]

static func fitting(pool: Array[String], storeys: int) -> Array[String]:
	var heights: Dictionary = {}
	for piece: String in pool:
		heights[piece] = piece_storeys(piece)
	return fit_by(pool, storeys, heights)

static func fit_by(pool: Array[String], storeys: int, heights: Dictionary) -> Array[String]:
	if storeys <= 0 or pool.is_empty():
		return pool
	var least: int = 1 << 30
	for piece: String in pool:
		least = mini(least, maxi(1, int(heights.get(piece, 1))))
	var fit: Array[String] = []
	for piece: String in pool:
		if maxi(1, int(heights.get(piece, 1))) <= maxi(storeys, least):
			fit.append(piece)
	return fit

static func piece_storeys(piece: String) -> int:
	var entry: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PIECES_FILE)), "pieces"), piece)
	return maxi(1, int(TypedRead.dict(entry, "entrance").get("storeys", 1)))

static func pieces_of(look: String) -> Array[String]:
	var found: Array[String] = []
	if look.is_empty():
		return found
	var pieces: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PIECES_FILE)), "pieces")
	var names: Array = pieces.keys()
	names.sort()
	for piece: Variant in names:
		var entry: Dictionary = TypedRead.dict_of(pieces[piece])
		var path: String = str(entry.get("path", ""))
		if look in (TypedRead.dict(entry, "entrance").get("looks", []) as Array) and path.begins_with("res://") and ResourceLoader.exists(path):
			found.append(str(piece))
	return found

static func path_of_piece(piece: String) -> String:
	return str(TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PIECES_FILE)), "pieces"), piece).get("path", ""))

static func _said(list: String, text: String) -> bool:
	return WordLists.rx(list).search(text) != null

static func portal_leaf(door: bool, named: String, family: String) -> String:
	if not door:
		return ""
	var lowered: String = named.to_lower()
	if MapPresentation.material_door(named) and not MapPresentation.stone_door(named):
		return "timber" if WallKitRule.wooden_name(lowered) else "iron"
	if not lowered.is_empty() and WordLists.rx(IRON_KEY).search(lowered) != null:
		return "iron"
	return "roots" if family == "growth" else "stone"

static func arch_of(reading: Dictionary, culture: String, side_kit: String, growth: bool) -> Dictionary:
	if str(reading.get("word", "")).is_empty():
		return {}
	var bars: bool = bool(reading.get("bars", false))
	if bool(reading.get("ruin", false)):
		return {"kind": "ruin", "kit": "", "bars": bars}
	if bool(reading.get("wood", false)):
		return {"kind": "timber", "kit": "timber", "bars": bars}
	if growth and not bars:
		return {"kind": "growth", "kit": "", "bars": false}
	if culture == "elven" or side_kit.begins_with("elven"):
		return {"kind": "elven_open", "kit": "elven", "bars": bars}
	var kit: String = side_kit if WallKits.has_piece(side_kit, "gate") and WallKits.base(side_kit) == "worked" else ""
	return {"kind": "kit", "kit": kit, "bars": bars}

const ARCH_FORMS: Array[Array] = [["small", "\\b(?:small|low)\\s+arch(?:way)?\\b"],
	["carved", "\\barch(?:way)?\\b[^.;]{0,60}\\bcarv\\w*|\\bcarv\\w*[^.;]{0,60}\\barch(?:way)?\\b"]]
const OPEN_SIDE_WORDS: Array[String] = ["open (?:to|onto|towards?|on|air|side|edge)", "rails?", "railings?", "balustrades?", "parapets?", "unwalled"]

static func arch_form(texts: Array) -> String:
	for entry: Array in ARCH_FORMS:
		var rx: RegEx = RegEx.create_from_string(str(entry[1]))
		for text: Variant in texts:
			if rx.search(str(text).replace("\n", " ").to_lower()) != null:
				return str(entry[0])
	return ""

static func with_form(arch: Dictionary, texts: Array) -> Dictionary:
	if arch.is_empty() or str(arch.get("kind", "")) != "elven_open" or not str(arch.get("form", "")).is_empty():
		return arch
	var form: String = arch_form(texts)
	if not form.is_empty():
		arch["form"] = form
	return arch

static func elven_open(facts: Dictionary) -> Dictionary:
	var kit: String = str(facts.get("kit", ""))
	if kit.is_empty() or not WallKits.has_piece(kit, "gate_open") or WallKits.base(kit) != str(facts.get("family", "")):
		return {}
	if bool(facts.get("door", false)) or bool(facts.get("mouth", false)) or bool(facts.get("climbs", false)) or bool(facts.get("wide", false)):
		return {}
	var open_rx: RegEx = RoomFacts.any_of(OPEN_SIDE_WORDS)
	for room: Dictionary in facts.get("rooms", []):
		if bool(room.get("wet", false)):
			return {}
		var text: String = str(room.get("text", "")).replace("\n", " ").to_lower()
		for found: RegExMatch in open_rx.search_all(text):
			var named: Array[String] = MapPresentation.clause_sides(text, found)
			if named.size() == 1 and named[0] == str(room.get("side", "")):
				return {}
	var city: bool = bool(facts.get("city", false))
	if not (city or bool(facts.get("exit_here", false))):
		return {}
	return {"kind": "elven_open", "kit": kit, "bars": false,
		"by": "the side's %s kit has an open archway; %s (DoorLook.elven_open())" % [kit, "in a city every open way" if city else "outside a city the way is an exit's"]}


const MOUTH_READING_CONFIDENT: float = 0.5
const MOUTH_READING_VALUES: Dictionary = {"rock_face": "rock_face", "outcrop": "outcrop", "arch": "outcrop", "hillside": "hump", "fissure": "fissure"}
const MOUTH_HAND_VALUES: Array[String] = ["outcrop", "rock_face", "hump", "fissure", "hole", "bank"]
const MOUTH_SEATED: Array[String] = ["outcrop", "rock_face", "hump", "fissure", "bank"]
const MOUTH_ROCK_SIDES: Array[String] = ["rock", "cliff"]

const HAND_SITES: String = "res://data/overlays/instances_hand.json"

static func hand_mouth(space: String, room: String, direction: String) -> String:
	var doc: Variant = JsonFile.fixed(HAND_SITES)
	if not doc is Dictionary:
		return ""
	var row: Variant = ((doc as Dictionary).get("spaces", {}) as Dictionary).get(space, {})
	if not row is Dictionary:
		return ""
	var side: String = {"north": "n", "east": "e", "south": "s", "west": "w", "up": "u", "down": "d"}.get(direction, direction)
	for site: Variant in (row as Dictionary).get("sites", [row]):
		for entrance: Variant in (site as Dictionary).get("entrances", []) if site is Dictionary else []:
			if entrance is Dictionary and str(int(entrance.get("room", -1))) == room and str(entrance.get("side", "")) == side:
				return str(entrance.get("mouth", ""))
	return ""

static func mouth_of(facts: Dictionary) -> String:
	var inset: bool = bool(facts.get("inset", false))
	if not ((bool(facts.get("cave", false)) and bool(facts.get("front_way", false))) or bool(facts.get("side_cut", false)) or inset) or bool(facts.get("under", false)) \
			or str(facts.get("outside_terrain", "")) in ["INDOORS", "CITY", "CAVERN", "TUNNEL"]:
		return ""
	var picked: String = str(facts.get("hand", ""))
	if picked in MOUTH_HAND_VALUES:
		return picked
	if inset:
		return "bank" if Vocab.has_terrain("water", str(facts.get("outside_terrain", ""))) else "hump"
	if bool(facts.get("down", false)):
		return "" if Vocab.has_terrain("water", str(facts.get("outside_terrain", ""))) else "hole"
	if bool(facts.get("up_down", false)):
		return ""
	var terrain: String = str(facts.get("outside_terrain", ""))
	var said: String = str(facts.get("words_out", "")).to_lower()
	var reading: Dictionary = facts.get("reading", {})
	var setting: String = str(reading.get("setting", ""))
	if float(reading.get("conf", 0.0)) >= MOUTH_READING_CONFIDENT and MOUTH_READING_VALUES.has(setting):
		return str(MOUTH_READING_VALUES[setting])
	if Vocab.has_terrain("water", terrain):
		return "rock_face" if WordLists.rx("cave_mouth.WATER_ROCK_WORDS").search(str(facts.get("words", "")).to_lower()) != null else "bank"
	if not (float(reading.get("conf", 0.0)) >= MOUTH_READING_CONFIDENT and setting == "built"):
		var both: String = said + " " + str(facts.get("mouth_words", "")).to_lower()
		if WordLists.rx("cave_mouth.FISSURE_WORDS").search(both) != null:
			return "fissure"
		if WordLists.rx("cave_mouth.CLIFF_WORDS").search(said) != null:
			return "rock_face"
	if WordLists.rx("cave_mouth.ROCK_WORDS").search(said) != null or terrain == "MOUNTAINS" or "MOUNTAINS" in (facts.get("beside_terrains", []) as Array) \
			or bool(facts.get("rock_side", false)):
		return "outcrop"
	return "hump"

static func mouth_facts(catalogue: MapCatalogue, layout: MapLayout, record: Dictionary, room: String, direction: String, outside: String, inside: String,
		closure: Callable) -> Dictionary:
	var side: int = ["west", "north", "east", "south"].find(direction)
	var terrain: String = str(catalogue.field(room, "terrain", "")) if catalogue.room_table.has(room) else ""
	var names: PackedStringArray = []
	for id: String in [room, inside]:
		names.append(RoomWords.joined(catalogue, id) if catalogue.room_table.has(id) else "")
	var beside: Array = []
	var rock_side: bool = false
	for around: int in 4:
		for other: Variant in layout.beside(room, around) if layout.room_table.has(room) else []:
			beside.append(str(catalogue.field(str(other), "terrain", "")))
		if around != side and layout.room_table.has(room) and not terrain in Vocab.terrain("rock_look") and not terrain in ["HILLS", "MOUNTAINS"] and str((closure.call(room, around) as Dictionary).get("kind", "")) in MOUTH_ROCK_SIDES:
			rock_side = true
	return {"up_down": direction in ["up", "down"], "down": direction == "down", "outside_terrain": terrain,
		"words_out": RoomWords.joined(catalogue, room) if catalogue.room_table.has(room) else "", "words": " . ".join(names),
		"beside_terrains": beside, "rock_side": rock_side}

static func mouth_words(catalogue: MapCatalogue, outside: String, inside: String) -> String:
	var mouth: PackedStringArray = []
	for named_room: String in [inside, outside]:
		mouth.append(catalogue.room_table.name_of(named_room))
	for pair: Array in [[outside, inside], [inside, outside]]:
		mouth.append(str(exit_between(catalogue, str(pair[0]), str(pair[1])).get("door_name", "")))
	return " ".join(mouth)

static func cave_door(catalogue: MapCatalogue, record: Dictionary, outside: String, inside: String) -> bool:
	if str(record.get("kind", "")) != "cave" or str(record.get("icon", "")) != "cave":
		return false
	var exits: Array[Dictionary] = [exit_between(catalogue, outside, inside), exit_between(catalogue, inside, outside)]
	for exit: Dictionary in exits:
		if "HIDDEN" in (exit.get("door_flags", []) as Array):
			return false
	for exit: Dictionary in exits:
		if "DOOR" in (exit.get("flags", []) as Array):
			return true
	return false

static func exit_between(catalogue: MapCatalogue, from: String, to: String) -> Dictionary:
	if not catalogue.room_table.has(from):
		return {}
	var exits: Dictionary = catalogue.exits_of(from)
	for side: Variant in exits:
		if to in catalogue.known_outgoing(from, str(side)):
			return exits[side]
	return {}

static func building_model(catalogue: MapCatalogue, overlay: MapOverlay, room: String) -> String:
	var line: Dictionary = MapBuildings.chosen(catalogue, overlay, room)
	if line.has("house_in_place"):
		return building_in_place(catalogue, overlay, room, line["house_in_place"])
	return str(line.get("house_model", line.get("hut", "")))

static func house_record(catalogue: MapCatalogue, overlay: MapOverlay, plan: Dictionary) -> Dictionary:
	if catalogue == null or overlay == null:
		return {}
	for room: Variant in plan.get("rooms", []):
		var model: String = building_model(catalogue, overlay, str(room))
		if not model.is_empty():
			return {"rooms": plan["rooms"], "model": model, "front": plan.get("front", [])}
	return {}

static func room_house(catalogue: MapCatalogue, overlay: MapOverlay, room: String, buildings: MapBuildings) -> Dictionary:
	if buildings == null or not buildings.stands(room):
		return {}
	var key: String = buildings.key_of(room)
	if not key.is_empty():
		return house_record(catalogue, overlay, buildings.building(key).get("house", {}))
	return house_record(catalogue, overlay, MapBuildings.house_plan(catalogue, [room], [Vector3i.ZERO]))

static func standing_model(catalogue: MapCatalogue, overlay: MapOverlay, room: String, buildings: MapBuildings) -> String:
	return str(room_house(catalogue, overlay, room, buildings).get("model", ""))

static func building_in_place(catalogue: MapCatalogue, overlay: MapOverlay, room: String, said: Dictionary) -> String:
	var rooms: Array[String] = Settlements.in_place_rooms(catalogue, overlay, room, str(said.get("with", "")))
	var levels: Array[int] = []
	var names: PackedStringArray = []
	var words: PackedStringArray = []
	for id: String in rooms:
		if catalogue.layout != null:
			levels.append(catalogue.layout.storey_of(id))
		names.append(str(catalogue.field(id, "name", "")))
		words.append(str(catalogue.field(id, "description", "")))
	return in_place_model(str(said.get("icon", "")), Settlements.region_around(catalogue, overlay, rooms), " ".join(names), " ".join(words),
		str(said.get("with", "")), 0 if levels.is_empty() else int(levels.max()) - int(levels.min()) + 1)
