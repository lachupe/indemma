class_name DoorLook
extends RefCounted
## The look of a door, decided once in the bake (FEAT.217; the user, 2026-11-09: "Bake should decide how the door looks, which frame
## etc it is, which material ... Game and runtime decide the STATE of the door"). DoorLook.of(facts) is pure over the facts the edge
## step gathers for one face of a door (EdgeWays.look_of_face(), bake/steps/bake_edges.gd through EdgeTable.build()) and gives the
## record the client hangs (src/runtime/rooms/door_leaf_dispatch.gd's `leaf`, `kit`, `named`): data/world/edges.json.gz `doors[face]`.
## Every field has its `by`, what said it, for the room dossier and the census.
##
## The rules are the ones the game's builders once decided the leaf by from the room words, moved here for the bake (FEAT.217); the
## game hangs only what this record says (RoomDoors.build_doorway(), GrowthDoorway, DressedMouth.leaf_of(), RoomArches, RoomExits read it).
## A face with no baked leaf is a bake error (FIX.448), never a guess from the words.
##
## The facts (EdgeWays.look_facts()):
##   door       the edge's door (EdgeWays.door(): flags, names, called, named, family, look, secret, cover, growth, leaf_said)
##   entry      this face's door entry (MapPresentation.door_entry(): flags_both, shown_face)
##   side_kind  what closes this face (the edge's closure kind: stone, rock, hedge, fence, none ...)
##   kit        this face's kit facts (KitFace.of(): cause, family, kit), {} where no kit walls the side
##   face_kit   the kit of the doorway both faces share (WallKitRule.side_kit(); the face's own kit where alone)
##   wall_look  the walls' look of this room or the room across (MaterialRule.wall_look(): timber, earth ...)
##   palisade   Settlements.palisade_gate() of the face (0 none); hedge_gate: the side's style names a gate (side_style() `gate`)
##   plug       a vast place's boulder door (MapPresentation.boulder_door()); log_big: the words call the fallen tree old or huge
##   faces      MapPresentation.door_faces() of the named door (1, 2 or 3); model: the door models' table's model by the name
##   stated_open a hand states this face of a secret door open (`boundaries` "none": RoomSides.stated_open()): walked through, no leaf
##   vertical   a way up or down ("up" or "down"; "" for a side)
##   reading    the room reading's row of this exit (DoorReads.of(): kind, look, material), {} for none: read with the name by read_of()
##   words      this face's room's reading rows of the door ([this face's], {} for none; `said` "stated" where the words name it)
##   seen_gate  a hand says the gate is in plain sight (MapPresentation.seen_gate() of this face's room, MAPEDIT.24)
##
## A furniture leaf also gets its `piece` and `piece_size` (furniture_of()), a cloth leaf or a carpet lid its `cloth` (cloth_of()): read
## from the door's name here, not in the game (review 2026-11-10 item 4). `piece_size`, not `size`: `size` is a hand's door_sizes scale.

## The leaves a side's record may name: exactly the client dispatch's (DoorLeafDispatch.LEAVES); "none" hangs nothing.
const LEAVES: Array[String] = ["none", "plank", "pair", "field_gate", "palisade_gate", "timber_gate", "iron_gate", "portcullis", "kit",
	"slab", "furniture", "cloth", "thicket", "branches", "log", "boulder", "heap", "plug", "burrow", "inlay", "rockdoor"]
## The lids of a way up or down (RoomExits.hang_lid()): the plank lid between rails ("hatch" over a way up, "trapdoor" over a way
## down), a carpet or rug (cloth), a clump of growth, a boulder (rock), a coffin or an altar (furniture).
const VERTICAL_LEAVES: Array[String] = ["hatch", "trapdoor", "carpet", "growth", "boulder", "coffin", "altar"]
## What a door is made of: the kits' and the wall looks' own words (MaterialRule.TIMBER, EARTH; a kit leaf's "stone"; the stones and
## metals of map_presentation.MATERIAL_DOOR; natural "rock"), no new ones.
const MATERIALS: Array[String] = ["timber", "iron", "stone", "marble", "granite", "rock", "growth", "cloth", "earth"]
## A secret door once found (D4: natural, of the surround, unseen until found; never a built frame on a natural face): cut branches in
## growth, a boulder of the bank, the rock's own face, or a slab flush with a built wall.
const FOUND_LEAVES: Array[String] = ["branches", "boulder", "rock", "stonedoor"]
## The looks of the edge's door that win over its name's family out of doors (RoomDoors.LOOK_LEAVES).
const MADE_LOOKS: Array[String] = ["growth", "rock", "ground", "fence", "log", "cloth", "barred", OverlaySchema.DOOR_LOOK_INLAY,
	OverlaySchema.DOOR_LOOK_ROCKDOOR]
## A door named for a heap of rocks, not one boulder (RoomDoors.HEAP_NAMES).
## FIX.512: the map's heaps of other stuff too (garbage, bones, a corpse pile, detritus, a collapse).
const HEAP_NAMES: String = "(rocks|boulders|rubble|rockslide|rockfall|debris|scree|stones|garbage|garbagepile|bones|corpsepile|detritus|collapse)$|^(rubble|rockslide|rockfall)"
## A fallen tree's length and thickness, plain and old or huge (RoomDoors.LOG_LENGTH, LOG_THICK).
const LOG_LENGTH := Vector2(9.0, 11.5)
const LOG_THICK := Vector2(1.0, 1.35)
## The metals of a door's name (cave_mouth.IRON_WORDS's list, kept in room_words.json).
const IRON_KEY: String = "cave_mouth.IRON_WORDS"
## FIX.512: the families of read_of() that name a door anyone sees -- a gate, bars, a grate, a portcullis. Such a door hangs as itself (seen_leaf()),
## whatever HIDDEN, the land's growth or rock, or a cave's arch would make of it: HIDDEN says whether it must be found, never what it looks like.
const SEEN_FAMILIES: Array[String] = ["gate", "iron_gate", "grate", "portcullis"]
## The families a door's name or the reading's exit row names for its leaf (read_of(); FIX.443): bars (iron_gate, grate), a portcullis, a
## lid (trapdoor), an open arch (archway), a break in a hedge (gap_in_hedge), a gate in a wall (gate), a hanging (curtain). Names run
## words together ("irongate", "rustedgrate"). The first row whose words the name has wins; an `iron` row's gate is bars. FIX.512 widened them
## from the map's own door names (adra.xml, 2026-11-14): a cage and an iron lock are bars, an oaken arch an arch, a water gate or a castle's
## gate a gate.
const NAME_FAMILIES: Array[Array] = [
	["portcullis", "portcullis"],
	["grate", "gra(?:te|ting)|grill"],
	["iron_gate", "iron(?:bar|gate|door|lock)|^bars?$|^barred|iron ?(?:bar|gate|door)|^cages?$"],
	["trapdoor", "trap ?door|hatch"],
	["archway", "^(?:arch|archway|gateway|(?:oaken|stone) ?arch|arched ?(?:opening|doorway))$"],
	["curtain", "curtain|drape|tent ?flap"],
	["gate", "^(?:gates?|(?:iron|wooden|timber|large|big|heavy|great|tall|water|castle|city|main|outer|inner|old) ?gates?)$"],
]
## The reading's exit kinds (data/world/readings `exits.<dir>.kind`, DoorReads) onto those families.
const KIND_FAMILIES: Dictionary = {"gate": "gate", "gate_in_fence": "gate", "wicket": "gate", "grate": "grate", "portcullis": "portcullis",
	"trapdoor": "trapdoor", "hatch": "trapdoor", "archway": "archway", "gap_in_hedge": "gap_in_hedge", "curtain": "curtain",
	"tent_flap": "curtain", "hole_in_fence": "gap_in_hedge"}
## The words of a reading's door row ({look, material}) that make a gate bars of iron.
const BARS_WORDS: String = "iron|bars|barred|grate|grating|grille|portcullis"

## ADR 0145 (the user, 2026-11-27: "Show, but exit works only after discovery"): the reading kinds that name a door or gate standing there; a
## HIDDEN way whose room's own words state one (described_openly()) is drawn as itself from the start, its way closed until found.
const OPEN_KINDS: Array[String] = ["door", "gate", "gate_in_fence", "wicket", "grate", "portcullis"]

## The portal pieces of a town or village drawn as its model: its way in is the city's own gate (the user, 11-05: the city draws its own
## walls and gates), never a leaf or a found secret's rock slab of the side's (1122 Harlond East Gate stood a dark slab before Grey Havens).
const CITY_PIECES: Array[String] = ["town", "village"]

## The whole record of one face's door: leaf (+kit, model), material, growth, log, faces, walled, cover, found_leaf, found_material,
## secret, hidden, palisade (the facts' Settlements.palisade_gate(): the client builds the ring gate's towers by it), named, by.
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
	var found: Dictionary = found_of(facts, by)
	look["found_leaf"] = str(found.get("leaf", ""))
	look["found_material"] = str(found.get("material", ""))
	look["palisade"] = int(facts.get("palisade", 0))
	by["palisade"] = "Settlements.palisade_gate() of the face: 0 none, 1 a town's palisade gate, 2 one the town names, %d a palisade ring's gate between towers" % Settlements.PALISADE_RING_GATE
	look["named"] = str(door.get("named", ""))
	by["named"] = "EdgeWays.door() named: the name the look is read from (DoorLook.door_named())"
	look["by"] = by
	return look

# --- leaf ----------------------------------------------------------------------------------------------------------------

## What the door is made of on this face (RoomDoors.made_on()): the edge's look where it is one of MADE_LOOKS, else the family of
## the name the look was read from; on a dressed face (dressed()) the family, growth and rock the wall's own leaf ("") unless cut
## branches or a piece of the wall.
static func made_of(facts: Dictionary) -> String:
	var door: Dictionary = facts.get("door", {})
	var family: String = str(door.get("family", ""))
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

## Whether the face is a built wall (RoomDoors.dressed_side()): dressed stone, or a kit's masonry standing as rock.
static func dressed(facts: Dictionary) -> bool:
	var kind: String = str(facts.get("side_kind", ""))
	return kind == "stone" or (kind == "rock" and not str((facts.get("kit", {}) as Dictionary).get("kit", "")).is_empty())

## Whether a kit walls the face (the side's kit facts, KitFace.of()), the face not a hedge or a fence: the bake lays the kit's wall,
## its doorway arch round the door.
static func kit_walled(facts: Dictionary) -> bool:
	return not (facts.get("kit", {}) as Dictionary).is_empty() and not str(facts.get("side_kind", "")) in ["hedge", "fence"]

## What the door hangs as in a wall (RoomDoors.leaf_family()): a door of rock named for a piece of the wall, a seamless or a one-sided
## secret, a nameless hidden door: "wall"; else made_of().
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

## The leaf: {"leaf", "kit", "model"}, one of LEAVES (VERTICAL_LEAVES for a way up or down), with what said it in `by`.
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
		by["leaf"] = "a way into a town or village drawn as its model: the city draws its own gate (bake/building_fronts.py), no leaf of the side's"
		return {"leaf": "none"}
	if bool(facts.get("stated_open", false)):
		by["leaf"] = "a hand states the hidden door's side open (`boundaries` none): no leaf, the way is walked through"
		return {"leaf": "none"}
	if str(door.get("leaf_said", "")) == "plank":
		by["leaf"] = "a hand's door_leaves: plank (MapPresentation.stated_leaf())"
		return {"leaf": "plank"}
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
	if made == "fence" and kind == "fence":
		var gate_of: int = int(facts.get("palisade", 0))
		by["leaf"] = "a door built in the country in a fence side%s" % (" (Settlements.palisade_gate() %d)" % gate_of if gate_of > 0 else "")
		return {"leaf": "palisade_gate" if gate_of > 0 else "field_gate"}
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
			return {"leaf": "cloth"}
		"barred":
			by["leaf"] = "a door of bars (look barred)"
			return {"leaf": "iron_gate"}
	by["leaf"] = "no kit wall, nothing natural: a plain plank door between posts (WayObject.leaf_node())"
	return {"leaf": "plank"}

## The areas whose inlaid doors carry the picture (pictured()): the West-gate's design is Moria's own.
const PICTURE_AREAS: Array[String] = ["moria"]

## Whether the inlaid door on room `id`'s side `direction` carries the picture: only where the room or the room the door leads to lies in
## one of PICTURE_AREAS (the West-gate, 14967 east into Moria). Anywhere else the face is the plain door in the rock, a "rockdoor" (FIX.526,
## the user, 2026-11-15, of Rocky Deadend 113001 in the Tower Hills: "the stone with moria gate entrance should not be used everywhere").
## The one rule: InlayDoor and the way's row (WaySides) ask it.
static func pictured(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	if catalogue == null or not catalogue.rooms.has(id):
		return false
	var rooms: Array = [id]
	rooms.append_array((catalogue.exits_of(id).get(direction, {}) as Dictionary).get("outgoing", []))
	for room: Variant in rooms:
		var area: String = str(catalogue.field(str(room), "area", "")).to_lower()
		for named: String in PICTURE_AREAS:
			if area.contains(named):
				return true
	return false

## The leaf in a kit wall's doorway arch (RoomDoors.hang_arch_leaf()): a plug boulder of a vast place, cut branches, a clump of growth
## or a boulder, bars, nothing where the kit hangs none, the kit's own leaf (or pair) by the name, the wall look's gate, else the dungeon
## kit's plain leaf.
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
		var heap: bool = heap_of(door)        # the face out of doors hangs the same (heap_of(): one answer an edge)
		by["leaf"] = "%s in the cave's own arch" % ("a heap of stones by a name of it (HEAP_NAMES)" if heap else "a boulder")
		return {"leaf": "heap" if heap else "boulder"}
	if made == "barred":
		by["leaf"] = "a door of iron bars in the arch (look barred)"
		return {"leaf": "iron_gate"}
	if not WallKitRule.hangs_leaf(kit):
		by["leaf"] = "the kit %s carries its own doors in its doorway: no leaf (WallKitRule.hangs_leaf())" % kit
		return {"leaf": "none"}
	var own: WallKitRule.Leaf = WallKitRule.leaf_of(kit, "" if secret else called)
	if own != null:
		by["leaf"] = "the kit %s's own leaf%s (WallKitRule.leaf_of())" % [kit, " pair" if own.pair else ""]
		return {"leaf": "pair" if own.pair else "kit", "kit": kit}
	if not secret and WallKitRule.look_leaf(str(facts.get("wall_look", "")), called) != null:
		by["leaf"] = "the %s walls' own gate (WallKitRule.look_leaf())" % str(facts.get("wall_look", ""))
		return {"leaf": "timber_gate"}
	by["leaf"] = "the dungeon kit's plain leaf in the arch (no kit leaf of %s)" % (kit if not kit.is_empty() else "the face")
	return {"leaf": "kit", "kit": kit}

## What the door's name and the room reading's exit row say the leaf is (FIX.443): {"family", "by"}, {} where neither names one of
## NAME_FAMILIES. The name wins: a name that says something else (a boulder, a stone door, a hedge) leaves the reading out, and a name that
## names a family is that family whatever the reading's kind; the reading only answers a door with no name or a bare one ("door").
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

## The leaf a door anyone sees hangs as (FIX.512; the user, 2026-11-14, MAPEDIT.707: "there got to be a GATE to the west": the Ruined Gatehouse's
## "very rusty portcullis", 5579 west, stood as a slab of its wall): where the name or the reading (read_of()) names one of SEEN_FAMILIES, bars and a
## portcullis hang their models, a gate the kit's own leaf where a kit walls the face and the name says gate, the timber gate in another wall,
## the field gate in a fence, a hedge or the open; {} where the read names none. Asked before every other rule of the leaf (leaf_of()): a secret's
## flush slab, the land's thicket or boulder, a cave's arch. A way up or down keeps its lid (vertical_leaf()).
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
			elif kit_walled(facts) and bool(read.get("named", false)):
				# A gate by name in a kit wall is the kit's own (WallKitRule.leaf_of()), whether or not the map hides it.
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

## The leaf the name or the reading gives (read_of()) for a family nobody need see as a door (a gate, bars and a portcullis are seen_leaf()'s), by
## what the face is: {"leaf"} or {} where it names none, or a family of its own (the natural `made` looks, a secret) stands. A trapdoor is a flat
## plank lid, an archway and a gap in a hedge hang nothing (the way is open), a curtain the hanging.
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

## The lid of a way up or down (RoomExits.hang_lid()) by the door's family and name.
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
	by["leaf"] = "the plank lid between rails over a way %s" % direction
	return "hatch" if direction == "up" else "trapdoor"

## Whether the edge's door is a heap of rocks, not one boulder: one answer for both faces (FEAT.217: each face asked its own name, so the
## two faces of one edge could hang a heap and a boulder): any of the door's names, either face's or the one its look is read from.
static func heap_of(door: Dictionary) -> bool:
	var names: Array = (door.get("names", []) as Array).duplicate()
	names.append(door.get("named", ""))
	for name: Variant in names:
		if heap_named(str(name if name != null else "")):
			return true
	return false

## Whether a door's name is one of a heap of rocks, not one boulder (RoomDoors.heap_named()).
static func heap_named(name: String) -> bool:
	return not name.is_empty() and WordLists.compiled(HEAP_NAMES).search(name.to_lower()) != null

# --- a furniture leaf's piece, a cloth leaf's make (RoomDoors.furniture_piece(), cloth_mesh(), cloth_material()) --------------------

## The piece a door of furniture is, by the word of its name (MapPresentation.FURNITURE_DOOR): a bookcase is the shelf, a barrel the
## barrel, a coffin or a sarcophagus the coffin; anything else a crate. `width` is the share of the gap it fills, `height` how tall it
## stands (0: as tall as it is wide, the barrel), `depth` how far it reaches into the room; `lie` 1 lays it on its side across the
## room, and 2 stands a coffin on its end. (RoomDoors.FURNITURE_PIECES, which the game reads until FEAT.217's client half.)
const FURNITURE_PIECES: Array[Dictionary] = [
	{"words": "bookcase|bookshel|shel|cabinet|cupboard|wardrobe|closet|dresser|racks?$", "piece": "shelf", "width": 0.9, "height": 3.2, "depth": 0.4, "lie": 0},
	{"words": "barrel|cask|firkin|keg", "piece": "barrel_wood", "width": 0.8, "height": 0.0, "depth": 0.4, "lie": 1},
	{"words": "coffin|sarcophag|tomb", "piece": "coffin", "width": 0.42, "height": 2.3, "depth": 0.4, "lie": 2},
	{"words": "altar", "piece": "altar_stone", "width": 0.75, "height": 1.1, "depth": 0.4, "lie": 0},
	{"words": "desk|table", "piece": "table", "width": 0.8, "height": 0.95, "depth": 0.4, "lie": 0},
	{"words": "statu|sculpt|idol|effigy", "piece": "statue", "width": 0.6, "height": 2.6, "depth": 0.5, "lie": 0},
	{"words": "pillar|column", "piece": "column", "width": 0.6, "height": 3.2, "depth": 0.5, "lie": 0},
	{"words": "fireplace|hearth", "piece": "hearth", "width": 0.9, "height": 1.6, "depth": 0.5, "lie": 0},
	{"words": "", "piece": "crate", "width": 0.45, "height": 1.3, "depth": 0.4, "lie": 0},
]
## The makes of a hanging (cloth_of()).
const CLOTHS: Array[String] = ["web", "woven", "hide", "folded"]

## Which of FURNITURE_PIECES a door's name is: the first whose words it has, else the last.
static func furniture_of(name: String) -> Dictionary:
	var lowered: String = RoomWords.normalize(name)
	for spec: Dictionary in FURNITURE_PIECES:
		var words: String = spec["words"]
		if not words.is_empty() and WordLists.compiled(words).search(lowered) != null:
			return spec
	return FURNITURE_PIECES[FURNITURE_PIECES.size() - 1]

## What a hanging named `name` is made as (CLOTHS), as the game draws it: "web" a grey veil the gap shows through, hung flat; "woven" a
## tapestry, a banner, a picture or a carpet, flat and woven (room_doors.CLOTH_FLAT); "hide" a hide or a fur, in folds; "folded" a
## curtain, a drape or any other, in deep plain folds.
static func cloth_of(name: String) -> String:
	var lowered: String = name.to_lower()
	if lowered.contains("web"):
		return "web"
	if WordLists.rx("room_doors.CLOTH_FLAT").search(lowered) != null:
		return "woven"
	if lowered.ends_with("hide") or lowered.ends_with("fur"):
		return "hide"
	return "folded"

# --- the other fields ----------------------------------------------------------------------------------------------------

## What the leaf is made of (MATERIALS): the stone or metal the name says, else by the leaf and the wall it stands in; "" where no leaf hangs.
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
	if leaf == "slab" or (leaf in ["kit", "pair"] and (WallKitRule.stone_leaf(str(facts.get("face_kit", kit.get("kit", "")))) \
			or str(door.get("family", "")) == "wall")):
		by["material"] = "a leaf of the wall's dressed stone"
		return "stone"
	if str(facts.get("wall_look", "")) == MaterialRule.EARTH and leaf == "plank":
		by["material"] = "a plank door in walls of earth"
		return "timber"
	by["material"] = "a built leaf of wood"
	return "timber"

## The growth's look of a door of growth (MapPresentation.growth_look(), as the edge's door holds it: style, tall, thorny, origin,
## evidence), {} for another.
static func growth_of(facts: Dictionary, leaf: String, by: Dictionary) -> Dictionary:
	var door: Dictionary = facts.get("door", {})
	if not leaf in ["thicket", "branches", "growth"] or not door.has("growth"):
		return {}
	var said: Dictionary = door["growth"]
	by["growth"] = "MapPresentation.growth_look() of the door's name and the rooms' words (%s)" % str(said.get("origin", ""))
	return said

## A fallen tree's size (RoomDoors.log_size()): the larger where the words call it old or huge.
static func log_of(facts: Dictionary, leaf: String, by: Dictionary) -> Dictionary:
	if leaf != "log":
		return {}
	var big: bool = bool(facts.get("log_big", false))
	by["log"] = "the fallen tree's words %s (room_doors.LOG_BIG_WORDS)" % ("call it old or huge" if big else "say nothing of its size")
	return {"length": LOG_LENGTH.y if big else LOG_LENGTH.x, "thick": LOG_THICK.y if big else LOG_THICK.x}

## Which faces show the door's look (MapPresentation.door_faces()): 3 both, 1 this room's, 2 the room across.
static func faces_of(facts: Dictionary, by: Dictionary) -> int:
	var faces: int = clampi(int(facts.get("faces", 3)), 1, 3)
	by["faces"] = "MapPresentation.door_faces(): %s" % ("both faces" if faces == 3 else "only the face whose words name it")
	return faces

## Whether a kit wall stands round the door on this face (the side's kit facts).
static func walled_of(facts: Dictionary, by: Dictionary) -> bool:
	var walled: bool = kit_walled(facts)
	by["walled"] = "KitFace.of() of the face: %s" % (str((facts.get("kit", {}) as Dictionary).get("cause", "")) if walled else "no kit wall")
	return walled

## A hidden door's cover until it is found (EdgeRules.cover_of(), as the edge's door holds it); the client shows it where no kit walls the face.
static func cover_of(facts: Dictionary, by: Dictionary) -> String:
	var cover: String = str((facts.get("door", {}) as Dictionary).get("cover", ""))
	if cover.is_empty() or bool(facts.get("city_gate", false)):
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

## Whether a secret way's door is described openly from this face (ADR 0145, amends 0039): a door on a side the face's own room's words name
## as one standing there (a reading row of OPEN_KINDS the reading `said` "stated": Birch Gate 10332 east, "A simple trellised gate ..."), or a gate a
## hand says is in plain sight (`seen_gate`, MAPEDIT.24). Such a door is drawn as found from the start (its found look); the way stays closed
## and unfound in every other respect (DiscoveryPolicy is unchanged). The room across's words never show it here: a door seen from inside
## stays concealed outside (0039, FIX.434). The one rule: the face record's `described`, read by the client (EdgeWays.described_on()), the
## side pass (bake/side_portals.py described(): the shared side is laid as the door where every face that hides it describes it) and the tests. False for a door not secret and for a way up or down.
static func described_openly(facts: Dictionary, by: Dictionary = {}) -> bool:
	if not bool((facts.get("door", {}) as Dictionary).get("secret", false)) or not str(facts.get("vertical", "")).is_empty():
		return false
	if bool(facts.get("seen_gate", false)):
		by["described"] = "ADR 0145: a hand says the gate is in plain sight (MapPresentation.seen_gate())"
		return true
	var rows: Array = facts.get("words", [])
	var row: Dictionary = rows[0] if not rows.is_empty() and rows[0] is Dictionary else {}     # this face's own room's row only
	if str(row.get("kind", "")) in OPEN_KINDS and str(row.get("said", "")) == "stated":
		by["described"] = "ADR 0145: the room's words state a %s there (%s)" % [str(row["kind"]), str(row.get("look", "")).strip_edges()]
		return true
	return false

## The leaf a secret door shows once found (D4): {"leaf", "material"} of FOUND_LEAVES and MATERIALS, {} for a door not secret.
static func found_of(facts: Dictionary, by: Dictionary) -> Dictionary:
	var door: Dictionary = facts.get("door", {})
	if not bool(door.get("secret", false)) or bool(facts.get("city_gate", false)):
		return {}
	# A gate, bars or a portcullis the words name openly ("a gate is to your south", 174 Worn Trail; "a very rusty portcullis still stands",
	# 5579) is that door once found: HIDDEN decides its discovery, never its look (FIX.475, the user, 2026-11-13; FIX.512 all SEEN_FAMILIES).
	if str(read_of(facts).get("family", "")) in SEEN_FAMILIES:
		by["found_leaf"] = "D4: a door the words name as one anyone sees, drawn as itself once found (FIX.475, FIX.512)"
		return {}
	var family: String = str(door.get("family", ""))
	var cover: String = str(door.get("cover", ""))
	var kind: String = str(facts.get("side_kind", ""))
	var kit: Dictionary = facts.get("kit", {})
	# A secret in a built wall, found, is the door it hangs as (its leaf: the kit's door, or a slab where its name says a piece of the wall):
	# no flush slab by default (FIX.512, decided by Fable, 2026-11-14; the user on 5096 and 5098: "why do we have this strange default
	# stone slab standing everywhere as default?").
	# The same for a secret nothing natural names in a named kit's wall, a cave's hewn one too (cut_rock: 5598 the massive metal door, 5822
	# the small door): it hangs the kit's leaf, so the rock's own face once found would contradict its words (FIX.512). A bare cave face
	# (no kit) keeps the rock's own face below.
	var named_kit: bool = not str(kit.get("kit", "")).is_empty() and family.is_empty() and cover.is_empty()
	if kit_walled(facts) and (str(kit.get("family", "")) == "worked" or named_kit):
		by["found_leaf"] = "D4: a secret in a built wall shows its own leaf once found (FIX.512)"
		return {}
	if family == "growth" or cover == "curtain" or kind == "hedge":
		by["found_leaf"] = "D4: cut branches of the growth round it"
		return {"leaf": "branches", "material": "growth"}
	if family == "rock" or cover == "rocks":
		by["found_leaf"] = "D4: a boulder of the bank round it"
		return {"leaf": "boulder", "material": "rock"}
	by["found_leaf"] = "D4: the rock's own face"
	return {"leaf": "rock", "material": "rock"}

# --- names ---------------------------------------------------------------------------------------------------------------

## Which name a door's look is read from (D1, the user, 2026-10-28: an openly named hidden door, found, is drawn "not plain -
## according to exit nature"): the leaf's name both rooms hang (`called`, the lower-numbered room's where both name it), unless it
## says nothing of what the door is made of (says_made()) where the other face's name does: "rocks" over "secret", "rubble" over
## "debris", "boulder" over "hole", "shelf" over a nameless face; never a name of a piece of wall ("boards" does not win over
## "flimsydoor": D1, seen once found). Where both say something, or neither, `called`. A hand's leaf name (`door_leaves`, `stated`)
## always stands.
##
## A name of the door's material (MapPresentation.material_door(): a marblegate, a stonedoor) says most: it wins over the other face's
## name whatever that says. "underhill" (a hole, and of rock by its "hill") won over "marblegate" at 11015 north and stood a heap of
## boulders for a marble gate (FEAT.144 T9, the user, 2026-10-29: "This looks like a lone rock").
static func door_named(called: String, names: Array, stated: bool) -> String:
	if stated or MapPresentation.material_door(called):
		return called
	for name: Variant in names:
		if MapPresentation.material_door(str(name)):
			return str(name)
	if says_made(called):
		return called
	for name: Variant in names:
		# Not for a name that makes it a piece of the wall that turns (family "wall": a panel, boards, a moldywall), which is drawn
		# flush and unseen: D1 wants the found door seen.
		if says_made(str(name)) and MapPresentation.door_family(str(name)) != "wall":
			return str(name)
	return called

## Whether a door's name says what it is made of: a family (MapPresentation.door_family(): growth, rock, a wall, furniture, cloth) or a
## material (MapPresentation.material_door(): a stonedoor, an irongate). A hole or a burrow does not: only out of doors does door_look()
## read it as the mouth of a hole, and "hole" over "boulder" stood a plain door at 8565's trail.
static func says_made(name: String) -> bool:
	return not MapPresentation.door_family(name).is_empty() or MapPresentation.material_door(name)

## Names of a way up or down that say only that it is a way (vertical_family()): no boulder over it.
const WAY_ONLY_NAMES: String = "^passage(?:way)?s?$"

## The family of a way up or down's door (EdgeWays._vertical()): its own name's (MapPresentation.door_family()), but not rock (FIX.512's
## wider ROCK_DOOR) where the name is only a way (WAY_ONLY_NAMES: 9361 Goblins End's "passage" down, "a hidden granite goblin door") or
## either face's name is a trapdoor or a hatch (NAME_FAMILIES' trapdoor row): 2172 Rathead Storeroom's up is "garbage" from below and
## "trapdoor" from above ("a trap door under a floor of garbage"). Both keep their lid, not a boulder. A lid of growth ("grassyhatch") or
## of rock by its own name ("rockhatch") keeps its family.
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

# --- ways into a place, arches -------------------------------------------------------------------------------------------

## The front a place with no model shows at its way in (PlaceFronts.look_of(), FEAT.144 T14): hollow, gap, a building word on open
## land (tower, gate, cave, hut, house, door), "" for a track only. `words` lower case.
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
## The words of a way that goes down into a hole: the portal's `ramp`; the hole gets a ramp where the land does not drop already.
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

## The look fields portal_of() lays on an edge's `portal`, named once: EdgeWays._carry_looks() carries exactly these from the bake
## onto a live record (a natural cave mouth and a stone slab had been dropped, review 2026-11-10 item 3).
const PORTAL_KEYS: Array[String] = ["front", "leaf", "ramp", "natural", "slab", "entrance_model", "entrance_piece", "entrance_fallback", "mine", "mouth",
	"piece"]

## What a way into a place shows (the edge's `portal`): {"front" (front_of(), "" none), "leaf" (portal_leaf()), "ramp" (the words go
## down into it: the client adds the ramp where the land's heights do not drop already), "natural", "slab", "entrance_model"
## (entrance_model_of(); `entrance_model`, not `model`: the portal's `model` is a hand's model file), "mine" (mine_of())}. `facts`: words
## (both rooms' names and descriptions, lower case), open (the place's first room stands on open land), front (the place wants a front: a
## miniature with no model or hand icon), door (a DOOR on the way either way), named (the door's name), family (its door_family()), and
## entrance_model_of()'s and mine_of()'s, and mouth_of()'s. `mouth`: what a cave's mouth sits in (mouth_of(), FEAT.224: "", hump,
## outcrop, rock_face, fissure, hole, bank), not the closure's `mouth` bool.
static func portal_of(facts: Dictionary) -> Dictionary:
	var words: String = str(facts.get("words", ""))
	var look: Dictionary = {"front": front_of(words, bool(facts.get("open", false))) if bool(facts.get("front", false)) else "",
		"leaf": portal_leaf(bool(facts.get("door", false)), str(facts.get("named", "")), str(facts.get("family", ""))),
		"ramp": WordLists.compiled(DOWN_INTO).search(words) != null,
		"natural": natural_mouth(bool(facts.get("cave", false)), bool(facts.get("under", false)), str(facts.get("mouth_words", ""))),
		"slab": str(facts.get("hand_look", "")) == "stone", "entrance_model": entrance_model_of(facts),
		"mine": mine_of(str(facts.get("mine_words", "")))}
	look["piece"] = piece_of(facts.merged({"entrance_model": look["entrance_model"]}, true))
	var side_cut: bool = look["piece"] == PIECE_CUT and not bool(facts.get("front_way", false)) and bool(facts.get("outside_open", false))
	look["mouth"] = mouth_of(facts.merged({"ramp": look["ramp"], "side_cut": side_cut, "inset": look["piece"] == PIECE_INSET}, true))
	# E17: a mouth the bake seats is the inset's (its leaf the door, shut when the door is); the cave-door model stands only at an unseated
	# cave front, or where a hand gave the place its icon (MAPEDIT.61, Goblin-town's back door at 8107 north).
	if str(look["mouth"]) in MOUTH_SEATED and str(look["entrance_model"]) == "cave_door" and not bool(facts.get("hand_icon", false)):
		look["entrance_model"] = ""
	# The piece that draws the look (FIX.797 step 3d: picked here, once, by the place's stored seed `seed`, SpaceSchema.seed_of(); the bake's
	# bake/entrance_fronts.py reads it and picks nothing), of the pieces that fit the place's storeys (step 3, fitting()); where none fits,
	# the lowest is taken and the portal says so (`entrance_fallback`: counted, never silent)
	var pool: Array[String] = pieces_of(str(look["entrance_model"]))
	var storeys: int = int(facts.get("storeys", 0))
	var fit: Array[String] = fitting(pool, storeys)
	look["entrance_piece"] = pool_pick(fit, str(facts.get("seed", "")))
	look["entrance_fallback"] = ""
	if not pool.is_empty() and not fit.is_empty() and storeys > 0 and storeys < piece_storeys(fit[0]):
		look["entrance_fallback"] = "no piece of %s stands %d storey%s; the lowest taken" % [look["entrance_model"], storeys, "" if storeys == 1 else "s"]
	return look

## The way-in piece (the portal's `piece`, FEAT.224 package 2; the game reads it and decides nothing from the land): what stands at the
## way in. PIECE_CUT an opening cut into the land the bake raised (a cave's mouth: CaveMouth's inset at the bake's seat), PIECE_INSET a
## built doorway set into the rock or hill a built place is dug into (a smial's other door, a fort's back stair: the same inset, no
## stamp), "hut" a small building standing at the side, "waymark" the muted marker, "gate" a fort's gate (a gate in a wall); a hand's
## icon (`way_icon` of a hand's way) as it says; the front way the place's own icon (its found or hand record), PIECE_CUT for a cave;
## PIECE_COURSE a field gate the place is drawn as (course_gate(), laid by the edge bake). A way drawn as no piece (look door, window,
## stairwell, none) is its look. Never empty.
const PIECE_CUT: String = "cut"
const PIECE_INSET: String = "inset"
## A gate of the land's own course (FIX.569; the user, 2026-11-20, at Birch Gate 10332's trellised white-birch gate: "It takes like 4 times
## more space than it should ... not as city triumph arc. This place is some village"): no model stands at the way, the side's fence or
## hedge runs to its posts and its leaf hangs there (bake/side_compose.py door_leaf(), bake/side_frame.py field_gate()).
const PIECE_COURSE: String = "course"
## The leaves of a gate in the open land's course (seen_leaf(): a gate in a fence, a hedge or the open; a palisade's): never a fort's gate.
const COURSE_GATE_LEAVES: Array[String] = ["field_gate", "palisade_gate"]

## Whether the way into a place `portal` (the edge's portal with its look, portal_of()) whose door hangs `door_leaf` (the door's baked look)
## is a gate of the land's course (PIECE_COURSE): the gate piece of a place drawn as a gate whose `kind` is no keep (a fort's gate is a gate
## in a wall), with no look of its own (a skull gate, a ruin, a guard post keep theirs) and no hand's icon, and the door a gate of the
## land's course (COURSE_GATE_LEAVES). The edge bake asks it once both looks are laid (EdgeTable.record_of(): the door's look reads the
## portal's piece, so the piece cannot read the door's).
static func course_gate(portal: Dictionary, kind: String, door_leaf: String) -> bool:
	return str(portal.get("piece", "")) == "gate" and kind != "keep" and str(portal.get("by", "")) != "hand" \
		and str(portal.get("entrance_model", "")).is_empty() and door_leaf in COURSE_GATE_LEAVES
## The kinds of place whose ways in from the land are mouths when the room entered lies under rock (MOUTH_KINDS; a dug room is one
## whatever the place): natural places, never a house, a fort or a temple dug into a hill (those get PIECE_INSET).
const MOUTH_KINDS: Array[String] = ["cave", "mine"]

## `facts`: portal_of()'s, with the way's own `look`, `by`, `way_icon` (the Portal's: MapLayout.portals_from()), `dug` (the room entered is
## dug: CaveRule), `underground` (it lies under rock: RoomSky), `entrance_model` (entrance_model_of()), `hand` (the hand's site's mouth,
## hand_mouth()). Rule, first match wins: a look that draws no piece; a hand's way (its icon, a cave's cut); a cave's front way: cut; a way the hand's site sets
## in raised land (a seated `hand` mouth): inset, the place's doorway carved into the face the bake raises, never its icon standing
## before it (MAPEDIT.162/330: the Dwarven Halls' gate at Marble Staircase 86 W); another front way: the record's icon; a dug room, or a
## room under rock of a natural place (MOUTH_KINDS): cut; another room under rock: inset; the waymark; a fort's gate; a hut.
static func piece_of(facts: Dictionary) -> String:
	var look: String = str(facts.get("look", "model"))
	if look != "model":
		return look if not look.is_empty() else "none"
	var icon: String = str(facts.get("icon", ""))
	var way_icon: String = str(facts.get("way_icon", ""))
	if str(facts.get("by", "")) == "hand":
		var said: String = way_icon if not way_icon.is_empty() else icon if not icon.is_empty() else "hut"
		# A hand's cave is a cave's mouth like any (FIX.635; the user, 2026-11-27, at Confluence of Two Streams 16026 east into the Troll
		# Caves: a roofed dark arch stood in the stream, "still the same"): cut into the land the bake raises, never the free cave-door model.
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

## A way up or down into a place (the portal's `piece`, FEAT.224 packages 2 and 3): its look where it draws no piece; a hand's icon;
## else the place it enters (piece_of()'s front rule: PIECE_CUT for a cave's hole, else the place's icon), "stairwell" where the place
## has none: never a hut standing at a hole. `facts`: look, by, way_icon, icon (the place's).
static func vertical_piece(facts: Dictionary) -> String:
	var look: String = str(facts.get("look", "model"))
	if look != "model":
		return look if not look.is_empty() else "none"
	if str(facts.get("icon", "")).is_empty() and (str(facts.get("by", "")) != "hand" or str(facts.get("way_icon", "")).is_empty()):
		return "stairwell"
	return piece_of(facts.merged({"front_way": true}, true))

## The props a hand stands in a room that ARE a place's outside, by kind (the name before any ":"; FEAT.224 package 3, "one place, one
## piece"): a way up or down from that room into a place is that prop's door (the slab in the cairn's floor, a door in a tower's foot).
const IN_PIECE_PROPS: Array[String] = ["cairn_chamber", "hut", "roofless_watchtower", "timber_outlook"]

## The outside piece a way up or down from a room into a place is the door of (the portal's `in_piece`; the game draws no hatch, stair
## head or shaft rim for it), "" for none. `facts`: hand_props (the props a hand stands in the room outside), pieces (the keys "<room>
## <side>" of the same place's ways in from that room drawn as a piece). A hand's prop first ("hand:<prop>"), then the place's own piece.
static func in_piece_of(facts: Dictionary) -> String:
	for prop: Variant in facts.get("hand_props", []):
		if str(prop).get_slice(":", 0) in IN_PIECE_PROPS:
			return "hand:" + str(prop)
	var pieces: Array = facts.get("pieces", [])
	return str(pieces[0]) if not pieces.is_empty() else ""

## Whether the way into a cave is a natural mouth by its words (the portal's `natural`, FEAT.217): a cave place (kind, icon and family
## "cave") entered from a room not under a roof or rock (`under`), the names of the two rooms and the door names of the exits either way
## (`mouth_words`) saying nothing built and no waterfall (data/vocab/room_words.json "cave_mouth.NOT_WORDS"). What the mouth sits in is
## mouth_of()'s (the portal's `mouth`, FEAT.224).
static func natural_mouth(cave: bool, under: bool, mouth_words: String) -> bool:
	return cave and not under and WordLists.rx("cave_mouth.NOT_WORDS").search(mouth_words.to_lower()) == null

## Whether a way in is a mine's (WayOpenings.mine()): the words of the room it comes to (RoomWords.joined(), its name and description) say a
## mine (way_openings.MINE_WORDS): the timbered opening.
static func mine_of(words: String) -> bool:
	return not words.is_empty() and WordLists.rx("way_openings.MINE_WORDS").search(words) != null

## What the place's way in looks like (FEAT.217; the game decides none of it), "" for its icon's own
## shape. `facts`: icon, kind, dark, name (the place's: MapLayout.space()), evil (a third of its rooms MUME's EVIL), region
## (Settlements.region_around() of its rooms, else of the room outside), front_way (this edge is the place's front way), inside_name and
## outside_name (the names of the room the way comes to and the room it leaves). The front way: entrance_model(); another way in:
## a fort's gate (fort_gate()): the skull gate where evil, else FORT_GATE; else "". What a hand chose (`model`, a stair well, a
## hobbit-hole) and a cave's natural mouth stay the game's to ask before this (EntranceModels.chosen()). The front way first takes the dark keep
## (`dark_keep`: a dark tower on a wide footprint, dark_keep()) or a cave's door (`cave_door`: a DOOR on the cave's way in, not hidden), the facts
## EdgeWays reads, then its words.
static func entrance_model_of(facts: Dictionary) -> String:
	# A hobbit's house is drawn as its own hill or small model (PortalIcon), never a Meshy entrance (Settlements.hobbit_house(), FIX.872: the
	# bake's Python veto knew only named homes, and the Shire's unnamed holes took a house's piece).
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
		var chosen: String = entrance_model(icon, kind, dark, evil, region, name, words, str(facts.get("own_names", "")))
		# No small cottage stands in a city's street (FEAT.116, ADR 0128; the verifier, 2026-11-26: a three-gabled cottage in Tharbad's yard
		# by 11565): the icon's own house shape, at the footprint's size, stands instead (PortalIcon.build_house()).
		# nor a house the words name no family for (house_look()'s fallback by people): the city draws its own houses
		return "" if chosen in CITY_OWN_SHAPE and bool(facts.get("city", false)) else chosen
	if not icon.is_empty() and fort_gate(kind, name, inside, outside):
		return "evil" if entrance_model("gate", "keep", dark, evil, region, name, words) == "evil" else FORT_GATE
	return ""

## The least a dark tower's footprint measures, on its shorter side, for the dark keep to stand on it: two and a half cells, so the 3 x 3
## footprints take it and a tower of one cell, of 2 x 3 or with no fit keeps the slim built one (the user, 2026-10-08).
const DARK_KEEP_LEAST: float = Grid.SIZE * 2.5

## Whether the space `record` is a dark tower that takes the dark keep, a fortress-tower filling its square with its gate on the footprint's
## front (the user, 2026-10-07: "a better icon for the dark tower, something that takes more place"): drawn as a dark tower, not a spot
## inside the room it is entered from, on a footprint the fit or a hand gave of DARK_KEEP_LEAST or more on its shorter side (the same whichever
## way it faces). A record with no footprint is one cell. By the footprint and not by words.
static func dark_keep(record: Dictionary) -> bool:
	if str(record.get("icon", "")) != "dark_tower" or bool(record.get("inside", false)):
		return false
	if str(record.get("footprint_by", "")) in ["none", "inside"]:
		return false
	var size: Vector2 = LayoutPlacement.fit_units(record, Vector2.ONE * Grid.SIZE)
	return minf(size.x, size.y) >= DARK_KEEP_LEAST

## Another way into a fort that is its gate (fort_gate()) and takes no other look: drawn as the gate icon's piece, a gate in a wall
## (piece_of()). A look of no model: EntranceModels has no piece of it, so the icon's own shape stands.
const FORT_GATE: String = "fort_gate"
## The icons each entrance model may stand in for. No look draws a gate as towers: the castle's keep and its wall between towers
## stood for a keep's or a castle's gate until FIX.522 (the user, 2026-11-14: "THIS IS NOT A TOWER. ITS JUST A GATE"); a gate takes
## its culture's gate in a wall (bake/building_fronts.py GATE_LOOK) or the icon's own wall and arch. tests/gate_not_towers_smoke.gd.
const ENTRANCE_ICONS: Dictionary[String, Array] = {
	"ruin": ["door", "gate", "house", "hut", "stair"], "evil": ["door", "gate"], "guardpost": ["gate", "house", "hut"],
	"tower": ["tower"], "cottage": ["house"], "chapel": ["chapel"], "dwarf_portal": ["cave", "door", "gate"], "arch_natural": ["cave"],
	"arch_mannish": ["door", "gate"], "wall_door": ["door"],
}
## The kinds of place that keep their own shapes whatever their words say.
const OWN_SHAPE_KINDS: Array[String] = ["barrow", "cave", "mine"]
## The regions of orcs and the Shadow: a gate or a door there is the skull gate.
const EVIL_REGIONS: Array[String] = ["angmar", "dol_guldur", "goblin_caves", "isengard", "mordor"]
## The Elves' regions: a tower the white castle tower, an arch the Elven one.
const WHITE_TOWER_REGIONS: Array[String] = ["grey_havens", "lindon", "rivendell", "lorien", "valinor"]
## The icons of a house: a ruin of one is a ruined house, not an arch (house_look()).
const HOUSE_ICONS: Array[String] = ["house", "hut"]
## The fallback looks a house in a city's street does not take (ADR 0128): it keeps its own shape (PortalIcon.build_house()).
const CITY_OWN_SHAPE: Array[String] = ["cottage", "cabin"]
## Where a house with no word of its own is a town's house (the two-storey timber pieces, look `cottage`).
const TOWN_REGIONS: Array[String] = ["bree"]
## The Dunlendings' land: a house with no word of its own is their round house.
const DUNLAND_REGIONS: Array[String] = ["dunland"]
## A house's family by its words, first match wins: [word list, look] (house_look(); the looks' pieces: imported_pieces.json entrance.looks).
const HOUSE_FAMILIES: Array[Array] = [
	["entrance_models.SMIAL_WORDS", "smial"], ["entrance_models.CAVE_WORDS", "cave_door"], ["entrance_models.TENT_WORDS", "tent"],
	["entrance_models.TREE_WORDS", "tree"], ["entrance_models.MILL_WORDS", "mill"], ["entrance_models.BOATHOUSE_WORDS", "boathouse"],
	["entrance_models.FARM_WORDS", "farm"], ["entrance_models.BARN_WORDS", "barn"], ["entrance_models.INN_WORDS", "inn"],
	["entrance_models.SHELTER_WORDS", "shelter"], ["entrance_models.CABIN_WORDS", "cabin"],
]
## The Shire, where a tower or a guard post is a two-storey cottage.
const SHIRE_REGIONS: Array[String] = ["shire", "buckland"]
## The Shire's above-ground hobbit house (the pieces of look `hobbit_house`), and the families it stands for there (house_look()).
const HOBBIT_HOUSE: String = "hobbit_house"
## A temple drawn as a model (the place's kind, as the census's Temple_Ancient_Stone): the look of the temple pieces.
const TEMPLE: String = "temple"
const SHIRE_HOUSE_LOOKS: Array[String] = ["smial", "inn", "cabin"]
## The pieces' catalogue (pieces_of()).
const PIECES_FILE: String = "res://data/props/imported_pieces.json"

## Whether another way into a place is a fort's gate (FORT_GATE, a gate in a wall): the place is a keep or its name
## calls it a castle (entrance_models.CASTLE_WORDS), and the room the way leads into or leaves names the fort or its gate (FORT_DOOR_WORDS).
static func fort_gate(kind: String, name: String, inside_name: String, outside_name: String) -> bool:
	if kind in OWN_SHAPE_KINDS:
		return false
	if kind != "keep" and WordLists.rx("entrance_models.CASTLE_WORDS").search(name.to_lower()) == null:
		return false
	return WordLists.rx("entrance_models.FORT_DOOR_WORDS").search((inside_name + " " + outside_name).to_lower()) != null

## The entrance model a place's front way takes by its words, "" for the icon's own shape.
## `own`: the names of the place's own rooms (EdgeWays' `own_names`): a house or a hut is read by its own words (its name and its rooms', as the
## census read it, FIX.797 step 2), never by the room it is entered from ("Black Hill Market Square" made the house in it no building).
static func entrance_model(icon: String, kind: String, dark: bool, evil: bool, region: String, name: String, words: String, own: String = "") -> String:
	if kind in OWN_SHAPE_KINDS:
		return ""
	if icon in ENTRANCE_ICONS["chapel"]:
		return "chapel"
	var said: String = (name + " " + words).to_lower()
	var home: String = (name + " " + own).to_lower() if not own.is_empty() else said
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
	# a house and a hut alike (the census gave a hut its cabin, shed, tree home or hobbit hole: FIX.797 step 2); a temple its temple
	if icon in HOUSE_ICONS:
		return TEMPLE if kind == TEMPLE else house_look(region, home)
	return ""

## The look of a house a place's words and region give it (the entrance review the user agreed, 2026-12-02: "The cottages for some reason
## are the default, and in my opinion they are the worst"): the first family its words name (HOUSE_FAMILIES, in order), "" where it is
## no building at all (a road, a lawn, a bridge: its own shape), else by its people: the town's house in a town (TOWN_REGIONS), the
## Dunlendings' round house, the Elves' house, the Shire's own shape, a Mannish cabin. The town cottage is never a fallback elsewhere.
## In the Shire (SHIRE_REGIONS) not every hobbit's house is a hole (the Coordinator for the user, 2026-12-03: "pick by the words (hole,
## burrow, bank, smial -> smial; house, cottage, inn -> the hobbit house family)"): words of a hole (smial.HOLE_WORDS, the one list
## Settlements.is_smial() reads) make it a smial; a house, a cottage, an inn or no word of its own the above-ground hobbit house
## (SHIRE_HOUSE_LOOKS -> "hobbit_house"); a mill, a barn, a farm, a tent keep their families.
## `building`: the hand says it is a building (a house drawn in place): no word makes it none.
static func house_look(region: String, said: String, building: bool = false) -> String:
	var shire: bool = region in SHIRE_REGIONS
	if shire and WordLists.rx("smial.HOLE_WORDS").search(said) != null:
		return "smial"
	for family: Array in HOUSE_FAMILIES:
		if _said(str(family[0]), said):
			return HOBBIT_HOUSE if shire and str(family[1]) in SHIRE_HOUSE_LOOKS else str(family[1])
	if not building and _said("entrance_models.NOT_BUILDING_WORDS", said):
		return ""
	if shire:
		return HOBBIT_HOUSE
	if region in TOWN_REGIONS:
		return "cottage"
	if region in DUNLAND_REGIONS:
		return "dunland_house"
	if region in WHITE_TOWER_REGIONS:
		return "elven_house"
	return "cabin"

## The model a building drawn where it stands takes (a room's hand `house_in_place`, FIX.797 step 3b; building_model()): the
## look its words give it as a way in would take (entrance_model() of `icon`, else house_look(): it is a building by the hand's word), and
## of that look's installed pieces (pieces_of()) the one `seed` hashes to (the building's least room id: every room of it the same). ""
## where its words make it no building. The one chooser: tools/house_waves.py picks no model any more.
static func in_place_model(icon: String, region: String, name: String, words: String, seed: String) -> String:
	# its rooms' names first, as a way in's own words (FIX.797 step 2: read with the descriptions' "road", "path", "field", 254 of 258 in-place
	# buildings were "no building" and drew none); then names and words, never "no building": the hand's line says it is one
	var look: String = entrance_model(icon, "", false, false, region, name, "", name)
	if look.is_empty():
		look = house_look(region, (name + " " + words).to_lower(), true)
	var piece: String = pick_piece(look, seed)
	return path_of_piece(piece) if not piece.is_empty() else ""

## The installed piece that draws a place of `look` seeded `seed` (the place's stored number, SpaceSchema.seed_of(); a building's least room):
## of pieces_of(look), the one the seed's String.hash() falls on, the same every bake; "" for no look or no installed piece. The game's one
## pick of a building's model (FIX.797 step 3d); bake/model_pool.py pool_pick() is its mirror for the bake's own looks (towers, gates).
static func pick_piece(look: String, seed: String) -> String:
	return pool_pick(pieces_of(look), seed)

## One of `pool` by the place's `key`, the same every time: the sorted pool's [String.hash(key) % size], "" for an empty pool. The game's
## half of a declared mirror (facts.json building.pool_pick; where-things-are-decided rule 2): bake/model_pool.py pool_pick() is the other,
## and both are held to tests/fixtures/pool_pick.json (tests/test_entrance_fronts.py, tests/entrance_models_smoke.gd). Pure.
static func pool_pick(pool: Array[String], key: String) -> String:
	if pool.is_empty():
		return ""
	var sorted: Array[String] = pool.duplicate()
	sorted.sort()
	return sorted[absi(key.hash()) % sorted.size()]

## Of `pool`, the pieces a place of `storeys` storeys may take (FIX.797 step 3: "A one-room, one-level place cannot take a piece of more
## than one storey"; REQ-51's five-storey house on the one-storey Bee-keeper's Abode): those of no more storeys than the place (a piece's
## `entrance.storeys` in imported_pieces.json, piece_storeys()); where none is that low, the lowest of them, so a hand-made look never draws
## nothing (ADR 0216) and the portal names the fallback (portal_of()). `storeys` 0: the place's storeys are not known, the whole pool.
## bake/model_pool.py fitting() is its mirror, the filter of the bake's own picks (building_fronts: towers, gates, ruined and burned houses;
## facts.json building.pool_pick); both are held to tests/fixtures/pool_fitting.json through fit_by().
static func fitting(pool: Array[String], storeys: int) -> Array[String]:
	var heights: Dictionary = {}
	for piece: String in pool:
		heights[piece] = piece_storeys(piece)
	return fit_by(pool, storeys, heights)

## fitting() of `pool` with each piece's storeys given (`heights` {piece: storeys}; a piece not in it stands 1): the rule itself, read of no
## catalogue, so the mirror's rows (tests/fixtures/pool_fitting.json) hold it and model_pool.fitting() alike. Pure.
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

## How many storeys piece `piece` stands (its `entrance.storeys`, 1 where its catalogue row says none: a piece with no storeys is never
## taller than a one-storey place; tests/test_entrance_fronts.py holds every house look's pieces to carry it).
static func piece_storeys(piece: String) -> int:
	var entry: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PIECES_FILE)), "pieces"), piece)
	return maxi(1, int(TypedRead.dict(entry, "entrance").get("storeys", 1)))

## The installed pieces that may draw a place of `look` (their `entrance.looks` in data/props/imported_pieces.json, a `path` that
## exists), by name: the one pool a way in (pick_piece(), written as the portal's `entrance_piece`) and a building in place
## (in_place_model()) pick from; bake/model_pool.py pieces_of() is its mirror.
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

## The res:// file of piece `piece` (its `path` in data/props/imported_pieces.json), "" for none.
static func path_of_piece(piece: String) -> String:
	return str(TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PIECES_FILE)), "pieces"), piece).get("path", ""))

static func _said(list: String, text: String) -> bool:
	return WordLists.rx(list).search(text) != null

## The leaf that shuts a way into a place (DressedMouth.leaf_of()): "" no door, a metal "iron", wood "timber", growth "roots", a slab, a
## rock, a stone, a wall or no name "stone".
static func portal_leaf(door: bool, named: String, family: String) -> String:
	if not door:
		return ""
	var lowered: String = named.to_lower()
	if MapPresentation.material_door(named) and not MapPresentation.stone_door(named):
		return "timber" if WallKitRule.wooden_name(lowered) else "iron"
	if not lowered.is_empty() and WordLists.rx(IRON_KEY).search(lowered) != null:
		return "iron"
	return "roots" if family == "growth" else "stone"

## What stands in an open way whose words name an arch (RoomArches.choice(), FEAT.144 T10): {"kind": ruin | timber | elven_open | kit
## | growth, "kit", "bars"}, {} for none. `reading` RoomFacts.way_reading(); `culture` the room's builders; `side_kit` the side's wall
## kit; `growth` the side is a barrier of growth (its accent hedge, trees or growth).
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
	var kit: String = side_kit if WallKitRule.has_piece(side_kit, "gate") and WallKitRule.base(side_kit) == "worked" else ""
	return {"kind": "kit", "kit": kit, "bars": bars}

## The words that say a side is open or fenced by a rail, not a doorway in a wall (FEAT.144 T8's study exception): "open to the sea, with no
## rail", "open air", a railing or a parapet along it.
const OPEN_SIDE_WORDS: Array[String] = ["open (?:to|onto|towards?|on|air|side|edge)", "rails?", "railings?", "balustrades?", "parapets?", "unwalled"]

## The elven kit's open archway in an open way (RoomArches.elven_wanted(), moved here, FEAT.217; the user, Q3 of 2026-10-28: "in the
## cities probably on every, outside where there is an exit, secret or not"): {"kind": "elven_open", "kit", "bars": false, "by"}, {} for
## none. The kit puts it in every open way of a side in an elven kit (`kit`, the side's: a `gate_open` piece of the family `family` of the
## face's kit), the study's exceptions apart: none over water (`rooms[].wet`), none where either room's clause that names this side and
## no other says it is open or railed (`rooms[].text`, `.side`), none in a door, a cave's mouth (`mouth`), a way that climbs (`climbs`) or
## a way half the side wide (`wide`: a street carrying on). Outside a city (`city`: either room is one) the opening must be an exit's
## (`exit_here`: either room has an exit on the side); a side opened by the land alone keeps the kit's plain gap.
## `rooms`: [{"wet": bool, "text": the room's description, "side": the direction this room's face looks}].
static func elven_open(facts: Dictionary) -> Dictionary:
	var kit: String = str(facts.get("kit", ""))
	if kit.is_empty() or not WallKitRule.has_piece(kit, "gate_open") or WallKitRule.base(kit) != str(facts.get("family", "")):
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


## The cave mouth rule (FEAT.224 step A, folded from its own file: a bake look decision like the rest). What a cave's mouth sits in, decided by the bake from the map and the words alone (the edge bake runs before the
## land and reads none of it). The value is the edge's `portal.mouth` (portal_of()): "" not a mouth on the land, "outcrop" a
## knob of rock with the mouth in its face, "rock_face" the rock rising along the whole side, "hump" a grassy knoll, "fissure" a tall
## narrow cleft, "hole" a pit going down (the funnel), "bank" an opening in the shore at the water's level. Not to be confused with the
## closure's `mouth` bool (that side is a cave-mouth side).
##
## `mouth_facts()` reads the map; `mouth_of()` is pure, over made-up facts in the tests. Rule, first match wins (docs of the design: feat224-design):
## 0 a hand pick (`hand`) wins; a way down into a cave from land: hole (the only hole: words alone never make one; a horizontal exit is
## rock_face, outcrop or hump facing its direction); 1 no mouth on the land: not a cave place, a way up, the room outside under a roof or a city street
## (a mouth never needs the cell beyond: where another room stands there the land stage lays a lip on the side line, E12); 2 a confident land reading (`reading`, the lc-1 row {"setting", "conf"}; step D lays it, until then {});
## 3 water outside: rock words -> rock_face, else bank; 4 words: a cleft -> fissure, a cliff -> rock_face;
## 5 the country: rock words, mountains in or beside, a rock side -> outcrop, else hump.

const MOUTH_WATER: Array[String] = ["WATER", "SHALLOW", "RAPIDS"]
const MOUTH_READING_CONFIDENT: float = 0.5
const MOUTH_READING_VALUES: Dictionary = {"rock_face": "rock_face", "outcrop": "outcrop", "arch": "outcrop", "hillside": "hump", "fissure": "fissure"}
## What a hand-picked mouth (`hand`, the seam for a list of cases the user chooses; no list yet) may say. Words never give "hole".
const MOUTH_HAND_VALUES: Array[String] = ["outcrop", "rock_face", "hump", "fissure", "hole", "bank"]
## The mouth values the bake's land stage seats (bake/mouth_land.py SEATED, mouth_seats.json): the inset fills the pocket cut there.
const MOUTH_SEATED: Array[String] = ["outcrop", "rock_face", "hump", "fissure", "bank"]
const MOUTH_ROCK_SIDES: Array[String] = ["rock", "cliff"]

## The hand's sites (FEAT.224 package 5; bake/sites.py reads the same rows through bake/hand_layers.py): a way in's `mouth` there is the
## hand pick of mouth_of() (its `hand` fact), so the land the bake raises and the opening the game draws follow the hand's site.
const HAND_SITES: String = "res://data/overlays/instances_hand.json"

## The `mouth` the hand's site of `space` gives its way in from `room` by `direction` (north, east, ...; up, down), "" for none.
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

## The mouth value for `facts` ("cave", "front_way", "under" as portal_of()'s facts, the keys of mouth_facts(), and "mouth_words", "down", "hand").
## A cave place's front way, or another way in that portal_of() made a cut from open land (`side_cut`: piece_of()'s PIECE_CUT, the room
## outside under the sky), or a built doorway set into a hill (`inset`: piece_of()'s PIECE_INSET, a smial's other door): the land is its
## hill, a `hump` the bake raises and cuts the inset's pocket into (E13), never the hobbit-hole's own hill or a lintel; out of a water room a `bank`.
static func mouth_of(facts: Dictionary) -> String:
	var inset: bool = bool(facts.get("inset", false))
	if not ((bool(facts.get("cave", false)) and bool(facts.get("front_way", false))) or bool(facts.get("side_cut", false)) or inset) or bool(facts.get("under", false)) \
			or str(facts.get("outside_terrain", "")) in ["INDOORS", "CITY", "CAVERN", "TUNNEL"]:
		return ""
	var picked: String = str(facts.get("hand", ""))
	if picked in MOUTH_HAND_VALUES:
		return picked
	if inset:
		# Out of a water room the inset's hill is the shore: an opening in the bank at the water's level, never a knoll's rock stood in the
		# river (13448 N, the rubble-choked way from the Glanduin into the Old Pantry's caved-in corridor, stood a free rock in the water).
		return "bank" if str(facts.get("outside_terrain", "")) in MOUTH_WATER else "hump"
	if bool(facts.get("down", false)):
		return "" if str(facts.get("outside_terrain", "")) in MOUTH_WATER else "hole"
	if bool(facts.get("up_down", false)):
		return ""
	var terrain: String = str(facts.get("outside_terrain", ""))
	var said: String = str(facts.get("words_out", "")).to_lower()
	var reading: Dictionary = facts.get("reading", {})
	var setting: String = str(reading.get("setting", ""))
	if float(reading.get("conf", 0.0)) >= MOUTH_READING_CONFIDENT and MOUTH_READING_VALUES.has(setting):
		return str(MOUTH_READING_VALUES[setting])
	if terrain in MOUTH_WATER:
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

## The map facts of the way `room`/`direction` into a place (the one EdgeWays._portal_facts() builds): `record` the place's space record,
## `outside` and `inside` the rooms either side of its front way, `closure` EdgeWays._closure() as a Callable (room, side).
static func mouth_facts(catalogue: MapCatalogue, layout: MapLayout, record: Dictionary, room: String, direction: String, outside: String, inside: String,
		closure: Callable) -> Dictionary:
	var side: int = ["west", "north", "east", "south"].find(direction)
	var terrain: String = str(catalogue.field(room, "terrain", "")) if catalogue.rooms.has(room) else ""
	var names: PackedStringArray = []
	for id: String in [room, inside]:
		names.append(RoomWords.joined(catalogue, id) if catalogue.rooms.has(id) else "")
	var beside: Array = []
	var rock_side: bool = false
	for around: int in 4:
		for other: Variant in layout.beside(room, around) if layout.rooms.has(room) else []:
			beside.append(str(catalogue.field(str(other), "terrain", "")))
		if around != side and layout.rooms.has(room) and not terrain in Vocab.terrain("rock_look") and not terrain in ["HILLS", "MOUNTAINS"] and str((closure.call(room, around) as Dictionary).get("kind", "")) in MOUTH_ROCK_SIDES:
			rock_side = true
	return {"up_down": direction in ["up", "down"], "down": direction == "down", "outside_terrain": terrain,
		"words_out": RoomWords.joined(catalogue, room) if catalogue.rooms.has(room) else "", "words": " . ".join(names),
		"beside_terrains": beside, "rock_side": rock_side}

## The mouth words of a way: the names of the two rooms and the door names of the exits either way (natural_mouth()).
static func mouth_words(catalogue: MapCatalogue, outside: String, inside: String) -> String:
	var mouth: PackedStringArray = []
	for named_room: String in [inside, outside]:
		mouth.append(str((catalogue.rooms.get(named_room, {}) as Dictionary).get("name", "")))  # "" for a room off the map
	for pair: Array in [[outside, inside], [inside, outside]]:
		mouth.append(str(exit_between(catalogue, str(pair[0]), str(pair[1])).get("door_name", "")))
	return " ".join(mouth)

## Whether the cave `record` is entered through a door (entrance_model_of(), "cave_door"): a cave place drawn as a cave's mouth,
## its way in between the room `outside` and the room `inside` having MUME's DOOR on either side, and neither side hiding it (a secret way
## behind a boulder or brush stays the open mouth).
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

## The exit out of room `from` that leads to room `to`, {} for none.
static func exit_between(catalogue: MapCatalogue, from: String, to: String) -> Dictionary:
	if not catalogue.rooms.has(from):
		return {}
	var exits: Dictionary = catalogue.exits_of(from)
	for side: Variant in exits:
		var entry: Dictionary = exits[side]
		if to in (entry.get("outgoing", []) as Array):
			return entry
	return {}

## The building model a room is drawn as, "" for none (FIX.797 step 3b moved it here from Settlements: the one chooser is this layer's,
## and the map layer may not name it): a hand's `house_model` (a res:// .glb that exists), else, for a building drawn in place (its
## `house_in_place`), the one chooser's (building_in_place()), else its people's house (Settlements.hut_model()). DoorLook.house_record()
## stands it over the building's rooms; EdgeTable.building_models() tells the side bake the model is the room's walls; bake_facts.gd
## gives the bake's pads the in-place rooms' file (MapOverlay.house_models() names them with no path).
static func building_model(catalogue: MapCatalogue, overlay: MapOverlay, room: String) -> String:
	if catalogue == null or overlay == null or not catalogue.rooms.has(room):
		return ""
	var said: Dictionary = overlay.resolve(catalogue, room)
	var path: String = str(said.get("house_model", ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		return path
	var in_place: Dictionary = TypedRead.dict(said, "house_in_place")
	if not in_place.is_empty():
		return building_in_place(catalogue, overlay, room, in_place)
	var one: Array[String] = [room]
	return Settlements.hut_model(catalogue, overlay, one)

## FIX.934 slice 2 (fact house.front): a building's house record, the one decider of which building model stands over it and which way
## it faces: its plan (MapBuildings.house_plan(): its rooms in the building's order, the front over all its rooms and storeys, which every
## lid carries) with "model", the model of its first room that has one (building_model()); {} where none of its rooms has a model.
## The window's lids (MapRoof.build()) and the bake's edge step (EdgeTable.house_records(), read by bake/model_doors.py) read this record:
## the bake and the window turned the model each its own way (bake/model_doors.py house_front(), MapRoof.entrance() over the lid's room
## order) and drew two doors at 118096 north (the Log Collection Area). The user: "I esp. did not like the conclusion, that we do the same
## things at multiple plaes and only fix one when something breaks."
static func house_record(catalogue: MapCatalogue, overlay: MapOverlay, plan: Dictionary) -> Dictionary:
	if catalogue == null or overlay == null:
		return {}
	for room: Variant in plan.get("rooms", []):
		var model: String = building_model(catalogue, overlay, str(room))
		if not model.is_empty():
			return {"rooms": plan["rooms"], "model": model, "front": plan.get("front", [])}
	return {}

## The house record (house_record()) of the house `room` is a room of, {} where no model stands over it (fact house.model_stands,
## FIX.934): only where the run time stands a lid over it (`buildings`.stands(): MapBuildings, the one stand test); its building's plan
## (key_of(), MapBuildings.building()), or the room alone where it stands with no building of its own (a legend home standing as the
## town's house, LegendHouse). The edge step's records (EdgeTable.house_records(), and its `models` from them) and a way's house
## (standing_model()) read it.
static func room_house(catalogue: MapCatalogue, overlay: MapOverlay, room: String, buildings: MapBuildings) -> Dictionary:
	if buildings == null or not buildings.stands(room):
		return {}
	var key: String = buildings.key_of(room)
	if not key.is_empty():
		return house_record(catalogue, overlay, buildings.building(key).get("house", {}))
	return house_record(catalogue, overlay, MapBuildings.house_plan(catalogue, [room], [Vector3i.ZERO]))

## The building model that stands over `room`, "" for none: its house record's (room_house()), the model of the whole house, so a room of
## it with no model of its own stands under it too (FIX.934 slice 3: 13764 under Dunland_Chiefs_Hall, 17237 under Hobbit_Stone_Cottage
## asked their own building_model() and were left out of the edges' `models`). A way's house (EdgeWays.house_stands(): a legend home's
## house, no read arch before a house) reads it.
static func standing_model(catalogue: MapCatalogue, overlay: MapOverlay, room: String, buildings: MapBuildings) -> String:
	return str(room_house(catalogue, overlay, room, buildings).get("model", ""))

## The model of the building drawn in place that `room` is part of (its `house_in_place` `said`, FIX.797 step 3b): the one chooser's
## (in_place_model()) for the words and region of all its rooms (Settlements.in_place_rooms()), seeded by the building's `with`, so every
## room of it, the game's MapRoof and the bake's pads (settle house_floors, EdgeTable.building_models()) take the same file.
static func building_in_place(catalogue: MapCatalogue, overlay: MapOverlay, room: String, said: Dictionary) -> String:
	var rooms: Array[String] = Settlements.in_place_rooms(catalogue, overlay, room, str(said.get("with", "")))
	var names: PackedStringArray = []
	var words: PackedStringArray = []
	for id: String in rooms:
		names.append(str(catalogue.field(id, "name", "")))
		words.append(str(catalogue.field(id, "description", "")))
	return in_place_model(str(said.get("icon", "")), Settlements.region_around(catalogue, overlay, rooms), " ".join(names), " ".join(words),
		str(said.get("with", "")))
