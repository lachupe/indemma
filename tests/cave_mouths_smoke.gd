# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

# A cave's way in is always in something (FEAT.144 T13; FEAT.224 step B): the bake says what it sits in (the edge portal's `mouth`) and the
# game draws that, reading no land height: outcrop, rock_face, fissure and hump are the inset opening cut into the rock or knoll the bake
# raised, never a rock model on top of it (Fable E4); `bank` the same opening at the shore; only `hole` (a true way down or a hand's pick)
# is the dark funnel in a ring of stones (CaveMouth.build_hole()). A house is not touched.
#
# With no map: a hole mouth has the rimmed funnel and its ramp where asked; a cave with no baked mouth is an opening, no pit. On the map given: every
# cave front's drawing follows its baked mouth: a pit only for `hole`, an opening and no entrance model for the rest.
#
#   ./run.sh --headless --script tests/cave_mouths_smoke.gd
#   ./run.sh --headless --script tests/cave_mouths_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	made_up()
	plates_before_the_back()
	abutment_opening_rule()
	if argument("map").is_empty():
		print("Cave mouths: made-up checks done; no --map, so the real map's are skipped")
		end_test(1 if failed else 0)
		return
	await real_map()
	end_test(1 if failed else 0)

## FIX.548, 106051 W (re-picture 2026-12-02): a cave whose hand names a mouth model (MouthFrame.mouth_model(): a row of the frames or the
## free rocks) never draws it raw over its footprint (a big arch turned sideways, the forest seen through it): it is drawn as its mouth,
## the laid frame or, where the bake laid no pocket, the small closed rock (CaveMouth.build_cave()). Any other hand model stands as before.
func hand_mouth_model_is_a_mouth() -> void:
	var free: Dictionary = MouthFrame.row_of(CaveMouth.FREE_FRAMES[0])
	check(not free.is_empty() and MouthFrame.mouth_model(str(free.get("path", ""))), "The free rock's file is a mouth model: %s" % [free.get("path")])
	check(not MouthFrame.mouth_model("res://assets/props/not_a_mouth.glb") and not MouthFrame.mouth_model(""), "Another file is no mouth model")
	if free.is_empty() or not ResourceLoader.exists(str(free["path"])):
		return
	var holder := Node3D.new()
	root.add_child(holder)
	var icon := PortalIcon.new()
	holder.add_child(icon)
	icon.build({"icon": "cave", "model": str(free["path"]), "id": &"space:made-up"}, {})
	check(labelled(icon, "Model").is_empty(), "A cave's hand mouth model is not drawn raw over its footprint")
	check(str(icon.get_meta(CaveMouth.HAND_MOUTH, "")) == CaveMouth.FREE_FRAMES[0], "The hand's mouth model is kept for its knob")
	# MAPEDIT.1049 (the user: "nice. could be a bit smaller"): where the bake laid no pocket the knob IS the hand's model, in its own
	# colours, at its own size at most (smaller than its footprint), with its closed back (no through frame).
	var hand: Dictionary = CaveMouth.knob_frame(7, false, CaveMouth.FREE_FRAMES[0])
	check(str(hand.get("model", "")) == CaveMouth.FREE_FRAMES[0] and bool(hand.get(MouthFrame.OWN_COLOUR, false)), "The knob is the hand's own model: %s" % [hand])
	check(float((hand.get("scale", [9.0]) as Array)[0]) <= 1.0 and float((hand.get("scale", [9.0]) as Array)[1]) * 5.157 <= CaveMouth.KNOB_FREE.y + 0.01,
		"The hand's knob stands at its own size at most: %s" % [hand])
	var stood := PortalIcon.new()
	holder.add_child(stood)
	check(MouthFrame.build(stood, hand, Color(0.9, 0.9, 0.9)), "The hand's knob is drawn")
	var frames: Array[MeshInstance3D] = labelled(stood, "Frame")
	var mesh: Mesh = frames[0].mesh if not frames.is_empty() else null
	check(mesh != null and frames[0].material_override == mesh.surface_get_material(0), "The hand's knob keeps the model's own colours")
	# A closed rock on the land has no flat ground plate of its own before it (the dark rectangle at 106051 W): a cave lays none.
	check(not LocalSpaceRoot.lays_footprint_ground({"icon": "cave"}) and LocalSpaceRoot.lays_footprint_ground({"icon": "house"})
		and LocalSpaceRoot.lays_footprint_ground({"icon": "cave"}, "miniature"), "A cave's way in lays no footprint ground; a house's and a miniature's do")
	holder.free()

## The bake's pocket ends POCKET_BACK behind the inset's front (bake/planes/mouth_land.py POCKET_DEPTH 0.65 behind the seat, the front
## CaveMouth.SEAT_FRONT before it): its cut face is drawn there within half a crossing step of the cuts (CUT_HALF, 2 units / 8 / 2).
const POCKET_BACK: float = 0.6 - 0.2 + 0.25 - CaveMouth.SEAT_FRONT
const CUT_HALF: float = 2.0 / 8.0 / 2.0

## Every plate (the opening's dark, "Mouth") stands before the pocket's back line, so the face the bake cut there
## is right behind it and nothing is open behind the plate (MAPEDIT.887: "behind the entrance plate, there is still like a huge dip";
## FIX.531: "by making the wall flat"): a bare opening, a crawl's, a wide one and every frame model of the table, drawn short and deep.
func plates_before_the_back() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var frames: Array[Dictionary] = [{"bare": [2.6, 3.3]}, {"bare": [1.8, 1.8]}, {"bare": [5.0, 2.4], "open": true}]
	var doc: Variant = JsonFile.cached(MouthFrame.MOUTH_FRAMES)
	for row: Variant in ((doc as Dictionary).get("frames", []) as Array) if doc is Dictionary else []:
		if row is Dictionary and (row as Dictionary).get("opening") is Dictionary:
			for deep: float in [1.0, 3.6]:
				frames.append({"model": str((row as Dictionary)["id"]), "scale": [1.0, 1.0, deep]})
	var late: Array[String] = []
	var drawn: int = 0
	for frame: Dictionary in frames:
		var icon := PortalIcon.new()
		holder.add_child(icon)
		if MouthFrame.build(icon, frame, Color(0.5, 0.5, 0.5)):
			for piece: MeshInstance3D in labelled(icon, "Mouth"):
				drawn += 1
				var box: AABB = piece.transform * piece.mesh.get_aabb()
				if box.get_center().z > POCKET_BACK - CUT_HALF:
					late.append("%s %s at %.2f" % [frame, str(piece.get_meta("label", "")), box.get_center().z])
		icon.free()
	holder.free()
	check(drawn >= 6 and late.is_empty(), "Every plate stands before the pocket's back line (%.2f behind the front): %d drawn, %s" % [
		POCKET_BACK - CUT_HALF, drawn, late])

func argument(name: String) -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return ""

func room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": built})

## The pieces of `icon` named `label`.
func labelled(icon: PortalIcon, label: String) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.get_meta("label", "")) == label:
			found.append(piece)
	return found

## Whether `icon` is a rimmed hole: a ring of rock pieces round a dark opening that goes below the ground, its rim standing over
## the ground and no piece of it taller than a person, with no upright disc or block ("Mouth") and no heap ("Hill").
func rimmed(icon: PortalIcon, what: String) -> void:
	var pit: Array[MeshInstance3D] = labelled(icon, "Pit")
	var rim: Array[MeshInstance3D] = labelled(icon, "Rim")
	check(pit.size() == 1 and rim.size() >= 6, "%s: a dark opening ringed with rock pieces: %d pit, %d rim" % [what, pit.size(), rim.size()])
	check(labelled(icon, "Mouth").is_empty() and labelled(icon, "Hill").is_empty(),
		"%s: no black disc standing in rock and no heap of boulders: %s" % [what, icon.pieces.map(func(p: MeshInstance3D) -> String: return str(p.name))])
	if pit.size() != 1:
		return
	var box: AABB = pit[0].transform * pit[0].mesh.get_aabb()
	check(box.position.y < -0.4 and box.end.y > 0.0 and box.size.y >= 0.8, "%s: the opening goes down under the floor, a funnel not a flat disc: %s" % [what, box])
	var stand: float = 0.0
	for piece: MeshInstance3D in rim:
		stand = maxf(stand, (piece.transform * piece.mesh.get_aabb()).end.y)
	check(stand >= box.end.y and stand < 2.5, "%s: the rim stands over the opening's lip, low: %.2f over %.2f" % [what, stand, box.end.y])
	check(not labelled(icon, "Way").is_empty(), "%s: a track of stones leads to the rim" % what)

## One rule hangs a leaf in an opening (CaveKit.leaf_fit(), a dressed model's own leaf: DressedMouth): whatever the opening's size, the
## leaf is exactly as wide and high, centred on it and standing on its floor (FEAT.108). And a cave mouth draws no leaf of its own
## (MAPEDIT.1314): the inset, its frame models, the knob, the bank's rock and the funnel are all leafless; the way's leaf and a secret's
## cover are WayObject's, in the side's window.
func leaves_fit() -> void:
	var door: Mesh = CaveKit.door_leaf()
	if door != null:
		for size: Vector2 in [Vector2(1.4, 2.2), Vector2(3.0, 3.6), Vector2(5.2, 4.1), Vector2(2.0, 5.0)]:
			var box: AABB = CaveKit.leaf_fit(door, size, 0.4) * door.get_aabb()
			check(is_equal_approx(box.size.x, size.x) and is_equal_approx(box.size.y, size.y) and absf(box.get_center().x) < 0.001 and absf(box.position.y) < 0.001,
				"a leaf in an opening %s is as wide and high as it, centred, on its floor: %s" % [size, box])
	var built: Array[PortalIcon] = []
	var inset := PortalIcon.new()
	inset.build_inset({})
	built.append(inset)
	var doc: Variant = JsonFile.cached(MouthFrame.MOUTH_FRAMES)
	for row: Variant in ((doc as Dictionary).get("frames", []) as Array) if doc is Dictionary else []:
		var framed := PortalIcon.new()
		framed.build_inset({}, true, false, {"model": str((row as Dictionary).get("id", "")), "scale": [1.0, 1.0, 1.0]})
		built.append(framed)
	for whole: bool in [false, true]:
		var knob := PortalIcon.new()
		CaveMouth.build_knob(knob, {}, whole)
		built.append(knob)
	var hole := PortalIcon.new()
	CaveMouth.build_hole(hole, 12.0, 8.0, {}, 0.0, true)
	built.append(hole)
	var leafy: Array[String] = []
	for icon: PortalIcon in built:
		if not labelled(icon, "DoorLeaf").is_empty():
			leafy.append(str(icon.get_meta("frame_model", icon.get_meta(CaveMouth.KNOB, "inset or hole"))))
		icon.free()
	check(leafy.is_empty(), "no cave mouth draws a leaf of its own (WayObject draws the way's): %s" % [leafy])

## The ramp of a hole is the bake's (`ramp`): drawn only where asked.
func ramp_rule() -> void:
	var icon := PortalIcon.new()
	CaveMouth.build_hole(icon, 12.0, 8.0, {}, 0.0, true)
	var ramp: Array[MeshInstance3D] = labelled(icon, "Ramp")
	var pit: Array[MeshInstance3D] = labelled(icon, "Pit")
	var plain := PortalIcon.new()
	CaveMouth.build_hole(plain, 12.0, 8.0, {}, 0.0, false)
	check(ramp.size() == 1 and labelled(plain, "Ramp").is_empty(), "the ramp is one piece, and only where asked")
	if ramp.size() == 1 and pit.size() == 1:
		var slope: AABB = ramp[0].transform * ramp[0].mesh.get_aabb()
		check(slope.size.y > 0.3 and slope.size.y < Grid.LEVEL_HEIGHT * 0.5 and slope.position.y < 0.0,
			"the ramp is a short slope going down, well under a storey: %s" % [slope])
		check(labelled(icon, "Rim").size() < labelled(plain, "Rim").size(), "the ring is open where the ramp comes in")
	check(plain.has_meta(CaveMouth.CENTRE), "a funnel has its middle for the seat")
	rimmed(plain, "A hole mouth")
	icon.free()
	plain.free()

func made_up() -> void:
	hand_mouth_model_is_a_mouth()
	tones_muted()
	hill_is_hump()
	leaves_fit()
	ramp_rule()
	var map := MapCatalogue.new()
	room(map, "1", Vector3i(0, 0, 0), "FIELD", {"north": "10", "east": "2"})
	room(map, "2", Vector3i(1, 0, 0), "FIELD", {"west": "1", "north": "11"})
	room(map, "10", Vector3i(40, 40, 0), "CAVERN", {"south": "1", "east": "11"})
	room(map, "11", Vector3i(41, 40, 0), "CAVERN", {"west": "10", "south": "2"})
	room(map, "20", Vector3i(5, 0, 0), "INDOORS", {})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"cave:test": {"rooms": ["10", "11"], "front": "1 north", "origin": "hand", "display": "instance"},
		"house:test": {"rooms": ["20"], "front": "2 east", "origin": "hand", "display": "instance"}}))
	var holder := Node3D.new()
	root.add_child(holder)
	var cave := LocalSpaceRoot.new()
	holder.add_child(cave)
	cave.configure(map, MapOverlay.new(), &"cave:test", null, Vector3i.ZERO)
	check(cave.icon != null and cave.icon.kind == "cave", "The test's cave is drawn as a cave front: %s" % [cave.icon.kind if cave.icon != null else ""])
	if cave.icon != null:
		# from open land with no setting value: the closed rock with its hole (the bake's `knob`, build_knob()), never the plain
		# opening standing free nor a funnel
		check(labelled(cave.icon, "Pit").is_empty() and (cave.icon.has_meta(CaveMouth.KNOB) or not labelled(cave.icon, "Mouth").is_empty()),
			"A cave with no baked hole is an opening, never a funnel on flat ground: %s" % [cave.icon.pieces.map(func(p: MeshInstance3D) -> String: return str(p.get_meta("label", "")))])
	var house := LocalSpaceRoot.new()
	holder.add_child(house)
	house.configure(map, MapOverlay.new(), &"house:test", null, Vector3i.ZERO)
	check(house.icon != null and labelled(house.icon, "Pit").is_empty() and labelled(house.icon, "Rim").is_empty(),
		"A house front has no hole and no rim")
	holder.free()

## A cave mouth is drawn in the muted rock of its place (FIX.517: mouths cut into sandstone or clay sides came out orange): whatever face
## family the bake gives its side, whatever frame model, rock body or earth, MouthFrame.tone_of() stays within MouthFrame.MUTED_MOST
## saturation, and so does any region's rock it takes (muted(): every region rock of the overlay, and an orange one a region might name).
## A raising mouth the bake laid as a small hill (mouth_seats.json `hill`) is drawn as the hump it is, never the edge's outcrop rock.
## FIX.904 (the user, 2026-12-04: "Dark opening in the abutment"): a way into a cave from a room of water under a bridge's deck (the
## bake's `abutment_opening`) is the dark opening set into the abutment's face: its dark stands on the face of the abutment's stone
## (BridgeAbutment.DEPTH before the side line, the icon's back on it), never out in the water before it; its sill goes under the water
## and its top stays under the stone's top; it is stood at the water (CaveMouth.WATER, KNOB) and draws no rock at the waterline.
func abutment_opening_rule() -> void:
	check(CaveMouth.LOOK_OF_WORD.get("abutment_opening") == CaveMouth.ABUTMENT and CaveMouth.ABUTMENT in CaveMouth.LOOKS,
		"The bake's abutment_opening is drawn as the abutment's opening")
	var icon := PortalIcon.new()
	root.add_child(icon)
	CaveMouth.build_abutment_opening(icon)
	var stones: Array[MeshInstance3D] = labelled(icon, "Abutment")
	var darks: Array[MeshInstance3D] = labelled(icon, "Opening")
	check(stones.size() == 1 and darks.size() == 1, "The abutment's opening has its stone and its dark: %d, %d" % [stones.size(), darks.size()])
	if stones.size() == 1 and darks.size() == 1:
		var stone: AABB = stones[0].transform * stones[0].mesh.get_aabb()
		var dark: AABB = darks[0].transform * darks[0].mesh.get_aabb()
		var front: float = float(icon.get_meta("mouth_front", NAN))
		check(is_equal_approx(front, BridgeAbutment.DEPTH) and absf(stone.end.z - front) < 0.01,
			"The opening's stone reaches back to the side line (mouth_front %.2f, its back %.2f)" % [front, stone.end.z])
		check(dark.end.z <= stone.position.z and dark.position.z >= stone.position.z - 0.1 and absf(front - dark.position.z - BridgeAbutment.DEPTH) < 0.1,
			"The dark stands on the abutment's face, never out in the water: %s on %s" % [dark, stone])
		check(dark.position.y < 0.0 and dark.end.y < stone.end.y and dark.position.x > stone.position.x and dark.end.x < stone.end.x,
			"The dark goes under the water and stays inside the stone: %s in %s" % [dark, stone])
	check(icon.has_meta(CaveMouth.WATER) and icon.has_meta(CaveMouth.KNOB) and labelled(icon, BankMouth.LEDGE).is_empty() \
		and labelled(icon, "Knob").is_empty(), "The abutment's opening is stood at the water (knob_on_land()) and draws no rock at the waterline")
	icon.free()

func hill_is_hump() -> void:
	var seats: Dictionary = {"hill": ["1:north"]}
	for got: Array in [[CaveMouth.laid_value("outcrop", seats, "1:north"), "hump"], [CaveMouth.laid_value("rock_face", seats, "1:north"), "hump"],
			[CaveMouth.laid_value("outcrop", seats, "1:east"), "outcrop"], [CaveMouth.laid_value("hole", seats, "1:north"), "hole"],
			[CaveMouth.laid_value("outcrop", null, "1:north"), "outcrop"]]:
		if str(got[0]) != str(got[1]):
			print("FAIL cave mouths: a hill mouth's value %s, %s wanted" % [got[0], got[1]])
			failed = true

func tones_muted() -> void:
	var models: Array[String] = [""]
	var doc: Variant = JsonFile.cached(MouthFrame.MOUTH_FRAMES)
	for row: Variant in ((doc as Dictionary).get("frames", []) as Array) if doc is Dictionary else []:
		models.append(str((row as Dictionary).get("id", "")))
	var map := MapCatalogue.new()
	var rock: Color = LandInputsFile.rock_of(map)
	check(LandInputsFile.of(map).palette.has(LandInputsFile.ROCK), "the made-up map's land inputs carry the palette's rock")
	var loud: Array[String] = []
	for family: String in ["", "rock", "clay", "sandstone", "bank", "chalk", "ice", "unknown"]:
		for model: String in models:
			for rocky: bool in [true, false]:
				var tone: Color = MouthFrame.tone_of({"family": family, "model": model}, rocky, map, null)
				if tone.s > MouthFrame.MUTED_MOST + 0.005:
					loud.append("%s/%s/%s %s" % [family, model, rocky, tone.to_html(false)])
	check(loud.is_empty(), "every cave mouth's tone is muted rock, never a face's ochre: %s" % [loud.slice(0, 6)])
	var shade: Color = MouthFrame.muted(rock) * MouthFrame.TONE_SHADE
	var drawn: Color = MouthFrame.tone_of({"family": "rock"}, true, map, null)
	check(drawn.is_equal_approx(Color(shade.r, shade.g, shade.b)), "a rock face's mouth takes the palette's rock: %s from %s" % [drawn.to_html(false), rock.to_html(false)])
	var other := MapCatalogue.new()
	var given := LandInputsFile.new()
	given.palette = {LandInputsFile.ROCK: Color(0.30, 0.34, 0.31)}
	other.derived_keep(LandInputsFile.HELD, 0, given)
	var moved: Color = MouthFrame.tone_of({"family": "sandstone"}, true, other, null)
	var wanted: Color = MouthFrame.muted(given.palette[LandInputsFile.ROCK] as Color) * MouthFrame.TONE_SHADE
	check(moved.is_equal_approx(Color(wanted.r, wanted.g, wanted.b)), "another palette's rock moves the mouths with it: %s" % [moved.to_html(false)])
	var rocks: Array[String] = ["#b5652e", "#a0522d"]
	var regions: Variant = JsonFile.cached("res://data/overlays/regions.json")
	for kind: String in ["regions", "areas"]:
		var entries: Dictionary = (regions as Dictionary).get(kind, {}) if regions is Dictionary else {}
		for entry: Variant in entries.values():
			if entry is Dictionary and ((entry as Dictionary).get("land", {}) as Dictionary).has("rock"):
				rocks.append(str((entry as Dictionary)["land"]["rock"]))
	for region_rock: String in rocks:
		var made: Color = MouthFrame.muted(Color.html(region_rock))
		check(made.s <= MouthFrame.MUTED_MOST + 0.005 and absf(made.get_luminance() - Color.html(region_rock).get_luminance()) < 0.05,
			"a region's rock %s is drawn muted at its own brightness: %s" % [region_rock, made.to_html(false)])

## On the real map: every cave front is drawn by its baked mouth.
func real_map() -> void:
	var laid: LayoutPipeline.LayoutResult = ReadonlyWorld.laid(MapSource.require())
	check(laid.error.is_empty(), "The map is laid out: " + laid.error)
	if not laid.error.is_empty():
		return
	var map: MapCatalogue = laid.catalogue
	var layout: MapLayout = map.layout
	var holder := Node3D.new()
	root.add_child(holder)
	var counts: Dictionary = {}
	var bad: Array[String] = []
	var raising: int = 0
	var knobs: int = 0
	var closed: bool = CaveMouth.FREE_FRAMES.any(func(f: String) -> bool:
		return not MouthFrame.row_of(f).is_empty() and ResourceLoader.exists(str(MouthFrame.row_of(f)["path"])))
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("display", "")) != "portal" or str(record.get("icon", "")) != "cave" or str(record.get("kind", "")) != "cave":
			continue
		var mouth: String = CaveMouth.mouth_of(map, record, {})
		counts[mouth] = int(counts.get(mouth, 0)) + 1
		var front := LocalSpaceRoot.new()
		holder.add_child(front)
		front.configure(map, laid.overlay, id, null, Vector3i.ZERO)
		var icon: PortalIcon = front.icon
		if icon != null and str(icon.get_meta(CaveMouth.LOOK, "")) in [CaveMouth.KNOB_LOOK, CaveMouth.BANK] and icon.has_meta(CaveMouth.KNOB):
			knobs += 1
			var why: String = free_standing(layout, front, icon, closed, layout.frame_of(str(EntranceModels.way_of(map, record, {}).get("room", ""))) != MapLayout.WORLD)
			if not why.is_empty():
				bad.append("%s knob: %s" % [id, why])
			continue
		# behind a waterfall the waterfall draws the way in; `none` stands nothing, by the bake's reason (every_cave_way_draws_a_mouth())
		if icon == null or str(icon.get_meta(CaveMouth.LOOK, "")) in [CaveMouth.FALLS, CaveMouth.NONE]:
			continue
		if str(icon.get_meta(CaveMouth.LOOK, "")) == CaveMouth.ABUTMENT:
			if labelled(icon, "Opening").is_empty():
				bad.append("%s under a bridge: no opening in the abutment" % id)
			continue
		var pits: int = labelled(icon, "Pit").size()
		var model: bool = icon.has_meta("entrance_look") or not str(icon.get_meta("model", "")).is_empty()
		if mouth == "hole":
			if pits != 1:
				bad.append("%s hole without its funnel" % id)
		elif pits > 0:
			bad.append("%s mouth '%s' has a funnel" % [id, mouth])
		elif mouth in CaveMouth.SEATED:
			raising += 1
			# E17: no cave-door model on a seated mouth but where a hand gave the place its icon (8107 N, MAPEDIT.61).
			if icon.has_meta("entrance_look") and str(record.get("icon_by", "")) != "hand":
				bad.append("%s mouth '%s' has an entrance model on the baked land (the opening only)" % [id, mouth])
			elif not model and not icon.has_meta("inset") and labelled(icon, "Mouth").is_empty():
				bad.append("%s mouth '%s' has no opening" % [id, mouth])
	# A bare opening (bake/planes/mouth_frames.py open_height(): 5 wide, 2.4 high, its sill at the room's floor): its dark stands on the floor,
	# DARK_UNDER under it and no higher than the opening; no panel floats over the sill.
	var open := PortalIcon.new()
	holder.add_child(open)
	check(MouthFrame.build(open, {"bare": [5.0, 2.4], "open": true}, Color(0.5, 0.5, 0.5)), "A bare opening is drawn")
	var panels: Array[MeshInstance3D] = labelled(open, "Mouth")
	check(panels.size() == 1, "A bare opening has its dark: %d" % panels.size())
	if panels.size() == 1:
		var panel: AABB = panels[0].transform * panels[0].mesh.get_aabb()
		check(panel.position.y <= -MouthFrame.DARK_UNDER + 0.01 and panel.end.y <= 2.4 + 0.05,
			"A bare opening's dark stands from under its floor to its opening's top: %s" % [panel])
	open.free()
	# The rock that stands free (a way into a cave from a room with no land round it: the user, 2026-11-16): the knob of such a room,
	# at its own size, its hollow black in the model (no dark panel), its stone and timber leaves the opening's size.
	var free: Dictionary = CaveMouth.knob_frame(0, true)
	if not MouthFrame.row_of(CaveMouth.FREE_FRAMES[0]).is_empty() and ResourceLoader.exists(str(MouthFrame.row_of(CaveMouth.FREE_FRAMES[0])["path"])):
		check(str(free.get("model", "")) in CaveMouth.FREE_FRAMES, "A room with no land round it takes the free-standing rock: %s" % [free])
		check(absf(float((free["scale"] as Array)[0]) - 1.0) < 0.05, "The free-standing rock stands at its own size: %s" % [free])
		var stood := PortalIcon.new()
		holder.add_child(stood)
		check(MouthFrame.build(stood, free, Color(0.5, 0.5, 0.5)), "The free-standing rock is drawn")
		check(labelled(stood, "Mouth").is_empty(), "The free-standing rock has no dark panel (its hollow is black)")
		stood.free()
	waterline(map, laid.overlay, holder)
	bank_ways_carry_their_arrow(map, laid.overlay, holder)
	every_cave_way_draws_a_mouth(map, laid.overlay, holder)
	secret_cave_ways_hide_until_found(map)
	print("Cave fronts by baked mouth: %s; knobs standing free: %d" % [counts, knobs])
	check(raising > 0, "The map has cave fronts whose mouth the bake raised")
	check(bad.is_empty(), "Each cave front follows its baked mouth: %s" % [bad.slice(0, 12)])
	holder.free()

## What is wrong with a knob (CaveMouth.build_knob(): a mouth with no laid pocket, standing free), "" for nothing: never a frame made to be
## set into rock (a KNOB_FRAMES `through` row, open from behind: the user, 2026-11-16, 12836 S "has a hole from the back") where a closed
## rock is installed (`closed`), no dark panel (the closed rock's hollow is black itself), and on the world's land its sill on the land at
## its front (ModelFooting.knob_on_land(): KNOB_SINK into it, at most FOOT_LEAST lower over a dip), never over it.
func free_standing(layout: MapLayout, front: LocalSpaceRoot, icon: PortalIcon, closed: bool, drawn_place: bool) -> String:
	var model: String = str(icon.get_meta("frame_model", ""))
	if closed and not model in CaveMouth.FREE_FRAMES:
		return "a frame made to be set into rock stands free (%s)" % (model if not model.is_empty() else "the heap of rocks")
	if not labelled(icon, "Mouth").is_empty():
		return "a dark panel in a free-standing rock"
	if icon.has_meta(CaveMouth.WATER) or not layout.has_land() or drawn_place:
		return ""
	var box: AABB = ModelFooting.bounds(icon)
	var at: Vector3 = (front.transform * icon.transform) * Vector3(box.get_center().x, 0.0, box.position.z + 0.6)
	var ground: float = layout.ground.at(at.x, at.z)
	var sill: float = (front.transform * icon.transform).origin.y
	if sill > ground + 0.1 or sill < ground - ModelFooting.KNOB_SINK - ModelFooting.FOOT_LEAST - 0.1:
		return "its sill %.2f off the land %.2f at its front" % [sill, ground]
	return ""

## How far the free rock's base may stand from its room's water (ModelFooting.KNOB_SINK under it, by design).
const WATERLINE_NEAR: float = 0.35
## The least its ledge's top stands over the water (BankMouth.LEDGE_SILL less the sink: ground before the opening, FIX.635).
const LEDGE_DRY: float = 0.1

## A way into a cave from a room of open water with no laid pocket (CaveMouth.look_of() BANK: a river, a lake, the sea; under a bridge's
## deck and in a town's frame too, never behind a waterfall) is the free-standing rock, its base at the room's water (its floor, the
## reach's level), no foot of rock, its opening on its own wet rock with a ledge before it out of the water (FIX.635: never straight onto the water). Every way of the
## map from a room of water, a space's front or another way in.
func waterline(map: MapCatalogue, overlay: MapOverlay, holder: Node3D) -> void:
	var layout: MapLayout = map.layout
	var bad: Array[String] = []
	var seen: int = 0
	var falls: int = 0
	for id: String in map.rooms:
		if not layout.terrain_of(id) in SpaceSchema.WATER_GROUNDS:
			continue
		for way: Dictionary in layout.portals_from(id):
			if str(way.get("look", "")) != "model":
				continue
			var record: Dictionary = layout.space(StringName(str(way["space"])))
			if str(record.get("icon", "")) != "cave":
				continue
			var look: String = str(CaveMouth.look_of(map, record, way)["look"])
			if falls_side(overlay, id) == str(way["dir"]):
				# A place hidden behind a waterfall: the falling water is its way in, never the free rock (16444 W).
				falls += 1
				if look != CaveMouth.FALLS:
					bad.append("%s:%s: %s behind a waterfall" % [id, way["dir"], look])
				continue
			if look != CaveMouth.BANK or way.has(BankMouth.SILL):
				continue
			seen += 1
			var stood := LocalSpaceRoot.new()
			holder.add_child(stood)
			if bool(way["front"]):
				stood.configure(map, overlay, StringName(str(way["space"])), null, Vector3i.ZERO)
			else:
				stood.configure_portal(map, overlay, way, null, Vector3i.ZERO, layout.frame_of(id))
			var icon: PortalIcon = stood.icon
			var key: String = "%s:%s" % [id, way["dir"]]
			if icon == null or not icon.has_meta(CaveMouth.WATER) or not str(icon.get_meta("frame_model", "")) in CaveMouth.FREE_FRAMES:
				bad.append("%s: not the free rock (%s)" % [key, icon.get_meta("frame_model", "") if icon != null else "nothing drawn"])
			else:
				var water: float = ModelFooting.door_floor(stood, Vector3i.ZERO)
				var sill: float = (stood.transform * icon.transform).origin.y
				if not is_nan(water) and absf(sill - water) > WATERLINE_NEAR:
					bad.append("%s: the sill %.2f off the water %.2f" % [key, sill, water])
				if icon.pieces.any(func(piece: MeshInstance3D) -> bool: return Placement.is_foot(piece)):
					bad.append("%s: a foot of rock under the water" % key)
				# its ground (FIX.635): a ledge before the opening whose top stands out of the water
				var ledge_top: float = -INF
				for piece: MeshInstance3D in icon.pieces:
					if str(piece.get_meta("label", "")) == BankMouth.LEDGE and piece.mesh != null:
						ledge_top = maxf(ledge_top, (stood.transform * icon.transform * piece.transform * piece.mesh.get_aabb()).end.y)
				if not is_nan(water) and ledge_top < water + LEDGE_DRY:
					bad.append("%s: no ledge out of the water before the opening (top %.2f, water %.2f)" % [key, ledge_top, water])
			stood.free()
	print("Free rocks at the waterline: %d; ways behind a waterfall: %d" % [seen, falls])
	check(bad.is_empty(), "A way into a cave from open water is the free rock, its sill at the waterline: %s" % [bad.slice(0, 12)])

func bank_ways_carry_their_arrow(map: MapCatalogue, overlay: MapOverlay, holder: Node3D) -> void:
	var layout: MapLayout = map.layout
	var bad: Array[String] = []
	var banks: int = 0
	for space: StringName in layout.frames.spaces.keys():
		var record: Dictionary = layout.space(space)
		var front: Dictionary = layout.front_way(space)
		if BankMouth.way_of(map, space, record, front).is_empty():
			continue
		banks += 1
		var stood := LocalSpaceRoot.new()
		holder.add_child(stood)
		stood.configure(map, overlay, space, null, Vector3i.ZERO)
		var marks: int = 0 if stood.icon == null else stood.icon.find_children(RoomExits.WAY_ARROW + "*", "Label3D", true, false).size()
		if marks != 1:
			bad.append("%s up %s: %d arrows on its bank mouth" % [front.get("room"), space, marks])
		stood.free()
	print("Ways up out of a river at their bank: %d" % banks)
	check(bad.is_empty(), "A way up out of a river carries its one arrow on its bank mouth, never in the stream (FIX.645): %s" % [bad])

## The side the overlay's `waterfall` of `room` comes down on (its `side`), "" where none: a way there passes behind the falling water.
func falls_side(overlay: MapOverlay, room: String) -> String:
	var entry: Variant = overlay.rooms().get(room)
	var fall: Variant = (entry as Dictionary).get("waterfall") if entry is Dictionary else null
	return str((fall as Dictionary).get("side", "")) if fall is Dictionary else ""

## MAPEDIT.1314 (Tharbad's 11595 N, under its bridge and in its town, drew nothing): every cave way of the map, a place's front and its
## other ways, gets exactly one mouth from the bake's word (fact wayin.drawn; CaveMouth.look_of() reads it, one of LOOKS), and stood as the game stands it, that
## look is drawn: the icon has pieces and the look's mark (a knob's rock, the bank's rock at the water, the funnel's pit, the inset's
## opening), or for a way behind a waterfall the waterfall's opening (its entry says `behind`: "opening"). No "nothing" anywhere.
func every_cave_way_draws_a_mouth(map: MapCatalogue, overlay: MapOverlay, holder: Node3D) -> void:
	var layout: MapLayout = map.layout
	var bad: Array[String] = []
	var looks: Dictionary = {}
	for id: String in map.rooms:
		for way: Dictionary in layout.portals_from(id):
			if str(way.get("look", "")) != "model":
				continue
			var record: Dictionary = layout.space(StringName(str(way["space"])))
			if str(record.get("icon", "")) != "cave":
				continue
			var key: String = "%s:%s" % [id, way["dir"]]
			var look: String = str(CaveMouth.look_of(map, record, way)["look"])
			looks[look] = int(looks.get(look, 0)) + 1
			if not look in CaveMouth.LOOKS:
				bad.append("%s: no look (%s)" % [key, look])
				continue
			if look == CaveMouth.NONE:
				# nothing stands only with the bake's reason (bake/planes/mouth_choice.py WHY_NONE; tests/test_wayin_drawn.py holds the list)
				if str(CaveMouth.look_of(map, record, way)["why"]).is_empty():
					bad.append("%s: none with no reason" % key)
				continue
			if look == CaveMouth.FALLS:
				var entry: Variant = overlay.rooms().get(id)
				var fall: Variant = (entry as Dictionary).get("waterfall") if entry is Dictionary else null
				if not fall is Dictionary or str((fall as Dictionary).get("behind", "")) != "opening":
					bad.append("%s: behind a waterfall with no opening behind it" % key)
				continue
			var stood := LocalSpaceRoot.new()
			holder.add_child(stood)
			if bool(way["front"]):
				stood.configure(map, overlay, StringName(str(way["space"])), null, Vector3i.ZERO)
			else:
				stood.configure_portal(map, overlay, way, null, Vector3i.ZERO, layout.frame_of(id))
			var icon: PortalIcon = stood.icon
			# a hand's choice of what stands at the way (its `outside` "none", a drawn gem, a hand's model of the place) stands for the mouth
			var hand: bool = str(record.get("outside", "")) == "none" or GemStand.fronts(layout, str(way["space"])) \
				or not str(record.get("model", "")).is_empty()
			if icon == null or icon.pieces.is_empty():
				if not hand:
					bad.append("%s: %s, nothing drawn" % [key, look])
			elif icon.kind == "cave" and icon.has_meta(CaveMouth.LOOK):
				var drawn: String = str(icon.get_meta(CaveMouth.LOOK))
				var marked: bool = (drawn == CaveMouth.HOLE and not labelled(icon, "Pit").is_empty()) \
					or (drawn == CaveMouth.KNOB_LOOK and icon.has_meta(CaveMouth.KNOB)) \
					or (drawn == CaveMouth.BANK and icon.has_meta(CaveMouth.WATER)) \
					or (drawn == CaveMouth.ABUTMENT and icon.has_meta(CaveMouth.WATER) and not labelled(icon, "Opening").is_empty()) \
					or (drawn == CaveMouth.INSET and (icon.has_meta("frame_model") or not labelled(icon, "Mouth").is_empty()))
				if drawn != look or not marked:
					bad.append("%s: %s decided, %s drawn (its mark %s)" % [key, look, drawn, marked])
			stood.free()
	print("Cave ways by mouth: %s" % [looks])
	check(not looks.is_empty() and bad.is_empty(), "Every cave way draws exactly the mouth look_of() gives it: %s" % [bad.slice(0, 12)])

## A secret cave way (its row's face `secret`, the sides rows of data/world/ways.json.gz): WayObject shows its cover until it is found
## and the cover goes at once when found (the user, 2026-12-03: "The cover of the secret should go away as soon as its discovered"); open,
## nothing fills the window. Over the real rows of every cave way; the mouth draws no leaf or cover of its own (leaves_fit()).
func secret_cave_ways_hide_until_found(map: MapCatalogue) -> void:
	var rows: Dictionary = WayRecords.sides(map)
	var layout: MapLayout = map.layout
	var seen: int = 0
	var bad: Array[String] = []
	for key: String in rows:
		var row: Dictionary = rows[key]
		if str(row.get("drawer", "")) != WayObject.DRAWER:
			continue
		for f: String in ["a", "b"]:
			var face: Dictionary = (row.get("faces", {}) as Dictionary).get(f, {})
			if not bool(face.get("secret", false)) or not face.get("cover") is Dictionary:
				continue
			var into: bool = false
			for way: Dictionary in layout.portals_from(str(face.get("room", ""))):
				if str(way.get("dir", "")) == str(face.get("dir", "")) and str(layout.space(StringName(str(way["space"]))).get("icon", "")) == "cave":
					into = true
			if not into:
				continue
			seen += 1
			var drawn: WayObject = WayObject.make(row, f)
			if drawn == null:
				bad.append("%s %s: no WayObject" % [key, f])
				continue
			root.add_child(drawn)
			drawn.draw_state(false, false)
			var covered: bool = drawn.find_child(WayObject.COVER_NODE, true, false) != null
			drawn.draw_state(false, true)
			var gone: bool = drawn.find_child(WayObject.COVER_NODE, true, false) == null
			drawn.draw_state(true, true)
			var empty: bool = drawn.shown == WayObject.NOTHING
			if not (covered and gone and empty):
				bad.append("%s %s: covered until found %s, gone once found %s, nothing open %s" % [key, f, covered, gone, empty])
			drawn.free()
	print("Secret cave ways: %d" % seen)
	check(bad.is_empty(), "A secret cave way shows its cover until found, then never: %s" % [bad.slice(0, 12)])
