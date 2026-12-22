# tier: map
extends "res://tests/test_support.gd"

const Census = preload("res://tools/warm_kinds_census.gd")
const FIXTURE: String = "user://warm_kinds_fixture"

var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var census := Census.new()
	var text: String = census.held_set(root, Census.shipped_of(Census.WALK), Census.walks_shipped())
	check(FileAccess.get_file_as_string(ShaderWarmup.SHIPPED) == text,
		"data/render/warm_kinds.json is what the figures, catalogues and owners give (%s): else run tools/warm_kinds.sh and commit it" % census.counts())
	check(census.dropped.is_empty(), "every held kind can be made: %s" % ", ".join(census.dropped))
	check(census.needs_dropped.is_empty(), "every need names a shader: %s" % ", ".join(census.needs_dropped))
	check(not census.owners.is_empty(), "the owners that draw outside the figures and catalogues are asked (%s)" % Census.ASK)
	check(census.unread.is_empty(), "every owner's %s entry is a piece, or a material on what was found: %s" % [Census.ASK, ", ".join(census.unread)])
	var alone: PackedStringArray = census.walk_only()
	check(alone.is_empty(), "every material held has an owner or a catalogue that draws it, none the walk alone (%s, ShaderWarmup.%s): %s" % [Census.ASK, "ON_WALKED", ", ".join(alone)])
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
	gate_on_a_tree()
	walks_expire()
	walk_alone_named()
	bare_carries_nothing()
	print("warm_kinds_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)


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
	var text: String = census.held_set(root, held, 1 + Census.UNSEEN_MOST)
	check(census.expired.has(ShaderWarmup.kind_id(leaves)) and not census.found.has(ShaderWarmup.kind_id(leaves))
		and text.contains("\"walks\": %d," % (1 + Census.UNSEEN_MOST)), "the held set leaves it out and counts the walks")


func walk_alone_named() -> void:
	var census := Census.new()
	census.found.assign({"a": {"m": "walked", "s": Census.WALK}, "b": {"m": "owned", "s": Census.CATALOGUE},
		"c": {"m": "owned", "s": Census.WALK}, "d": {"m": "worn", "s": Census.FIGURE}})
	check(census.walk_only() == PackedStringArray(["walked"]), "a material only the walk holds is named, one an owner also draws is not")


func bare_carries_nothing() -> void:
	var census := Census.new()
	var files: Array[String] = ShaderCatalogue.spatial()
	var bare: Dictionary = {"m": files[0], "f": Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false, "s": Census.CATALOGUE}
	var kit: Dictionary = {"m": files[1], "f": Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_COLOR, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false, "s": Census.CATALOGUE}
	census.found.assign({ShaderWarmup.kind_id(bare): bare, ShaderWarmup.kind_id(kit): kit})
	census._bare[ShaderWarmup.kind_id(bare)] = true
	census._overs.append({"material": MaterialLibrary.shaded(load(files[2]) as Shader), "on": [Census.CATALOGUE]})
	census.put_over()
	var formats: Array[int] = []
	for key: String in census.found:
		if str(census.found[key]["m"]) == files[2]:
			formats.append(int(census.found[key]["f"]))
	check(formats.size() == 1 and formats[0] == int(kit["f"]), "an over on the catalogues rides a catalogue's format, not a piece its owner says nothing is drawn over: %s" % [formats])


func gate_on_a_tree() -> void:
	var deep: String = FIXTURE.path_join("new_folder/deeper")
	DirAccess.make_dir_recursive_absolute(deep)
	var plant: String = deep.path_join("plant.gdshader")
	var sky: String = FIXTURE.path_join("plant_sky.gdshader")
	for written: Array in [[plant, "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(1.0); }\n"], [sky, "shader_type sky;\nvoid sky() { COLOR = vec3(0.5); }\n"]]:
		var file := FileAccess.open(str(written[0]), FileAccess.WRITE)
		file.store_string(str(written[1]))
		file.close()
	var census := Census.new()
	var both: Array[String] = [plant, sky]
	check(ShaderCatalogue.files(FIXTURE) == both, "the catalogue finds every shader file under a tree, nested folders too: %s" % [ShaderCatalogue.files(FIXTURE)])
	check(census.shader_files_unheld(FIXTURE) == PackedStringArray([plant]), "a spatial shader in a new folder that nobody draws is named: %s" % census.shader_files_unheld(FIXTURE))
	check(census.shader_files_unwarmed(FIXTURE) == PackedStringArray([sky]), "a sky shader no owner declares is named: %s" % census.shader_files_unwarmed(FIXTURE))
	census.warmed_by(get_script(), {"shader": plant, "warmed": "said"})
	census.warmed_by(get_script(), {"shader": sky})
	check(census.unread.size() == 2 and census.warmed.is_empty(), "a spatial file cannot be declared warmed, nor a file without saying how: %s" % census.unread)
	census.found["plant"] = {"m": plant, "f": Mesh.ARRAY_FORMAT_VERTEX, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false, "s": Census.CATALOGUE}
	census.warmed_by(get_script(), {"shader": sky, "warmed": "drawn as the sky"})
	check(census.shader_files_unheld(FIXTURE).is_empty() and census.shader_files_unwarmed(FIXTURE).is_empty(),
		"held on a format and declared warmed, neither is named")
	for path: String in [plant, sky]:
		DirAccess.remove_absolute(path)
	for folder: String in [deep, deep.get_base_dir(), FIXTURE]:
		DirAccess.remove_absolute(folder)
