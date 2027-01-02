# tier: fast
extends "res://tests/test_support.gd"

const CoverClutterScript = preload("res://src/runtime/world/cover_clutter.gd")
const REFUSED_SHARE: float = 0.01
const DECK: String = "res://assets/house_parts/lorien/flet-deck.glb"
const DECK_HALF: float = 6.0
const DECK_SPOTS: int = 60
const DECK_BOARDS_FROM: float = -0.02
const DECK_OPEN_MOST: float = 0.02
const DECK_LEVEL_MOST: float = 2.5


var failed: bool = false
var props: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.PROPS_KEY]

func run() -> void:
	check_levels_rule()
	check_shadow_levels()
	check_imported_level_counts()
	check_seam_rule()
	check_long_parts()
	check_deck_cover()
	check_bias()
	check_full_points()
	check_level_size()
	check_levels_by_side()
	check_batches()
	check_surround()
	var checked: int = 0
	var missing: Array[String] = []
	var refused: Array[String] = []
	for kit: String in DirAccess.get_directories_at("res://assets/wallkits"):
		for file: String in DirAccess.get_files_at("res://assets/wallkits/" + kit):
			if not file.ends_with(".glb"):
				continue
			var path: String = "res://assets/wallkits/%s/%s" % [kit, file]
			var mesh: Mesh = CaveKit.loaded("far_levels_smoke/" + path, path)
			if mesh == null:
				continue
			checked += check_mesh(path, mesh, missing, refused)
			checked += check_mesh(path + " mirrored", SideKitDraw.new().mesh_of("kit:far_levels_smoke/%s:m" % path, {"path": path, "mirror": true}), missing, refused)
	var pieces: Dictionary = {}
	var kinds: Dictionary = PropNames.kind_rows()
	for kind: String in kinds:
		for piece: Variant in (kinds[kind] as Dictionary).get("pieces", []):
			if piece is Dictionary and (piece as Dictionary).has("piece"):
				pieces[str(piece["piece"])] = true
	for piece: String in pieces:
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh != null:
			checked += check_mesh(piece, mesh, missing, refused)
	check_authored_levels()
	check_light_kit()
	check_level_pixels()
	check_change_in_play()
	check_built_levels()
	if checked == 0:
		skip("no kit or prop model installed")
		return
	check(missing.is_empty(), "every heavy kit module and prop model has far levels (%d of %d without: %s)" % [missing.size(), checked, ", ".join(missing.slice(0, 12))])
	print("far_levels_smoke: no level wins on %d of %d heavy meshes: %s" % [refused.size(), checked, ", ".join(refused)])
	check(refused.size() <= checked * REFUSED_SHARE, "no level wins on only a small share of the heavy meshes (%d of %d, at most %d)" % [refused.size(), checked, int(checked * REFUSED_SHARE)])
	end_test(1 if failed else 0)

func check_authored_levels() -> void:
	if not NatureKit.available():
		return
	for given: Variant in ImportedPieces.names():
		var piece: String = str(given)
		var entry := NatureMeshes.entry_of(piece)
		var paths := NatureMeshes.lod_paths_of(entry)
		var required := 1 if NatureMeshes.light_levels(entry) else 2
		if paths.is_empty() or not paths.all(func(path: String) -> bool: return ResourceLoader.exists(path)):
			continue
		var mesh: Mesh = NatureMeshes.mesh(piece)
		check(mesh != null, "%s: a piece with authored levels has a mesh" % piece)
		if mesh == null:
			continue
		var whole: Array = mesh.get_meta(GpuReadback.WHOLE) if mesh.has_meta(GpuReadback.WHOLE) else []
		var enough: bool = mesh.get_surface_count() > 0 and whole.size() == mesh.get_surface_count()
		var only_authored: bool = enough
		var coarsest_key: float = -1.0
		for surface: int in range(mesh.get_surface_count()):
			var lods: Dictionary = (whole[surface] as Dictionary) if enough and whole[surface] is Dictionary else {}
			enough = enough and lods.size() >= required
			only_authored = only_authored and lods.size() == paths.size()
			for key: Variant in lods:
				coarsest_key = maxf(coarsest_key, float(key))
		check(only_authored, "%s: draws its %d authored levels and no other behind them" % [piece, paths.size()])
		var triangles: int = 0
		if enough and coarsest_key >= 0.0:
			for surface: int in range(mesh.get_surface_count()):
				var lods: Dictionary = whole[surface] as Dictionary
				if lods.has(coarsest_key):
					triangles += (lods[coarsest_key] as PackedInt32Array).size() / 3
		check(enough and triangles > 0 and triangles <= 300,
			"%s: carries at least %d levels per surface and its coarsest level is at most 300 triangles (%d)" % [piece, required, triangles])

func check_light_kit() -> void:
	if not NatureKit.available():
		return
	var before: Variant = ProjectSettings.get_setting(GraphicsWords.KIT_SETTING, null)
	ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, "light")
	for given: Variant in ImportedPieces.names():
		var piece: String = str(given)
		var own: Dictionary = NatureKit.entry_of(piece, false)
		var levels: Array[String] = NatureMeshes.lod_paths_of(own)
		var drawn := NatureMeshes.drawn_piece(piece)
		if drawn != piece or NatureMeshes.light_levels(own):
			check_eq(NatureMeshes.model_path(piece), NatureKit.path_of(drawn, true), "%s keeps its dedicated Light levels" % piece)
			check(is_equal_approx(NatureMeshes.drawn_radius_of(piece), NatureKit.radius_of(drawn, true)), "%s fits the rendered Light mesh" % piece)
			continue
		if levels.is_empty() and NatureKit.path_of(piece, true) == NatureKit.path_of(piece, false):
			continue
		if levels.is_empty():
			check_stand_in(piece, "without own levels")
			continue
		var installed: bool = levels.all(func(path: String) -> bool: return ResourceLoader.exists(path))
		check(installed, "%s: its level files are installed (tools/store.sh pull)" % piece)
		if installed:
			check(NatureMeshes.model_path(piece) == NatureKit.path_of(piece, false), "%s: with own levels the light kit draws its own model" % piece)
			check_light_tree(piece, own, levels)
			check(NatureMeshes.from_scene(KitLoad.scene(str(own["path"])), NatureMeshes.making_entry(piece), {levels[0]: null}) == null,
				"%s: a level that cannot be read never brings the full model to the light kit" % piece)
		own["lod"] = [levels[0], "res://assets/no_such_level.glb"]
		check(not NatureMeshes.starts_reduced(NatureMeshes.making_entry(piece)), "%s: with a level file missing nothing starts at the middle level" % piece)
		check_stand_in(piece, "with a level file missing")
		own["lod"] = levels
	ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, before)

func check_stand_in(piece: String, why: String) -> void:
	check(NatureMeshes.model_path(piece) == NatureKit.path_of(piece, true) and NatureMeshes.making_entry(piece).get("path") == NatureKit.entry_of(piece, true).get("path"),
		"%s: %s the light kit draws what it places: the stand-in, or the plant itself where it has none" % [piece, why])
	check(is_equal_approx(NatureMeshes.drawn_radius_of(piece), NatureKit.radius_of(piece, true)), "%s: %s it is as wide as its stand-in" % [piece, why])

func triangles_of(mesh: Mesh) -> int:
	var count: int = 0
	for surface: int in range(mesh.get_surface_count()):
		count += (mesh as ArrayMesh).surface_get_array_index_len(surface) / 3
	return count

func check_level_pixels() -> void:
	var before: Variant = ProjectSettings.get_setting(props, null)
	for word: String in GraphicsWords.DETAILS:
		ProjectSettings.set_setting(props, word)
		check_sizes(word, NatureMeshes.LEVEL_PIXELS)
		check_sizes(word, NatureMeshes.PIXELS_FROM_MIDDLE)
		check_sizes(word, NatureMeshes.BUSH_PIXELS)
		check_sizes(word, NatureMeshes.BUSH_PIXELS_FROM_MIDDLE)
		NatureMeshes.forget_made()
		for piece: String in ["bush", "bush_dry", "grass", "m1121_thicket_dense"]:
			check_bush(word, piece)
	ProjectSettings.set_setting(props, before)

func check_bush(word: String, piece: String) -> void:
	var mesh: Mesh = NatureMeshes.mesh(piece)
	check(mesh != null and mesh.has_meta(GpuReadback.WHOLE), "small props %s: the drawn %s has levels" % [word, piece])
	if mesh == null or not mesh.has_meta(GpuReadback.WHOLE):
		return
	var tall: float = NatureKit.height_of(piece)
	var reduced: bool = NatureMeshes.starts_reduced(NatureMeshes.making_entry(piece))
	var sizes: Array[float] = NatureMeshes.BUSH_PIXELS_FROM_MIDDLE if reduced else NatureMeshes.BUSH_PIXELS
	var keys: Array = ((mesh.get_meta(GpuReadback.WHOLE) as Array)[0] as Dictionary).keys()
	keys.sort()
	check(keys.size() == sizes.size(), "small props %s: the drawn %s has %d levels behind its first" % [word, piece, sizes.size()])
	for index: int in range(mini(keys.size(), sizes.size())):
		var pixels: float = DrawReach.lod_pixels() * tall / float(keys[index])
		check(absf(pixels - sizes[index]) < sizes[index] * 0.02, "small props %s: the drawn %s changes at %.1f px on the screen, not %.1f"
			% [word, piece, sizes[index], pixels])

func check_change_in_play() -> void:
	var before: Variant = ProjectSettings.get_setting(props, null)
	ProjectSettings.set_setting(props, "normal")
	var window := MapWindow.new()
	window.follow_build()
	var covers: Array[Node] = []
	for child: Node in window.get_children():
		if child is WindowHook and str(child.get("layer")) in ["cover", "grass"]:
			covers.append(child)
	check(covers.size() == 2, "the window has its two layers of ground cover (%d)" % covers.size())
	var old := ArrayMesh.new()
	window.plans.kit["mesh|bush"] = old
	for cover: Node in covers:
		(cover.get("_meshes") as Dictionary)["model|bush"] = old
	window.follow_build()
	check(window.plans.kit.size() == 1, "with nothing changed the kept meshes stay")
	ProjectSettings.set_setting(props, "near")
	window.follow_build()
	check(window.plans.kit.is_empty(), "a change of Small props drops the bands' kept meshes, made for the old level sizes")
	for cover: Node in covers:
		check((cover.get("_meshes") as Dictionary).is_empty(), "and the ground cover's (%s)" % cover.get("layer"))
	window.free()
	ProjectSettings.set_setting(props, before)

func check_sizes(word: String, sizes: Array[float]) -> void:
	var keys: Array[float] = NatureMeshes.lod_keys(12.0, sizes.size(), sizes)
	for index: int in range(sizes.size()):
		check(is_equal_approx(DrawReach.lod_pixels() * 12.0 / keys[index], sizes[index]),
			"small props %s: level %d takes over at %.0f px on the screen" % [word, index + 1, sizes[index]])

func check_light_tree(piece: String, own: Dictionary, levels: Array[String]) -> void:
	var scene: PackedScene = KitLoad.scene(str(own["path"]))
	var full: Mesh = NatureMeshes.geometry_of_scene(scene)
	var made: Mesh = NatureMeshes.from_scene(scene, NatureMeshes.making_entry(piece))
	var near: Array = []
	for path: String in levels:
		near.append(triangles_of(NatureMeshes.geometry_of(path)))
	check(triangles_of(made) == near[0], "%s: the light kit starts at the middle level (%d triangles, the level has %d)"
		% [piece, triangles_of(made), near[0]])
	var materials: Array[Material] = []
	for surface: int in range(full.get_surface_count()):
		materials.append(full.surface_get_material(surface))
	var box := AABB()
	var started: bool = false
	var coarse: int = 0
	var placed: float = NatureKit.height_of(piece, true)
	var whole: Dictionary = TypedRead.dict(own, "whole")
	var modelled: float = TypedRead.num(whole, "height", placed + NatureKit.base_of(piece, true))
	var width: float = TypedRead.num(whole, "width", NatureMeshes.drawn_width_of(piece))
	var depth: float = TypedRead.num(whole, "depth", NatureMeshes.drawn_depth_of(piece))
	var size: float = NatureMeshes.level_measure(Vector3(width, modelled, depth), NatureMeshes.making_entry(piece))
	if not whole.is_empty():
		check((full.get_aabb().size - Vector3(width, modelled, depth)).length() < 0.01, "%s: its entry holds the whole model's size, roads and all" % piece)
		check(NatureMeshes.drawn_width_of(piece) <= maxf(width, depth) and placed <= modelled, "%s: the body it is placed by lies within the whole model" % piece)
	for surface: int in range(made.get_surface_count()):
		for point: Vector3 in NatureMeshes.full_points(GpuReadback.arrays(made, surface)):
			box = box.expand(point) if started else AABB(point, Vector3.ZERO)
			started = true
		var kept: Dictionary = (made.get_meta(GpuReadback.WHOLE) as Array)[surface]
		var keys: Array = kept.keys()
		keys.sort()
		check(keys.size() == levels.size() - 1, "%s: every further level is there and no other (%d of %d)" % [piece, keys.size(), levels.size() - 1])
		for index: int in range(mini(keys.size(), NatureMeshes.PIXELS_FROM_MIDDLE.size())):
			var pixels: float = DrawReach.lod_pixels() * size / float(keys[index])
			check(absf(pixels - NatureMeshes.PIXELS_FROM_MIDDLE[index]) < pixels * 0.02, "%s: the made tree changes at %.0f px of its placed size, not %.1f"
				% [piece, NatureMeshes.PIXELS_FROM_MIDDLE[index], pixels])
		coarse += (kept[keys[-1]] as PackedInt32Array).size() / 3
		check(materials.has(made.surface_get_material(surface)), "%s: the light kit's levels wear the full model's material" % piece)
	var drawn_first: AABB = NatureMeshes.geometry_of(levels[0]).get_aabb()
	var grown: float = modelled / full.get_aabb().size.y
	var stands: float = drawn_first.size.y * grown
	var ground: float = full.get_aabb().position.y if bool(own.get("centre", false)) else 0.0
	var foot: float = (drawn_first.position.y - ground) * grown
	check(absf(box.size.y - stands) < placed * 0.05 and absf(box.position.y - foot) < placed * 0.03,
		"%s: its first level stands as the light kit places the model (%.3f of %.3f tall, foot at %.3f of %.3f)"
		% [piece, box.size.y, stands, box.position.y, foot])
	var radius: float = NatureMeshes.drawn_radius_of(piece) if whole.is_empty() else (width if depth > width else maxf(width, depth)) * 0.5
	var wide: float = (box.size.x if depth > width else maxf(box.size.x, box.size.z)) * 0.5
	check(absf(wide - radius) < wide * 0.1, "%s: what is kept clear is as wide as what is drawn (%.2f, %.2f)"
		% [piece, radius, wide])
	if depth > width:
		check(absf(box.size.z - depth) < box.size.z * 0.1, "%s: its drawn depth matches its length (%.2f, %.2f)" % [piece, depth, box.size.z])
	check(coarse > 0 and coarse < near[0], "%s: and ends at its far level (%d triangles)" % [piece, coarse])

func check_mesh(label: String, mesh: Mesh, missing: Array[String], refused: Array[String]) -> int:
	if mesh == null or not mesh is ArrayMesh:
		return 0
	var heavy: bool = false
	for surface: int in range(mesh.get_surface_count()):
		if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var count: int = (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if arrays[Mesh.ARRAY_INDEX] != null \
			else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		if count < FarLevels.TRIANGLES_LEAST:
			continue
		heavy = true
		if not FarLevels.has_own(mesh, surface):
			(missing if mesh.get_meta(FarLevels.MADE, true) else refused).append(label)
			return 1
	return 1 if heavy else 0

func check_levels_rule() -> void:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	var side: int = 41
	for row: int in range(side):
		for column: int in range(side):
			points.append(Vector3(column * 0.1, 0.02 * sin(column * 0.7) * cos(row * 0.5), row * 0.1))
			uvs.append(Vector2(column, row) / float(side - 1))
	for row: int in range(side - 1):
		for column: int in range(side - 1):
			var a: int = row * side + column
			index.append_array([a, a + 1, a + side, a + 1, a + side + 1, a + side])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var source := ArrayMesh.new()
	source.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	source.surface_set_material(0, material)
	var made: Mesh = FarLevels.with_levels(source)
	check(made != source and FarLevels.has_own(made, 0), "a dense surface gets far levels")
	var whole: Array = GpuReadback.arrays(made, 0)
	check(whole[Mesh.ARRAY_VERTEX] == points and whole[Mesh.ARRAY_INDEX] == index, "up close the surface is the model's own: no vertex moved or added, the same triangles")
	check(made.surface_get_material(0) == material, "in the model's own material")
	var levels: Dictionary = (made.get_meta(GpuReadback.WHOLE) as Array)[0]
	var keys: Array = levels.keys()
	keys.sort()
	var last: int = index.size()
	var size: float = source.get_aabb().get_longest_axis_size()
	for key: float in keys:
		var level: PackedInt32Array = levels[key]
		check(level.size() < last and level.size() % 3 == 0, "a level (key %.3f) is coarser than the one before (%d < %d indices)" % [key, level.size(), last])
		check(key >= size * FarLevels.CELLS_FIRST * 0.999, "a level is keyed its cells' size, no finer than the first's")
		var inside: bool = true
		for at: int in level:
			inside = inside and at >= 0 and at < points.size()
		check(inside, "a level's triangles are the surface's own vertices")
		last = level.size()
	check(FarLevels.with_levels(made) == made, "a mesh with levels is kept as it is")
	var small := BoxMesh.new()
	check(FarLevels.with_levels(small) == small, "a light mesh (a box) is kept as it is")

func check_shadow_levels() -> void:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	add_sheet(points, uvs, index, Vector3.ZERO, Vector2(4.0, 4.0), Vector2i(20, 20), 0.0)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var source := ArrayMesh.new()
	source.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var bare: Array = []
	bare.resize(Mesh.ARRAY_MAX)
	bare[Mesh.ARRAY_VERTEX] = points
	bare[Mesh.ARRAY_INDEX] = index
	var shadow := ArrayMesh.new()
	shadow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bare)
	source.shadow_mesh = shadow
	var as_deep := ArrayMesh.new()
	var deep: Dictionary = {}
	for level: int in range(FarLevels.LEVELS_MOST):
		deep[float(level + 1)] = index.slice(0, index.size() - 3 * (level + 1))
	GpuReadback.add_surface(as_deep, Mesh.PRIMITIVE_TRIANGLES, bare, [], deep)
	var matching := source.duplicate() as ArrayMesh
	matching.shadow_mesh = as_deep
	var kept := FarLevels.with_levels(matching) as ArrayMesh
	check(kept != matching and kept.shadow_mesh == as_deep and (GpuReadback.copy(kept) as ArrayMesh).shadow_mesh == as_deep, "a shadow mesh with as many levels as the drawn mesh stays on it and on its copy")
	var made := FarLevels.with_levels(source) as ArrayMesh
	for pair: Array in [["made", made], ["copied", GpuReadback.copy(made) as ArrayMesh]]:
		var mesh: ArrayMesh = pair[1]
		check(FarLevels.has_own(mesh, 0), "the %s mesh with a shadow mesh has far levels" % pair[0])
		if mesh.shadow_mesh == null:
			continue
		var drawn: int = lods_of(mesh, 0)
		var cast: int = lods_of(mesh.shadow_mesh, 0)
		check(cast >= drawn, "the %s mesh's shadow surface has every level the drawn one has, or the shadow pass reads past its levels (%d of %d)" % [pair[0], cast, drawn])

func check_imported_level_counts() -> void:
	var scene := load("res://assets/house_parts/elven/gate-wide.glb") as PackedScene
	var root: Node = scene.instantiate()
	var mesh := (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh as ArrayMesh
	for read: ArrayMesh in [mesh, mesh.shadow_mesh]:
		var counts: PackedInt32Array = GpuReadback.level_counts(read)
		check(counts.size() == read.get_surface_count() and range(counts.size()).all(func(at: int) -> bool: return counts[at] == lods_of(read, at)) and counts[0] > 0, "an imported mesh's levels are counted from its file as the renderer holds them (%s)" % [counts])
	root.free()

func lods_of(mesh: Mesh, surface: int) -> int:
	return (RenderingServer.mesh_get_surface(mesh.get_rid(), surface).get("lods", []) as Array).size()

func check_seam_rule() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	var side: int = 22
	for patch: int in range(2):
		var from: int = points.size()
		for row: int in range(side):
			for column: int in range(side):
				points.append(Vector3((column + patch * (side - 1)) * 0.1, row * 0.1, 0.0))
				normals.append(Vector3.BACK)
				uvs.append(Vector2(patch * 0.6 + 0.4 * column / float(side - 1), row / float(side - 1)))
		for row: int in range(side - 1):
			for column: int in range(side - 1):
				var a: int = from + row * side + column
				index.append_array([a, a + side, a + 1, a + 1, a + side, a + side + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	for by_facing: bool in [true, false]:
		var levels: Dictionary = FarLevels.clustered(arrays, 4.2, by_facing)
		check(not levels.is_empty(), "a sheet of two atlas patches gets far levels (by facing %s)" % by_facing)
		for key: float in levels:
			var level: PackedInt32Array = levels[key]
			var across: int = 0
			for t: int in range(0, level.size(), 3):
				var left: bool = uvs[level[t]].x < 0.5
				if (uvs[level[t + 1]].x < 0.5) != left or (uvs[level[t + 2]].x < 0.5) != left:
					across += 1
			check(across == 0, "a far level's triangle keeps to its own patch of the texture: %d of %d cross (key %.3f, by facing %s)"
				% [across, level.size() / 3, key, by_facing])

func check_long_parts() -> void:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	add_sheet(points, uvs, index, Vector3(0.0, 0.0, 0.0), Vector2(4.0, 4.0), Vector2i(20, 20), 0.0)
	add_sheet(points, uvs, index, Vector3(0.0, 1.01, 2.01), Vector2(4.0, 0.001), Vector2i(40, 1), 0.5)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var source := ArrayMesh.new()
	source.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	check_parts_kept("a sheet with a thin plank beside it", FarLevels.with_levels(source))
	for path: String in ["res://assets/wallkits/mannish/door-leaf.glb", "res://assets/house_parts/door-leaf-left.glb"]:
		if ResourceLoader.exists(path):
			check_parts_kept(path, CaveKit.loaded("far_levels_smoke/parts/" + path, path))

func check_deck_cover() -> void:
	var mesh := CaveKit.loaded("far_levels_smoke/deck", DECK)
	var levelled: int = 0
	for surface: int in range(mesh.get_surface_count()):
		var levels: Dictionary = FarLevels.own_levels(mesh, surface)
		var points: PackedVector3Array = GpuReadback.arrays(mesh, surface)[Mesh.ARRAY_VERTEX]
		for key: float in levels:
			if key > DECK_LEVEL_MOST:
				continue
			levelled += 1
			var open: int = open_spots(points, levels[key] as PackedInt32Array)
			check(open <= DECK_SPOTS * DECK_SPOTS * DECK_OPEN_MOST, "a flet's boards close its deck at every level seen from within a kilometre (%d of %d spots open at key %.3f)" % [open, DECK_SPOTS * DECK_SPOTS, key])
	check(levelled > 0, "the flet's deck has far levels to look at")

func open_spots(points: PackedVector3Array, index: PackedInt32Array) -> int:
	var covered: Dictionary[Vector2i, bool] = {}
	for t: int in range(0, index.size(), 3):
		var corners: Array[Vector3] = [points[index[t]], points[index[t + 1]], points[index[t + 2]]]
		if minf(minf(corners[0].y, corners[1].y), corners[2].y) < DECK_BOARDS_FROM:
			continue
		var flat := PackedVector2Array()
		for corner: Vector3 in corners:
			flat.append((Vector2(corner.x, corner.z) + Vector2.ONE * DECK_HALF) / (2.0 * DECK_HALF) * DECK_SPOTS)
		var low := flat[0].min(flat[1]).min(flat[2]).floor()
		var high := flat[0].max(flat[1]).max(flat[2]).ceil()
		for x: int in range(maxi(int(low.x), 0), mini(int(high.x) + 1, DECK_SPOTS)):
			for z: int in range(maxi(int(low.y), 0), mini(int(high.y) + 1, DECK_SPOTS)):
				if Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, z + 0.5), flat[0], flat[1], flat[2]):
					covered[Vector2i(x, z)] = true
	return DECK_SPOTS * DECK_SPOTS - covered.size()

func add_sheet(points: PackedVector3Array, uvs: PackedVector2Array, index: PackedInt32Array, at: Vector3, size: Vector2, quads: Vector2i, patch: float) -> void:
	var from: int = points.size()
	for row: int in range(quads.y + 1):
		for column: int in range(quads.x + 1):
			var share := Vector2(column / float(quads.x), row / float(quads.y))
			points.append(at + Vector3(share.x * size.x, 0.0, share.y * size.y))
			uvs.append(Vector2(patch + share.x * 0.4, share.y))
	for row: int in range(quads.y):
		for column: int in range(quads.x):
			var a: int = from + row * (quads.x + 1) + column
			index.append_array([a, a + 1, a + quads.x + 1, a + 1, a + quads.x + 2, a + quads.x + 1])

func check_parts_kept(label: String, mesh: Mesh) -> void:
	var levelled: int = 0
	for surface: int in range(mesh.get_surface_count()):
		if not FarLevels.has_own(mesh, surface):
			continue
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var islands: PackedInt32Array = FarLevels.islands_of(arrays)
		var lengths: Dictionary[int, float] = FarLevels.lengths_of(arrays[Mesh.ARRAY_VERTEX], islands)
		var levels: Dictionary = (mesh.get_meta(GpuReadback.WHOLE) as Array)[surface]
		for key: float in levels:
			levelled += 1
			var kept: Dictionary[int, bool] = {}
			for at: int in levels[key] as PackedInt32Array:
				kept[islands[at]] = true
			var gone: int = 0
			for island: int in lengths:
				if lengths[island] > key * 1.01 and not kept.has(island):
					gone += 1
			check(gone == 0, "%s: a level keeps every part longer than its cell (%d gone at key %.3f)" % [label, gone, key])
	check(levelled > 0, "%s: has far levels to look at" % label)

func box_scene(size: Vector3) -> PackedScene:
	var box := BoxMesh.new()
	box.size = size
	var source := ArrayMesh.new()
	source.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
	var holder := Node3D.new()
	var piece := MeshInstance3D.new()
	piece.mesh = source
	holder.add_child(piece)
	piece.owner = holder
	var scene := PackedScene.new()
	scene.pack(holder)
	holder.free()
	return scene

func check_built_levels() -> void:
	for piece: String in ImportedPieces.column("lod"):
		var path: String = NatureMeshes.path_of(piece)
		if not path.begins_with("res://assets/house_parts/") or not ResourceLoader.exists(path):
			continue
		var drawn: Mesh = CaveKit.loaded("far_levels_smoke/" + piece, path)
		var wanted: Array = NatureMeshes.mesh(piece).get_meta(GpuReadback.WHOLE)
		var got: Array = drawn.get_meta(GpuReadback.WHOLE, [])
		check(got.size() == wanted.size() and (got[0] as Dictionary).keys() == (wanted[0] as Dictionary).keys(),
			"%s: a wall line and a gate draw the levels its row names" % piece)

func check_level_size() -> void:
	var measures: Dictionary[Vector3, float] = {Vector3(2.0, 0.1, 1.0): 2.0, Vector3(1.0, 0.1, 2.0): 2.0,
		Vector3(1.0, 3.0, 1.0): 3.0, Vector3(1.4, 1.0, 1.2): 1.0}
	for size: Vector3 in measures:
		var made: Mesh = NatureMeshes.from_scene(box_scene(size), {"lod": ["level"]}, {"level": box_scene(size)})
		var levels: Dictionary = (made.get_meta(GpuReadback.WHOLE) as Array)[0]
		var keys: Array = levels.keys()
		check(keys.size() == 1, "a mesh of %s is built with its one level (%d)" % [size, keys.size()])
		var distance: float = keys[0] if not keys.is_empty() else 0.0
		var wanted: float = measures[size] * DrawReach.lod_pixels() / NatureMeshes.LEVEL_PIXELS[0]
		check(is_equal_approx(distance, wanted), "a model of %s changes level by %.2f of its size: %.5f, wanted %.5f" % [size, measures[size], distance, wanted])

func check_levels_by_side() -> void:
	var size := Vector3(10.7, 6.568, 10.7)
	for by_side: bool in [false, true]:
		var made: Mesh = NatureMeshes.from_scene(box_scene(size), {"lod": ["level"], NatureMeshes.BY_SIDE: by_side}, {"level": box_scene(size)})
		var keys: Array = ((made.get_meta(GpuReadback.WHOLE) as Array)[0] as Dictionary).keys()
		var wanted: float = (size.x if by_side else size.y) * DrawReach.lod_pixels() / NatureMeshes.LEVEL_PIXELS[0]
		check(keys.size() == 1 and is_equal_approx(float(keys[0]), wanted), "a town with one tall tree changes level by its side only where its row says so (%s): %s, wanted %.5f" % [by_side, keys, wanted])
	check(TypedRead.flag(NatureMeshes.entry_of("lorien_small"), NatureMeshes.BY_SIDE), "Caras Galadhon changes level by its side")

func check_full_points() -> void:
	var near: Array = []
	near.resize(Mesh.ARRAY_MAX)
	near[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	near[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	near[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var far: Array = near.duplicate(true)
	far[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT * 9.0, Vector3.UP * 9.0])
	var made: ArrayMesh = NatureMeshes.with_lod_blocks([near], [[far]], [null], [Mesh.PRIMITIVE_TRIANGLES], [0.5], ["leaf"])
	var points: PackedVector3Array = NatureMeshes.full_points(made.surface_get_arrays(0))
	check(points == near[Mesh.ARRAY_VERTEX], "a trunk is found from the full model's points, not from its levels' (%d points)" % points.size())

func check_bias() -> void:
	var poses: Array = [Transform3D(Basis.from_scale(Vector3(0.5, 0.5, 0.5)), Vector3.ZERO), Transform3D(Basis.from_scale(Vector3(1.0, 2.5, 1.0)), Vector3.ONE)]
	check(is_equal_approx(FarLevels.bias_of(poses), 2.5), "a MultiMesh's lod_bias is its largest instance scale")
	check(is_equal_approx(FarLevels.bias_of([Transform3D(Basis.from_scale(Vector3(0.5, 0.5, 0.5)), Vector3.ZERO)]), 1.0), "never under 1")

func check_surround() -> void:
	var piece: String = "grass_large"
	if NatureMeshes.mesh(piece) == null:
		return
	var surround := InstanceSurround.new()
	surround.body = Node3D.new()
	surround.add_child(surround.body)
	surround.tufts.add_cover({piece: [Transform3D.IDENTITY, Transform3D(Basis.from_scale(Vector3.ONE * 1.5), Vector3(1.5, 0.0, 0.0))]})
	check(surround.body.get_child_count() == 1, "the surround's tufts are drawn in one batch (%d)" % surround.body.get_child_count())
	for child: Node in surround.body.get_children():
		var tufts := child as MultiMeshInstance3D
		var want: float = maxf(1.0, 1.5 * SurroundCover.size_of(piece))
		check(tufts != null and is_equal_approx(tufts.lod_bias, want), "the surround's tufts carry their largest piece's scale: %.2f" % want)
	surround.free()

func check_batches() -> void:
	var sized: Callable = func(scale: float) -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3(scale, 0.0, 0.0))
	var clutter: CoverClutterScript = CoverClutterScript.new()
	(clutter.get("_meshes") as Dictionary)["clump|one"] = BoxMesh.new()
	var cover: MultiMeshInstance3D = clutter.batch_of("clump|one", [[sized.call(12.0), Color(0, 0, 0, 0)], [sized.call(20.0), Color(0, 0, 0, 0)]])
	check(cover.multimesh.instance_count == 2 and is_equal_approx(cover.lod_bias, 20.0),
		"the ground cover's batch carries its largest piece's scale: %.2f" % cover.lod_bias)
	var instances := MultiMesh.new()
	instances.mesh = BoxMesh.new()
	var ringed: MultiMeshInstance3D = DrawReach.batch(instances, 3.0)
	check(ringed.multimesh == instances and is_equal_approx(ringed.lod_bias, 3.0), "a batch is born with its scale")
	DrawReach.far(ringed, 3.0, Rect2())
	check(is_equal_approx(ringed.lod_bias, 3.0), "the far ring takes a batch's scale once: %.2f" % ringed.lod_bias)
	DrawReach.tree(ringed, "near")
	check(ringed.get_child_count() == 1 and is_equal_approx((ringed.get_child(0) as GeometryInstance3D).lod_bias, 3.0),
		"a tree's shadow twin is drawn at the tree's own level")
	for made: Node in [clutter, cover, ringed]:
		made.free()
