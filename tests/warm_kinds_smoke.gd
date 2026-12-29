# tier: map
extends "res://tests/test_support.gd"

const Census = preload("res://tools/warm_kinds_census.gd")
var fixture: String = ""

var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	fixture = test_path("warm_kinds_fixture")
	var baked: String = BakeFolder.folder().path_join(SidePieces.FILE)
	check(FileAccess.file_exists(baked), "the side pieces whose kinds the side kits answer are baked: %s" % baked)
	var census := Census.new()
	var text: String = census.held_set(root, Census.shipped_of(Census.WALK), Census.walks_shipped())
	print("warm_kinds_smoke: parts %s" % census.timing_summary())
	var shipped: String = FileAccess.get_file_as_string(ShaderWarmup.SHIPPED)
	if shipped != text:
		report_diff(shipped, text)
	check(shipped == text,
		"data/render/warm_kinds.json is what the figures, catalogues and owners give (%s): else run tools/warm_kinds.sh and commit it" % census.counts())
	check(census.dropped.is_empty(), "every held kind can be made: %s" % ", ".join(census.dropped))
	check(census.needs_dropped.is_empty(), "every need names a shader: %s" % ", ".join(census.needs_dropped))
	check(not census.owners.is_empty(), "the owners that draw outside the figures and catalogues are asked (%s)" % Census.ASK)
	check(census.unread.is_empty(), "every owner's %s entry is a piece, or a material on what was found: %s" % [Census.ASK, ", ".join(census.unread)])
	var alone: PackedStringArray = census.walk_only()
	check(alone.is_empty(), "every layout held has an owner or a catalogue that draws it, and every material seen on no layout has an owner, none the walk alone (%s, ShaderWarmup.%s): %s" % [Census.ASK, "ON_WALKED", ", ".join(alone)])
	var table: Dictionary = ShaderWarmup.read_needs(ShaderWarmup.SHIPPED)
	var stale: PackedStringArray = []
	var owned: Dictionary = census.owned_needs()
	for id: String in owned:
		if table.get(id) != owned[id]:
			stale.append(id)
	check(stale.is_empty(), "the shipped file carries the needs each owner gives: %s" % ", ".join(stale))
	var unheld: PackedStringArray = census.shader_files_unheld()
	check(unheld.is_empty(), "every spatial shader file under %s is held on a format: an owner that draws it answers %s with its piece: %s"
		% [ShaderCatalogue.UNDER, Census.ASK, ", ".join(unheld)])
	var unwarmed: PackedStringArray = census.shader_files_unwarmed()
	check(unwarmed.is_empty(), "every shader file of another mode under %s has an owner whose %s says how it is warmed: %s"
		% [ShaderCatalogue.UNDER, Census.ASK, ", ".join(unwarmed)])
	fade_follows_every_source()
	gate_on_a_tree()
	walks_expire()
	walk_alone_named()
	second_layout_needs_its_owner()
	mouth_panel_declared()
	missing_layout_rejected()
	unseen_layouts_declared()
	expiry_keeps_owned()
	aged_material_needs_its_owner()
	unmapped_write_refused()
	bare_carries_nothing()
	looks_and_worn()
	print("warm_kinds_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)


func report_diff(shipped: String, generated: String) -> void:
	var old_set: Dictionary[String, bool] = {}
	for line: String in shipped.split("\n"):
		old_set[line] = true
	var new_set: Dictionary[String, bool] = {}
	for line: String in generated.split("\n"):
		new_set[line] = true
	var shown: int = 0
	for line: String in old_set:
		if not new_set.has(line) and shown < 10:
			print("warm_kinds_smoke: MISSING ", line.strip_edges())
			shown += 1
	shown = 0
	for line: String in new_set:
		if not old_set.has(line) and shown < 10:
			print("warm_kinds_smoke: EXTRA ", line.strip_edges())
			shown += 1


func fade_follows_every_source() -> void:
	var sources: Array[String] = Palette.fade_sources()
	sources.append(HouseScans.RELIEF_SHADER.resource_path)
	sources.append(Palette.WAY_SHADER.resource_path)
	var lens_twins: Dictionary[Shader, Shader] = {Palette.ROCK_SHADER: Palette.ROCK_LENS_SHADER, Palette.WAY_SHADER: Palette.WAY_LENS_SHADER}
	for path: String in sources:
		var material := ShaderMaterial.new()
		material.shader = load(path) as Shader
		var worn := Palette.lensed(material) as ShaderMaterial
		check(worn.shader == lens_twins.get(material.shader, material.shader),
			"the lens is a value of the shader itself, or its own lens twin: %s" % path)
	var cut_twins: Dictionary[Shader, Shader] = {Palette.HOUSE_WALL: Palette.HOUSE_WALL_CUT, HouseScans.RELIEF_SHADER: Palette.RELIEF_CUT}
	var declared: Dictionary[String, Array] = {}
	for kind: Dictionary in TypedRead.arr_of(TypedRead.dict_of(JsonFile.read("res://data/render/warm_kinds.json")).get("kinds", [])):
		var of: String = TypedRead.text(kind, "m")
		if not declared.has(of):
			declared[of] = []
		declared[of].append([kind.get("f"), kind.get("p"), kind.get("i")])
	for twins: Dictionary[Shader, Shader] in [lens_twins, cut_twins]:
		for base: Shader in twins:
			var held: Array = declared.get(twins[base].resource_path, [])
			for format: Array in declared.get(base.resource_path, []):
				check(format in held, "%s is held on every format of %s: %s" % [twins[base].resource_path, base.resource_path, format])


func walks_expire() -> void:
	var shader: String = ShaderCatalogue.spatial()[0]
	var stays: Dictionary = {"m": shader, "f": Mesh.ARRAY_FORMAT_VERTEX, "p": Mesh.PRIMITIVE_POINTS, "i": false}
	var leaves: Dictionary = {"m": shader, "f": Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_TEX_UV2, "p": Mesh.PRIMITIVE_POINTS, "i": false}
	var held: Array[Dictionary] = Census.walked_again([], [stays, leaves], 1)
	for walk: int in range(2, 2 + Census.UNSEEN_MOST):
		held = Census.walked_again(held, [stays], walk)
		var by_id: Dictionary[String, Dictionary] = {}
		for kind: Dictionary in held:
			by_id[ShaderWarmup.kind_id(kind)] = kind
		var unseen: int = walk - 1
		check(Census.unseen_too_long(by_id[ShaderWarmup.kind_id(leaves)], walk) == (unseen >= Census.UNSEEN_MOST)
			and not Census.unseen_too_long(by_id[ShaderWarmup.kind_id(stays)], walk) and int(by_id[ShaderWarmup.kind_id(stays)]["w"]) == walk,
			"a walk kind unseen in %d walks %s, one seen stays" % [unseen, "leaves" if unseen >= Census.UNSEEN_MOST else "stays"])
	var census := Census.new()
	census.take_walked(held, 1 + Census.UNSEEN_MOST)
	var text: String = census.document()
	check(census.expired.has(ShaderWarmup.kind_id(leaves)) and not census.found.has(ShaderWarmup.kind_id(leaves))
		and text.contains("\"walks\": %d," % (1 + Census.UNSEEN_MOST)), "the held set leaves it out and counts the walks")


func walk_alone_named() -> void:
	var census := Census.new()
	var triangles: int = Mesh.PRIMITIVE_TRIANGLES
	var rows: Array[Array] = [["walked", 1, Census.WALK], ["owned", 1, Census.CATALOGUE], ["owned", 0, Census.WALK],
		["seen", 0, Census.WALK], ["worn", 1, Census.FIGURE]]
	for row: Array in rows:
		var kind: Dictionary = {"m": row[0], "f": row[1], "p": triangles, "i": false, "s": row[2]}
		census.found[ShaderWarmup.kind_id(kind)] = kind
	var wanted := PackedStringArray([ShaderWarmup.kind_id({"m": "seen", "f": 0}), ShaderWarmup.kind_id({"m": "walked", "f": 1})])
	check(census.walk_only() == wanted, "a layout or a material only the walk holds is named: %s" % census.walk_only())
	check(census.material_only() == PackedStringArray(["owned", "seen"]), "material-only observations are told apart: %s" % census.material_only())


func second_layout_needs_its_owner() -> void:
	var shader: String = ShaderCatalogue.spatial()[0]
	var plain: int = Mesh.ARRAY_FORMAT_VERTEX
	var second: int = Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_TEX_UV
	for owner_gives_both: bool in [false, true]:
		var census := Census.new()
		census.root = root
		census.warm = ShaderWarmup.new()
		var probe: MeshInstance3D = owned_piece(shader, second)
		var walked: Dictionary = census.warm.kinds_of(probe)[0]
		probe.free()
		var id: String = ShaderWarmup.kind_id(walked)
		census.read_entry(get_script(), {"piece": owned_piece(shader, plain)})
		if owner_gives_both:
			census.read_entry(get_script(), {"piece": owned_piece(shader, second)})
		check(census.found.has(id) == owner_gives_both, "the second layout of a material is held only when its owner draws it (both: %s)" % owner_gives_both)
		census.take_walked([walked], 1)
		check(census.walk_only() == (PackedStringArray() if owner_gives_both else PackedStringArray([id])),
			"a walk cannot stand in for the owner of a second layout (both: %s): %s" % [owner_gives_both, census.walk_only()])
		census.warm.free()


func mouth_panel_declared() -> void:
	var census := Census.new()
	census.root = root
	census.warm = ShaderWarmup.new()
	for entry: Dictionary in MouthFrame.warm_drawn():
		census.read_entry(get_script(), entry)
	var icon: PortalIcon = mouth_icon()
	for faded: bool in [false, true, false]:
		icon.set_faded(faded)
		var missing: PackedStringArray = undeclared(census, icon)
		check(not icon.pieces.is_empty() and missing.is_empty(),
			"the mouth's dark panel is drawn in a kind MouthFrame declares (faded: %s): %s" % [faded, ", ".join(missing)])
	icon.free()
	census.warm.free()


func missing_layout_rejected() -> void:
	var census := Census.new()
	census.root = root
	census.warm = ShaderWarmup.new()
	var other := MeshInstance3D.new()
	other.mesh = ShaderWarmup.make_mesh(Mesh.ARRAY_FORMAT_VERTEX, Mesh.PRIMITIVE_TRIANGLES)
	other.material_override = OpeningDark.arch(1.0, 1.0)
	census.read_entry(get_script(), {"piece": other})
	var icon: PortalIcon = mouth_icon()
	check(undeclared(census, icon).size() == 1, "an owner of the same material on another layout does not declare the mouth's panel")
	var declared: Array[Dictionary] = MouthFrame.warm_drawn()
	census.read_entry(get_script(), declared[0])
	(declared[1]["piece"] as Node).free()
	check(undeclared(census, icon).is_empty(), "the solid panel's declaration covers the solid panel")
	icon.set_faded(true)
	check(undeclared(census, icon).size() == 2, "the solid panel's declaration covers neither the faded panel's colour nor its depth")
	check(census.walk_only().is_empty(), "no walk took part in the rejection")
	icon.free()
	census.warm.free()


func unseen_layouts_declared() -> void:
	var census := Census.new()
	census.root = root
	census.warm = ShaderWarmup.new()
	var owners: Array[Script] = [OpeningDark, FrameLand, WaterShaders, RoomTone, BarrierRocks, HouseInside, HouseScans, TreeDeck,
		MallornCity, Palette]
	for owner_script: Script in owners:
		for entry: Dictionary in owner_script.call(Census.ASK):
			census.read_entry(owner_script, entry)
	census.put_over()
	var sheet: ArrayMesh = FrameLand.mesh_of([PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK]),
		PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP]), PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])])
	var edge := PackedVector3Array([Vector3.UP, Vector3.UP + Vector3.RIGHT, Vector3.UP + Vector3.BACK])
	drawn_as_declared(census, OpeningDark.arch_fan(Vector3.ZERO, Vector3.BACK, 1.0, 2.0), OpeningDark.fan(), "an opening's fan")
	drawn_as_declared(census, QuadMesh.new(), OpeningDark.flat(), "an opening's floor")
	drawn_as_declared(census, sheet, MaterialLibrary.shaded(WaterShaders.SURFACE_PLAIN), "a frame's water")
	drawn_as_declared(census, sheet, MaterialLibrary.shaded(WaterShaders.SURFACE_SSR), "a frame's reflecting water")
	drawn_as_declared(census, BarrierRocks.mesh(1, true), BarrierRocks.material(), "a barrier's rock")
	drawn_as_declared(census, HouseInside.footing_mesh(edge), BarrierRocks.material(), "the footing under a house's floor")
	for kit: String in WallKits.kits():
		if not WallKits.stone_of(kit).is_empty():
			var wall: Mesh = CaveKit.mesh("wall", WallKits.base(kit), kit)
			drawn_as_declared(census, wall, RoomTone.kit_surface(wall, 0, Color.WHITE, 1.0), "a wall of the cut stone kit %s" % kit)
	for path: String in TreeDeck.models():
		var mesh: Mesh = TreeDeck.mesh_of(path)
		var worn: ShaderMaterial = HouseScans.piece_material(mesh)
		if worn != null:
			drawn_as_declared(census, mesh, worn, path)
	var city := MallornCity.new()
	root.add_child(city)
	var under := Node3D.new()
	city.add_child(under)
	var models: Array[CityBatches.Batch] = MallornCity.worn_models()
	check(not models.is_empty(), "the city stands models")
	for one: CityBatches.Batch in models:
		city.stand(one, under)
	check_eq(under.get_child_count(), models.size(), "every model of the city stands")
	for piece: Node in under.get_children():
		all_declared(census, piece as GeometryInstance3D, "the city's %s" % piece.name)
	city.free()
	census.warm.free()


func drawn_as_declared(census: Census, mesh: Mesh, material: Material, what: String) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material
	all_declared(census, piece, what)
	var shaded := material as ShaderMaterial
	if shaded != null and Palette.lensed(shaded) != shaded:
		piece.material_override = Palette.lensed(shaded)
		all_declared(census, piece, what + ", with the lens")
	piece.free()


func all_declared(census: Census, piece: GeometryInstance3D, what: String) -> void:
	var kinds: Array[Dictionary] = census.warm.kinds_of(piece)
	var missing: PackedStringArray = []
	for kind: Dictionary in kinds:
		if not census.found.has(ShaderWarmup.kind_id(kind)):
			missing.append(ShaderWarmup.kind_id(kind))
	check(not kinds.is_empty() and missing.is_empty(), "%s is drawn in a kind its owner declares: %s" % [what, ", ".join(missing)])


func mouth_icon() -> PortalIcon:
	var icon := PortalIcon.new()
	root.add_child(icon)
	MouthFrame.dark(icon, 0.6, 1.2, 0.1, OpeningDark.ROCK, 1.0)
	return icon


func undeclared(census: Census, icon: PortalIcon) -> PackedStringArray:
	var missing: PackedStringArray = []
	for piece: MeshInstance3D in icon.pieces:
		for kind: Dictionary in census.warm.kinds_of(piece):
			var id: String = ShaderWarmup.kind_id(kind)
			if not census.found.has(id):
				missing.append(id)
	return missing


func expiry_keeps_owned() -> void:
	var census := Census.new()
	var kind: Dictionary = {"m": ShaderCatalogue.spatial()[0], "f": Mesh.ARRAY_FORMAT_VERTEX, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}
	var id: String = ShaderWarmup.kind_id(kind)
	census.take(kind, Census.CATALOGUE)
	var old: Dictionary = kind.duplicate()
	old["w"] = 1
	var unowned: Dictionary = old.duplicate()
	unowned["f"] = Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_TEX_UV
	var unowned_id: String = ShaderWarmup.kind_id(unowned)
	census.take_walked([old, unowned], 1 + Census.UNSEEN_MOST)
	check(census.found.has(id) and str(census.found[id]["s"]) == Census.CATALOGUE and not census.expired.has(id),
		"a walk row's expiry leaves the owner's row and does not report it left out")
	check(census.expired.has(unowned_id) and not census.found.has(unowned_id) and census.walk_only() == PackedStringArray([unowned_id]),
		"age does not excuse a layout no owner declares: %s" % census.walk_only())


func aged_material_needs_its_owner() -> void:
	var shader: String = ShaderCatalogue.spatial()[0]
	var seen: Dictionary = {"m": shader, "f": ShaderWarmup.ANY_FORMAT, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false, "w": 1}
	var id: String = ShaderWarmup.kind_id(seen)
	for owned: bool in [false, true]:
		var census := Census.new()
		if owned:
			census.take({"m": shader, "f": Mesh.ARRAY_FORMAT_VERTEX, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}, Census.CATALOGUE)
		census.take_walked([seen], 1 + Census.UNSEEN_MOST)
		check(census.expired.has(id), "a material not seen for too long leaves the walk (owned: %s)" % owned)
		check(census.walk_only() == (PackedStringArray() if owned else PackedStringArray([id])),
			"age excuses a material seen on no layout only when an owner declares it (owned: %s): %s" % [owned, census.walk_only()])


func unmapped_write_refused() -> void:
	var path: String = test_path("warm_kinds_smoke_write.json")
	var census := Census.new()
	check(census.write(path, "kept") == OK, "a census with nothing unmapped is written")
	var aged: Dictionary = {"m": ShaderCatalogue.spatial()[0], "f": Mesh.ARRAY_FORMAT_VERTEX, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false, "w": 1}
	census.take_walked([aged], 1 + Census.UNSEEN_MOST)
	check(census.write(path, "lost") != OK, "a census that would drop an unmapped kind refuses to write")
	check(FileAccess.get_file_as_string(path) == "kept", "the refused write leaves the file as it was")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func bare_carries_nothing() -> void:
	var files: Array[String] = ShaderCatalogue.spatial()
	var plain: int = Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT  # the engine adds tangents to normals
	var coloured: int = plain | Mesh.ARRAY_FORMAT_COLOR
	var shared: int = plain | Mesh.ARRAY_FORMAT_TEX_UV
	for bare_first: bool in [true, false]:
		var census := Census.new()
		census.root = root
		census.warm = ShaderWarmup.new()
		var alone: MeshInstance3D = owned_piece(files[0], plain)
		var drawn: MeshInstance3D = owned_piece(files[1], coloured)
		var twice: Array[MeshInstance3D] = [owned_piece(files[0], shared), owned_piece(files[0], shared)]
		var bare_format: int = int(census.warm.kinds_of(alone)[0]["f"])
		var wanted: Array[int] = [int(census.warm.kinds_of(drawn)[0]["f"]), int(census.warm.kinds_of(twice[0])[0]["f"])]
		wanted.sort()
		census.read_entry(get_script(), {"piece": alone, "bare": true})
		census.read_entry(get_script(), {"piece": drawn})
		var both: Array[Dictionary] = [{"piece": twice[0], "bare": true}, {"piece": twice[1]}]
		if not bare_first:
			both.reverse()
		for entry: Dictionary in both:
			census.read_entry(get_script(), entry)
		census.read_entry(get_script(), {"material": MaterialLibrary.shaded(load(files[2]) as Shader), "on": [Census.CATALOGUE]})
		census.put_over()
		var formats: Array[int] = []
		for key: String in census.found:
			if str(census.found[key]["m"]) == files[2]:
				formats.append(int(census.found[key]["f"]))
		formats.sort()
		check(formats == wanted and not formats.has(bare_format),
			"an over on the catalogues rides the formats a piece not marked bare draws, whichever owner came first (bare first: %s): %s" % [bare_first, formats])
		census.warm.free()


func owned_piece(shader: String, format: int) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = ShaderWarmup.make_mesh(format, Mesh.PRIMITIVE_TRIANGLES)
	piece.material_override = MaterialLibrary.shaded(load(shader) as Shader)
	return piece


func looks_and_worn() -> void:
	var files: Array[String] = ShaderCatalogue.spatial()
	var census := Census.new()
	census.root = root
	census.warm = ShaderWarmup.new()
	var piece := MeshInstance3D.new()
	piece.mesh = ShapeLibrary.make_box(Vector3.ONE)
	piece.material_override = StandardMaterial3D.new()
	var under: Dictionary = census.warm.kinds_of(piece)[0]
	var wanted: PackedStringArray = []
	for id: String in [ShaderWarmup.id_of(after_pass()), files[0]]:
		wanted.append(ShaderWarmup.kind_id({"m": id, "f": under["f"], "p": under["p"], "i": under["i"]}))
	census.read_entry(get_script(), {"piece": piece, "worn": true})
	census.read_entry(get_script(), {"piece": owned_piece(files[1], Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_COLOR)})
	census.read_entry(get_script(), {"look": with_pass, "on": [ShaderWarmup.ON_FIGURES]})
	census.read_entry(get_script(), {"material": MaterialLibrary.shaded(load(files[0]) as Shader), "on": [ShaderWarmup.ON_FIGURES]})
	census.put_over()
	for id: String in wanted:
		check(census.found.has(id), "a worn piece is drawn in every look and over of the figures: %s" % id)
	check(census.found.size() == 2 + wanted.size() and census.unread.is_empty(),
		"a piece nobody wears carries none of them: %s" % ", ".join(PackedStringArray(census.found.keys())))
	census.warm.free()


static func after_pass() -> StandardMaterial3D:
	var after := StandardMaterial3D.new()
	after.no_depth_test = true
	return after


static func with_pass(look: Material) -> Material:
	var made: Material = look.duplicate()
	made.next_pass = after_pass()
	return made


func gate_on_a_tree() -> void:
	var deep: String = fixture.path_join("new_folder/deeper")
	DirAccess.make_dir_recursive_absolute(deep)
	var plant: String = deep.path_join("plant.gdshader")
	var sky: String = fixture.path_join("plant_sky.gdshader")
	for written: Array in [[plant, "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(1.0); }\n"], [sky, "shader_type sky;\nvoid sky() { COLOR = vec3(0.5); }\n"]]:
		var file := FileAccess.open(str(written[0]), FileAccess.WRITE)
		file.store_string(str(written[1]))
		file.close()
	var census := Census.new()
	var both: Array[String] = [plant, sky]
	check(ShaderCatalogue.files(fixture) == both, "the catalogue finds every shader file under a tree, nested folders too: %s" % [ShaderCatalogue.files(fixture)])
	check(census.shader_files_unheld(fixture) == PackedStringArray([plant]), "a spatial shader in a new folder that nobody draws is named: %s" % census.shader_files_unheld(fixture))
	check(census.shader_files_unwarmed(fixture) == PackedStringArray([sky]), "a sky shader no owner declares is named: %s" % census.shader_files_unwarmed(fixture))
	census.warmed_by(get_script(), {"shader": plant, "warmed": "said"})
	census.warmed_by(get_script(), {"shader": sky})
	check(census.unread.size() == 2 and census.warmed.is_empty(), "a spatial file cannot be declared warmed, nor a file without saying how: %s" % census.unread)
	census.found["plant"] = {"m": plant, "f": Mesh.ARRAY_FORMAT_VERTEX, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false, "s": Census.CATALOGUE}
	census.warmed_by(get_script(), {"shader": sky, "warmed": "drawn as the sky"})
	check(census.shader_files_unheld(fixture).is_empty() and census.shader_files_unwarmed(fixture).is_empty(),
		"held on a format and declared warmed, neither is named")
	for path: String in [plant, sky]:
		DirAccess.remove_absolute(path)
	for folder: String in [deep, deep.get_base_dir(), fixture]:
		DirAccess.remove_absolute(folder)
