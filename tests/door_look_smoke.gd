# tier: fast
extends "res://tests/test_support.gd"

# FEAT.217: DoorLook.of(), the bake's one decision of a door's look, over made-up facts -- rules, not rooms. One row per field and per
# leaf name the client's dispatch hangs (DoorLeafDispatch.LEAVES, which DoorLook.LEAVES must equal), a way's lid, a found secret's D4
# leaf, the name a look is read from (door_named(), moved here from EdgeWays: the door_words and outdoor_doors rows), a place's front,
# leaf and ramp, and an open way's arch (the arches rows).
#
#   ./run.sh --headless --script tests/door_look_smoke.gd

## The client dispatch's leaves (src/runtime/rooms/door_leaf_dispatch.gd, FEAT.217's client half): the record may name these only.
const DISPATCH_LEAVES: Array[String] = ["none", "plank", "pair", "field_gate", "palisade_gate", "timber_gate", "iron_gate", "portcullis", "kit",
	"slab", "furniture", "cloth", "thicket", "branches", "log", "boulder", "heap", "plug", "burrow", "inlay", "rockdoor"]

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## Facts of a door on one face: `door` over a plain door's, the rest as given.
func facts(door: Dictionary, rest: Dictionary = {}) -> Dictionary:
	var made: Dictionary = {"flags": [], "names": ["", ""], "called": "", "named": "", "family": "", "look": "", "secret": false, "cover": ""}
	made.merge(door, true)
	var given: Dictionary = {"door": made, "entry": {}, "side_kind": "none", "kit": {}, "wall_look": "", "palisade": 0,
		"hedge_gate": false, "plug": false, "log_big": false, "faces": 3, "model": ""}
	given.merge(rest, true)
	return given

func leaf(given: Dictionary) -> String:
	return str(DoorLook.of(given)["leaf"])

func named_openings(unseen: Dictionary) -> void:
	var doorway: Dictionary = {"kind": "doorway", "look": "", "material": "", "said": "stated"}
	var flap: Dictionary = doorway.merged({"look": "large hide flap"}, true)
	var curtain: Dictionary = doorway.merged({"kind": "curtain"}, true)
	var guessed: Dictionary = doorway.merged({"said": "context"}, true)
	var far_door: Dictionary = {"kind": "door", "said": "stated"}
	for row: Array in [
		[{"words": [doorway, {}]}, true, "none", "a doorway its own words state is open, with no leaf"],
		[{"words": [curtain, {}]}, true, "cloth", "a curtain hangs there"],
		[{"words": [flap, {}]}, true, "cloth", "a flap hangs there"],
		[{"words": [guessed, {}]}, false, "plank", "a doorway only inferred stays hidden"],
		[{"words": [{}, doorway]}, false, "plank", "a doorway the far room states does not show from here"],
		[{"words": [doorway, far_door]}, true, "plank", "a door the far room states keeps its leaf"],
		[{"words": [doorway, {}], "far_door": true}, true, "plank", "a plain door on the far face keeps its leaf, the hidden face shows it"],
		[{"words": [curtain, {}], "far_door": true}, true, "plank", "a curtain does not take it either"],
	]:
		var look: Dictionary = DoorLook.of(facts(unseen, row[0]))
		check_eq([look["described"], look["leaf"]], [row[1], row[2]], str(row[3]))
		check(look["leaf"] == "plank" or (look["found_leaf"] == "" and look["cover"] == ""), "%s: an opening has no cover and no other look once found" % row[3])
	var called: Dictionary = DoorLook.of(facts(unseen.merged({"named": "panel", "called": "panel"}, true), {"words": [doorway, {}]}))
	check_eq([called["described"], called["leaf"]], [false, "plank"], "a door with a name is not opened by a doorway")
	check_eq(leaf(facts({"named": ""}, {"words": [doorway, {}]})), "plank", "a way that is no secret keeps its leaf")

func run() -> void:
	var dwarven: Dictionary = {"cause": "building", "family": "worked", "kit": "dwarven"}
	var cave: Dictionary = {"cause": "cave", "family": "natural", "kit": ""}
	var stone: Dictionary = {"cause": "building", "family": "worked", "kit": ""}
	var rows: Array = [
		# [leaf, facts, what]
		["none", facts({"named": "", "secret": true, "flags": ["HIDDEN"]}, {"side_kind": "rock", "stated_open": true}),
			"a hidden door a hand states open hangs none (River Bruinen, 7430)"],
		["pair", facts({"named": "door", "called": "door"}, {"side_kind": "stone", "kit": {"cause": "building", "family": "worked", "kit": "elven"}}),
			"the elven kit's own pair of leaves"],
		["plank", facts({"named": "door", "called": "door"}), "a plain door with no kit wall: the plank door"],
		["plank", facts({"named": "boulder", "family": "rock", "look": "rock", "leaf_said": "plank"}), "a hand's plank stands over the name"],
		["kit", facts({"named": "door", "called": "door"}, {"side_kind": "stone", "kit": {"cause": "building", "family": "worked", "kit": "mannish"}}),
			"the mannish kit's own leaf"],
		["field_gate", facts({"named": "gate", "called": "gate", "look": "fence", "family": ""}, {"side_kind": "fence"}), "a gate built in a fence side"],
		["field_gate", facts({"named": "gate", "called": "gate"}, {"side_kind": "hedge", "hedge_gate": true}), "a gate the words put in a hedge"],
		["palisade_gate", facts({"named": "", "look": "fence"}, {"side_kind": "fence", "palisade": 2}), "a town's palisade gate"],
		["timber_gate", facts({"named": "door", "called": "door"}, {"side_kind": "stone", "kit": stone, "wall_look": "timber"}),
			"a timber wall's own gate in its doorway"],
		["iron_gate", facts({"named": "", "look": "barred"}), "a door of bars"],
		["iron_gate", facts({"named": "", "look": "barred"}, {"side_kind": "stone", "kit": stone}), "bars in a kit doorway"],
		["portcullis", facts({"named": "portcullis", "called": "portcullis"}), "a portcullis by its name"],
		["kit", facts({"named": "door", "called": "door"}, {"side_kind": "stone", "kit": stone}), "the dungeon kit's plain leaf in a built wall"],
		["kit", facts({"named": "door", "called": "door"}, {"side_kind": "stone", "kit": dwarven}), "the dwarven kit's own leaf"],
		["slab", facts({"named": "panel", "called": "panel", "family": "wall"}, {"side_kind": "stone", "kit": stone}), "a panel of the wall turns"],
		["kit", facts({"named": "", "secret": true}, {"side_kind": "stone", "kit": stone}),
			"a nameless secret in a built wall is the kit's door, no flush slab (FIX.512, decided by Fable 2026-11-14: 5096, 5098)"],
		["furniture", facts({"named": "bookcase", "called": "bookcase", "family": "furniture"}, {"side_kind": "stone", "kit": stone}),
			"a bookcase on the wall"],
		["cloth", facts({"named": "tapestry", "called": "tapestry", "family": "cloth"}, {"side_kind": "stone", "kit": stone}), "a hanging over the gap"],
		["cloth", facts({"named": "curtain", "family": "cloth", "look": "cloth"}), "a curtain out of doors"],
		["thicket", facts({"named": "hedge", "family": "growth", "look": "growth", "growth": {"style": "thicket"}}), "a way through a hedge"],
		["thicket", facts({"named": "roots", "family": "growth", "look": "growth", "growth": {"style": "thicket"}}, {"side_kind": "rock", "kit": cave}),
			"roots in a cave's own arch"],
		["branches", facts({"named": "deadbranches", "family": "growth", "look": "growth", "growth": {"style": "branches"}}),
			"cut branches across the way"],
		["branches", facts({"named": "deadbranches", "family": "growth", "look": "growth", "growth": {"style": "branches"}}, {"side_kind": "rock", "kit": cave}),
			"cut branches in an arch (MAPEDIT.133)"],
		["log", facts({"named": "tree", "family": "growth", "look": "log"}), "a fallen tree across the way"],
		["boulder", facts({"named": "boulder", "family": "rock", "look": "rock"}, {"side_kind": "rock"}), "a boulder of the bank"],
		["boulder", facts({"named": "boulder", "family": "rock", "look": "rock"}, {"side_kind": "rock", "kit": cave}), "a boulder in a cave's arch"],
		["heap", facts({"named": "rubble", "family": "rock", "look": "rock"}, {"side_kind": "rock"}), "a heap of stones by its name"],
		["heap", facts({"named": "boulder", "names": ["boulder", "rubble"], "family": "rock", "look": "rock"}, {"side_kind": "rock"}),
			"one answer per edge: a heap where either face's name is one, so both faces hang the same leaf (FEAT.217)"],
		["heap", facts({"named": "rocks", "names": ["rocks", "secret"], "family": "rock", "look": "rock"}, {"side_kind": "rock", "kit": cave}),
			"a heap in a cave's arch as on the face out of doors: one leaf an edge (FEAT.217)"],
		["plug", facts({"named": "boulder", "family": "rock", "look": "rock"}, {"side_kind": "rock", "kit": cave, "plug": true}),
			"a vast place's boulder door"],
		["burrow", facts({"named": "burrow", "look": "ground"}), "the mouth of a burrow"],
		["inlay", facts({"named": "", "look": "inlay"}), "a door inlaid in smooth rock"],
		["rockdoor", facts({"named": "", "look": "rockdoor"}), "a plain door in smooth rock"],
	]
	var named: Dictionary = {}
	for row: Array in rows:
		var got: String = leaf(row[1])
		check(got == str(row[0]), "%s: %s (got %s, by %s)" % [row[2], row[0], got, DoorLook.of(row[1])["by"].get("leaf", "")])
		named[str(row[0])] = true
	check(DoorLook.LEAVES == DISPATCH_LEAVES, "DoorLook.LEAVES is the client dispatch's list (DoorLeafDispatch.LEAVES)")
	for name: String in DoorLook.LEAVES:
		check(named.has(name), "a row hangs the leaf %s" % name)

	# FIX.443: what the door's name and the room reading's exit row say (read_of()): one row per family, the name winning over the reading.
	var warehouse: Dictionary = {"kind": "gate", "look": "iron gates", "material": "iron"}
	var reads: Array = [
		# [leaf, material, facts, what]
		["iron_gate", "iron", facts({"named": "irongate", "called": "irongate"}, {"side_kind": "stone", "kit": dwarven}), "an iron gate by its name in a kit wall"],
		["iron_gate", "iron", facts({"named": "", "called": ""}, {"side_kind": "stone", "kit": stone, "reading": warehouse}), "the Warehouse's iron gates (11601), named by the reading only"],
		["iron_gate", "iron", facts({"named": "grate", "called": "grate"}), "a grate by its name"],
		["iron_gate", "iron", facts({"named": "", "called": ""}, {"reading": {"kind": "grate", "look": "", "material": ""}}), "a grate by the reading's kind"],
		["portcullis", "iron", facts({"named": "portcullis", "called": "portcullis"}, {"side_kind": "stone", "kit": stone}), "a portcullis by its name in a kit wall"],
		["portcullis", "iron", facts({"named": "", "called": ""}, {"reading": {"kind": "portcullis", "look": "", "material": ""}}), "a portcullis by the reading's kind"],
		["plank", "timber", facts({"named": "", "called": ""}, {"side_kind": "stone", "kit": stone, "reading": {"kind": "trapdoor", "look": "", "material": "wood"}}),
			"a trapdoor on a side is a plank lid, not a kit leaf"],
		["none", "", facts({"named": "", "called": ""}, {"side_kind": "stone", "kit": stone, "reading": {"kind": "archway", "look": "", "material": ""}}), "an archway hangs no leaf"],
		["none", "", facts({"named": "gateway", "called": "gateway"}, {"side_kind": "stone", "kit": stone}), "a gateway by its name hangs no leaf"],
		["none", "", facts({"named": "", "called": ""}, {"side_kind": "hedge", "reading": {"kind": "gap_in_hedge", "look": "", "material": ""}}), "a gap in a hedge is open"],
		["timber_gate", "timber", facts({"named": "", "called": ""}, {"side_kind": "stone", "kit": stone, "reading": {"kind": "gate", "look": "wooden gate", "material": "wood"}}),
			"a wooden gate in a wall by the reading"],
		["cloth", "cloth", facts({"named": "", "called": ""}, {"reading": {"kind": "curtain", "look": "", "material": "cloth"}}), "a curtain by the reading's kind"],
		["boulder", "rock", facts({"named": "boulder", "family": "rock", "look": "rock"}, {"side_kind": "rock", "reading": warehouse}), "the name wins: a boulder, whatever the reading says"],
		["kit", "stone", facts({"named": "stonedoor", "called": "stonedoor"}, {"side_kind": "stone", "kit": stone, "reading": warehouse}), "the name wins: a stone door is no gate"],
	]
	for row: Array in reads:
		var read_look: Dictionary = DoorLook.of(row[2])
		check(str(read_look["leaf"]) == str(row[0]) and str(read_look["material"]) == str(row[1]),
			"%s: %s/%s (got %s/%s, by %s)" % [row[3], row[0], row[1], read_look["leaf"], read_look["material"], (read_look["by"] as Dictionary).get("leaf", "")])
	check(str(DoorLook.of({"door": {"family": "", "called": "rustedgrate"}, "vertical": "down"})["material"]) == "iron", "a grate over a way down is iron")
	check(str(DoorLook.of({"door": {"family": "", "called": "hatch"}, "vertical": "up", "reading": {"kind": "trapdoor", "look": "", "material": "wood"}})["leaf"]) == "hatch",
		"a trapdoor over a way up is the plank lid")

	# FIX.512 (MAPEDIT.707: the Ruined Gatehouse's "very rusty portcullis" stood as a slab of its wall): a door its name or the reading names as one
	# anyone sees (DoorLook.SEEN_FAMILIES: a gate, bars, a grate, a portcullis) hangs as that door on every face, found or not, whatever HIDDEN,
	# the land's look (growth, rock, ground), a cave's arch or a kit wall would make of it; never a hidden door's look, and once found its own.
	var seen_leaves: Dictionary = {"gate": ["timber_gate", "field_gate", "palisade_gate", "pair", "kit", "none"], "iron_gate": ["iron_gate"],
		"grate": ["iron_gate"], "portcullis": ["portcullis"]}
	var hidden_looks: Array[String] = ["slab", "rockdoor", "boulder", "heap", "thicket", "branches", "plank", "burrow", "log", "plug"]
	var faces: Array = [{"side_kind": "stone", "kit": stone}, {"side_kind": "stone", "kit": dwarven}, {"side_kind": "rock", "kit": cave},
		{"side_kind": "rock"}, {"side_kind": "hedge"}, {"side_kind": "fence"}, {"side_kind": "none"}, {"side_kind": "stone"}]
	var doors: Array = [{"named": "", "secret": true, "flags": ["HIDDEN"]}, {"named": "", "secret": true, "flags": ["HIDDEN"], "cover": "rocks"},
		{"named": "", "look": "growth", "family": ""}, {"named": "", "look": "rock"}, {"named": "", "look": "ground"}, {"named": ""}]
	var seen_checked: int = 0
	for family: String in seen_leaves:
		for face: Dictionary in faces:
			for door: Dictionary in doors:
				var rest: Dictionary = face.duplicate()
				# The readings have no kind iron_gate: bars are a gate whose look says iron (read_of() BARS_WORDS).
				rest["reading"] = {"kind": "gate", "look": "iron bars", "material": "iron"} if family == "iron_gate" else {"kind": family, "look": "", "material": ""}
				var seen: Dictionary = DoorLook.of(facts(door, rest))
				var shown: String = str(seen["leaf"])
				check(shown in (seen_leaves[family] as Array) and not shown in hidden_looks and str(seen["found_leaf"]).is_empty(),
					"a door read as %s on a %s face (%s) hangs as itself, found or not (got %s, found %s, by %s)" % [family, face.get("side_kind", ""),
					door, shown, seen["found_leaf"], (seen["by"] as Dictionary).get("leaf", "")])
				seen_checked += 1
	check(DoorLook.SEEN_FAMILIES == ["gate", "iron_gate", "grate", "portcullis"], "the families a door is seen by are a gate, bars, a grate, a portcullis")
	var gatehouse: Dictionary = DoorLook.of(facts({"named": "", "secret": true, "flags": ["HIDDEN"]},
		{"side_kind": "stone", "kit": {"cause": "building", "family": "worked", "kit": "mannish"}, "reading": {"kind": "portcullis", "look": "very rusty", "material": ""}}))
	check(str(gatehouse["leaf"]) == "portcullis" and str(gatehouse["material"]) == "iron",
		"5579 Ruined Gatehouse west: a hidden nameless door the reading calls a portcullis, in a mannish kit wall, is an iron portcullis (got %s/%s)" % [gatehouse["leaf"], gatehouse["material"]])
	print("door_look_smoke: %d seen-door faces checked" % seen_checked)

	# Every look carries every field, and what said each.
	var look: Dictionary = DoorLook.of(facts({"named": "door", "called": "door"}))
	for field: String in ["leaf", "material", "faces", "walled", "cover", "found_leaf", "found_material", "secret", "hidden", "palisade", "named", "by"]:
		check(look.has(field), "the look has its %s" % field)
	for field: String in ["leaf", "material", "faces", "walled", "secret", "hidden", "palisade", "named"]:
		check(not str((look["by"] as Dictionary).get(field, "")).is_empty(), "the look says what said its %s" % field)
	check(str(DoorLook.of(facts({"named": "door"}, {"side_kind": "stone", "kit": dwarven})).get("kit", "")) == "dwarven", "a kit leaf names its kit")

	# material: the name's stone or metal, else by the leaf and its wall; only the kits' words.
	var materials: Array = [["marble", facts({"named": "marblegate"})], ["granite", facts({"named": "granitedoor"})],
		["stone", facts({"named": "stonedoor"})], ["iron", facts({"named": "irongate"})], ["timber", facts({"named": "oakdoor"})],
		["iron", facts({"named": "", "look": "barred"})], ["growth", facts({"named": "hedge", "family": "growth", "look": "growth", "growth": {"style": "thicket"}})],
		["rock", facts({"named": "boulder", "family": "rock", "look": "rock"})], ["earth", facts({"named": "burrow", "look": "ground"})],
		["cloth", facts({"named": "curtain", "family": "cloth", "look": "cloth"})], ["stone", facts({"named": "panel", "family": "wall"}, {"side_kind": "stone", "kit": stone})],
		["timber", facts({"named": "door"})]]
	for row: Array in materials:
		var made: String = str(DoorLook.of(row[1])["material"])
		check(made == str(row[0]) and made in DoorLook.MATERIALS, "material %s (got %s)" % [row[0], made])

	# growth, log, faces, walled, cover, secret, hidden
	var hedge: Dictionary = DoorLook.of(facts({"named": "hedge", "family": "growth", "look": "growth", "growth": {"style": "thicket", "tall": 1.4, "thorny": true}}))
	check(float((hedge.get("growth", {}) as Dictionary).get("tall", 0.0)) == 1.4 and bool(hedge["growth"].get("thorny", false)), "a growth door keeps its growth's look")
	check(not DoorLook.of(facts({"named": "door"})).has("growth"), "a plank door has no growth")
	var old_log: Dictionary = DoorLook.of(facts({"named": "tree", "look": "log"}, {"log_big": true}))
	var plain_log: Dictionary = DoorLook.of(facts({"named": "tree", "look": "log"}))
	check(float(old_log["log"]["length"]) > float(plain_log["log"]["length"]) and float(old_log["log"]["thick"]) > float(plain_log["log"]["thick"]),
		"an old or huge fallen tree lies longer and thicker")
	check(int(DoorLook.of(facts({"named": "tapestry"}, {"faces": 1}))["faces"]) == 1 and int(look["faces"]) == 3, "faces as door_faces() says")
	check(int(DoorLook.of(facts({"named": "", "look": "fence"}, {"side_kind": "fence", "palisade": Settlements.PALISADE_RING_GATE}))["palisade"]) \
		== Settlements.PALISADE_RING_GATE and int(look["palisade"]) == 0, "the door carries its palisade gate (Settlements.palisade_gate())")
	check(bool(DoorLook.of(facts({"named": "door"}, {"side_kind": "stone", "kit": stone}))["walled"]) and not bool(look["walled"]),
		"walled where a kit walls the face")
	check(not bool(DoorLook.of(facts({"named": "gate"}, {"side_kind": "hedge", "kit": stone}))["walled"]), "a hedge is no kit wall whatever the room wears")
	var hidden: Dictionary = DoorLook.of(facts({"named": "rocks", "family": "rock", "look": "rock", "flags": ["HIDDEN"], "secret": true, "cover": "rocks"}))
	check(str(hidden["cover"]) == "rocks" and bool(hidden["secret"]) and bool(hidden["hidden"]), "a hidden door of rock keeps its cover, secret and hidden")

	# found_leaf (D4): natural, of the surround; in a built wall the door's own leaf (FIX.512).
	var found: Array = [["branches", facts({"named": "bushes", "family": "growth", "secret": true})],
		["branches", facts({"named": "", "secret": true, "cover": "curtain"})],
		["boulder", facts({"named": "", "secret": true, "cover": "rocks"})],
		["rock", facts({"named": "", "secret": true}, {"side_kind": "rock", "kit": cave})]]
	var built_secret: Dictionary = DoorLook.of(facts({"named": "", "secret": true}, {"side_kind": "stone", "kit": stone, "built_kit": stone}))
	check(str(built_secret["found_leaf"]).is_empty() and str(built_secret["leaf"]) == "kit",
		"a found secret in a built wall shows its own leaf, the kit's door, never a flush slab by default (FIX.512, decided by Fable 2026-11-14; got %s/%s)" % [built_secret["leaf"], built_secret["found_leaf"]])
	for row: Array in found:
		var made: Dictionary = DoorLook.of(row[1])
		check(str(made["found_leaf"]) == str(row[0]) and str(made["found_leaf"]) in DoorLook.FOUND_LEAVES, "found_leaf %s (got %s)" % [row[0], made["found_leaf"]])
	check(str(DoorLook.of(facts({"named": "", "secret": true}, {"side_kind": "rock", "kit": cave}))["found_material"]) == "rock",
		"a found secret in natural rock is of that rock, never a built frame")
	for rock: bool in [false, true]:
		var lid: Dictionary = DoorLook.of({"door": {"family": "", "called": "", "secret": true}, "vertical": "down", "in_rock": rock})
		check(str(lid["leaf"]) == "trapdoor" and (str(lid["found_leaf"]) == "rock") == rock, "a hidden lid is of the rock only in a floor of rock (%s)" % [lid])
	check(str(look["found_leaf"]).is_empty(), "a door not secret has no found leaf")
	var bushes: Dictionary = {"family": "growth", "named": "bushes", "called": "bushes", "secret": true}
	var laid_rock: Dictionary = DoorLook.of(facts(bushes.merged({"look": "rockdoor"}), {"side_kind": "stone", "kit": stone}))
	check(str(laid_rock["leaf"]) == "rockdoor" and str(laid_rock["found_leaf"]) != "branches",
		"a hand's rock door goes before the growth a word names, once found too (FIX.1522; got %s/%s)" % [laid_rock["leaf"], laid_rock["found_leaf"]])
	var laid_inlay: Dictionary = DoorLook.of(facts(bushes.merged({"look": "inlay"}), {"side_kind": "stone", "kit": stone}))
	check(str(laid_inlay["leaf"]) == "inlay" and str(laid_inlay["found_leaf"]) == "branches",
		"a hand's inlaid door goes before the growth a word names (FIX.1522; got %s/%s)" % [laid_inlay["leaf"], laid_inlay["found_leaf"]])
	for heap_name: String in ["rocks", "looserocks", "rockpile"]:
		var bank: Dictionary = DoorLook.of(facts({"named": heap_name, "names": [heap_name, ""], "family": "rock", "look": "rock", "secret": true, "cover": "rocks"}))
		check(str(bank["leaf"]) == "heap" and str(bank["found_leaf"]).is_empty(),
			"a secret heap of rock (%s) stays a heap once found, never one boulder (FIX.570; got %s/%s)" % [heap_name, bank["leaf"], bank["found_leaf"]])

	# A way's lid (RoomExits.hang_lid()).
	var lids: Array = [["hatch", "", "", "up"], ["trapdoor", "", "trapdoor", "down"], ["carpet", "cloth", "rug", "down"], ["growth", "growth", "roots", "down"],
		["boulder", "rock", "boulder", "down"], ["coffin", "furniture", "coffin", "down"], ["altar", "furniture", "altar", "down"]]
	for row: Array in lids:
		var lid: Dictionary = DoorLook.of({"door": {"family": row[1], "called": row[2]}, "vertical": row[3]})
		check(str(lid["leaf"]) == str(row[0]) and str(lid["leaf"]) in DoorLook.VERTICAL_LEAVES, "a way %s's lid %s (got %s)" % [row[3], row[0], lid["leaf"]])

	# The name a look is read from (door_named(); the outdoor_doors and door_words rows, D1 and FEAT.144 T9).
	check(DoorLook.door_named("underhill", ["underhill", "marblegate"], false) == "marblegate"
		and DoorLook.door_named("marblegate", ["marblegate", "underhill"], false) == "marblegate"
		and DoorLook.door_named("dirtclump", ["dirtclump", "hillgrass"], false) == "dirtclump"
		and DoorLook.door_named("cavewall", ["cavewall", "stonedoor"], false) == "stonedoor"
		and DoorLook.door_named("underhill", ["underhill", "marblegate"], true) == "underhill",
		"a name of the door's material wins over the other face's, whatever that says; a hand's name stands")
	check(DoorLook.door_named("secret", ["secret", "rocks"], false) == "rocks" and DoorLook.door_named("hedge", ["hedge", "rocks"], false) == "hedge"
		and DoorLook.door_named("secret", ["secret", "rocks"], true) == "secret" and DoorLook.door_named("hole", ["hole", "boulder"], false) == "boulder"
		and DoorLook.door_named("stonedoor", ["stonedoor", "panel"], false) == "stonedoor"
		and DoorLook.door_named("flimsydoor", ["flimsydoor", "boards"], false) == "flimsydoor",
		"the leaf's name unless it says nothing where the other does; never a name of a piece of wall")

	# A way into a place (PlaceFronts.look_of(), DressedMouth.leaf_of(), the bake's ramp).
	var hollow: Dictionary = DoorLook.portal_of({"words": "at the base of a large tree . a hollow in the old tree", "open": true, "front": true})
	check(str(hollow["front"]) == "hollow" and str(hollow["leaf"]).is_empty() and not bool(hollow["ramp"]), "a hollow in a tree, no door, no ramp")
	check(str(DoorLook.portal_of({"words": "a gap in the hedge", "front": true})["front"]) == "gap", "a gap in a hedge")
	check(str(DoorLook.portal_of({"words": "a small cottage", "open": true, "front": true})["front"]) == "house"
		and str(DoorLook.portal_of({"words": "a small cottage", "open": false, "front": true})["front"]).is_empty(), "a building word on open land only")
	check(str(DoorLook.portal_of({"words": "a path to the wood", "open": true, "front": true})["front"]).is_empty(), "a track only: no front")
	var keys: Array = DoorLook.portal_of({}).keys()
	keys.sort()
	var listed: Array = DoorLook.PORTAL_KEYS.duplicate()
	listed.sort()
	check(keys == listed, "every look field portal_of() lays is in DoorLook.PORTAL_KEYS, so the live record carries it: %s" % [keys])
	check(str(DoorLook.portal_of({"words": "a hollow in the tree", "front": false})["front"]).is_empty(), "no front where the place has its own model")
	check(bool(DoorLook.portal_of({"words": "you crawl down into the dark"})["ramp"]), "a way that crawls down into a hole wants a ramp")
	for row: Array in [["iron", "irondoor", ""], ["timber", "woodendoor", ""], ["iron", "grate", ""], ["roots", "roots", "growth"], ["stone", "slab", "rock"],
			["stone", "", ""]]:
		check(DoorLook.portal_leaf(true, str(row[1]), str(row[2])) == str(row[0]), "a way in's leaf %s by %s" % [row[0], row[1]])
	check(DoorLook.portal_leaf(false, "irondoor", "").is_empty(), "no door, no leaf")

	# An open way's arch (the arches rows, RoomArches.choice()).
	var said: Dictionary = {"word": "arch"}
	check(DoorLook.arch_of({}, "", "", false).is_empty(), "no word, no arch")
	check(str(DoorLook.arch_of(said, "elven", "", false)["kind"]) == "elven_open", "an elven room: the elven open arch")
	check(str(DoorLook.arch_of(said, "", "elven", false)["kit"]) == "elven", "a side in the elven kit: the elven archway")
	var small_words: Array = ["A small archway leads north into the yard."]
	var carved_words: Array = ["A carved arch of white stone spans the stair."]
	var formed: Dictionary = DoorLook.with_form(DoorLook.arch_of(said, "elven", "", false), small_words)
	check(str(formed.get("form", "")) == "small" and str(DoorLook.with_form(formed, carved_words).get("form", "")) == "small", "a small arch words: the small form, set once")
	check(str(DoorLook.with_form(DoorLook.arch_of(said, "elven", "", false), carved_words).get("form", "")) == "carved", "a carved arch words: the carved form")
	check(not DoorLook.with_form(DoorLook.arch_of(said, "elven", "", false), ["An arch of stone."]).has("form"), "plain words: no form, the plain gate")
	check(not DoorLook.with_form(DoorLook.arch_of({"word": "arch", "wood": true}, "elven", "", false), small_words).has("form"), "a timber arch takes no form")
	check(str(DoorLook.arch_of({"word": "arch", "ruin": true}, "elven", "", false)["kind"]) == "ruin", "a ruin wins over the culture")
	check(str(DoorLook.arch_of({"word": "arch", "wood": true}, "elven", "", false)["kind"]) == "timber", "a wooden arch is the timber kit's")
	check(str(DoorLook.arch_of(said, "", "", true)["kind"]) == "growth", "an arch in a barrier of growth is grown of it")
	check(bool(DoorLook.arch_of({"word": "arch", "bars": true}, "", "", true)["bars"]) and str(DoorLook.arch_of({"word": "arch", "bars": true}, "", "", true)["kind"]) == "kit",
		"a barred arch stays the kit's, with its bars")

	# The elven open archway in an open way (RoomArches.elven_wanted(), moved here), the natural mouth and a hand's stone slab.
	var way: Dictionary = {"kit": "elven", "family": "worked", "city": true, "exit_here": false,
		"rooms": [{"wet": false, "text": "A paved street.", "side": "north"}, {"wet": false, "text": "A square.", "side": "south"}]}
	var elven: Dictionary = DoorLook.elven_open(way)
	check(str(elven.get("kind", "")) == "elven_open" and not str(elven.get("by", "")).is_empty(), "an elven city way: the open archway, with its by")
	var country: Dictionary = way.duplicate()
	country["city"] = false
	check(DoorLook.elven_open(country).is_empty(), "outside a city with no exit on the side: the kit's plain gap")
	country["exit_here"] = true
	check(str(DoorLook.elven_open(country).get("kind", "")) == "elven_open", "outside a city with an exit on the side: the archway")
	var wet: Dictionary = way.duplicate(true)
	wet["rooms"][1]["wet"] = true
	check(DoorLook.elven_open(wet).is_empty(), "over water: none")
	var shut: Dictionary = way.duplicate()
	shut["door"] = true
	check(DoorLook.elven_open(shut).is_empty(), "in a door: none")
	var railed: Dictionary = way.duplicate(true)
	railed["rooms"][0]["text"] = "The street is open to the sea on the north side."
	check(DoorLook.elven_open(railed).is_empty(), "a side the words call open: none")
	var other: Dictionary = way.duplicate(true)
	other["rooms"][0]["text"] = "The street is open to the sea on the east side."
	check(not DoorLook.elven_open(other).is_empty(), "open on another side: the archway stays")
	var dwarven_way: Dictionary = way.duplicate()
	dwarven_way["kit"] = "dwarven"
	check(DoorLook.elven_open(dwarven_way).is_empty(), "a kit with no open archway: none")
	var broad: Dictionary = way.duplicate()
	broad["wide"] = true
	check(DoorLook.elven_open(broad).is_empty(), "a way half the side wide: none")
	var mouth_words: String = "grey cliff . cave mouth ."
	check(bool(DoorLook.portal_of({"cave": true, "mouth_words": mouth_words})["natural"]), "a cave's way named nothing built: a natural mouth")
	check(not bool(DoorLook.portal_of({"cave": true, "mouth_words": "the mine door"})["natural"]), "a mine's door name: not natural")
	check(not bool(DoorLook.portal_of({"cave": true, "under": true, "mouth_words": mouth_words})["natural"]), "from under a roof: not natural")
	check(not bool(DoorLook.portal_of({"cave": false, "mouth_words": mouth_words})["natural"]), "not a cave: not natural")
	check(bool(DoorLook.portal_of({"hand_look": "stone"})["slab"]) and not bool(DoorLook.portal_of({"hand_look": ""})["slab"]), "a hand's stone look is a slab")

	# A furniture leaf's piece and a cloth leaf's make, read from the name in the bake (review 2026-11-10 item 4).
	var shelf: Dictionary = DoorLook.of(facts({"named": "bookcase", "called": "bookcase", "family": "furniture"}, {"side_kind": "stone", "kit": stone}))
	check(str(shelf["leaf"]) == "furniture" and str(shelf.get("piece", "")) == "shelf"
		and is_equal_approx(float((shelf.get("piece_size", {}) as Dictionary).get("height", 0.0)), 3.2), "a bookcase: the shelf, its size (%s)" % [shelf])
	check(str(DoorLook.of(facts({"named": "chest", "family": "furniture"}, {"side_kind": "stone", "kit": stone})).get("piece", "")) == "crate",
		"a furniture name with no piece's word: the crate")
	for row: Array in [["woven", "tapestry"], ["folded", "curtains"], ["web", "spiderweb"], ["hide", "bearhide"]]:
		var hung: Dictionary = DoorLook.of(facts({"named": str(row[1]), "called": str(row[1]), "family": "cloth", "look": "cloth"}))
		check(str(hung["leaf"]) == "cloth" and str(hung.get("cloth", "")) == str(row[0]), "a %s hangs %s (got %s)" % [row[1], row[0], hung.get("cloth", "")])
	check(str(DoorLook.of({"door": {"family": "cloth", "called": "rug"}, "vertical": "down"}).get("cloth", "")) == "woven", "a rug over a way down: woven")
	for field: String in ["piece", "piece_size", "cloth"]:
		check(not look.has(field), "a plain door has no %s" % field)

	# A way into a place: its entrance model by its words, and a mine's (EntranceModels.look_of(), fort_door(); WayOpenings.mine()).
	# A gate is a gate in a wall, never towers (FIX.522): a keep's or a castle's front gate takes no castle model (its culture's gate, the bake's).
	check(str(DoorLook.portal_of({"icon": "gate", "kind": "keep", "front_way": true})["entrance_model"]).is_empty(), "a keep's front gate: no castle")
	check(str(DoorLook.portal_of({"icon": "gate", "name": "Castle Hollin", "front_way": true})["entrance_model"]).is_empty(), "a gate its name calls a castle: no castle")
	var fort: Dictionary = DoorLook.portal_of({"icon": "gate", "name": "the Last Fortress", "inside_name": "Ruined Gatehouse"})
	check(str(fort["entrance_model"]) == DoorLook.FORT_GATE and str(fort["piece"]) == "gate",
		"another way into a fort, into its gatehouse: the fort's gate, drawn as a gate (%s, %s)" % [fort["entrance_model"], fort.get("piece", "")])
	check(str(DoorLook.portal_of({"icon": "hut", "name": "a farm", "inside_name": "Ruined Gatehouse"})["entrance_model"]).is_empty(), "another way into no fort: none")
	check(str(DoorLook.portal_of({"icon": "gate", "kind": "keep", "front_way": true, "region": "mordor"})["entrance_model"]) == "evil", "a gate in Mordor: the skull gate")
	check(str(DoorLook.portal_of({"icon": "tower", "front_way": true, "region": "shire"})["entrance_model"]) == "cottage", "a tower in the Shire: a cottage")
	check(str(DoorLook.portal_of({"icon": "cave", "kind": "cave", "front_way": true, "inside_name": "Under an Archway"})["entrance_model"]).is_empty(),
		"a cave keeps its own shape")
	check(bool(DoorLook.portal_of({"mine_words": "a timbered tunnel . the miners dug here"})["mine"]), "a way into a mine's room: mine")
	var plain_way: Dictionary = DoorLook.portal_of({"words": "a small cottage", "front": true})
	check(str(plain_way["entrance_model"]).is_empty() and not bool(plain_way["mine"]), "a plain way in: no entrance model, no mine")

	# The way-in piece (FEAT.224 package 2): always written, the bake's; the game reads it and never the land.
	var side: Dictionary = {"look": "model", "by": "rule", "front_way": false}
	for row: Array in [
			["cut", side.merged({"kind": "cave", "icon": "stair", "underground": true}, true), "a room under rock of a cave place, from open land (4979 W)"],
			["cut", side.merged({"kind": "tower", "icon": "tower", "dug": true}, true), "a dug room, whatever the place"],
			["inset", side.merged({"kind": "house", "icon": "house", "underground": true}, true), "a smial's other door: the built doorway in the hill"],
			["hut", side.merged({"kind": "house", "icon": "house"}, true), "a house's other door on open land: a hut"],
			["waymark", side.merged({"kind": "town", "icon": "town", "way_icon": "waymark"}, true), "into open land: the waymark"],
			["gate", side.merged({"icon": "gate", "name": "the Last Fortress", "inside_name": "Ruined Gatehouse"}, true), "a fort's other gate: the gate"],
			["town", side.merged({"by": "hand", "way_icon": "town", "underground": true}, true), "a hand's way: its icon wins"],
			["cut", side.merged({"by": "hand", "icon": "cave"}, true), "a hand's cave: its mouth cut, never the free cave-door model (FIX.635)"],
			["cut", {"look": "model", "by": "front", "front_way": true, "icon": "cave", "kind": "cave"}, "a cave's front: cut"],
			["house", {"look": "model", "by": "front", "front_way": true, "icon": "house", "kind": "house", "underground": true}, "a hobbit-hole's front: its icon"],
			["door", {"look": "door", "by": "plain"}, "the room's own doorway: its look"],
			["hut", {}, "no facts: a hut, never empty"]]:
		var piece: String = str(DoorLook.portal_of(row[1] as Dictionary)["piece"])
		check(piece == str(row[0]), "%s: '%s' (wanted '%s')" % [row[2], piece, row[0]])
	# A way up or down into a place (package 2 review): its piece from the place it enters, never a hut at a hole.
	for row: Array in [
			["cut", {"look": "model", "by": "rule", "icon": "cave"}, "a hole down into a cave: the cut"],
			["tower", {"look": "model", "by": "rule", "icon": "tower"}, "a way up into a tower: the place's icon"],
			["stairwell", {"look": "model", "by": "rule"}, "a place with no icon: its stairwell, not a hut"],
			["stairwell", {"look": "stairwell", "by": "way", "icon": "cave"}, "a room's own stair: its look"],
			["town", {"look": "model", "by": "hand", "way_icon": "town", "icon": "cave"}, "a hand's way: its icon"]]:
		var piece: String = DoorLook.vertical_piece(row[1] as Dictionary)
		check(piece == str(row[0]), "%s: '%s' (wanted '%s')" % [row[2], piece, row[0]])
	# One place, one piece (package 3): a way up or down is the door of the outside piece standing for its place (4960's slab, the cairn).
	check(DoorLook.in_piece_of({"hand_props": ["cairn_chamber"]}) == "hand:cairn_chamber", "the cairn a hand stands: the slab is its door")
	check(DoorLook.in_piece_of({"hand_props": ["hut:round"]}) == "hand:hut:round", "a hand's round hut: its kind before the colon")
	check(DoorLook.in_piece_of({"pieces": ["5800 south"]}) == "5800 south", "the place's own piece at another way in from the room")
	check(DoorLook.in_piece_of({"hand_props": ["amon_sul_ring_wall"]}).is_empty() and DoorLook.in_piece_of({}).is_empty(),
		"a wall or nothing: no outside piece, the way's own hatch")
	# FIX.512 (the room record ratchet, m1115g): ROCK_DOOR's wider words make no boulder of a lid the words call a door, and a secret in a
	# dwarven or cut-rock kit wall shows the kit's leaf once found, not the rock's own face.
	check(DoorLook.vertical_family("passage", ["passage", "passage"]) == "", "9361 Goblins End: a way named only a passage keeps its lid")
	check(DoorLook.vertical_family("garbage", ["garbage", "trapdoor"]) == "", "2172 Rathead Storeroom: the trapdoor under garbage is a lid")
	check(DoorLook.vertical_family("rockhatch", ["rockhatch", "escapehatch"]) == "rock", "a rock hatch by its own name stays rock")
	check(DoorLook.vertical_family("grassyhatch", ["grassyhatch", "grassyhatch"]) == "growth", "a grassy hatch stays growth")
	var cut_rock: Dictionary = {"cause": "cave", "family": "natural", "kit": "cut_rock"}
	check(DoorLook.found_of(facts({"named": "", "secret": true, "flags": ["HIDDEN"]}, {"side_kind": "rock", "kit": cut_rock, "built_kit": cut_rock}), {}).is_empty(),
		"5598: a nameless secret in a cut-rock kit wall shows the kit's leaf once found")
	check(str(DoorLook.found_of(facts({"named": "", "secret": true, "flags": ["HIDDEN"], "cover": "rocks"}, {"side_kind": "rock", "kit": cut_rock, "built_kit": cut_rock}),
		{}).get("leaf", "")) == "boulder", "a secret the rocks cover is still a boulder once found")
	# ADR 0145 (amends 0039): a secret its room's words describe openly is drawn as found from the start; DoorLook.described_openly() alone
	# decides it, and the record carries it (`described`) for the side pass and the client.
	var unseen: Dictionary = {"named": "", "secret": true, "flags": ["HIDDEN"]}
	var stated_gate: Dictionary = {"kind": "gate", "look": "trellised white birch branches", "material": "wood", "said": "stated"}
	check(DoorLook.described_openly(facts(unseen, {"words": [stated_gate, {}]})), "10332: the room's words state a trellised gate: described")
	check(DoorLook.described_openly(facts(unseen, {"words": [stated_gate.merged({"kind": "door"}, true)]})), "the room's words state a door: described")
	check(not DoorLook.described_openly(facts(unseen, {"words": [{}, stated_gate]})),
		"only the room across states it: not described from this face (a door seen from inside stays concealed outside)")
	check(not DoorLook.described_openly(facts(unseen, {"words": [stated_gate.merged({"said": "context"}, true), {}]})),
		"a gate the reading only infers from the exit (context): not described")
	check(not DoorLook.described_openly(facts(unseen, {"words": [stated_gate.merged({"kind": "archway"}, true), {}]})),
		"an archway or a gap is no door standing there: not described")
	check(not DoorLook.described_openly(facts({"named": "", "secret": false}, {"words": [stated_gate, {}]})), "a door not secret: nothing to describe")
	check(not DoorLook.described_openly(facts(unseen, {"words": [stated_gate, {}], "vertical": "down"})), "a way up or down keeps its lid rule")
	check(DoorLook.described_openly(facts(unseen, {"seen_gate": true})), "a gate a hand says is in plain sight (MAPEDIT.24): described")
	check(bool(DoorLook.of(facts(unseen, {"words": [stated_gate, {}]}))["described"]), "the record carries `described`")
	named_openings(unseen)
	end_test(1 if failed else 0)
