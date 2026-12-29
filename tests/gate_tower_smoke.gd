# tier: fast
extends "res://tests/test_support.gd"

const EDGE: String = "1:north|2:south"
const OPENING: Vector2 = Vector2(2.86, 3.46)
const LEGS: Dictionary = {"inner": 3.2, "outer": 11.4, "deep": 12.0, "back": 10.17}
const PASSAGE: Dictionary = {"half": 3.6, "soffit": [[0.0, 9.19], [1.0, 9.08], [2.0, 8.6], [2.5, 8.15], [3.0, 7.55], [3.4, 6.4]]}
const TOWER: String = "kit:house_parts/tharbad/gate-tower"
const TOWER_FILE: String = "res://assets/house_parts/tharbad/gate-tower.glb"
const BODY_AT: Vector3 = Vector3(100.0, 0.0, -40.0)
const OPAQUE: StringName = &"opaque_material"
const FADES: StringName = &"fades_over"

var failed: bool = false

func way_face(room: String, direction: String, y: float) -> Dictionary:
	return {"room": room, "frame": "world", "dir": direction, "exit": true, "secret": false, "cover": null, "wall": "course:city", "covered": false,
		"window": {"at": [0.0, y], "width": OPENING.x, "height": OPENING.y, "depth": 0.2}}

func gate_row() -> Dictionary:
	return {"key": EDGE, "kind": "door", "states": ["open", "closed"], "drawer": WayObject.DRAWER,
		"faces": {"a": way_face("1", "north", 8.0), "b": way_face("2", "south", -8.0)},
		"leaf": {"kind": "timber_gate", "material": "timber", "file": "", "hinge": "a", "pivot": "pair", "size": [OPENING.x, OPENING.y]},
		"frame": {"kind": KeptClear.GATE_TOWER, "file": "", "piece": KeptClear.GATE_TOWER, "room": "1", "passage": PASSAGE, "legs": LEGS}}

func run() -> void:
	check_filling()
	check_ground()
	await check_fade()
	end_test(1 if failed else 0)

func boxes_of(frame: Node3D) -> Array[AABB]:
	var out: Array[AABB] = []
	for found: Node in frame.get_children():
		var mesh := found as MeshInstance3D
		var points: PackedVector3Array = GpuReadback.arrays(mesh.mesh, 0)[Mesh.ARRAY_VERTEX]
		for start: int in range(0, points.size(), 36):
			var box := AABB(points[start], Vector3.ZERO)
			for at: int in range(start, mini(start + 36, points.size())):
				box = box.expand(points[at])
			out.append(box)
	return out

func filled(boxes: Array[AABB], at: Vector2) -> bool:
	for box: AABB in boxes:
		if at.x >= box.position.x - 0.01 and at.x <= box.end.x + 0.01 and at.y >= box.position.y - 0.01 and at.y <= box.end.y + 0.01:
			return true
	return false

func check_filling() -> void:
	var drawn: int = 0
	for side: String in ["a", "b"]:
		var way: WayObject = WayObject.make(gate_row(), side)
		root.add_child(way)
		way.frame_node(Callable())
		var frame := way.get_node_or_null(WayObject.FRAME_NODE) as Node3D
		check((frame != null) == (side == "a"), "the filling hangs with the leaf, once a gate: face %s" % side)
		if frame != null:
			drawn += 1
			var boxes: Array[AABB] = boxes_of(frame)
			for box: AABB in boxes:
				check(box.position.y >= OPENING.y - 0.01 or box.position.x >= OPENING.x * 0.5 - 0.01 or box.end.x <= -OPENING.x * 0.5 + 0.01, "no plank or bar stands before the leaves: %s" % box)
				check(absf(box.position.x) <= float(PASSAGE["half"]) + 0.01 and absf(box.end.x) <= float(PASSAGE["half"]) + 0.01, "the filling ends in the passage's walls: %s" % box)
			for hand: float in [-1.0, 1.0]:
				for step: int in range(1, 21):
					var x: float = hand * lerpf(OPENING.x * 0.5, 3.4, step / 20.0)
					for y: float in [0.1, 1.0, 2.2, 3.3, 3.6]:
						check(filled(boxes, Vector2(x, y)), "no hole beside the leaves at %.2f, %.2f" % [x, y])
				for point: Variant in PASSAGE["soffit"]:
					var pair: Array = point
					var near: bool = false
					for box: AABB in boxes:
						near = near or absf(box.get_center().x - hand * float(pair[0])) <= 0.3 and box.end.y >= float(pair[1]) - 0.01
					check(near, "a bar runs up into the vault at %.1f" % (hand * float(pair[0])))
			for open: bool in [false, true, false]:
				way.draw_state(open, true)
				check(way.shown == WayObject.LEAF and way.get_node_or_null(WayObject.FRAME_NODE) == frame, "the filling stands still as the leaves swing")
		way.free()
	check(drawn == 1, "one drawer hangs one filling: %d" % drawn)

func check_ground() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {"cell": Vector3i(0, 0, 0), "exits": {"north": "2"}}, "2": {"cell": Vector3i(0, 1, 0), "exits": {"south": "1"}},
		"3": {"cell": Vector3i(0, -1, 0)}, "4": {"cell": Vector3i(1, -1, 0)}, "5": {"cell": Vector3i(-1, -1, 0)}, "6": {"cell": Vector3i(0, -2, 0)},
		"7": {"cell": Vector3i(0, -1, 1)}})
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {EDGE: gate_row()}
	map.set_meta(WayRecords.HELD, file)
	for probe: Array in [["1", Vector2(0.0, 0.0), false], ["1", Vector2(2.9, 7.0), false], ["1", Vector2(-2.9, -7.0), false], ["1", Vector2(6.0, 0.0), true],
			["1", Vector2(-6.0, 7.0), true], ["2", Vector2(6.0, 7.0), true], ["2", Vector2(6.0, 5.0), false], ["2", Vector2(0.0, 7.0), false], ["3", Vector2(6.0, -3.0), true],
			["3", Vector2(-6.0, -3.0), true], ["3", Vector2(6.0, 0.0), false], ["3", Vector2(0.0, -7.0), false], ["4", Vector2(-6.0, -3.0), true], ["4", Vector2(-4.0, -3.0), false],
			["5", Vector2(6.0, -3.0), true], ["5", Vector2(4.0, -3.0), false]]:
		var id: String = probe[0]
		var at: Vector2 = probe[1]
		var kept: Array[Rect2] = KeptClear.tower_legs(map, id)
		var held: bool = kept.any(func(rect: Rect2) -> bool: return rect.has_point(at))
		check(held == bool(probe[2]), "room %s at %s: %s, kept %s" % [id, at, "in a leg" if bool(probe[2]) else "free ground", kept])
	for id: String in ["6", "7"]:
		check(KeptClear.tower_legs(map, id).is_empty(), "room %s, past the tower or over it, keeps its ground" % id)

func check_fade() -> void:
	var tile := Node3D.new()
	var holder := Node3D.new()
	var kit := SideKitDraw.new()
	var facts: Dictionary = {"path": TOWER_FILE}
	var rows := PackedFloat32Array([1.0, 0.0, 0.0, BODY_AT.x, 0.0, 1.0, 0.0, BODY_AT.y, 0.0, 0.0, 1.0, BODY_AT.z])
	var layer := MultiMeshInstance3D.new()
	layer.multimesh = MultiMesh.new()
	layer.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	layer.multimesh.mesh = kit.mesh_of(TOWER, facts)
	layer.multimesh.instance_count = 1
	layer.multimesh.buffer = rows
	var stone := StandardMaterial3D.new()
	layer.material_override = stone
	layer.set_meta(OPAQUE, stone)
	layer.set_meta(FADES, SideKitDraw.FADE_OVER["tharbad/gate-tower"])
	BatchPoses.keep_rows(layer, rows, 12)
	holder.add_child(layer)
	var form: Dictionary = SideKitDraw.OPEN_FORMS["tharbad/gate-tower"]
	var made: Vector2i = kit.add_open_form(holder, layer, TOWER, facts, form, [null, null, null, null, rows, 1.0, Rect2(BODY_AT.x - 16.0, BODY_AT.z - 12.0, 32.0, 24.0)])
	check(made == Vector2i(form.size(), form.size()), "every part of the open tower hangs beside it: %s" % made)
	tile.add_child(holder)
	root.add_child(tile)
	var camera := Camera3D.new()
	root.add_child(camera)
	await process_frame
	var built: Dictionary = {Vector2i.ZERO: tile}
	var under: Array = [[Vector3(0.0, 0.0, 8.0), Vector3.INF, [], "in the room behind the gate"], [Vector3(0.0, 0.0, -8.0), Vector3.INF, [], "before the gate, in its passage"],
			[Vector3.ZERO, Vector3(30.0, 8.0, 0.0), ["right"], "the camera to the right"], [Vector3.ZERO, Vector3(-30.0, 8.0, 0.0), ["left"], "the camera to the left"],
			[Vector3(0.0, 0.0, 8.0), Vector3(0.0, 30.0, 20.0), ["front"], "the front arch before the camera"],
			[Vector3(0.0, 0.0, -8.0), Vector3(0.0, 30.0, -20.0), ["back"], "the back arch before the camera"], [Vector3.ZERO, Vector3(0.0, 60.0, 10.0), [], "looked down on"]]
	var outside: Array = [[Vector3(14.0, 0.0, 11.0), Vector3.INF, false, "at the empty corner beside the body"],
			[Vector3(14.0, 0.0, 0.0), Vector3.INF, true, "in a stub"], [Vector3(0.0, 0.0, 24.0), Vector3.INF, false, "a room away"],
			[Vector3(0.0, 0.0, -20.0), Vector3(0.0, 11.0, 24.0), true, "outside, the tower before the camera"],
			[Vector3(0.0, 0.0, 20.0), Vector3(0.0, 11.0, 44.0), false, "inside, the tower behind"], [Vector3(0.0, 0.0, 24.0), Vector3(0.0, 5.0, 4.0), true, "the camera in the tower"],
			[Vector3(13.0, 0.0, -12.0), Vector3(13.0, 30.0, 12.0), false, "the sight line in the air over a stub"]]
	for probe: Array in under:
		look_at_tower(built, camera, probe[0], probe[1])
		check(layer.multimesh.visible_instance_count == 0, "the lid is off: %s" % probe[3])
		for piece: MultiMeshInstance3D in holder.get_children().slice(1):
			var part: String = str(piece.name).trim_prefix("Open_")
			check(piece.multimesh.visible_instance_count == -1, "the %s stays drawn: %s" % [part, probe[3]])
			var worn := piece.material_override as ShaderMaterial
			if (probe[2] as Array).has(part):
				check(piece.has_meta(PieceSurfaces.LOW_WALL) and worn != null and worn.shader == Palette.CUT_SHADER and not wears_lens(worn),
					"the %s in the way is cut low, solid: %s" % [part, probe[3]])
			else:
				check(piece.material_override == stone and not piece.has_meta(PieceSurfaces.LOW_WALL), "the %s is whole: %s" % [part, probe[3]])
	for probe: Array in outside:
		look_at_tower(built, camera, probe[0], probe[1])
		check(layer.multimesh.visible_instance_count == -1, "the whole tower stands: %s" % probe[3])
		check((layer.material_override != stone) == bool(probe[2]), "the tower is %s: %s" % ["see-through" if bool(probe[2]) else "solid", probe[3]])
		for piece: MultiMeshInstance3D in holder.get_children().slice(1):
			check(piece.multimesh.visible_instance_count == 0, "no part is drawn over the whole tower: %s" % probe[3])
	tile.free()
	camera.free()

func look_at_tower(built: Dictionary, camera: Camera3D, where: Vector3, eye: Vector3) -> void:
	if eye.is_finite():
		camera.global_position = BODY_AT + eye
	SideKitDraw.fade_over(built, BODY_AT + where, camera if eye.is_finite() else null)
