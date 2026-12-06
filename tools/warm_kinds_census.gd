extends RefCounted

const Races = preload("res://src/runtime/profile/profile_races.gd")
const ContainerView = preload("res://src/runtime/features/container_view.gd")
const WeaponProps = preload("res://src/runtime/bodies/weapon_props.gd")
const ORDER: PackedStringArray = [ShaderWarmup.FIGURE, ShaderWarmup.CATALOGUE, ShaderWarmup.ROOM, ShaderWarmup.WALKED,
	ShaderWarmup.TWIN]
const ROOMS_A_CLEAR: int = 250
const ROOMS_A_FRAME: int = 10
const ROOMS_A_LINE: int = 1000
const SPATIAL: String = "shader_type spatial"

var root: Node
var warm: ShaderWarmup
var found: Dictionary[String, Dictionary] = {}
var dropped: PackedStringArray = []


static func shipped_of(source: String) -> Array[Dictionary]:
	var kinds: Array[Dictionary] = []
	for kind: Dictionary in ShaderWarmup.read_file(ShaderWarmup.SHIPPED):
		if kind["s"] == source:
			kinds.append(kind)
	return kinds


func held_set(under: Node, rooms: Array[Dictionary], walked: Array[Dictionary]) -> String:
	root = under
	warm = ShaderWarmup.new()
	figures()
	catalogues()
	for kind: Dictionary in rooms:
		take(kind, ShaderWarmup.ROOM)
	for kind: Dictionary in walked:
		take(kind, ShaderWarmup.WALKED)
	twins()
	warm.free()
	return document()


static func room_kinds(window: MapWindow) -> Array[Dictionary]:
	var reader := ShaderWarmup.new()
	var seen: Dictionary[String, Dictionary] = {}
	var ids: Array[String] = []
	for id: Variant in window.catalogue.rooms:
		if window.catalogue.drawn(str(id)):
			ids.append(str(id))
	ids.sort()
	var built: int = 0
	var began: int = Time.get_ticks_msec()
	for id: String in ids:
		if room_read(window, id, reader, seen):
			SpiderComfort.ladybirds = true
			room_read(window, id, reader, seen)
			SpiderComfort.ladybirds = false
		built += 1
		if built % ROOMS_A_FRAME == 0:
			await window.get_tree().process_frame
		if built % ROOMS_A_CLEAR == 0:
			MaterialLibrary.clear()
		if built % ROOMS_A_LINE == 0:
			var memory: Dictionary = ProcessMemory.read()
			print("warm_kinds: rooms %d of %d, %d s, %d kinds, rss %.0f MB" % [built, ids.size(),
				(Time.get_ticks_msec() - began) / 1000, seen.size(), float(memory["rss_mb"])])
	reader.free()
	var kinds: Array[Dictionary] = []
	for id: String in seen:
		kinds.append(seen[id])
	return kinds


static func room_read(window: MapWindow, id: String, reader: ShaderWarmup, seen: Dictionary[String, Dictionary]) -> bool:
	var view: MapRoomView = window.make_room(id, {}, window.active_frame, false, true)
	var spiders: bool = false
	for piece: Node in view.find_children("*", "", true, false):
		spiders = spiders or piece.is_in_group(SpiderComfort.GROUP)
		if piece is GeometryInstance3D:
			for kind: Dictionary in reader.kinds_of(piece as GeometryInstance3D):
				var kind_id: String = ShaderWarmup.kind_id(kind)
				if not seen.has(kind_id):
					seen[kind_id] = kind
					print("warm_kinds: room %s draws %s" % [id, kind_id])
	view.get_parent().remove_child(view)
	view.free()
	return spiders


func walk_only() -> PackedStringArray:
	var ids: PackedStringArray = []
	for id: String in found:
		if found[id]["s"] == ShaderWarmup.WALKED:
			ids.append(id)
	ids.sort()
	return ids


func shader_files_unheld() -> PackedStringArray:
	var held: Dictionary[String, bool] = {}
	for id: String in found:
		held[str(found[id]["m"])] = true
	var files: PackedStringArray = []
	for path: String in spatial_shader_files("res://src"):
		if not held.has(path):
			files.append(path)
	files.sort()
	return files


static func spatial_shader_files(folder: String) -> PackedStringArray:
	var files: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		var path: String = folder.path_join(file)
		if file.get_extension() == "gdshader" and FileAccess.get_file_as_string(path).contains(SPATIAL):
			files.append(path)
	for sub: String in DirAccess.get_directories_at(folder):
		files.append_array(spatial_shader_files(folder.path_join(sub)))
	return files


func figures() -> void:
	var catalogue: CreatureCatalogue = CreatureCatalogue.load_default()
	var races := Races.new()
	var players: PackedStringArray = []
	for entry: Dictionary in races.races:
		for body: String in races.bodies(str(entry.get("id", ""))):
			if not players.has(body):
				players.append(body)
	for path: String in players:
		figure(path, true)
	for path: String in catalogue.model_paths:
		figure(path, false)


func figure(path: String, preview: bool) -> void:
	var view := EntityView.new()
	view.high_quality_preview = preview
	root.add_child(view)
	view.configure_creature({"model": path, "height": 1.8}, "")
	read_under(view, ShaderWarmup.FIGURE)
	view.free()
	MaterialLibrary.clear()


func catalogues() -> void:
	for piece: String in pieces_of(NatureKit.PIECES.keys() + NatureKit.imported_pieces().keys()):
		var path: String = NatureKit.path_of(piece)
		if not path.is_empty() and ResourceLoader.exists(path):
			kit_mesh(NatureKit.from_scene(KitLoad.scene(path), NatureKit.making_entry(piece)))
	if TownKit.available():
		for piece: String in pieces_of(TownKit.PIECES.keys()):
			kit_mesh(TownKit.mesh(piece))
	for family: String in CaveKit.FAMILIES:
		for piece: String in pieces_of(CaveKit.PIECES.keys()):
			kit_mesh(CaveKit.mesh(piece, family))
	for look: String in WallPieces.MODELS:
		for piece: String in WallPieces.MODELS[look]:
			kit_mesh(WallPieces.model(piece, look))
	for look: String in WallPieces.COURSES:
		for piece: String in WallPieces.COURSES[look]:
			kit_mesh(WallPieces.course(piece, look))
	var items: String = ContainerView.MODELS.get_base_dir()
	for file: String in DirAccess.get_files_at(items):
		if file.get_extension() == "fbx":
			kit_mesh(ContainerView.model_mesh(file.get_basename()))
	weapons()


func pieces_of(keys: Array) -> PackedStringArray:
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
	read(own, ShaderWarmup.CATALOGUE)
	var shaded := MeshInstance3D.new()
	shaded.mesh = mesh
	for surface: int in range(mesh.get_surface_count()):
		shaded.set_surface_override_material(surface, Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, Color.WHITE, 1.0))
	read(shaded, ShaderWarmup.CATALOGUE)
	own.free()
	shaded.free()


func weapons() -> void:
	var table: Dictionary = WeaponProps.data()
	var names: PackedStringArray = pieces_of(TypedRead.dict(table, "models").keys() + TypedRead.dict(table, "kits").keys())
	for name: String in names:
		var prop := Node3D.new()
		root.add_child(prop)
		if WeaponProps.add_model(prop, name, name):
			read_under(prop, ShaderWarmup.CATALOGUE)
		prop.free()


func read_under(node: Node, source: String) -> void:
	for piece: Node in node.find_children("*", "GeometryInstance3D", true, false):
		read(piece as GeometryInstance3D, source)


func read(piece: GeometryInstance3D, source: String) -> void:
	for kind: Dictionary in warm.kinds_of(piece):
		take(kind, source)


func take(kind: Dictionary, source: String) -> void:
	var id: String = ShaderWarmup.kind_id(kind)
	if found.has(id):
		return
	var why: String = ShaderWarmup.unmakeable(kind)
	if not why.is_empty():
		if not dropped.has(id):
			dropped.append("%s (%s)" % [id, why])
		return
	found[id] = {"m": str(kind["m"]), "f": int(kind["f"]), "p": int(kind["p"]), "i": bool(kind["i"]), "s": source}


func twins() -> void:
	var bases: Array[Dictionary] = []
	for id: String in found:
		var kind: Dictionary = found[id]
		if kind["s"] != ShaderWarmup.TWIN and not bool(kind["i"]):
			bases.append(kind)
	for kind: Dictionary in bases:
		var material: Material = ShaderWarmup.material_of(str(kind["m"]))
		if material == null:
			continue
		for twin: Material in MaterialLibrary.twins_of(material):
			var drawn: Material = twin
			var passes: int = 0
			while drawn != null and passes < 8:
				passes += 1
				var twin_id: String = ShaderWarmup.id_of(drawn)
				if not twin_id.is_empty():
					take({"m": twin_id, "f": kind["f"], "p": kind["p"], "i": kind["i"]}, ShaderWarmup.TWIN)
				drawn = drawn.next_pass


func document() -> String:
	var lines: PackedStringArray = []
	for source: String in ORDER:
		var ids: Array[String] = []
		for id: String in found:
			if found[id]["s"] == source:
				ids.append(id)
		ids.sort()
		for id: String in ids:
			lines.append("\t\t" + JSON.stringify(found[id], "", false))
	return "{\n\t\"version\": 2,\n\t\"kinds\": [\n%s\n\t]\n}\n" % ",\n".join(lines)


func counts() -> String:
	var by: Dictionary[String, int] = {}
	for id: String in found:
		var source: String = found[id]["s"]
		by[source] = by.get(source, 0) + 1
	var words: PackedStringArray = []
	for source: String in ORDER:
		words.append("%s %d" % [source, by.get(source, 0)])
	return ", ".join(words)
