# tier: fast
extends "res://tests/test_support.gd"


func run() -> void:
	check_kinds()
	check_repeated_demand()
	check_shared_appearances()
	check_warnings()
	check_signs_shared()
	check_named_models()
	check_glows()
	check_tints()
	check_models_arriving()
	check_incremental_workers()
	PropPrefabs.choose(false)
	end_test(0)

class PreloadProbe:
	extends PropsAhead

	var queued: Array[String] = []

	func _queue_look(spec: Dictionary, look: String) -> int:
		queued.append(look)
		return super._queue_look(spec, look)

	func order() -> Array:
		return [_to_make, _to_model, _houses.keys()]

func check_shared_appearances() -> void:
	var spec: Dictionary[String, Variant] = {
		"pieces": [{"procedural": "body", "model": "plain"}],
		"appearances": {
			"bare": {"pieces": []},
			"full": {"add": [{"procedural": "hat"}]},
			"tinted": {"model": "blue"},
		},
	}
	var ahead := PreloadProbe.new()
	for look: String in ["full", "bare", "full", "tinted", "", "bare"]:
		ahead.want("figure", spec, [look])
	check_eq(ahead.queued, ["full", "bare", "tinted", ""], "each look expands once, requested first, including an empty result and a later default")
	check_eq(ahead.instances, 6, "each request counts only its own procedural pieces")
	ahead.want("other", spec, ["bare"])
	check_eq(ahead.queued.slice(4), ["bare", "full", "tinted"], "another kind resolves the same names separately")
	check_eq(ahead.wanted(), 4, "shared procedural prefabs are queued once across kinds")

func check_repeated_demand() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room({"room_id": "1", "server_id": "", "name": "Room", "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["FIELD"]}, "exits": {}})
	var names: Array[String] = ["cauldron:fire@west", "house:shire", "cauldron:fire@east", "cauldron:orcish", "cauldron", "house:shire"]
	var overlay := MapOverlay.new()
	overlay.look_rule = func(_overlay: MapOverlay, _map: MapCatalogue, _id: String) -> Dictionary: return {"props": names}
	var ahead := PreloadProbe.new()
	ahead.plan(catalogue, overlay)
	ahead.collect_some(-1)
	var direct := PreloadProbe.new()
	for name: String in names:
		var kind: String = PropNames.kind_of(name)
		var appearances: Array[String] = [PropNames.appearance_of(name)]
		direct.want(kind, PropNames.kind_row(kind), appearances)
	direct.gather()
	check_eq(ahead.order(), direct.order(), "repeated demand preserves prefab, substitution, model and house order")
	check_eq(ahead.instances, direct.instances, "each repeated appearance still counts its own procedural pieces")

func check_kinds() -> void:
	var kinds: Dictionary = PropNames.kind_rows()
	var tried: int = 0
	var whole: int = 0
	for name: String in kinds:
		var spec: Dictionary = kinds[name]
		var looks: Array[String] = [""]
		for look: String in TypedRead.dict_of(spec.get("appearances", {})):
			looks.append(look)
		for look: String in looks:
			for kind: String in PropsAhead.procedural_of(spec, look):
				tried += 1
				whole += int(check_kind(kind, look))
	check(tried > 20, "the kind table names made-in-code props: %d" % tried)
	check(whole * 2 > tried, "most made-in-code props are whole prefabs, laid without building: %d of %d" % [whole, tried])

func check_kind(kind: String, look: String) -> bool:
	PropPrefabs.choose(false)
	var plain: RoomObjectView = built(kind, look, 3)
	PropPrefabs.choose(true)
	var held: PropPrefabs = PropPrefabs.held()
	var first: RoomObjectView = built(kind, look, 3)
	var laid: int = held.laid
	var second: RoomObjectView = built(kind, look, 3)
	var label: String = "%s:%s" % [kind, look]
	check(drawn(first).size() <= drawn(plain).size(), "%s is drawn with no more nodes from its prefab: %d, %d built" % [label, drawn(first).size(), drawn(plain).size()])
	check(triangles(first) == triangles(plain), "%s keeps every triangle: %d of %d" % [label, triangles(first), triangles(plain)])
	check(within(extent(first), extent(plain)), "%s stays within its pieces' bounds: %s, %s" % [label, extent(first), extent(plain)])
	check(looks(first) == looks(plain), "%s keeps its looks: %s, %s" % [label, looks(first), looks(plain)])
	check(first.get_meta_list() == plain.get_meta_list() and first.transform.is_equal_approx(plain.transform), "%s keeps its marks and place" % label)
	var shared: bool = shares(first, second)
	var whole: bool = held.laid > laid
	check(not whole or shared, "%s laid from its prefab shares its meshes" % label)
	for view: Node in [plain, first, second]:
		view.free()
	return whole

func built(kind: String, look: String, variety: int) -> RoomObjectView:
	var view := RoomObjectView.new()
	view.variety = variety
	PropPrefabs.build(view, kind, look)
	return view

func check_warnings() -> void:
	PropPrefabs.choose(true)
	var held: PropPrefabs = PropPrefabs.held()
	var made: int = held.size()
	var signs: Array[Node3D] = []
	for i: int in range(6):
		signs.append(RoomExits.warning(SignKit.DAMAGE, i))
	check(held.size() == made + 1, "six warnings of a kind are one prefab: %d" % (held.size() - made))
	check(shares(signs[0].get_child(0), signs[5].get_child(0)), "and share its meshes")
	check(not signs[0].get_child(0).transform.is_equal_approx(signs[5].get_child(0).transform), "each still leans its own way")
	for sign: Node3D in signs:
		sign.free()
	for kind: String in SignKit.WARNINGS:
		PropPrefabs.choose(false)
		var plain := RoomExits.warning(kind, kind.hash())
		PropPrefabs.choose(true)
		var prepared := RoomExits.warning(kind, kind.hash())
		check(triangles(plain) > 0 and triangles(prepared) == triangles(plain), "%s preserves warning geometry" % kind)
		check(within(extent(prepared), extent(plain)), "%s keeps warning bounds" % kind)
		check(looks(prepared) == looks(plain), "%s keeps warning materials" % kind)
		check(prepared.get_child(0).transform.is_equal_approx(plain.get_child(0).transform), "%s keeps warning placement" % kind)
		plain.free()
		prepared.free()

func trade_sign(emblem: String) -> Node3D:
	var group := Node3D.new()
	MapProps.place(group, TypedRead.dict_of(PropNames.kind_row("sign_trade")), emblem, {"position": Vector3.ZERO, "yaw": 0.0}, null)
	return group

func check_signs_shared() -> void:
	PropPrefabs.choose(true)
	var held: PropPrefabs = PropPrefabs.held()
	var makers: Dictionary[String, Callable] = {}
	for kind: String in SignKit.WARNINGS:
		makers["warning " + kind] = RoomExits.warning.bind(kind, kind.hash())
	for emblem: String in SignKit.EMBLEMS:
		makers["trade sign " + emblem] = trade_sign.bind(emblem)
	for label: String in makers:
		var first: Node3D = makers[label].call()
		var laid: int = held.laid
		var second: Node3D = makers[label].call()
		check(held.laid == laid + 1 and shares(first, second), "a second %s is laid from the first, not built" % label)
		first.free()
		second.free()
	var ahead := PropsAhead.new()
	var catalogue := MapCatalogue.new()
	catalogue.index_room({"room_id": "1", "server_id": "", "name": "Room", "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["FIELD"]}, "exits": {}})
	held = PropPrefabs.new()
	held.enabled = 1
	MaterialLibrary.hold(PropPrefabs.HELD, held)
	var overlay := MapOverlay.new()
	overlay.looks = func(_room: String) -> Dictionary: return {}
	ahead.plan(catalogue, overlay)
	ahead.prepare_some(-1)
	var late: int = held.made_late
	for kind: String in SignKit.WARNINGS:
		for seed: int in range(20):
			RoomExits.warning(kind, seed).free()
	check(held.made_late == late, "every warning is made ahead, none in play: %d late" % (held.made_late - late))
	var bare := RoomObjectView.new()
	PropPrefabs.build(bare, "crystals", "")
	var given := RoomObjectView.new()
	given.model = BoxMesh.new()
	PropPrefabs.build(given, "crystals", "")
	check(drawn(bare).is_empty() and not drawn(given).is_empty(), "a prop made without its model does not stand for one with it")
	bare.free()
	given.free()

func prop_of(spec: Dictionary, look: String) -> Node3D:
	var group := Node3D.new()
	MapProps.place(group, spec, look, {"position": Vector3.ZERO, "yaw": 0.0}, null)
	return group

func piece_model(spec: Dictionary) -> String:
	for piece: Dictionary in TypedRead.arr_of(spec.get("pieces", [])):
		if piece.has("procedural") and piece.has("model"):
			return str(piece["model"])
	return ""

func check_named_models() -> void:
	if not NatureKit.available():
		return
	var kinds: Dictionary = PropNames.kind_rows()
	var names: Array[String] = []
	var own_models: int = 0
	for kind: String in kinds:
		var spec: Dictionary = kinds[kind]
		if piece_model(spec).is_empty():
			continue
		names.append(kind)
		var appearances: Dictionary = TypedRead.dict_of(spec.get("appearances", {}))
		for look: String in appearances:
			names.append("%s:%s" % [kind, look])
			own_models += int(TypedRead.dict_of(appearances[look]).has("model"))
	check(names.size() > own_models and own_models > 0, "some props name a model, and some of their looks one of their own: %d, %d" % [names.size(), own_models])
	var held := PropPrefabs.new()
	held.enabled = 1
	MaterialLibrary.hold(PropPrefabs.HELD, held)
	var catalogue := MapCatalogue.new()
	catalogue.index_room({"room_id": "1", "server_id": "", "name": "Room", "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["FIELD"]}, "exits": {}})
	var overlay := MapOverlay.new()
	overlay.look_rule = func(_overlay: MapOverlay, _map: MapCatalogue, _id: String) -> Dictionary:
		return {"props": names}
	var ahead := PropsAhead.new()
	ahead.plan(catalogue, overlay)
	check(ahead.prepare_some(-1), "the props with a named model are prepared")
	for name: String in names:
		var spec: Dictionary = kinds[PropNames.kind_of(name)]
		var look: String = PropNames.appearance_of(name)
		var late: int = held.made_late
		PropPrefabs.choose(true)
		var prepared: Node3D = prop_of(spec, look)
		check(held.made_late == late, "%s with its model is made ahead, not in play" % name)
		PropPrefabs.choose(false)
		var plain: Node3D = prop_of(spec, look)
		check(triangles(plain) > 0 and triangles(prepared) == triangles(plain), "%s made ahead has its own model's triangles: %d, %d built" % [name, triangles(prepared), triangles(plain)])
		check(same_box(point_box(prepared), point_box(plain)), "%s made ahead has its own model's shape: %s, %s built" % [name, point_box(prepared), point_box(plain)])
		prepared.free()
		plain.free()

func point_box(view: Node3D) -> AABB:
	var whole := AABB()
	var first: bool = true
	for piece: MeshInstance3D in drawn(view):
		if piece.mesh == null:
			continue
		var place: Transform3D = NatureMeshes.relative_transform(piece, view)
		for surface: int in piece.mesh.get_surface_count():
			var points: PackedVector3Array = place * (GpuReadback.arrays(piece.mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			for point: Vector3 in points:
				whole = AABB(point, Vector3.ZERO) if first else whole.expand(point)
				first = false
	return whole

func same_box(a: AABB, b: AABB) -> bool:
	return a.position.distance_to(b.position) < 0.01 and a.end.distance_to(b.end) < 0.01

class MaterialErrors extends Logger:
	var count: int = 0

	func _log_error(_function: String, _file: String, _line: int, code: String, _rationale: String, _editor_notify: bool,
			_error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		count += int(code.contains("material"))

func check_tints() -> void:
	var model := BoxMesh.new()
	model.material = StandardMaterial3D.new()
	var errors := MaterialErrors.new()
	OS.add_logger(errors)
	var worn: Array[int] = []
	for look: String in ["copper", "copper", "gold"]:
		var view := RoomObjectView.new()
		view.model = model
		PropPrefabs.build(view, "crystals", look)
		worn.append(drawn(view)[0].get_surface_override_material(0).get_instance_id())
		view.free()
	OS.remove_logger(errors)
	check(worn[0] == worn[1] and worn[1] != worn[2], "props of a tint share one tinted material")
	var kept := instance_from_id(worn[0]) as StandardMaterial3D
	check(kept != null and kept.albedo_color.is_equal_approx(ObjectVariety.ORE_TONES["copper"]), "which outlives them and has the tint")
	check(errors.count == 0, "a tinted prop never drawn goes without an error: %d" % errors.count)

func check_models_arriving() -> void:
	PropPrefabs.choose(true)
	var waiting := BoxMesh.new()
	waiting.set_meta(KitLoad.STAND_IN, "res://assets/props/waiting.glb")
	var real := SphereMesh.new()
	for kind: String in ["cobweb", "cocoon"]:
		var early := RoomObjectView.new()
		early.model = waiting
		PropPrefabs.build(early, kind, "arriving")
		for turn: int in 2:
			var late := RoomObjectView.new()
			late.model = real
			PropPrefabs.build(late, kind, "arriving")
			check(triangles(late) > triangles(early), "a %s built before its model arrived leaves the one built after it drawn (%d triangles)" % [kind, triangles(late)])
			late.free()
		early.free()

func check_glows() -> void:
	var fires: Array[FireView] = [FireView.new(), FireView.new()]
	var orbs: Array[Node3D] = [Node3D.new(), Node3D.new()]
	for i: int in 2:
		fires[i].add_glow(0.8, 0.3, 1.0)
		PropLights.add_glow_orb(orbs[i], Vector3.ZERO, 0.11, Color.ORANGE, true, 1.0)
	check((fires[0].get_child(0) as MeshInstance3D).mesh == (fires[1].get_child(0) as MeshInstance3D).mesh, "two fires' glows of a size share one mesh")
	check((orbs[0].get_child(0) as MeshInstance3D).mesh == (orbs[1].get_child(0) as MeshInstance3D).mesh, "two lamps' glows of a size share one mesh")
	for node: Node in fires + orbs:
		node.free()

func check_incremental_workers() -> void:
	var held := PropPrefabs.new()
	held.enabled = 1
	MaterialLibrary.hold(PropPrefabs.HELD, held)
	var catalogue := MapCatalogue.new()
	catalogue.index_room({"room_id": "1", "server_id": "", "name": "Room", "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["FIELD"]}, "exits": {}})
	var overlay := MapOverlay.new()
	overlay.look_rule = func(_overlay: MapOverlay, _map: MapCatalogue, _id: String) -> Dictionary:
		return {"props": ["cauldron:fire", "anvil"]}
	var ahead := PropsAhead.new()
	ahead.plan(catalogue, overlay)
	var deadline: int = Time.get_ticks_msec() + 5000
	var steps: int = 0
	var done: bool = false
	while not done and Time.get_ticks_msec() < deadline:
		done = ahead.prepare_some(Time.get_ticks_usec())
		steps += 1
		if not done:
			OS.delay_msec(1)
	ahead.end_workers()
	check(done and not ahead.planning() and held.size() > 0 and held.tops_made > 0 and held.tops_late == 0,
		"incremental prepare_some completes with workers and sets tops (%d steps, %d prefabs, %d tops)" % [steps, held.size(), held.tops_made])

func drawn(view: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for piece: Node in view.find_children("*", "MeshInstance3D", true, false):
		found.append(piece as MeshInstance3D)
	return found

func triangles(view: Node) -> int:
	var count: int = 0
	for piece: MeshInstance3D in drawn(view):
		if piece.mesh == null:
			continue
		for surface: int in piece.mesh.get_surface_count():
			var arrays: Array = GpuReadback.arrays(piece.mesh, surface)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			count += (indices.size() if not indices.is_empty() else points.size()) / 3
	return count

func extent(view: Node3D) -> AABB:
	var whole := AABB()
	var first: bool = true
	for piece: MeshInstance3D in drawn(view):
		if piece.mesh == null:
			continue
		var place: AABB = NatureMeshes.relative_transform(piece, view) * piece.get_aabb()
		whole = place if first else whole.merge(place)
		first = false
	return whole.grow(0.0)

func looks(view: Node) -> Array[int]:
	var found: Array[int] = []
	for piece: MeshInstance3D in drawn(view):
		if piece.mesh == null:
			continue
		for surface: int in piece.mesh.get_surface_count():
			var look: Material = piece.material_override if piece.material_override != null else piece.mesh.surface_get_material(surface)
			var id: int = look.get_instance_id() if look != null else 0
			if not id in found:
				found.append(id)
	found.sort()
	return found

func within(inner: AABB, outer: AABB) -> bool:
	return outer.grow(0.001).encloses(inner) and inner.size.y >= outer.size.y * 0.5

func shares(a: Node, b: Node) -> bool:
	var ours: Array[MeshInstance3D] = drawn(a)
	var theirs: Array[MeshInstance3D] = drawn(b)
	if ours.size() != theirs.size():
		return false
	for i: int in ours.size():
		if ours[i].mesh != theirs[i].mesh:
			return false
	return true
