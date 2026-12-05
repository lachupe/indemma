# tier: fast
extends "res://tests/test_support.gd"

# The ways through a side (FIX.794 step 1, WaySides: the "sides" section of ways.json.gz). Rules any map satisfies, on made-up edge records:
# one row per way through a side, none for a side without an exit or a way up or down; the user's "The cover of the secret should go away
# as soon as its discovered" needs a secret face to carry its cover and every other face none (a door its words describe openly is no
# secret, ADR 0145); MUME's door gives the states; one drawer, never both or neither; every window has a size. FIX.907 (fact face.wall): a face's wall, its window's depth and the leaf's
# seat are the side stage's (bake/way_records.py set_walls()), so the edge step's row carries none of them; the details bound to the face a
# leaf hangs on are written for each face.

var failed: bool = false

func run() -> void:
	var layout := MapLayout.new(MapCatalogue.new())
	var wear: Dictionary = {"kit": "dwarven", "look": "", "family": "worked", "walls": ""}
	var door: Dictionary = {"leaf": "kit", "material": "stone", "face": "a", "size": 1.0, "described": false}
	var secret: Dictionary = {"key": "1:north|3:south", "a": "1", "b": "3", "dir_a": "north", "dir_b": "south", "exit_a": true, "exit_b": true,
		"way_kind": "hidden", "door": door, "kit_a": wear, "kit_b": wear, "discovery": {"secret": true, "secret_a": true, "secret_b": false}}
	var row: Dictionary = WaySides.row(layout, secret)
	check(not row.is_empty() and row["key"] == "1:north|3:south" and (row["faces"] as Dictionary).size() == 2, "A secret door has one row, two faces")
	var a: Dictionary = row["faces"]["a"]
	var b: Dictionary = row["faces"]["b"]
	check(a["secret"] and a["cover"] is Dictionary and a["cover"]["of"] == "wall" and a["cover"]["kit"] == "dwarven", "The secret face carries its wall's wear as its cover: %s" % [a["cover"]])
	check(not b["secret"] and b["cover"] == null, "A face the way is not hidden from has no cover")
	var wild: Dictionary = secret.duplicate(true)
	wild["kit_a"] = {}
	wild["door"]["leaf"] = "thicket"
	wild["door"]["look"] = "growth"
	var hidden: Variant = WaySides.row(layout, wild)["faces"]["a"]["cover"]
	check(hidden is Dictionary and hidden["of"] == "leaf" and hidden["leaf"] == "thicket", "With no wall, the door's own concealing leaf is the cover: %s" % [hidden])
	# The door's own leaf where its form and shape fit the opening (WayOpening.fitted_leaf()): the dwarven square leaf in a square doorway of
	# about its shape (the troll gate, 1.6 x 3.1); with no piece (the side stage's cut, its size not known yet) a model leaf is a board.
	var fitting: Dictionary = secret.duplicate(true)
	fitting["doorway"] = {"piece": "gate", "kit": "", "file": "wallkits/troll/gate", "of": "gate", "opening": DoorwayOpenings.of("wallkits/troll/gate")}
	check(row["states"] == ["open", "closed"] and WaySides.row(layout, fitting)["leaf"]["kind"] == "kit", "MUME's door: open or closed, the door record's leaf")
	check(row["leaf"]["kind"] == "plank", "A kit's model leaf in a cut of no known size: a board (%s)" % [row["leaf"]["kind"]])
	check(row["drawer"] == "way_object", "No model: WayObject draws it")
	# A palisade's gate the town names or its ring's (door.palisade 2, 3) has its towers as its frame; a field's gate has none (FIX.861).
	for ring: int in [0, 1, 2, 3]:
		var gate: Dictionary = {"key": "5:west|6:east", "a": "5", "b": "6", "dir_a": "west", "dir_b": "east", "exit_a": true, "exit_b": true,
			"way_kind": "door", "door": {"leaf": "palisade_gate", "material": "timber", "face": "a", "size": 1.0, "palisade": ring}}
		var frame: Dictionary = WaySides.row(layout, gate)["frame"]
		check((str(frame["kind"]) == "gate_towers") == (ring >= WaySides.GATE_TOWERS_FROM),
			"A palisade gate of ring %d: frame %s" % [ring, frame])
	for face: Dictionary in [a, b]:
		var window: Dictionary = face["window"]
		check(float(window["width"]) > 0.0 and float(window["height"]) > 0.0 and (window["at"] as Array).size() == 2,
			"A face's window has a size: %s" % [window])
		check(not face.has("wall") and not window.has("depth"), "The edge step decides no face's wall nor its depth (the side stage's): %s" % [face])
	check(not (row["leaf"] as Dictionary).has("hinge") and str(row["leaf"].get("face", "")) == "a",
		"The leaf names no seat (the side stage's), only the door's own face word: %s" % [row["leaf"]])
	# Sweep S1: a door is as tall and wide as its folk's least door (data/folk_sizes.json), by the kit of the face it hangs on.
	var sizes: Dictionary = {}
	for kit: String in ["mannish", "trollish", "hobbit", "numenorean"]:
		var built: Dictionary = secret.duplicate(true)
		built["kit_a"] = {"kit": kit, "family": "worked"}
		sizes[kit] = WaySides.row(layout, built)["faces"]["a"]["window"]
	check(is_equal_approx(float(sizes["mannish"]["height"]), FolkSize.door_least("mannish"))
		and is_equal_approx(float(sizes["mannish"]["width"]), FolkSize.door_narrowest("mannish")), "A man's door is the folk file's: %s" % [sizes["mannish"]])
	check(float(sizes["trollish"]["height"]) > float(sizes["mannish"]["height"]) and float(sizes["hobbit"]["height"]) < float(sizes["mannish"]["height"]),
		"A troll's door stands taller than a man's, a hobbit's lower: %s" % [sizes])
	check(is_equal_approx(float(sizes["numenorean"]["height"]), FolkSize.door_least("dunedain")), "A Numenorean kit's door is the Dunedain's")
	# A room that wears a look and no kit (a hobbit's timber, a troll's rough rock: WallKitRule.built_of()) is sized by its culture.
	var smial: Dictionary = secret.duplicate(true)
	smial["kit_a"] = {"kit": "", "look": "timber", "family": "worked", "culture": "hobbit"}
	check(is_equal_approx(float(WaySides.row(layout, smial)["faces"]["a"]["window"]["height"]), FolkSize.door_least("hobbit")),
		"A hobbit's room with no kit has a hobbit's door")
	# Caves, 2026-12-03: WayObject reads only the row, so the leaf carries what its look needs, each from its owner.
	var own: Dictionary = WaySides.row(layout, fitting)["leaf"]
	check(is_equal_approx(float(own.get("scale", 0.0)), 1.0), "A leaf carries its door's own size: %s" % [own.get("scale")])
	var statuary: Dictionary = secret.duplicate(true)
	statuary["door"]["leaf"] = "furniture"
	statuary["door"]["model"] = "res://assets/doors/x.glb"
	check((WaySides.row(layout, statuary)["leaf"].get("carved", {}) as Dictionary).get("file", "") == "res://assets/doors/x.glb", "A furniture door with a model is carved as it")
	var per_face: Dictionary = own.get("per_face", {}) if own.get("per_face") is Dictionary else {}
	check(per_face.size() == 2 and not own.has("model"), "A kit leaf's model is written for each face it may hang on: %s" % [own])
	for f: String in per_face:
		check(per_face[f].get("model") is Dictionary and str(per_face[f]["model"]["file"]) == WallKits.leaf_of("dwarven", "").path,
			"A kit leaf carries the kit's own model on face %s: %s" % [f, per_face[f]])
	var seated: Dictionary = WaySides.row(layout, fitting).duplicate(true)
	seated["leaf"]["hinge"] = "b"
	check(WayObject.seated_leaf(seated).get("model") == per_face.get("b", {}).get("model"), "The drawer reads its seat's details")
	for case: Array in [["furniture", "a heavy bookcase", "furniture"], ["cloth", "a tapestry", "cloth"], ["thicket", "", "growth"]]:
		var dressed: Dictionary = secret.duplicate(true)
		dressed["door"]["leaf"] = case[0]
		dressed["door"]["named"] = case[1]
		dressed["door"]["growth"] = {"style": "thicket", "tall": 2.0, "thorny": true}
		var got: Dictionary = WaySides.row(layout, dressed)["leaf"]
		check(got.has(case[2]), "A %s leaf carries its %s: %s" % [case[0], case[2], got])
	check(str(WaySides.row(layout, (func() -> Dictionary:
		var c: Dictionary = secret.duplicate(true); c["door"]["leaf"] = "furniture"; c["door"]["named"] = "a heavy bookcase"; return c).call())["leaf"]["furniture"]["piece"])
		== str(DoorLook.furniture_of("a heavy bookcase")["piece"]), "The furniture piece is DoorLook's")
	var told: Dictionary = secret.duplicate(true)
	told["door"]["described"] = true
	var open_row: Dictionary = WaySides.row(layout, told)
	check(not open_row["faces"]["a"]["secret"] and open_row["faces"]["a"]["cover"] == null, "A secret its words describe openly is laid as the door it is (ADR 0145)")
	var gap: Dictionary = {"key": "5:east|6:west", "a": "5", "b": "6", "dir_a": "east", "dir_b": "west", "exit_a": true, "exit_b": true, "way_kind": "open"}
	var plain: Dictionary = WaySides.row(layout, gap)
	check(plain["states"] == ["open"] and plain["leaf"]["kind"] == "none", "A way with no door: open only, no leaf")
	var shut: Dictionary = gap.duplicate()
	shut["exit_a"] = false
	shut["exit_b"] = false
	check(WaySides.row(layout, shut).is_empty(), "A side without an exit has no row")
	var down: Dictionary = gap.duplicate()
	down["dir_a"] = "down"
	check(WaySides.row(layout, down).is_empty(), "A way up or down is the ends section's, not a side's")
	var portal: Dictionary = gap.duplicate(true)
	portal["way_kind"] = "portal"
	portal["portal"] = {"entrance_model": "res://x.glb", "space": "space:x", "leaf": "stone"}
	check(WaySides.row(layout, portal)["drawer"] == "model:space:x", "An entrance model draws its way: one drawer")
	# Caves, 2026-12-03: a kit doorway that carries its own doors (DoorArch's mesh swap: WallKits.hangs_leaf() false) is its model's to draw
	for kit: Variant in WallKits.KITS:
		var walled: Dictionary = secret.duplicate(true)
		walled["doorway"] = {"piece": "gate", "kit": str(kit), "file": "wallkits/%s/gate" % kit}
		var drawn_by: String = str(WaySides.row(layout, walled)["drawer"])
		check((drawn_by == "model:kit:" + str(kit)) == (not WallKits.hangs_leaf(str(kit))), "%s: its doorway's model draws only where no leaf hangs in it: %s" % [kit, drawn_by])
	var dwarven: Dictionary = secret.duplicate(true)
	dwarven["doorway"] = {"piece": "gate", "kit": "dwarven", "file": "wallkits/dwarven/gate"}
	check(WaySides.row(layout, dwarven)["drawer"] == "way_object", "A kit doorway that hangs a leaf: WayObject's")
	door_fit(layout, secret)
	end_test(1 if failed else 0)

## FIX.922 (MAPEDIT.1358, the player: "the door does not quite fit the opening"): for each kind of doorway (a pack's arch, a rock's hole, a
## wall kit's own gate, a look's built gate) the window and the leaf are the opening the piece cuts (DoorwayOpenings.of(), the edge's
## doorway.opening), in width, height and shape; a bare gap (no piece) keeps the folk's door. Tolerance: none (the same numbers).
func door_fit(layout: MapLayout, made: Dictionary) -> void:
	for file: String in ["dungeonkit/gate", "cavekit/gate", "cavekit/gate-rock", "wallkits/dwarven/gate", "wallkits/numenorean/gate", "look/rough/gate",
			"look/timber/gate"]:
		var opening: Dictionary = DoorwayOpenings.of(file)
		check(float(opening.get("width", 0.0)) > 0.5 and float(opening.get("height", 0.0)) > 1.0 and str(opening.get("shape", "")) in
			[DoorwayOpenings.ARCH, DoorwayOpenings.SQUARE, DoorwayOpenings.OPEN], "%s cuts an opening: %s" % [file, opening])
		for leaf: String in ["kit", "plank", "pair", "timber_gate", "boulder", "slab", "field_gate", "iron_gate"]:
			var e: Dictionary = made.duplicate(true)
			e["kit_a"] = {"kit": "", "look": "rough", "family": "worked", "culture": "hobbit"}
			e["kit_b"] = e["kit_a"]
			e["door"]["leaf"] = leaf
			e["door"]["size"] = 1.4
			e["doorway"] = {"piece": "gate", "kit": "", "file": file, "of": "gate", "opening": opening}
			var row: Dictionary = WaySides.row(layout, e)
			var window: Dictionary = row["faces"]["a"]["window"]
			var size: Array = row["leaf"]["size"]
			check(is_equal_approx(float(window["width"]), float(opening["width"])) and is_equal_approx(float(window["height"]), float(opening["height"]))
				and is_equal_approx(float(size[0]), float(opening["width"])) and is_equal_approx(float(size[1]), float(opening["height"])),
				"%s leaf in %s: window %s and leaf %s are the opening %s, never the folk's door" % [leaf, file, window, size, opening])
			var form: String = leaf_form(row["leaf"])
			check(form.is_empty() or (form == DoorwayOpenings.ARCH) == (str(opening["shape"]) == DoorwayOpenings.ARCH),
				"%s leaf in %s: the leaf's form is the opening's, both ways (%s, %s)" % [leaf, file, form, row["leaf"]])
			check(row["leaf"].get("opening") == opening and row.get("opening") == opening, "The row and its leaf carry the opening: %s" % [row["leaf"]])
	door_form()
	var bare: Dictionary = made.duplicate(true)
	bare["kit_a"] = {"kit": "", "look": "timber", "family": "worked", "culture": "hobbit"}
	bare["doorway"] = {"piece": "", "file": "", "kit": ""}
	check(is_equal_approx(float(WaySides.row(layout, bare)["faces"]["a"]["window"]["height"]), FolkSize.door_least("hobbit")),
		"A bare gap (no piece cuts an opening) keeps the folk's door (FIX.922 slice 2 owns its cut)")
	var cloak: Dictionary = made.duplicate(true)       # 5089 north (MAPEDIT.1358): no kit, look rough, a door: a look's square gate
	cloak["kit_a"] = {"kit": "", "look": "rough", "family": "worked", "culture": "numenorean", "cause": "building"}
	cloak["kit_b"] = cloak["kit_a"]
	cloak["door"]["leaf"] = "kit"
	cloak["door"].erase("kit")
	cloak["doorway"] = {"piece": "gate", "kit": "", "file": "look/rough/gate", "of": "gate", "opening": DoorwayOpenings.of("look/rough/gate")}
	var leaf: Dictionary = WaySides.row(layout, cloak)["leaf"]
	# The rough look's doorway is a model (DoorwayOpenings.LOOK_MODELS, the one list WallPieces draws from: FIX.922 review F1): the leaf is the hole
	# tools/doorway_openings.py measured on it (2.1 x 3.15 on 2026-12-05), never the built gate's 2.7 x 3.41.
	var hole: Dictionary = DoorwayOpenings.table().get(str(DoorwayOpenings.LOOK_MODELS.get("rough", "")), {})
	check(not hole.is_empty() and leaf["kind"] == "plank" and is_equal_approx(float(leaf["size"][0]), float(hole["width"]))
		and is_equal_approx(float(leaf["size"][1]), float(hole["height"])),
		"The Cloak Room's door: a board filling the rough gate model's measured hole %s, not the built gate's nor the narrow arched leaf: %s" % [hole, leaf])

## The form a row's leaf is drawn in (the drawer's reading: WayLooks / WayObject): "arch" | "square" | "" (no outline): a board is square, the
## timber gate square, the bars arched, a kit leaf its seat model's measured form, else the plain arched leaf.
func leaf_form(leaf: Dictionary) -> String:
	var kind: String = str(leaf.get("kind", ""))
	if kind in WayOpening.BOARDS:
		return DoorwayOpenings.SQUARE
	var file: String = ""
	match kind:
		"timber_gate":
			file = WayOpening.model_name(WallKits.leaf_from(WallKits.TIMBER_GATE_LEAF))
		"iron_gate", "portcullis":
			file = WayOpening.model_name(WallKits.leaf_from(WallKits.IRON_GATE_LEAF))
		WayOpening.ARCHED_LEAF:
			var seat: Dictionary = (leaf.get("per_face", {}) as Dictionary).get(str(leaf.get("hinge", "a")), {})
			var model: Dictionary = seat.get("model", {}) if seat.get("model") is Dictionary else {}
			file = str(model.get("file", "res://assets/%s.glb" % WayOpening.PLAIN_LEAF)).trim_prefix("res://assets/").trim_suffix(".glb")
	return str((WayOpening.leaf_models().get(file, {}) as Dictionary).get("shape", "")) if not file.is_empty() else ""

## The user, 2026-12-05: "the door form has to pass". WayOpening.fitted_leaf(), the one chooser: an arch gets an arched leaf (a kit's own
## arched model where it keeps its shape, else the plain one), a square or open opening a square one (a model within ASPECT_TOLERANCE, else a
## board), the bars only in an arch; with no piece (the side stage's cut, never an arch, its size not known) a board.
func door_form() -> void:
	var models: Dictionary = WayOpening.leaf_models()
	for file: String in [WayOpening.PLAIN_LEAF, "wallkits/dwarven/door-leaf", "wallkits/elven/door-leaf", "wallkits/timber/gate-leaf"]:
		check(models.has(file), "The leaf model %s is measured (tools/doorway_openings.py leaves)" % file)
	var arch: Dictionary = DoorwayOpenings.of("dungeonkit/gate")
	var elven: Dictionary = DoorwayOpenings.of("wallkits/elven/gate")
	var square: Dictionary = DoorwayOpenings.of("wallkits/timber/gate")
	var dwarf: WallKits.Leaf = WallKits.leaf_of("dwarven")
	var elf: WallKits.Leaf = WallKits.leaf_of("elven")
	var cases: Array = [
		["kit", arch, [dwarf, dwarf], "kit", false, "a square kit model in an arch: the plain arched leaf"],
		["kit", elven, [elf, elf], "kit", true, "the elven arched pair in the elven arch: its own"],
		["kit", elven, [elf, null], "kit", false, "its own on one face only: the plain leaf (the seat is chosen later)"],
		["kit", square, [null], "plank", false, "the plain arched leaf in a square opening: a board"],
		["kit", square, [elf], "plank", false, "an arched kit model in a square opening: a board"],
		["plank", arch, [null], "kit", false, "a board in an arch: the plain arched leaf"],
		["pair", elven, [elf, elf], "kit", true, "a kit's pair leaf in the elven arch: its own arched pair model"],
		["pair", square, [elf, elf], "plank", false, "a kit's arched pair in a square opening: a board (a pair of boards past PAIR_WIDTH)"],
		["pair", arch, [null], "kit", false, "a pair leaf with no model of its kit in an arch: the plain arched leaf"],
		["pair", {}, [null], "plank", false, "a pair leaf in a cut: a board"],
		["timber_gate", arch, [null], "kit", false, "the square timber gate in an arch: an arched leaf"],
		["timber_gate", square, [null], "timber_gate", false, "the timber gate in its own gate, in shape"],
		["timber_gate", {}, [null], "plank", false, "a model leaf in a cut of no known size: a board"],
		["iron_gate", square, [null], "plank", false, "the arched bars in a square opening: a board (no square bars model)"],
		["iron_gate", arch, [null], "iron_gate", false, "the bars in an arch"],
		["kit", {}, [null], "plank", false, "the plain arched leaf in a cut (never an arch): a board"],
		["boulder", square, [null], "boulder", false, "a leaf with no outline keeps its kind"],
	]
	for c: Array in cases:
		var got: Dictionary = WayOpening.fitted_leaf(str(c[0]), c[1], c[2])
		check(got["kind"] == c[3] and bool(got["own"]) == c[4], "%s: %s (got %s)" % [c[0], c[5], got])
	# FIX.922 slice 6b's "pair" line: no leaf leaves the one chooser as "pair" (WayObject drew it as two square blocks)
	for opening: Dictionary in [arch, elven, square, DoorwayOpenings.of("wallkits/mannish/gate"), {}]:
		for owns: Array in [[null], [elf, elf], [dwarf, dwarf], [WallKits.leaf_of("mannish"), null]]:
			var chosen: Dictionary = WayOpening.fitted_leaf(WayOpening.PAIR_LEAF, opening, owns)
			check(str(chosen["kind"]) != WayOpening.PAIR_LEAF, "A pair leaf is chosen as a kit leaf or a board in %s, never drawn as two blocks: %s" % [opening, chosen])
	check(WayOpening.model_fits(WayOpening.PLAIN_LEAF, false, false, arch), "The plain leaf keeps its shape in the packs' arch")
	check(not WayOpening.model_fits(WayOpening.PLAIN_LEAF, false, false, DoorwayOpenings.of("cavekit/gate-rock")),
		"The plain leaf is out of its shape in the rock's narrow arch (a model request, module:door-leaf-arched-narrow)")
