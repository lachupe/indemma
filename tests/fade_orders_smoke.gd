# tier: fast
extends "res://tests/test_support.gd"

const CUT: float = 2.0
const STEPS: Array[String] = ["cut", "deck", "side", "way", "open"]

var failed: bool = false
var holder: Node3D
var pieces: Array[GeometryInstance3D] = []
var start: Array[Array] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	build()
	var orders: Array[Array] = []
	orders_of(STEPS, [], orders)
	check(orders.size() == 120, "Every order of the five requests is tried (%d)" % orders.size())
	any_order(orders)
	single_requests()
	dressed_anew()
	meshed_anew()
	lids()
	holder.free()
	print("fade_orders_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func palette(red: float) -> ShaderMaterial:
	return Palette.shade(null, Color(red, 0.4, 0.3), 1.0, 0.0, Palette.DETAIL_NONE)

func plain(red: float) -> StandardMaterial3D:
	return MaterialLibrary.standard(Color(red, 0.5, 0.4), Chamber.PLAIN_ROUGHNESS)

func shaped(materials: Array[Material]) -> ArrayMesh:
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 9.0, 1.0)
	var mesh := ArrayMesh.new()
	for material: Material in materials:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh

func single(said: String, materials: Array[Material], over: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = said
	piece.mesh = shaped(materials)
	piece.material_override = over
	holder.add_child(piece)
	pieces.append(piece)
	return piece

func batch(said: String, materials: Array[Material]) -> void:
	var row := MultiMesh.new()
	row.transform_format = MultiMesh.TRANSFORM_3D
	row.mesh = shaped(materials)
	row.instance_count = 1
	row.set_instance_transform(0, Transform3D.IDENTITY)
	var piece := MultiMeshInstance3D.new()
	piece.name = said
	piece.multimesh = row
	holder.add_child(piece)
	pieces.append(piece)

func build() -> void:
	holder = Node3D.new()
	holder.set_meta("shell_box", AABB(Vector3.ZERO, Vector3.ONE))
	root.add_child(holder)
	single("PaletteWall", [plain(0.1)], palette(0.2))
	single("PlainWall", [plain(0.1)], plain(0.3))
	single("HouseWall", [plain(0.1)], MaterialLibrary.shaded(Palette.HOUSE_WALL))
	single("LensedHouseWall", [plain(0.1)], Palette.lensed(MaterialLibrary.shaded(Palette.HOUSE_WALL)))
	single("ReliefWall", [plain(0.1)], MaterialLibrary.shaded(HouseScans.RELIEF_SHADER))
	single("TowerBody", [palette(0.4), plain(0.5)], null)
	var dressed: MeshInstance3D = single("DressedBody", [plain(0.6), plain(0.7)], null)
	dressed.set_surface_override_material(1, palette(0.8))
	DrawReach.none(dressed)
	single("Stair", [palette(0.9), palette(0.25)], null).add_to_group(PieceSurfaces.STAIR_MODELS)
	single("Deck", [plain(0.1)], MaterialLibrary.shaded(Palette.TURF_SHADER))
	batch("Row", [palette(0.35)])
	batch("Planting", [palette(0.45), palette(0.55)])
	for piece: GeometryInstance3D in pieces:
		start.append(picture(piece))

func orders_of(left: Array[String], taken: Array[String], found: Array[Array]) -> void:
	if left.is_empty():
		found.append(taken)
	for step: String in left:
		var rest: Array[String] = left.duplicate()
		rest.erase(step)
		var next: Array[String] = taken.duplicate()
		next.append(step)
		orders_of(rest, next, found)

func ask(step: String, on: bool) -> void:
	match step:
		"cut":
			WallFade.apply_storey_cut(holder, CUT if on else WallFade.STOREY_UNCUT)
		"deck":
			WallFade.fade_all(holder, on)
		"open":
			WindowRoofs.open_shell(holder, on, 0.0)
		"side":
			for piece: GeometryInstance3D in pieces:
				PieceSurfaces.ask_side(piece, get_instance_id(), 0, on)
		_:
			for piece: GeometryInstance3D in pieces:
				PieceSurfaces.fade(piece, PieceSurfaces.IN_WAY, on)

func picture(piece: GeometryInstance3D) -> Array:
	var worn: Array = [piece.material_override, int(piece.cast_shadow), piece.visible]
	var mesh := piece as MeshInstance3D
	if mesh != null:
		for surface: int in range(mesh.get_surface_override_material_count()):
			worn.append(mesh.get_surface_override_material(surface))
	return worn

func note(active: Dictionary[String, bool], seen: Dictionary[String, Array], faults: Dictionary[String, bool]) -> void:
	var names: Array[String] = []
	names.assign(active.keys())
	names.sort()
	for k: int in range(pieces.size()):
		var key: String = "%s under %s" % [pieces[k].name, names]
		var worn: Array = picture(pieces[k])
		if not seen.has(key):
			seen[key] = worn
		elif seen[key] != worn:
			faults[key] = true

func any_order(orders: Array[Array]) -> void:
	var seen: Dictionary[String, Array] = {}
	var faults: Dictionary[String, bool] = {}
	var active: Dictionary[String, bool] = {}
	note(active, seen, faults)
	for order: Array in orders:
		var backwards: Array = order.duplicate()
		backwards.reverse()
		for leaving: Array in [order, backwards]:
			for step: String in order:
				ask(step, true)
				active[step] = true
				note(active, seen, faults)
			for step: String in leaving:
				ask(step, false)
				active.erase(step)
				note(active, seen, faults)
	check(faults.is_empty(), "Whatever the order, the same requests give the same picture: %s" % [faults.keys()])
	as_built("After every order")

func as_built(said: String) -> void:
	for k: int in range(pieces.size()):
		check(picture(pieces[k]) == start[k], "%s, %s has its own materials and shadow" % [said, pieces[k].name])
		check(not pieces[k].has_meta(PieceSurfaces.HELD), "%s, nothing is kept on %s" % [said, pieces[k].name])

func single_requests() -> void:
	for step: String in STEPS:
		ask(step, true)
		for k: int in range(pieces.size()):
			var piece: GeometryInstance3D = pieces[k]
			if piece is MultiMeshInstance3D and step in ["cut", "open"]:
				continue
			var lensed_wall: bool = piece.name == "LensedHouseWall"
			var kept: bool = step in ["side", "way"] and lensed_wall
			if step == "deck" and lensed_wall:
				var now: Array = picture(piece)
				check([now[0], now[2], now[3]] == [start[k][0], start[k][2], start[k][3]], "A house wall wearing the lens over the figure keeps its look")
			else:
				check((picture(piece) == start[k]) == kept, "Asked for %s, %s shows it" % [step, piece.name])
			if step == "deck":
				check(piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s over the figure casts no shadow" % piece.name)
		if step == "deck":
			check(piece_named("Row").visible and wears_lens(piece_named("Row").material_override), "A batch of one look over the figure takes the lens")
			check(piece_named("Planting").material_override == null and not piece_named("Planting").visible,
				"A batch of two looks over the figure is put away, not painted with its first")
		if step == "cut":
			var worn := piece_named("LensedHouseWall").material_override as ShaderMaterial
			check(worn.shader == Palette.HOUSE_WALL_CUT and wears_lens(worn), "A house wall wearing the lens keeps it under a cut")
		ask(step, false)
		as_built("After %s alone" % step)

func piece_named(said: String) -> GeometryInstance3D:
	for piece: GeometryInstance3D in pieces:
		if piece.name == said:
			return piece
	return null

func dressed_anew() -> void:
	var anew: ShaderMaterial = palette(0.65)
	for step: String in STEPS:
		var wall: MeshInstance3D = single("Redressed", [plain(0.1)], palette(0.2))
		var other: MeshInstance3D = single("Other", [plain(0.1)], anew)
		var house: MeshInstance3D = single("Aged", [plain(0.1)], MaterialLibrary.shaded(HouseScans.RELIEF_SHADER))
		var shaded: MeshInstance3D = single("AgedFirst", [plain(0.1)], MaterialLibrary.shaded(HouseScans.RELIEF_SHADER))
		PieceSurfaces.dress(shaded, {&"house_age": 0.5})
		var aged: Material = shaded.material_override
		ask(step, true)
		wall.material_override = anew
		ask(step, true)
		check(wall.material_override == other.material_override, "Given another material under %s, a wall shows the request on it" % step)
		PieceSurfaces.dress(house, {&"house_age": 0.5})
		check(house.material_override == shaded.material_override, "Dressed under %s, a wall looks as one dressed before" % step)
		ask(step, false)
		check(wall.material_override == anew, "Without %s it wears the new material" % step)
		check(aged != null and house.material_override == aged and shaded.material_override == aged, "Without %s the dress stays" % step)
		for piece: MeshInstance3D in [wall, other, house, shaded]:
			pieces.erase(piece)
			piece.free()

func meshed_anew() -> void:
	for step: String in STEPS:
		var body: MeshInstance3D = single("Remeshed", [palette(0.2), plain(0.3)], null)
		var other: MeshInstance3D = single("OtherBody", [plain(0.75), palette(0.85)], null)
		ask(step, true)
		body.mesh = other.mesh
		ask(step, true)
		check(picture(body) == picture(other), "Given another mesh under %s, a body shows the request on it" % step)
		ask(step, false)
		check(body.material_override == null and body.get_surface_override_material(0) == null and body.get_surface_override_material(1) == null,
			"Without %s nothing of the old mesh is kept" % step)
		for piece: MeshInstance3D in [body, other]:
			pieces.erase(piece)
			piece.free()

func lids() -> void:
	for own: Material in [palette(0.2), plain(0.3), MaterialLibrary.shaded(HouseScans.RELIEF_SHADER)]:
		var seen: Dictionary[String, Material] = {}
		for order: int in range(4):
			var space := Node3D.new()
			root.add_child(space)
			var lid := MapRoof.new()
			space.add_child(lid)
			lid.add_mesh(shaped([plain(0.1)]), own, "Lid")
			var piece: MeshInstance3D = lid.pieces[0]
			for turn: int in range(2):
				ask_lid(space, lid, (order + turn) % 2 == 0, true)
				same_lid(seen, "%s %s" % [lid.faded, piece.has_meta(PieceSurfaces.CUT_AT)], piece)
			for turn: int in range(2):
				ask_lid(space, lid, ((order >> 1) + turn) % 2 == 0, false)
				same_lid(seen, "%s %s" % [lid.faded, piece.has_meta(PieceSurfaces.CUT_AT)], piece)
			check(piece.material_override == own, "A lid cut and faded in any order is as built after")
			space.free()

func ask_lid(space: Node3D, lid: MapRoof, by_cut: bool, on: bool) -> void:
	if by_cut:
		WallFade.apply_storey_cut(space, CUT if on else WallFade.STOREY_UNCUT)
	else:
		lid.set_faded(on)

func same_lid(seen: Dictionary[String, Material], key: String, piece: MeshInstance3D) -> void:
	if not seen.has(key):
		seen[key] = piece.material_override
	check(seen[key] == piece.material_override, "A lid shows the same whatever came first (faded, cut: %s)" % key)
