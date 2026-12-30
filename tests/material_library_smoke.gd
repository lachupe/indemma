# tier: fast
extends "res://tests/test_support.gd"

# The shared materials (src/runtime/render/material_library.gd, package 1.9a): the same configuration gives the same
# material and another gives another; two built props of a kind hold the very same materials; and a piece faded
# as the game fades one (PieceSurfaces.translucent_copy(), WallFade.fade_all(), PortalIcon and MapRoof set_faded())
# takes a copy, leaving the shared material, and so every other piece drawn in it, as it was; the copy is the library's
# see-through twin, one per material and opacity and kept, one material of each combination of features is kept for
# its shader, and a figure's scene pinned stays (MaterialLibrary's header: shaders that never die). Needs no map.
#
#   ./run.sh --headless --script tests/material_library_smoke.gd

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_library()
	check_generated_textures()
	check_props()
	check_portal()
	check_roof()
	check_chamber()
	check_palette_pbr()
	check_wall_surfaces()
	print("material_library_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

## Whether `material` is still the plain, solid material it was handed out as.
static func solid(material: StandardMaterial3D, albedo: Color) -> bool:
	return material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and material.albedo_color == albedo

static func see_through(material: Material) -> bool:
	if material is ShaderMaterial:
		return not Palette.fades(material as ShaderMaterial)
	return (material as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA

func check_library() -> void:
	var tan := Color(0.36, 0.23, 0.12)
	var a: StandardMaterial3D = MaterialLibrary.standard(tan, 0.85)
	check(MaterialLibrary.standard(tan, 0.85) == a, "the same configuration gives the same material")
	check(MaterialLibrary.standard(Color(0.36, 0.23, 0.13), 0.85) != a, "another colour gives another material")
	check(MaterialLibrary.standard(tan, 0.4) != a, "another roughness gives another material")
	check(MaterialLibrary.standard(tan, 0.85, MaterialLibrary.CULL_OFF) != a, "another flag gives another material")
	check(MaterialLibrary.standard(tan, 0.85, 0, 0.6) != a, "another metallic gives another material")
	var glow: StandardMaterial3D = MaterialLibrary.standard(tan, 0.85, 0, 0.0, Color(0.9, 0.65, 0.25), 1.4)
	check(glow != a and glow.emission_enabled and is_equal_approx(glow.emission_energy_multiplier, 1.4),
		"an emission gives another material, glowing at its energy")
	check(MaterialLibrary.standard(tan, 0.85, 0, 0.0, Color(0.9, 0.65, 0.25), 1.2) != glow, "another energy gives another material")
	check(not a.emission_enabled and a.cull_mode == BaseMaterial3D.CULL_BACK and a.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL,
		"a plain configuration is plain")
	var both: StandardMaterial3D = MaterialLibrary.standard(Color(0.88, 0.88, 0.85, 0.45), 0.85, MaterialLibrary.ALPHA | MaterialLibrary.CULL_OFF)
	check(both.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and both.cull_mode == BaseMaterial3D.CULL_DISABLED,
		"flags combine")
	check(MaterialLibrary.standard(Color.BLACK, 1.0, MaterialLibrary.UNSHADED).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED,
		"UNSHADED takes no light")
	# The fade's copy of a shared material leaves it as it was.
	var faded: Material = PieceSurfaces.translucent_copy(a)
	check(faded != a and (faded as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA,
		"a faded wall piece takes a see-through copy")
	check(solid(a, tan), "the shared material stays solid after a piece is faded")
	# The see-through twin is the library's, one per material and opacity and kept (the long frames of 2026-10-01:
	# a copy made and dropped at every fade made and destroyed the see-through shader as the camera moved).
	check(PieceSurfaces.translucent_copy(a) == faded and MaterialLibrary.see_through(a, PieceSurfaces.PLAIN_FADE_OPACITY) == faded,
		"a second fade of the same material takes the same twin")
	var deck: Material = MaterialLibrary.see_through(a, 0.17)
	check(deck != faded and deck == PieceSurfaces.see_through(a, 0.17) and is_equal_approx((deck as BaseMaterial3D).albedo_color.a, 0.17),
		"another opacity is another twin, and the window's see-through is the library's")
	check(MaterialLibrary.see_through(MaterialLibrary.standard(tan, 0.4), PieceSurfaces.PLAIN_FADE_OPACITY) != faded,
		"another material has a twin of its own")
	check(solid(a, tan) and MaterialLibrary.twins() == 3, "the base stays as it was; three twins held (%d)" % MaterialLibrary.twins())
	var lone := ShaderMaterial.new()
	check(MaterialLibrary.see_through(lone, 0.5) == lone, "a material that is no plain one is given back as it is")
	# One material of each combination of features is kept for its shader.
	var kept_before: int = MaterialLibrary.kept()
	var odd := a.duplicate() as StandardMaterial3D
	odd.rim_enabled = true
	odd.cull_mode = BaseMaterial3D.CULL_DISABLED
	MaterialLibrary.keep(odd)
	var same := a.duplicate() as StandardMaterial3D
	same.rim_enabled = true
	same.cull_mode = BaseMaterial3D.CULL_DISABLED
	same.albedo_color = Color.RED
	MaterialLibrary.keep(same)
	check(MaterialLibrary.kept() == kept_before + 1, "one material kept for a combination of features, whatever its colour")
	check(MaterialLibrary.shader_key(odd) == MaterialLibrary.shader_key(same) and MaterialLibrary.shader_key(odd) != MaterialLibrary.shader_key(a),
		"the key is the switches and modes, not the colours")
	var room := Node3D.new()
	var piece := MeshInstance3D.new()
	var box := BoxMesh.new()
	var own := a.duplicate() as StandardMaterial3D
	own.clearcoat_enabled = true
	box.material = own
	piece.mesh = box
	var over := a.duplicate() as StandardMaterial3D
	over.anisotropy_enabled = true
	piece.material_override = over
	room.add_child(piece)
	var hidden := MeshInstance3D.new()
	hidden.mesh = box
	hidden.set_surface_override_material(0, over)
	room.add_child(hidden)
	var before_under: int = MaterialLibrary.kept()
	MaterialLibrary.keep_under(room)
	check(MaterialLibrary.kept() == before_under + 1, "keep_under() keeps what is drawn, not a mesh material an override hides (%d more)" % (MaterialLibrary.kept() - before_under))
	piece.material_override = null
	MaterialLibrary.keep_under(room)
	MaterialLibrary.keep_under(null)
	check(MaterialLibrary.kept() == before_under + 2, "the mesh's own material is kept once a piece is drawn in it (%d more)" % (MaterialLibrary.kept() - before_under))
	room.free()
	MaterialLibrary.keep(null)
	MaterialLibrary.pin("")
	MaterialLibrary.pin("res://no/such/model.glb")
	check(MaterialLibrary.pinned() == 0, "nothing is pinned for a path that is no scene")
	check(MaterialLibrary.size() >= 7, "the configurations are counted apart from the twins and the kept (%d)" % MaterialLibrary.size())

func check_generated_textures() -> void:
	var image := Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
	var first := ImageTexture.create_from_image(image)
	var second := ImageTexture.create_from_image(image)
	var normal := ImageTexture.create_from_image(image)
	var other := ImageTexture.create_from_image(image)
	var plain := MaterialLibrary.textured("base", first, normal)
	check(MaterialLibrary.textured("again", first, normal) == plain, "a repeated generated pair shares the material")
	var changed := MaterialLibrary.textured("base", second, normal)
	check(changed != plain and changed.albedo_texture == second, "a generated albedo keeps its identity")
	var relief := MaterialLibrary.textured("base", first, other)
	check(relief != plain and relief.normal_texture == other, "a generated normal keeps its identity")
	check(MaterialLibrary.textured("base", first) != plain, "no normal differs from a generated normal")
	var dim := MaterialLibrary.reskinned(plain, second, 0.25)
	var bright := MaterialLibrary.reskinned(plain, second, 0.2501)
	check(dim != bright and is_equal_approx(dim.emission_energy_multiplier, 0.25)
		and is_equal_approx(bright.emission_energy_multiplier, 0.2501), "different emission energies keep their own reskins")
	check(MaterialLibrary.reskinned(plain, second, 0.25) == dim, "the same energy reuses its reskin")

## Every material a built prop's pieces are drawn in, in order.
static func materials_of(node: Node) -> Array[Material]:
	var found: Array[Material] = []
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		found.append((child as MeshInstance3D).material_override)
	return found

func check_props() -> void:
	var holder := Node3D.new()
	get_root().add_child(holder)
	for kind: String in ["well", "cauldron", "jewel_case", "bridge"]:
		var first := RoomObjectView.new()
		first.build(kind, "")
		var second := RoomObjectView.new()
		second.build(kind, "")
		holder.add_child(first)
		holder.add_child(second)
		var mine: Array[Material] = materials_of(first)
		var theirs: Array[Material] = materials_of(second)
		var distinct: Dictionary[Material, bool] = {}
		for material: Material in mine:
			distinct[material] = true
		check(not mine.is_empty() and mine == theirs,
			"two %ss hold the very same materials (%d pieces in %d materials)" % [kind, mine.size(), distinct.size()])
	# A bridge's deck faded as the game fades it with a swimmer under it (WallFade.fade_all()) takes copies; the
	# other bridge keeps the shared materials, solid, and the faded one gets them back.
	var views: Array[Node] = holder.get_children()
	var deck: RoomObjectView = views[views.size() - 2] as RoomObjectView
	var other: RoomObjectView = views[views.size() - 1] as RoomObjectView
	var before: Array[Material] = materials_of(deck)
	var colours: Array[Color] = []
	for material: Material in before:
		colours.append((material as StandardMaterial3D).albedo_color if material is StandardMaterial3D else Color.WHITE)
	WallFade.fade_all(deck, true)
	var faded: Array[Material] = materials_of(deck)
	var copies: bool = true
	for index: int in range(faded.size()):
		copies = copies and faded[index] != before[index] and see_through(faded[index])
	check(copies, "a faded bridge is drawn in see-through copies")
	check(materials_of(other) == before, "the other bridge still holds the shared materials")
	var untouched: bool = true
	for index: int in range(before.size()):
		untouched = untouched and not see_through(before[index]) and (not (before[index] is StandardMaterial3D) or solid(before[index] as StandardMaterial3D, colours[index]))
	check(untouched, "the shared materials stay solid and their colour while a bridge is faded")
	WallFade.fade_all(deck, false)
	check(materials_of(deck) == before, "the faded bridge gets the shared materials back")
	holder.free()

func check_portal() -> void:
	var tint := Color(0.5, 0.48, 0.44)
	var one := PortalIcon.new()
	var two := PortalIcon.new()
	var shape := BoxMesh.new()
	var mine: MeshInstance3D = one.add_piece(shape, Transform3D.IDENTITY, PortalIcon.plain_material(tint), "Wall")
	var theirs: MeshInstance3D = two.add_piece(shape, Transform3D.IDENTITY, PortalIcon.plain_material(tint), "Wall")
	var shared: StandardMaterial3D = mine.material_override as StandardMaterial3D
	check(theirs.material_override == shared, "two portal models of a tint share its material")
	one.set_faded(true)
	check(mine.material_override != shared, "a faded portal model is drawn in a copy")
	check(theirs.material_override == shared and solid(shared, tint), "the other keeps the shared material, solid")
	one.set_faded(false)
	check(mine.material_override == shared, "the portal model gets the shared material back")
	one.free()
	two.free()

func check_roof() -> void:
	var walls: float = MapRoof.wall_height()
	if walls <= 0.0:
		print("  skip: no wall height without the cave kit, so no fascia to build")
		return
	var look: Dictionary = {"gable": Color(0.52, 0.46, 0.4)}
	var roofs: Array[MapRoof] = []
	for i: int in range(2):
		var roof := MapRoof.new()
		roof.base = walls + 3.0
		var cells: Array = [Vector3i.ZERO]
		var present: Dictionary[Vector3i, bool] = {Vector3i.ZERO: true}
		var eaves: Dictionary[Vector3i, Array] = {}
		roof.build_fascia(cells, present, eaves, Vector3i.ZERO, look)
		roofs.append(roof)
	if roofs[0].fascia == null or roofs[1].fascia == null:
		check(false, "a fascia is built for a lid high over its walls")
		return
	var shared: StandardMaterial3D = roofs[0].fascia.material_override as StandardMaterial3D
	var colour: Color = shared.albedo_color
	check(roofs[1].fascia.material_override == shared, "two fascia boards of a colour share its material")
	roofs[0].set_faded(true)
	check(roofs[0].fascia.material_override != shared, "a faded lid's board is drawn in a copy")
	check(roofs[1].fascia.material_override == shared and solid(shared, colour), "the other lid's board keeps it, solid")
	roofs[0].set_faded(false)
	check(roofs[0].fascia.material_override == shared, "the lid's board gets the shared material back")
	for roof: MapRoof in roofs:
		roof.free()

## Chamber.make_material() (P.2): one shared material per colour, however many rooms ask, drawn as the old per-call one
## was; a wall piece in it fades through a twin and gets the base back, the base untouched. Chamber level: a MapRoomView
## needs a catalogue, and its stone and trim are these same calls (MapRoomView.setup).
func check_chamber() -> void:
	var stone := Color(0.39, 0.42, 0.43)
	var rooms: Array[Chamber] = []
	var holder := Node3D.new()
	get_root().add_child(holder)
	var before: int = MaterialLibrary.size()
	var first: StandardMaterial3D = null
	var same: bool = true
	for i: int in range(40):
		var room := Chamber.new()
		holder.add_child(room)
		rooms.append(room)
		var mine: StandardMaterial3D = room.make_material(stone)
		var trim: StandardMaterial3D = room.make_material(Color(0.52, 0.51, 0.46))
		if first == null:
			first = mine
		same = same and mine == first and trim == rooms[0].make_material(Color(0.52, 0.51, 0.46))
	check(same, "40 rooms hold one stone and one trim material")
	check(MaterialLibrary.size() - before == 2, "40 rooms add two configurations to the library (%d)" % (MaterialLibrary.size() - before))
	check(rooms[0].make_material(Color(0.39, 0.42, 0.44)) != first, "another colour is another material")
	check(is_equal_approx(first.roughness, 0.95) and first.metallic == 0.0 and first.albedo_color == stone and first.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		and first.cull_mode == BaseMaterial3D.CULL_BACK and first.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and not first.emission_enabled,
		"it is the plain material make_material() made: roughness 0.95, solid, lit, back faces culled")
	var wall: MeshInstance3D = rooms[0].box(rooms[0], Vector3.ZERO, Vector3.ONE, first)
	var other: MeshInstance3D = rooms[1].box(rooms[1], Vector3.ZERO, Vector3.ONE, first)
	var kept_before: int = MaterialLibrary.kept()
	WallFade.fade_all(rooms[0], true)
	var twin: Material = wall.material_override
	check(twin != first and (twin as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA, "a faded wall piece takes a twin")
	check(other.material_override == first and solid(first, stone), "the other room's piece and the base stay solid, as they were")
	check(is_equal_approx(first.roughness, 0.95) and first.cull_mode == BaseMaterial3D.CULL_BACK, "the base's switches are as they were")
	WallFade.fade_all(rooms[0], false)
	check(wall.material_override == first, "un-fading gives the shared base back")
	check(MaterialLibrary.see_through(first, WallFade.DECK_OPACITY) == twin, "another fade of a piece of the same colour takes the same twin")
	check(PieceSurfaces.translucent_copy(first) != twin and solid(first, stone), "a wall's own fade is another opacity, another twin, the base still solid")
	check(MaterialLibrary.kept() >= kept_before, "the kept materials are not fewer after a fade")
	# The switches a mark wants are configurations of their own, shared too.
	var paint: StandardMaterial3D = MaterialLibrary.standard(stone, Chamber.PLAIN_ROUGHNESS, MaterialLibrary.UNSHADED)
	check(paint != first and paint.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and first.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL,
		"an unshaded mark in the colour is another material and leaves the stone lit")
	holder.free()

func check_palette_pbr() -> void:
	var iron := MaterialLibrary.standard(Color(0.22, 0.22, 0.24), 0.42, 0, 0.65)
	var stone := MaterialLibrary.standard(Color(0.50, 0.48, 0.45), 0.90, 0, 0.0)
	var iron_shaded: ShaderMaterial = Palette.shade(iron, Color.WHITE, 0.5)
	var stone_shaded: ShaderMaterial = Palette.shade(stone, Color.WHITE, 0.5)
	check(iron_shaded != stone_shaded, "Palette.shade separates materials with different PBR roughness and metallic")
	check(is_equal_approx(float(iron_shaded.get_shader_parameter("base_roughness")), 0.42)
		and is_equal_approx(float(iron_shaded.get_shader_parameter("base_metallic")), 0.65),
		"Palette.shade passes authored roughness and metallic to palette.gdshader")
	var faded_iron: ShaderMaterial = Palette.faded(iron_shaded, 0.3)
	check(is_equal_approx(float(faded_iron.get_shader_parameter("base_roughness")), 0.42)
		and is_equal_approx(float(faded_iron.get_shader_parameter("base_metallic")), 0.65),
		"Palette.faded preserves PBR parameters on see-through twins")
	var art_a: ShaderMaterial = RoomCeiling.art_material(null, true, false)
	var art_b: ShaderMaterial = RoomCeiling.art_material(null, true, false)
	check(is_same(art_a, art_b), "RoomCeiling.art_material shares the same ShaderMaterial")
	var pile_a: StandardMaterial3D = GroundItemsView.tinted(Color(0.36, 0.43, 0.28))
	var pile_b: StandardMaterial3D = GroundItemsView.tinted(Color(0.36, 0.43, 0.28))
	check(is_same(pile_a, pile_b), "GroundItemsView.tinted shares the same StandardMaterial3D")
	var dark_a: StandardMaterial3D = MaterialLibrary.darkened(iron, Color(0.5, 0.5, 0.5))
	var dark_b: StandardMaterial3D = MaterialLibrary.darkened(iron, Color(0.5, 0.5, 0.5))
	check(is_same(dark_a, dark_b) and not is_same(dark_a, iron), "MaterialLibrary.darkened shares the same copy")

func check_wall_surfaces() -> void:
	for model: String in models_with_scans():
		var path: String = WallKits.kit_path(model)
		if not ResourceLoader.exists(path):
			print("material_library_smoke: SKIPPED the scan on %s: %s is not in this checkout" % [model, path])
			continue
		var mesh: Mesh = CaveKit.loaded("wall_surfaces/" + model, path)
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		var laid: ShaderMaterial = WallSurfaces.dressed(Palette.shade(source, Color(0.61, 0.6, 0.59), 1.0))
		check(laid.shader == Palette.SCAN_SHADER, "%s is drawn with its scan" % model)
		check(laid.get_shader_parameter("source_texture") == source.albedo_texture, "%s keeps its own picture" % model)
		var layers: Vector3 = laid.get_shader_parameter("scan_layers")
		check(minf(layers.x, minf(layers.y, layers.z)) >= 0.0, "%s names three layers of the pack" % model)
		check(Palette.cuts(laid) and Palette.fades(laid) and Palette.opens(laid), "%s is cut, faded and opened as any kit wall" % model)
		var cut: ShaderMaterial = Palette.cut(laid, 3.0)
		check(cut.shader == Palette.SCAN_CUT_SHADER and cut.get_shader_parameter("surface_map") == laid.get_shader_parameter("surface_map")
			and is_equal_approx(float(cut.get_shader_parameter("cut_y")), 3.0), "%s keeps its scan when it is cut" % model)
		var faded: ShaderMaterial = Palette.faded(laid)
		check(faded.shader == Palette.FADE_SHADER and faded.get_shader_parameter("source_texture") == source.albedo_texture, "%s fades to its picture" % model)

	check_fine_ground_off()

	var plain: ShaderMaterial = Palette.shade(null, Color(0.31, 0.32, 0.33), 1.0)
	var early: ShaderMaterial = Palette.cut(plain, 2.0)
	Palette.lay_scan(plain, {"scan_layers": Vector3(1.0, 2.0, 0.0)})
	check(early.shader == Palette.SCAN_CUT_SHADER and early.get_shader_parameter("scan_layers") == Vector3(1.0, 2.0, 0.0),
		"a wall cut before its scan was read takes the scan when it comes")

func check_fine_ground_off() -> void:
	var path: String = WallKits.kit_path(models_with_scans()[0])
	if not ResourceLoader.exists(path):
		print("material_library_smoke: SKIPPED fine ground off: %s is not in this checkout" % path)
		return
	var setting: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.GROUND_FINE_KEY]
	var was: Variant = ProjectSettings.get_setting(setting) if ProjectSettings.has_setting(setting) else null
	var mesh: Mesh = CaveKit.loaded("wall_surfaces/fine", path)
	ProjectSettings.set_setting(setting, false)
	var laid: ShaderMaterial = WallSurfaces.dressed(Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, Color(0.41, 0.42, 0.43), 1.0))
	var cut: ShaderMaterial = Palette.cut(laid, 3.0)
	check(_without_scan(laid, cut), "with fine ground off a wall is drawn as before and reads no scan")
	ProjectSettings.set_setting(setting, true)
	WallSurfaces.follow_ground_fine()
	check(laid.shader == Palette.SCAN_SHADER and cut.shader == Palette.SCAN_CUT_SHADER and laid.get_shader_parameter("surface_map") is Texture2D,
		"fine ground switched on lays the scan, on the cut wall too")
	ProjectSettings.set_setting(setting, false)
	WallSurfaces.follow_ground_fine()
	check(_without_scan(laid, cut), "fine ground switched off takes the scan away again")
	ProjectSettings.set_setting(setting, was)
	WallSurfaces.follow_ground_fine()

func _without_scan(laid: ShaderMaterial, cut: ShaderMaterial) -> bool:
	return laid.shader == Palette.SHADER and cut.shader == Palette.CUT_SHADER and laid.get_shader_parameter("surface_map") == null \
		and laid.get_shader_parameter("scan_albedo_height") == null and cut.get_shader_parameter("surface_map") == null \
		and float(laid.get_shader_parameter("relief")) == Palette.WALL_RELIEF

func models_with_scans() -> PackedStringArray:
	var found := PackedStringArray()
	for entry: Variant in TypedRead.dict(WallSurfaces.table(), "maps").values():
		found.append_array(TypedRead.strings(TypedRead.dict_of(entry), "models"))
	check(not found.is_empty(), "the table of wall surfaces maps some models")
	return found
