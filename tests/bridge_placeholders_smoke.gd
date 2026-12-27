# tier: fast
extends "res://tests/test_support.gd"

# FEAT.124: the procedural stand-ins for the bridge kinds no model fits (ObjectBridges.PLACEHOLDERS; the user, 2026-10-27: "a
# procedural something-that-looks-alike for each of the new types ... do mind that there are rooms below, sometimes ... it has
# to have it's 'feet' on the outside parts of the room"). Each is built as RoomObjectView builds it, and:
#   - its walk is there: a piece whose top is at the floor's level spans the deck's length and the width its people stand
#     on (ObjectBridges.WIDTH_META);
#   - its middle is clear below: within MIDDLE_HALF of the deck's middle along it nothing hangs lower than MIDDLE_DEPTH under
#     the walk (piers, columns, legs and the arch's springing stand at its ends);
#   - it keeps to its cell across (no wider than the room) and reaches no more than a little into the banks along it;
#   - nothing stands over the walk where its people stand (RoomOccupants.WALL_MARGIN in from its edges);
#   - the catalogue picks it (PropLooks.catalogue_look()), and a look that is a build of its own stays.
#
#   ./run.sh --headless --script tests/bridge_placeholders_smoke.gd

var failed: bool = false
## How high a board of a rotten deck may tilt up out of the walk: a step, not a post.
const STEP: float = 0.25

func _initialize() -> void: call_deferred("run")

func run() -> void:
	for variant: String in ObjectBridges.PLACEHOLDERS:
		check_variant(variant)
	check_variant("log")
	check_stands("log")
	check_picks()
	check_corner_model()
	check_model_walks()
	for look: String in ["", "stone", "rope", "marble", "viaduct", "plank_ruined", "web", "log"]:
		for turn: int in [1, -1]:
			check_turn(look, turn)
	for look: String in ARM_LOOKS + ObjectBridges.PLACEHOLDERS:
		for sides: Array in [[1.0], [-1.0], [1.0, -1.0]]:
			check_arms(look, sides, 8.0)
		check_arms(look, [1.0], 10.0)
	check_rects()
	check_arm_prefab()
	check_model_arms()
	check_made_up_decks()
	check_land_colour()
	print("bridge placeholders smoke: %d stand-ins %s" % [ObjectBridges.PLACEHOLDERS.size(), "FAILED" if failed else "OK"])
	end_test(1 if failed else 0)

func check_variant(variant: String) -> void:
	var deck := RoomObjectView.new()
	deck.build("bridge", variant)
	root.add_child(deck)
	var width: float = float(deck.get_meta(ObjectBridges.WIDTH_META, 0.0))
	check(width > 0.0 and width <= WayShape.deck_width() + 0.01, "%s: built %.1f wide for its people" % [variant, width])
	var walk := AABB()
	var hanging: Array[String] = []
	var outside: Array[String] = []
	var over: Array[String] = []
	var inner: float = width / 2.0 - RoomOccupants.WALL_MARGIN
	for child: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		var box: AABB = NatureMeshes.relative_transform(piece, deck) * piece.get_aabb()
		if absf(box.end.y) < 0.08 and (box.size.x > 4.0 or box.size.z > width * 0.5):
			walk = box if walk.size == Vector3.ZERO else walk.merge(box)
		var near_middle: float = 0.0 if box.position.x < 0.0 and box.end.x > 0.0 else minf(absf(box.position.x), absf(box.end.x))
		if box.position.y < -ObjectBridges.MIDDLE_DEPTH - 0.01 and near_middle < ObjectBridges.MIDDLE_HALF:
			hanging.append("%s down to %.2f, %.2f from the middle" % [box, box.position.y, near_middle])
		if box.position.z < -Grid.SIZE / 2.0 - 0.01 or box.end.z > Grid.SIZE / 2.0 + 0.01 \
				or box.position.x < -ObjectBridges.DECK_LENGTH / 2.0 - 2.6 or box.end.x > ObjectBridges.DECK_LENGTH / 2.0 + 2.6:
			outside.append(str(box))
		if box.end.y > STEP and box.position.z < inner and box.end.z > -inner and box.position.x < 7.5 and box.end.x > -7.5:
			over.append("%s up to %.2f" % [box.position, box.end.y])
	check(walk.size.x > ObjectBridges.DECK_LENGTH - 1.0 and walk.size.z > width - 0.6,
		"%s: its walk spans the deck at the floor's level: %s" % [variant, walk])
	check(hanging.is_empty(), "%s: nothing hangs under the middle of the deck: %s" % [variant, hanging])
	check(outside.is_empty(), "%s: it keeps to its cell across and to the banks' edge along: %s" % [variant, outside])
	check(over.is_empty(), "%s: nothing stands over the walk: %s" % [variant, over])
	deck.queue_free()

func check_stands(variant: String) -> void:
	var deck := RoomObjectView.new()
	deck.build("bridge", variant)
	root.add_child(deck)
	var feet: Dictionary[float, bool] = {}
	for child: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		var box: AABB = NatureMeshes.relative_transform(piece, deck) * piece.get_aabb()
		if box.position.y <= -ObjectBridges.SUPPORT_DEPTH:
			feet[signf(box.get_center().x)] = true
	check(feet.has(-1.0) and feet.has(1.0), "%s: it stands on feet at both ends, none of it hangs (%s)" % [variant, feet])
	deck.queue_free()

## A deck that turns a corner (RoomObjectView.turn, ObjectBridges.build_turn(); MAPEDIT.146): walked at the floor's level
## all along the L from the -X edge over the middle to the `turn` edge, nothing standing on that walk, its rail open where
## the arms join and closed round the outside of the corner, nothing under its middle, and its people's rectangle the
## long arm.
func check_turn(look: String, turn: int) -> void:
	var deck := RoomObjectView.new()
	deck.turn = turn
	deck.build("bridge", look)
	root.add_child(deck)
	var boxes: Array[AABB] = []
	for child: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		boxes.append(NatureMeshes.relative_transform(piece, deck) * piece.get_aabb())
	var name: String = "%s L turning %+d" % [look if not look.is_empty() else "plank", turn]
	var half: float = float(deck.get_meta(ObjectBridges.WIDTH_META, 0.0)) / 2.0
	var missing: Array[String] = []
	var blocked: Array[String] = []
	var walk: Array[Vector2] = []
	for k: int in range(-7, 1):
		walk.append(Vector2(k, 0.0))
	for k: int in range(1, 8):
		walk.append(Vector2(0.0, turn * k))
	for at: Vector2 in walk:
		var floored: bool = false
		for box: AABB in boxes:
			var inside: bool = box.position.x <= at.x and box.end.x >= at.x and box.position.z <= at.y and box.end.z >= at.y
			# Between two planks, the hairline gap of a board's width at the most.
			var near: bool = box.grow(0.15).position.x <= at.x and box.grow(0.15).end.x >= at.x \
				and box.grow(0.15).position.z <= at.y and box.grow(0.15).end.z >= at.y
			if near and box.end.y > -0.15 and box.end.y < 0.12:
				floored = true
			if inside and box.end.y > STEP and box.position.y < 2.0:
				blocked.append("%s at %s" % [box, at])
		if not floored:
			missing.append(str(at))
	# A rotten deck has its boards missing here and there (build_ruined_planks()).
	check(missing.is_empty() or look == "plank_ruined", "%s: walked at the floor's level all round the turn: missing at %s" % [name, missing])
	check(blocked.is_empty(), "%s: nothing stands on its walk, the join open: %s" % [name, blocked])
	var hanging: Array[String] = []
	for box: AABB in boxes:
		var near_x: float = 0.0 if box.position.x < 0.0 and box.end.x > 0.0 else minf(absf(box.position.x), absf(box.end.x))
		var near_z: float = 0.0 if box.position.z < 0.0 and box.end.z > 0.0 else minf(absf(box.position.z), absf(box.end.z))
		if box.position.y < -ObjectBridges.MIDDLE_DEPTH - 0.01 and near_x < ObjectBridges.MIDDLE_HALF and near_z < ObjectBridges.MIDDLE_HALF:
			hanging.append(str(box))
	check(hanging.is_empty(), "%s: nothing hangs under its middle: %s" % [name, hanging])
	if look in ["", "stone", "rope", "marble", "viaduct"]:
		var outside: bool = false
		for box: AABB in boxes:
			if box.position.x <= half and box.end.x >= half - 0.35 and box.position.z <= 0.0 and box.end.z >= 0.0 and box.end.y > 0.3:
				outside = true
		check(outside, "%s: a rail or parapet closes the outside of the corner" % name)
	var rect: Rect2 = ObjectBridges.deck_rect(deck)
	check(is_equal_approx(rect.position.x, -ObjectBridges.DECK_LENGTH / 2.0) and is_equal_approx(rect.end.x, half) \
		and is_equal_approx(rect.size.y, half * 2.0), "%s: its people stand on the long arm: %s" % [name, rect])
	deck.queue_free()

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const MADE_UP_DECKS: Array[Array] = [
	["a level deck between dry banks", {}, [0, 2]],
	["water to the west", {"west_terrain": "WATER"}, [2]],
	["a shallow to the west", {"west_terrain": "SHALLOW"}, [2]],
	["rapids to the west", {"west_terrain": "RAPIDS"}, [2]],
	["deep water to the west", {"west_terrain": "UNDERWATER"}, [2]],
	["a deathtrap to the west", {"west_facts": {"deathtrap": true}}, [2]],
	["a way west back into the room itself", {"west_room": "1"}, [2]],
	["no known way west", {"west_room": ""}, [2]],
	["a road that arches", {"arch": 2.0}, []],
	["a stone model fitted as an arch", {"catalogued": {"model": "br1219_stone_arch", "kind": "stone_arch", "role": "span"}}, [0, 2]],
	["a model with its own landings", {"catalogued": {"built_model": "mud_boardwalk"}}, []],
	["a model of a level trunk", {"catalogued": {"model": "br1219_fallen_trunk"}}, [0, 2]],
	["a landing stage", {"deck_facts": {"waterfront_deck": {"kind": "pier", "deck": "planks"}}}, []],
	["a drawbridge", {"prop": "drawbridge@north"}, []],
]

func check_made_up_decks() -> void:
	for made: Array in MADE_UP_DECKS:
		var armed: Array = armed_sides(made[1])
		check(armed == made[2], "%s: arms on sides %s, wanted %s" % [made[0], armed, made[2]])

func armed_sides(given: Dictionary) -> Array:
	var map: MapCatalogue = made_up_catalogue({"1": {"terrain": "ROAD"}, "2": {"cell": Vector3i(-1, 0, 0), "terrain": given.get("west_terrain", "ROAD")},
		"3": {"cell": Vector3i(0, 1, 0)}, "4": {"cell": Vector3i(1, 0, 0)}, "5": {"cell": Vector3i(0, -1, 0)}})
	map.layout = MapLayout.new(map)
	map.layout.take_grounds({"1": {"s": 1.0}})
	if given.has("catalogued"):
		var key: String = catalogued_key(given["catalogued"])
		check(not key.is_empty(), "the bridge catalogue has a room with %s" % [given["catalogued"]])
		map.room_table.set_server("1", RoomKey.server_id_of(key))
	if given.has("arch"):
		var surface: WorldSurfaceScript = WorldSurfaceScript.new()
		surface.room_fixed = {"1": {"arch": given["arch"]}}
		map.layout.ground.land.surface = surface
	BakedFixture.room_rows(map, {"1": given.get("deck_facts", {"bridge": true}), "2": given.get("west_facts", {"bridge": false})})
	var overlay := MapOverlay.new()
	overlay.look_rule = func(_overlay: MapOverlay, _map: MapCatalogue, id: String) -> Dictionary:
		return {"props": [given.get("prop", "bridge@north")]} if id == "1" else {}
	var known: Array[Dictionary] = []
	for side: int in range(4):
		var target: String = str(given.get("west_room", "2")) if side == 0 else str(side + 2)
		known.append({"targets": [] if target.is_empty() else [target], "toward": RectIndex.side_normal(side) * Grid.SIZE * 0.5})
	var armed: Array = []
	var ways: PackedVector3Array = DeckArms.ways_of(map, overlay, "1", known)
	for side: int in range(4):
		if ways[side].y > 0.0:
			armed.append(side)
	return armed

func catalogued_key(wanted: Dictionary) -> String:
	var catalogue: Dictionary = JsonFile.read(BridgeCatalogue.PATH)
	var rooms: Dictionary = catalogue["rooms"]
	for key: String in rooms:
		if RoomKey.kind_of(key) == RoomKey.Kind.SERVER and wanted.keys().all(func(name: String) -> bool: return rooms[key].get(name) == wanted[name]):
			return key
	return ""

func check_land_colour() -> void:
	var folder: String = test_path("bridge_land")
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open_compressed(folder.path_join(LandInputsFile.FILE), FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE)
	file.store_var({"format": LandInputsFile.FORMAT, "version": LandInputsFile.VERSION, "box": Rect2(0, 0, 4, 1), "palette": {}, "plate_cuts": [],
		"held_rooms": {}, "country": PackedByteArray([0, 0, 0, 0]), "owned": PackedByteArray([0, 0, 0, 0]),
		"rock": PackedByteArray([200, 40, 40, 255, 0, 0, 0, 0, 93, 96, 100, 255, 106, 86, 81, 255])})
	file.close()
	var inputs := LandInputsFile.new()
	check(inputs.read_in(folder).is_empty(), "the made-up land is read")
	var key: String = catalogued_key({"kind": "natural_rock"})
	for column: int in [2, 3]:
		var map: MapCatalogue = made_up_catalogue({"1": {"terrain": "ROAD", "cell": Vector3i(column, 0, 0)}})
		map.layout = MapLayout.new(map)
		map.layout.take_grounds({"1": {"s": 1.0}})
		map.room_table.set_server("1", RoomKey.server_id_of(key))
		BakedFixture.room_rows(map, {"1": {"bridge": true}})
		map.land_inputs = inputs
		var overlay := MapOverlay.new()
		overlay.look_rule = func(_overlay: MapOverlay, _map: MapCatalogue, _id: String) -> Dictionary:
			return {"props": ["bridge@north"]}
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, "1")
		MapProps.build(view, map, overlay)
		var wanted: Color = LandRock.lit(inputs.rock_at(Vector3i(column, 0, 0)), NatureKit.ROCK_TONES["cliff"])
		var tints: Array[Color] = []
		for found: Node in view.find_children("*", "MeshInstance3D", true, false):
			var material := (found as MeshInstance3D).material_override as ShaderMaterial
			if material != null and material.shader == Palette.ROCK_SHADER and found.get_parent() is RoomObjectView:
				var tint: Color = material.get_shader_parameter("tint")
				tints.append(tint)
		check(not tints.is_empty() and tints.all(func(tint: Color) -> bool: return tint.to_html() == wanted.to_html()),
			"a natural bridge built with its room takes the land's rock at column %d, %s: %s" % [column, wanted, tints])
		view.free()

const ARM_LOOKS: Array[String] = ["", "stone", "marble", "rope", "iron", "silver", "natural", "natural_turf", "log", "covered", "covered_hide",
	"covered_marble"]

func arm_rows(sides: Array, reach: float) -> Array[Vector3]:
	var half: float = WayShape.deck_width() / 2.0
	var rows: Array[Vector3] = []
	for side: float in sides:
		rows.append(Vector3(-half, half, side * reach))
	return rows

func boxes_of(deck: Node3D) -> Array[AABB]:
	var boxes: Array[AABB] = []
	for child: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		boxes.append(NatureMeshes.relative_transform(piece, deck) * piece.get_aabb())
	return boxes

func check_arms(look: String, sides: Array, reach: float) -> void:
	var rows: Array[Vector3] = arm_rows(sides, reach)
	var deck := RoomObjectView.new()
	deck.openings.assign(rows)
	deck.build("bridge", look)
	root.add_child(deck)
	var name: String = "%s with arms %s to %.0f" % [look if not look.is_empty() else "plank", sides, reach]
	check(deck.openings == rows, "%s: building leaves its rows as they were given" % name)
	check_arm_walk(name, deck, float(deck.get_meta(ObjectBridges.WIDTH_META)), sides, reach)
	if sides.size() == 1:
		var shut: Array[Vector2] = ObjectBridges.rail_runs(deck, -float(sides[0]))
		check(shut.size() == 1 and is_equal_approx(shut[0].y - shut[0].x, ObjectBridges.DECK_LENGTH),
			"%s: the rail runs whole along the edge with no arm: %s" % [name, shut])
	check(ObjectBridges.deck_rect(deck).get_center().is_zero_approx(), "%s: its people keep to the span" % name)
	deck.queue_free()

func check_arm_walk(name: String, deck: Node3D, width: float, sides: Array, reach: float) -> void:
	var boxes: Array[AABB] = boxes_of(deck)
	var half: float = width / 2.0
	for side: float in sides:
		var missing: Dictionary[float, String] = {}
		for across: float in [-width / 4.0, 0.0, width / 4.0]:
			missing[across] = missing_along(boxes, across, side, half - 0.5, reach - 0.2)
		var blocked: Array[String] = []
		var low: float = minf(side * (half - 0.5), side * (reach - 0.2))
		var lane := AABB(Vector3(-half + 0.6, STEP, low), Vector3(width - 1.2, 1.5, reach - 0.2 - half + 0.5))
		for box: AABB in boxes:
			if box.intersects(lane):
				blocked.append(str(box))
		check(missing.values().has(""), "%s: a whole line is walked from the span out to the room's side, missing by line: %s" % [name, missing])
		check(blocked.is_empty(), "%s: nothing stands in the arm or its mouth: %s" % [name, blocked])

func missing_along(boxes: Array[AABB], across: float, side: float, from: float, to: float) -> String:
	var missing: Array[String] = []
	var at: float = from
	while at <= to:
		var z: float = side * at
		var floored: bool = false
		for box: AABB in boxes:
			var near: AABB = box.grow(0.15)
			if near.position.x <= across and near.end.x >= across and near.position.z <= z and near.end.z >= z \
					and box.end.y > -0.15 and box.end.y < 0.12:
				floored = true
		if not floored:
			missing.append("%.2f" % z)
		at += 0.25
	return ", ".join(missing)

func check_rects() -> void:
	var width: float = WayShape.deck_width()
	var rows: Array[Vector3] = arm_rows([1.0, -1.0], 8.0)
	rows.append(Vector3(6.0, 7.5, 1.0))
	var rects: Array[Rect2] = DeckSpans.deck_rects(0, rows, width)
	check(rects.size() == 3 and is_equal_approx(rects[1].end.y, 8.0) and is_equal_approx(rects[2].position.y, -8.0)
		and is_equal_approx(rects[1].position.y, width / 2.0) and is_equal_approx(rects[2].end.y, -width / 2.0),
		"The span and its two arms meet and reach the sides, a way down is no arm: %s" % [rects])
	var narrow: Array[Vector3] = DeckSpans.edge_openings(rows, 3.2)
	check(narrow.size() == 3 and narrow[0] == Vector3(6.0, 7.5, 1.0) and is_equal_approx(narrow[1].y - narrow[1].x, 3.2) and is_equal_approx(narrow[1].z, 1.0),
		"A narrow deck's rail opens as wide as its arm: %s" % [narrow])
	var spot := {"position": Vector3(0.0, 0.0, 6.0)}
	check(PropSlots.on_deck(null, {"yaw": 0.0, "openings": arm_rows([1.0], 8.0)}, spot, 0.5), "A prop may stand on an arm")
	check(not PropSlots.on_deck(null, {"yaw": 0.0, "openings": arm_rows([-1.0], 8.0)}, spot, 0.5), "and not in the air across from it")
	check(DeckSpans.deck_rects(1, rows, width).size() == 2, "A deck that turns a corner keeps its two rectangles")

func check_arm_prefab() -> void:
	for armed: bool in [false, true, false]:
		var view := RoomObjectView.new()
		view.openings.assign(arm_rows([1.0] if armed else [], 8.0))
		PropPrefabs.build(view, "bridge", "rope")
		root.add_child(view)
		var far: float = 0.0
		for box: AABB in boxes_of(view):
			far = maxf(far, box.end.z)
		check((far > 7.4) == armed, "A prefab is kept apart for a deck with an arm (%s) and one without: %.2f across" % [armed, far])
		view.queue_free()
	check(not BridgeModel.stands("rope", {"openings": arm_rows([1.0], 8.0)}), "A rope bridge with an arm is the built deck, not the model")

func check_model_arms() -> void:
	var measured: int = 0
	for piece: String in DeckArms.MODEL_LOOKS:
		if NatureMeshes.mesh(piece) == null or BridgeModel.walk_of(piece).is_empty():
			continue
		var plain: Node3D = BridgeModel.make(piece)
		check(plain.get_child_count() == 1, "%s: a model with no way across has no arm" % piece)
		plain.free()
		var deck: Node3D = BridgeModel.make(piece, 1.0, 0.0, false, 0.0, [], arm_rows([1.0, -1.0], 8.0))
		root.add_child(deck)
		check(str(deck.get_child(0).name) == "BridgeModel" and deck.get_child_count() == 3, "%s: the model keeps its place and has two arms" % piece)
		var width: float = float(deck.get_meta(ObjectBridges.WIDTH_META))
		var drawn := deck.get_child(0) as MeshInstance3D
		var standing: int = 0
		for surface: int in range(drawn.mesh.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(drawn.mesh, surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for k: int in range(0, indices.size() - 2, 3):
				var middle: Vector3 = drawn.transform * ((vertices[indices[k]] + vertices[indices[k + 1]] + vertices[indices[k + 2]]) / 3.0)
				if absf(middle.x) < width / 2.0 - 0.05 and absf(middle.z) > width / 2.0 and middle.y > STEP:
					standing += 1
		check(standing == 0, "%s: nothing of its parapet stands in the arms' mouths: %d faces" % [piece, standing])
		var reached: float = 0.0
		for arm: Node in deck.get_children().slice(1):
			for box: AABB in boxes_of(arm as Node3D):
				var placed: AABB = (arm as Node3D).transform * box
				if absf(placed.end.y) < STEP:
					reached = maxf(reached, maxf(absf(placed.position.z), absf(placed.end.z)))
		check(reached > 7.4, "%s: its arms reach the room's sides: %.2f" % [piece, reached])
		deck.queue_free()
		measured += 1
	print("bridge placeholders smoke: arms measured on %d of %d models" % [measured, DeckArms.MODEL_LOOKS.size()])

## A corner model is the deck of a turning room only, a span's model of a straight one only (FEAT.120: the L at 12133 is the fitted corner).
func check_corner_model() -> void:
	var corner: String = BridgeModel.LOOK + "ks2_dwarven_causeway_corner"
	var span: String = BridgeModel.LOOK + "ks2_dwarven_causeway_span"
	check(BridgeModel.stands(corner, {"turn": 1}) and BridgeModel.stands(corner, {"turn": -1}), "the corner model stands as the deck of a turning room, both ways")
	check(not BridgeModel.stands(corner, {"turn": 0}), "the corner model is no deck for a straight room")
	check(BridgeModel.stands(span, {"turn": 0}) and not BridgeModel.stands(span, {"turn": 1}), "the span's model is the deck of a straight room, not a turning one")
	var piece: String = BridgeModel.piece_of(corner)
	var source: Mesh = NatureMeshes.mesh(piece)
	var right: Node3D = BridgeModel.stand(corner, Node3D.new(), 1)
	var left: Node3D = BridgeModel.stand(corner, Node3D.new(), -1)
	var again: Node3D = BridgeModel.stand(corner, Node3D.new(), -1)
	for turn: int in [1, -1]:
		var deck: Node3D = right if turn > 0 else left
		var drawn: MeshInstance3D = deck.get_child(0) as MeshInstance3D
		check(drawn.transform.basis.determinant() > 0.0, "the corner turning %s is not drawn through a mirroring transform" % turn)
		check(absf(lit_share(drawn) - lit_share(right.get_child(0) as MeshInstance3D)) < 0.01, "and its faces wind with its normals as the model's do, turn %d" % turn)
		var apart: float = 0.0
		for surface: int in range(source.get_surface_count()):
			var whole: PackedVector3Array = source.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			var made: PackedVector3Array = drawn.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			check(whole.size() == made.size(), "the corner keeps its vertices, turn %d" % turn)
			for i: int in range(mini(whole.size(), made.size())):
				var old: Vector3 = whole[i] * Vector3(1, 1, float(signi(turn)))
				apart = maxf(apart, (drawn.transform * made[i] - (old + drawn.position)).length())
		check(apart < 0.001, "the corner turning %d stands where the mirroring scale put it: %.5f apart" % [turn, apart])
		var extent: float = (drawn.transform * drawn.mesh.get_aabb()).size.distance_to(source.get_aabb().size)
		check(extent < 0.0001 and absf(drawn.position.y + source.get_aabb().position.y + BridgeModel.SINK + float(BridgeModel.walk_of(piece).get("top", 0.0))) < 0.0001,
			"and has the same size and the deck's height, turn %d" % turn)
	check((left.get_child(0) as MeshInstance3D).mesh == (again.get_child(0) as MeshInstance3D).mesh and (right.get_child(0) as MeshInstance3D).mesh == source,
		"the mirrored corner is made once, the unturned one is the model itself")
	for deck: Node3D in [right, left, again]:
		deck.free()
	for junction: String in BridgeModel.JUNCTION_PIECES:
		check_junction_model(BridgeModel.LOOK + junction)

func lit_share(node: MeshInstance3D) -> float:
	var lit: int = 0
	var total: int = 0
	for surface: int in range(node.mesh.get_surface_count()):
		var arrays: Array = node.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i: int in range(0, index.size() - 2, 3):
			var a: Vector3 = node.transform * vertices[index[i]]
			var face: Vector3 = (node.transform * vertices[index[i + 1]] - a).cross(node.transform * vertices[index[i + 2]] - a)
			if face.length_squared() < 0.000001:
				continue
			total += 1
			if face.dot(node.transform.basis * (normals[index[i]] + normals[index[i + 1]] + normals[index[i + 2]])) < 0.0:
				lit += 1
	return float(lit) / float(maxi(total, 1))

func check_junction_model(look: String) -> void:
	var half: float = WayShape.deck_width() / 2.0
	check(not BridgeModel.stands(look, {"openings": []}), "%s is no deck for a room without a side arm" % look)
	for reach: float in [-Grid.SIZE / 2.0, Grid.SIZE / 2.0]:
		var openings: Array = [Vector3(-half, half, reach)]
		check(BridgeModel.stands(look, {"openings": openings}), "%s is the deck of a room with one side arm" % look)
		check(not BridgeModel.stands(look, {"openings": openings, "turn": 1}), "%s is no deck for a turning room" % look)
		var holder := Node3D.new()
		var deck: Node3D = BridgeModel.stand(look, holder, 0, {"openings": openings})
		var drawn := deck.get_child(0) as MeshInstance3D
		var box: AABB = drawn.transform * drawn.mesh.get_aabb()
		check(absf((box.end.z if reach > 0.0 else -box.position.z) - Grid.SIZE / 2.0) < 0.01, "%s: its arm reaches the side the way leaves by: %s" % [look, box])
		check(absf(box.position.x + Grid.SIZE / 2.0) < 0.01 and absf(box.end.x - Grid.SIZE / 2.0) < 0.01, "%s: it crosses the whole room: %s" % [look, box])
		deck.free()
		holder.free()

func check_model_walks() -> void:
	var walks: Dictionary = ImportedPieces.column(BridgeModel.WALK)
	check(not walks.is_empty(), "bridge models carry their roadway's walk")
	for piece: String in walks:
		if piece in BridgeModel.CORNER_PIECES or NatureMeshes.mesh(piece) == null:
			continue
		var walk: Dictionary = walks[piece]
		var box: AABB = NatureMeshes.mesh(piece).get_aabb()
		var across: float = minf(box.size.x, box.size.z)
		var long: float = maxf(box.size.x, box.size.z)
		for grown: float in [1.0, 0.8]:
			var deck: Node3D = BridgeModel.make(piece, grown)
			var width: float = float(deck.get_meta(ObjectBridges.WIDTH_META))
			check(is_equal_approx(width, float(walk["width"]) * grown) and width <= across * grown + 0.001,
				"%s at %.1f: its people stand on its roadway's width, no wider than the model (%.2f of %.2f)" % [piece, grown, width, across * grown])
			var rect: Rect2 = ObjectBridges.deck_rect(deck)
			check(rect.position.x >= -long * grown / 2.0 - 0.001 and rect.end.x <= long * grown / 2.0 + 0.001 and rect.has_point(Vector2.ZERO),
				"%s at %.1f: they stand along the roadway's level part, over the deck's middle: %s" % [piece, grown, rect])
			var drawn: Node3D = deck.get_child(0) as Node3D
			var top: float = drawn.position.y + (box.position.y + float(walk["top"])) * grown
			check(absf(top + BridgeModel.SINK) < 0.001, "%s at %.1f: the roadway's top is at the walk (%.3f)" % [piece, grown, top])
			deck.free()
	check(BridgeModel.make("tree_broadleaf") == null, "a model with no roadway measured is no deck")

## The catalogue's kinds pick their stand-ins by the room's key; the looks that are builds of their own stay.
func check_picks() -> void:
	var catalogue: Variant = JSON.parse_string(FileAccess.get_file_as_string(BridgeCatalogue.PATH))
	check(catalogue is Dictionary, "the bridge catalogue reads")
	if not catalogue is Dictionary:
		return
	var rooms: Dictionary = catalogue["rooms"]
	for key: String in rooms:
		var model: String = PropLooks.bridge_model(key)
		check(model.is_empty() or DeckArms.MODEL_LOOKS.has(model) or model in BridgeModel.BUILT or model in BridgeModel.CORNER_PIECES or model in BridgeModel.JUNCTION_PIECES,
			"%s's model %s has a look for its arms" % [rooms[key]["name"], model])
	var by_kind: Dictionary = {}
	for key: String in rooms:
		var row := TypedRead.dict(rooms, key)
		var model := TypedRead.text(row, "model", TypedRead.text(row, "built_model"))
		if not model.is_empty():
			check(PropLooks.catalogue_look(key, "stone") == BridgeModel.LOOK + model, "%s is drawn by its model %s" % [rooms[key]["name"], model])
			continue
		by_kind[str(rooms[key]["kind"]) + ":" + str(rooms[key]["condition"])] = key
	var expect: Dictionary = {"fallen_trunk": "trunk", "web": "web", "stone_multi_arch": "stone_piers", "viaduct": "viaduct",
		"ruined_stone": "stone_ruined", "elven_ornate": "elven", "stone_arch": "stone_arch", "stone_bare": "stone_bare"}
	for key_kind: String in by_kind:
		var kind: String = key_kind.split(":")[0]
		var condition: String = key_kind.split(":")[1]
		var key: String = by_kind[key_kind]
		if expect.has(kind) and not (kind == "viaduct" and condition == "ruined"):
			# (a fallen trunk the catalogue says is two logs wide is the two logs lashed together: FIX.525, 1196)
			var wanted: String = "two_logs" if kind == "fallen_trunk" and str(rooms[key].get("width", "")) == "two logs" else str(expect[kind])
			check(PropLooks.catalogue_look(key, "") == wanted and PropLooks.catalogue_look(key, "stone") == wanted,
				"%s (%s) is drawn as %s: %s" % [rooms[key]["name"], kind, wanted, PropLooks.catalogue_look(key, "")])
		if kind == "viaduct" and condition == "ruined":
			check(PropLooks.catalogue_look(key, "stone") == "viaduct_ruined", "%s is a ruined viaduct" % rooms[key]["name"])
		if kind == "plank" and condition == "rotten":
			check(PropLooks.catalogue_look(key, "") == "plank_ruined", "%s, rotten, has rotten planks" % rooms[key]["name"])
	for key: String in rooms:
		check(PropLooks.catalogue_look(key, "covered_marble") == "covered_marble" and PropLooks.catalogue_look(key, "silver") == "silver",
			"a covered or a silver bridge keeps its build (%s)" % rooms[key]["name"])
		break
	for key: String in rooms:
		if str(rooms[key]["kind"]) == "natural_rock":
			check(PropLooks.catalogue_look(key, "stone") == "natural" and PropLooks.catalogue_look(key, "") == "natural",
				"%s is the land's rock, not a built deck: %s" % [rooms[key]["name"], PropLooks.catalogue_look(key, "stone")])
	check(PropLooks.catalogue_look("mume:no-such-room", "stone") == "stone", "a room the catalogue lacks keeps its look")
