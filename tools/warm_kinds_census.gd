extends RefCounted

const Avatars = preload("res://src/runtime/profile/avatar_catalogue.gd")
const ContainerView = preload("res://src/runtime/features/container_view.gd")
const ThornMeshes = preload("res://src/runtime/rooms/thorn_meshes.gd")
const FIGURE: String = ShaderWarmup.ON_FIGURES
const CATALOGUE: String = ShaderWarmup.ON_KITS
const WALK: String = ShaderWarmup.ON_WALKED
const ORDER: PackedStringArray = [FIGURE, CATALOGUE, WALK]
const VERSION: int = 3
const UNSEEN_MOST: int = 3
const OWNERS_UNDER: String = "res://src"
const ASK: String = "warm_drawn"

var root: Node
var warm: ShaderWarmup
var found: Dictionary[String, Dictionary] = {}
var dropped: PackedStringArray = []
var needs_dropped: PackedStringArray = []
var expired: PackedStringArray = []
var aged_unowned: PackedStringArray = []
var walks: int = 0
var owners: PackedStringArray = []
var _overs: Array[Dictionary] = []
var _owned_needs: Dictionary = {}
var _owned: Dictionary = {}
var unread: PackedStringArray = []
var warmed: Dictionary[String, String] = {}
var _bare: Dictionary[String, bool] = {}
var _carried: Dictionary[String, bool] = {}
var _worn: Dictionary[String, bool] = {}
var timings: Dictionary[String, int] = {}


static func shipped_of(source: String) -> Array[Dictionary]:
	var kinds: Array[Dictionary] = []
	var parsed: Variant = JsonFile.read(ShaderWarmup.SHIPPED)
	if not parsed is Dictionary:
		return kinds
	var walk: int = int((parsed as Dictionary).get("walks", 0))
	for entry: Variant in (parsed as Dictionary).get("kinds", []):
		if entry is Dictionary and str((entry as Dictionary).get("s", WALK)) == source:
			var kind: Dictionary = entry
			kinds.append({"m": str(kind["m"]), "f": int(kind.get("f", 0)), "p": int(kind.get("p", Mesh.PRIMITIVE_TRIANGLES)),
				"i": bool(kind.get("i", false)), "w": int(kind.get("w", walk))})
	return kinds


static func walks_shipped() -> int:
	var parsed: Variant = JsonFile.read(ShaderWarmup.SHIPPED)
	return int((parsed as Dictionary).get("walks", 0)) if parsed is Dictionary else 0


static func unseen_too_long(kind: Dictionary, walk: int) -> bool:
	return walk - int(kind.get("w", walk)) >= UNSEEN_MOST


static func walked_again(held: Array[Dictionary], seen: Array[Dictionary], walk: int) -> Array[Dictionary]:
	var last: Dictionary[String, Dictionary] = {}
	for kind: Dictionary in held:
		last[ShaderWarmup.kind_id(kind)] = kind
	for kind: Dictionary in seen:
		var again: Dictionary = kind.duplicate()
		again["w"] = walk
		last[ShaderWarmup.kind_id(kind)] = again
	var kinds: Array[Dictionary] = []
	kinds.assign(last.values())
	return kinds


static func unmakeable(kind: Dictionary) -> String:
	var id: String = str(kind["m"])
	if id.begins_with(ShaderWarmup.CODE):
		return "a shader made in code"
	if id.begins_with("res://") and not ResourceLoader.exists(id):
		return "no such shader"
	if id.begins_with(ShaderWarmup.STD) and ShaderWarmup.plain_from(id) == null:
		return "no such standard material"
	return ""


func held_set(under: Node, walked: Array[Dictionary], walk: int) -> String:
	root = under
	walks = walk
	warm = ShaderWarmup.new()
	var t0: int = Time.get_ticks_msec()
	figures()
	var t1: int = Time.get_ticks_msec()
	catalogues()
	var t2: int = Time.get_ticks_msec()
	drawn_by_owners()
	var t3: int = Time.get_ticks_msec()
	put_over()
	var t4: int = Time.get_ticks_msec()
	take_walked(walked, walk)
	var t5: int = Time.get_ticks_msec()
	timings["figures"] = t1 - t0
	timings["catalogues"] = t2 - t1
	timings["owners"] = t3 - t2
	timings["put_over"] = t4 - t3
	timings["walked"] = t5 - t4
	warm.free()
	return document()


func take_walked(walked: Array[Dictionary], walk: int) -> void:
	walks = walk
	for kind: Dictionary in walked:
		var id: String = ShaderWarmup.kind_id(kind)
		if not unseen_too_long(kind, walk):
			take(kind, WALK)
		elif not found.has(id):
			expired.append(id)
			if unmakeable(kind).is_empty() and not (material_only_kind(kind) and declares(str(kind["m"]))):
				aged_unowned.append(id)


func declares(material: String) -> bool:
	for id: String in found:
		if found[id]["s"] != WALK and str(found[id]["m"]) == material:
			return true
	return false


func write(path: String, text: String) -> Error:
	if not aged_unowned.is_empty():
		return ERR_UNAUTHORIZED
	var out := FileAccess.open(path, FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	out.store_string(text)
	out.close()
	return OK


func timing_summary() -> String:
	var parts: PackedStringArray = []
	for key: String in ["figures", "catalogues", "owners", "put_over", "walked"]:
		parts.append("%s=%.2fs" % [key, float(timings.get(key, 0)) / 1000.0])
	return " ".join(parts)


func figures() -> void:
	if ResourceLoader.exists(RetargetedBody.LIBRARY):
		figure(RetargetedBody.LIBRARY, false)
	var players: PackedStringArray = Avatars.new().bodies()
	var models: PackedStringArray = CreatureCatalogue.load_default().model_paths
	var first_view: String = ""
	if not players.is_empty():
		first_view = players[0]
		figure_view(first_view, true)
	elif not models.is_empty():
		first_view = models[0]
		figure_view(first_view, false)
	for path: String in players:
		if path != first_view:
			figure(path, true)
	for path: String in models:
		if path != first_view and not players.has(path):
			figure(path, false)


func figure_view(path: String, preview: bool) -> void:
	var view := EntityView.new()
	view.high_quality_preview = preview
	root.add_child(view)
	view.configure_creature({"model": path, "height": 1.8}, "")
	read_under(view, FIGURE)
	view.free()


func figure(path: String, preview: bool) -> void:
	if Silhouettes.is_path(path):
		figure_view(path, preview)
		return
	var resolved: String = BodyModel.texture_variant(path, preview)
	var scene: PackedScene = BodyModel.load_scene(resolved)
	if scene == null:
		unread.append("%s: creature model could not be loaded (%s)" % [path, resolved])
		return
	var body: Node = scene.instantiate()
	if body is GeometryInstance3D:
		read(body as GeometryInstance3D, FIGURE)
	read_under(body, FIGURE)
	body.free()


func catalogues() -> void:
	for piece: String in sorted(NatureKit.PIECES.keys() + ImportedPieces.rows().keys()):
		if ThornMeshes.supports(piece):
			kit_mesh(NatureMeshes.mesh(piece))
			continue
		var path: String = NatureMeshes.model_path(piece)
		if not path.is_empty() and ResourceLoader.exists(path):
			kit_mesh(NatureMeshes.from_scene(KitLoad.scene(path), NatureMeshes.making_entry(piece)))
	if TownKit.available():
		for piece: String in sorted(TownKit.PIECES.keys()):
			kit_mesh(TownKit.mesh(piece))
	for family: String in sorted(WallKits.packs().keys()):
		for piece: String in sorted(CaveKit.PIECES):
			kit_mesh(CaveKit.mesh(piece, family))
	for mesh: Mesh in LooseStone.meshes():
		kit_mesh(mesh)
	for look: String in sorted(WallPieces.MODELS.keys()):
		for piece: String in WallPieces.MODELS[look]:
			kit_mesh(WallPieces.model(piece, look))
	for look: String in sorted(WallPieces.COURSES.keys()):
		for piece: String in WallPieces.COURSES[look]:
			kit_mesh(WallPieces.course(piece, look))
	var items: String = ContainerView.MODELS.get_base_dir()
	for file: String in DirAccess.get_files_at(items):
		if file.get_extension() == "fbx":
			kit_mesh(ContainerView.model_mesh(file.get_basename()))


static func owner_scripts(folder: String, broken: PackedStringArray = []) -> Array[Script]:
	var found: Array[Script] = []
	for file: String in DirAccess.get_files_at(folder):
		var name: String = file.trim_suffix(".remap")
		if name.ends_with(".gd"):
			var path: String = folder.path_join(name)
			if FileAccess.file_exists(path) and not FileAccess.get_file_as_string(path).contains(ASK):
				continue
			var script := load(path) as Script
			if script == null:
				broken.append(path)
			elif asks(script):
				found.append(script)
	for under: String in DirAccess.get_directories_at(folder):
		found.append_array(owner_scripts(folder.path_join(under), broken))
	return found


static func asks(script: Script) -> bool:
	for method: Dictionary in script.get_script_method_list():
		if str(method["name"]) == ASK and int(method["flags"]) & METHOD_FLAG_STATIC:
			return true
	return false


func drawn_by_owners() -> void:
	var broken: PackedStringArray = []
	var asked: Array[Script] = owner_scripts(OWNERS_UNDER, broken)
	for path: String in broken:
		unread.append("%s does not load, so its %s is not asked" % [path, ASK])
	for script: Script in asked:
		owners.append(script.resource_path)
		for entry: Dictionary in script.call(ASK):
			read_entry(script, entry)


func read_entry(script: Script, entry: Dictionary) -> void:
	var piece: Node = entry.get("piece")
	if piece != null:
		root.add_child(piece)
		var pieces: Array[Node] = piece.find_children("*", "GeometryInstance3D", true, false)
		if piece is GeometryInstance3D:
			pieces.append(piece)
		var worn: bool = bool(entry.get("worn", false))
		for shape: Node in pieces:
			if worn and shape.get_parent() is FireView:
				continue
			for kind: Dictionary in warm.kinds_of(shape as GeometryInstance3D):
				take(kind, CATALOGUE, bool(entry.get("bare", false)))
				if worn:
					_worn[ShaderWarmup.kind_id(kind)] = true
				own_need(script, str(kind["m"]), entry)
		piece.free()
	elif entry.has("shader"):
		warmed_by(script, entry)
	elif entry.get("material") is Material and not PackedStringArray(entry.get("on", [])).is_empty():
		_overs.append(entry)
		own_need(script, ShaderWarmup.id_of(entry["material"]), entry)
	elif entry.get("look") is Callable and not PackedStringArray(entry.get("on", [])).is_empty():
		_overs.append(entry)
	else:
		unread.append("%s: %s" % [script.resource_path, entry])


func warmed_by(script: Script, entry: Dictionary) -> void:
	var path: String = str(entry["shader"])
	var how: String = str(entry.get("warmed", ""))
	if how.is_empty():
		unread.append("%s: %s names no way it is warmed" % [script.resource_path, path])
	elif ShaderCatalogue.mode_of(path) in [-1, Shader.MODE_SPATIAL]:
		unread.append("%s: %s is no shader file of another mode than spatial (a spatial one is held on its formats)" % [script.resource_path, path])
	else:
		warmed[path] = how


func own_need(script: Script, id: String, entry: Dictionary) -> void:
	_owned[id] = true
	if not entry.has("needs"):
		return
	if not entry["needs"] is Dictionary:
		unread.append("%s: needs of %s is not a table" % [script.resource_path, id])
		return
	var need: Dictionary = entry["needs"]
	if _owned_needs.has(id) and _owned_needs[id] != need:
		unread.append("%s: needs of %s differ from another owner's" % [script.resource_path, id])
		return
	_owned_needs[id] = need


func put_over() -> void:
	var paired: Dictionary[int, bool] = {}
	var drawn_over: Dictionary[String, bool] = {}
	var before: int = -1
	while found.size() != before:
		before = found.size()
		var formats: Dictionary[String, Dictionary] = {}
		for at: int in _overs.size():
			var entry: Dictionary = _overs[at]
			var on := PackedStringArray(entry["on"])
			for key: String in found:
				var kind: Dictionary = found[key]
				var under: bool = on.has(str(kind["m"])) or (rides(on, key) and not drawn_over.has(key) and not bare(key))
				if under and not str(kind["m"]).begins_with(ShaderWarmup.NODE):
					for id: String in passes_over(entry, str(kind["m"])):
						var over: Dictionary = {"m": id, "f": kind["f"], "p": kind["p"], "i": kind["i"]}
						formats[ShaderWarmup.kind_id(over)] = over
					paired[at] = true
		for over: Dictionary in formats.values():
			var key: String = ShaderWarmup.kind_id(over)
			if not found.has(key):
				drawn_over[key] = true
			take(over, CATALOGUE)
	for at: int in _overs.size():
		if not paired.has(at):
			var over: String = ShaderWarmup.id_of(_overs[at]["material"]) if _overs[at].has("material") else str(_overs[at]["look"])
			unread.append("%s on %s: drawn over nothing found" % [over, ", ".join(PackedStringArray(_overs[at]["on"]))])


func rides(on: PackedStringArray, key: String) -> bool:
	return on.has(str(found[key]["s"])) or (on.has(FIGURE) and _worn.has(key))


func passes_over(entry: Dictionary, under: String) -> PackedStringArray:
	if entry.has("material"):
		return [ShaderWarmup.id_of(entry["material"])]
	var ids: PackedStringArray = []
	var plain: BaseMaterial3D = ShaderWarmup.plain_from(under) if under.begins_with(ShaderWarmup.STD) else null
	if plain == null:
		return ids
	var look: Callable = entry["look"]
	var drawn: Material = look.call(plain)
	if drawn == plain:
		return ids
	var twin: String = ShaderWarmup.see_through_id(under)
	for step: int in range(8):
		if drawn == null:
			break
		var id: String = ShaderWarmup.id_of(drawn)
		if not id.is_empty() and id != twin:
			ids.append(id)
		drawn = drawn.next_pass
	return ids


func sorted(keys: Array) -> PackedStringArray:
	var names: PackedStringArray = []
	for key: Variant in keys:
		if not names.has(str(key)):
			names.append(str(key))
	names.sort()
	return names


func kit_mesh(mesh: Mesh) -> void:
	if mesh == null:
		return
	var own := MeshInstance3D.new()
	own.mesh = mesh
	read(own, CATALOGUE)
	var shaded := MeshInstance3D.new()
	shaded.mesh = mesh
	for surface: int in range(mesh.get_surface_count()):
		var source := mesh.surface_get_material(surface) as StandardMaterial3D
		if source != null:
			shaded.set_surface_override_material(surface, Palette.shade(source, Color.WHITE, 1.0))
	read(shaded, CATALOGUE)
	own.free()
	shaded.free()


func read_under(node: Node, source: String) -> void:
	for piece: Node in node.find_children("*", "GeometryInstance3D", true, false):
		read(piece as GeometryInstance3D, source)


func read(piece: GeometryInstance3D, source: String) -> void:
	for kind: Dictionary in warm.kinds_of(piece):
		take(kind, source)


func bare(key: String) -> bool:
	return _bare.has(key) and not _carried.has(key)


func take(kind: Dictionary, source: String, owner_bare: bool = false) -> void:
	var id: String = ShaderWarmup.kind_id(kind)
	if owner_bare:
		_bare[id] = true
	elif source != WALK:
		_carried[id] = true
	if found.has(id):
		return
	var why: String = unmakeable(kind)
	if not why.is_empty():
		var line: String = "%s (%s)" % [id, why]
		if not dropped.has(line):
			dropped.append(line)
		return
	found[id] = {"m": str(kind["m"]), "f": int(kind["f"]), "p": int(kind["p"]), "i": bool(kind["i"]), "s": source}
	if source == WALK:
		found[id]["w"] = int(kind.get("w", walks))


func needs() -> Dictionary:
	var kept: Dictionary = {}
	var table: Dictionary = ShaderWarmup.read_needs(ShaderWarmup.SHIPPED)
	for id: String in _owned:
		table.erase(id)
	table.merge(_owned_needs, true)
	var names: Array = table.keys()
	names.sort()
	for path: Variant in names:
		if ResourceLoader.exists(str(path)):
			kept[str(path)] = table[path]
		else:
			needs_dropped.append(str(path))
	return kept


func owned_needs() -> Dictionary:
	var each: Dictionary = {}
	for id: String in _owned:
		each[id] = _owned_needs.get(id)
	return each


func document() -> String:
	var table: Dictionary = needs()
	var need_lines: PackedStringArray = []
	for path: String in table:
		need_lines.append("\t\t%s: %s" % [JSON.stringify(path), JSON.stringify(table[path], "", true)])
	var lines: PackedStringArray = []
	for source: String in ORDER:
		var ids: Array[String] = []
		for id: String in found:
			if found[id]["s"] == source:
				ids.append(id)
		ids.sort()
		for id: String in ids:
			lines.append("\t\t" + JSON.stringify(found[id], "", false))
	return "{\n\t\"version\": %d,\n\t\"walks\": %d,\n\t\"needs\": {\n%s\n\t},\n\t\"kinds\": [\n%s\n\t]\n}\n" % [VERSION, walks,
		",\n".join(need_lines), ",\n".join(lines)]


func counts() -> String:
	var by: Dictionary[String, int] = {}
	for id: String in found:
		var source: String = found[id]["s"]
		by[source] = by.get(source, 0) + 1
	var words: PackedStringArray = []
	for source: String in ORDER:
		words.append("%s %d" % [source, by.get(source, 0)])
	return ", ".join(words)


static func material_only_kind(kind: Dictionary) -> bool:
	return int(kind["f"]) == ShaderWarmup.ANY_FORMAT and not str(kind["m"]).begins_with(ShaderWarmup.NODE)


func walk_only() -> PackedStringArray:
	var declared: Dictionary[String, bool] = {}
	for id: String in found:
		if found[id]["s"] != WALK:
			declared[str(found[id]["m"])] = true
	var alone: PackedStringArray = aged_unowned.duplicate()
	for id: String in found:
		var kind: Dictionary = found[id]
		if kind["s"] == WALK and not (material_only_kind(kind) and declared.has(str(kind["m"]))):
			alone.append(id)
	alone.sort()
	return alone


func material_only() -> PackedStringArray:
	var observed: PackedStringArray = []
	for id: String in found:
		if found[id]["s"] == WALK and material_only_kind(found[id]):
			observed.append(str(found[id]["m"]))
	observed.sort()
	return observed


func shader_files_unheld(under: String = ShaderCatalogue.UNDER) -> PackedStringArray:
	var held: Dictionary[String, bool] = {}
	for id: String in found:
		held[str(found[id]["m"])] = true
	var files: PackedStringArray = []
	for path: String in ShaderCatalogue.spatial(under):
		if not held.has(path):
			files.append(path)
	return files


func shader_files_unwarmed(under: String = ShaderCatalogue.UNDER) -> PackedStringArray:
	var files: PackedStringArray = []
	for path: String in ShaderCatalogue.not_spatial(under):
		if not warmed.has(path) and not WarmFirst.covers(path):
			files.append(path)
	return files
