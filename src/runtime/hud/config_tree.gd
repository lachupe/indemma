class_name ConfigTree
extends RefCounted

const SYSTEM: String = "res://data/config/system"
const TEMPLATES: String = "res://data/config/templates"
const FOLDER: String = "config"
const CORE: String = "core"
const INCLUDES: String = "include"
const CHARACTERS: String = "characters"
const MAX_DEPTH: int = 8
const MIRROR_HEADER: String = "# A copy of what this release ships, here to read and compare. The game never reads this file and writes it\n" \
	+ "# again when the release changes: an edit here is lost. Your own lines go in core.txt and characters/NAME.txt.\n"

var root: String = ""
var notices: PackedStringArray = []

static var _system: Array[InputProfile] = []

func _init(user_root: String = "") -> void:
	root = user_root

static func valid(name: String) -> bool:
	return not name.is_empty() and InputProfile.slug(name) == name and not (name[0] >= "0" and name[0] <= "9")

static func folder(user_root: String) -> String:
	return user_root.path_join(FOLDER)

static func core_path(user_root: String) -> String:
	return folder(user_root).path_join(CORE + ".txt")

static func character_path(user_root: String, character: String) -> String:
	return folder(user_root).path_join(CHARACTERS).path_join(InputProfile.slug(character) + ".txt")

static func own_include_path(user_root: String, name: String) -> String:
	return folder(user_root).path_join(INCLUDES).path_join(name + ".txt")

static func template_path(class_id: String) -> String:
	return TEMPLATES.path_join(CHARACTERS).path_join(class_id + ".txt")

func include_path(name: String) -> String:
	if not valid(name):
		return ""
	if not root.is_empty() and FileAccess.file_exists(own_include_path(root, name)):
		return own_include_path(root, name)
	var shipped: String = SYSTEM.path_join(INCLUDES).path_join(name + ".txt")
	return shipped if FileAccess.file_exists(shipped) else ""

static func files_under(base: String, inside: String = "") -> PackedStringArray:
	var out: PackedStringArray = []
	var here: String = base.path_join(inside) if not inside.is_empty() else base
	var names: PackedStringArray = DirAccess.get_files_at(here)
	names.sort()
	for name: String in names:
		if name.ends_with(".txt"):
			out.append(inside.path_join(name) if not inside.is_empty() else name)
	var folders: PackedStringArray = DirAccess.get_directories_at(here)
	folders.sort()
	for name: String in folders:
		out.append_array(files_under(base, inside.path_join(name) if not inside.is_empty() else name))
	return out

static func system() -> Array[InputProfile]:
	if _system.is_empty():
		var layer := InputProfile.new()
		layer.name = "system"
		layer.path = SYSTEM
		var names: PackedStringArray = DirAccess.get_files_at(SYSTEM)
		names.sort()
		for name: String in names:
			if name.ends_with(".txt"):
				for line: String in layer.read_text(FileAccess.get_file_as_string(SYSTEM.path_join(name)), name):
					push_warning("%s: %s" % [SYSTEM, line])
		var shipped := ConfigTree.new()
		_system = shipped._lay(layer, null, [], {})
		for line: String in shipped.notices:
			push_warning("shipped config: " + line)
	return _system

func read_core() -> InputProfile:
	var layer := InputProfile.new()
	_read(layer, core_path(root))
	return layer

func read_character(character: String) -> InputProfile:
	var layer := InputProfile.new(character)
	if not character.is_empty():
		_read(layer, character_path(root, character))
	return layer

func _read(layer: InputProfile, path: String) -> void:
	layer.path = path
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		notices.append("%s: cannot be read (%s)" % [path, error_string(FileAccess.get_open_error())])
		return
	layer.clear()
	notices.append_array(layer.read_text(file.get_as_text(), path.get_file()))

func laid(core: InputProfile, character: InputProfile) -> Array[InputProfile]:
	var seen: Dictionary[String, bool] = {}
	for layer: InputProfile in system():
		if layer.name.begins_with("include:"):
			seen[layer.name.trim_prefix("include:")] = true
	var top: InputProfile = core if character == null or character.character.is_empty() else character
	return _lay(top, core, [], seen)

func _lay(file: InputProfile, core: InputProfile, chain: Array[String], seen: Dictionary[String, bool]) -> Array[InputProfile]:
	var out: Array[InputProfile] = []
	var over: Array[InputProfile] = []
	var names: Array = file.includes.keys()
	var order: Array = range(names.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var by: int = file.includes[names[a]] - file.includes[names[b]]
		return by < 0 if by != 0 else a < b)
	for at: int in order:
		var name: String = names[at]
		var made: InputProfile = _included(file, name, core, chain, seen)
		if made == null:
			continue
		var deeper: Array[String] = chain.duplicate()
		deeper.append(name)
		var before: PackedStringArray = file.keys_before(file.includes[name])
		for layer: InputProfile in _lay(made, core, deeper, seen):
			out.append(layer)
			var wins: InputProfile = layer.only(before)
			if wins != null:
				over.append(wins)
	out.append(file)
	out.append_array(over)
	return out

func _included(file: InputProfile, name: String, core: InputProfile, chain: Array[String], seen: Dictionary[String, bool]) -> InputProfile:
	if name in chain or (name == CORE and file == core):
		notices.append("%s: #include %s is a cycle (%s > %s), skipped" % [file.name, name, " > ".join(chain), name])
		return null
	if seen.has(name):
		return null
	if chain.size() >= MAX_DEPTH:
		notices.append("%s: #include %s is more than %d includes deep, skipped" % [file.name, name, MAX_DEPTH])
		return null
	if name == CORE and core != null:
		seen[name] = true
		return core
	var path: String = include_path(name)
	if path.is_empty():
		notices.append("%s: #include %s: no include file of that name (%s, %s), skipped" % [file.name, name,
			own_include_path(root, name) if not root.is_empty() else "-", SYSTEM.path_join(INCLUDES).path_join(name + ".txt")])
		return null
	seen[name] = true
	var made := InputProfile.new()
	made.name = "include:" + name
	made.under = file.under if not file.under.is_empty() else file.name
	made.path = path
	notices.append_array(made.read_text(FileAccess.get_file_as_string(path), path.get_file()))
	return made

func save(layer: InputProfile) -> PackedStringArray:
	if ScriptRun.refuses(root, "ConfigTree"):
		return PackedStringArray(["%s: a script run may not write the player's rules (FIX.697)" % root])
	if layer.name.begins_with("include:") or layer.name == "system":
		return PackedStringArray(["%s is read only: its lines are changed in core.txt or a character's file" % layer.name])
	var path: String = core_path(root) if layer.character.is_empty() else character_path(root, layer.character)
	layer.path = path
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var text: String = layer.written_over(FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "")
	var written: Error = AtomicFile.write_text(path, text)
	if written != OK:
		return PackedStringArray(["%s: cannot be written (%s)" % [path, error_string(written)]])
	layer.note_lines(text)
	return PackedStringArray()

static func mirror(user_root: String) -> PackedStringArray:
	var written: PackedStringArray = []
	if ScriptRun.refuses(user_root, "ConfigTree"):
		return written
	for pair: Array in [[SYSTEM, "system"], [TEMPLATES, "templates"]]:
		var into: String = folder(user_root).path_join(str(pair[1]))
		var shipped: PackedStringArray = files_under(str(pair[0]))
		for name: String in shipped:
			var text: String = MIRROR_HEADER + FileAccess.get_file_as_string(str(pair[0]).path_join(name))
			var path: String = into.path_join(name)
			if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path) == text:
				continue
			DirAccess.make_dir_recursive_absolute(path.get_base_dir())
			if AtomicFile.write_text(path, text) == OK:
				written.append(path)
		for name: String in files_under(into):
			if name not in shipped:
				DirAccess.remove_absolute(into.path_join(name))
	return written

static func start_character(user_root: String, character: String, class_id: String, kinds: Array[String] = InputProfile.KINDS,
		from_character: String = "") -> PackedStringArray:
	var written: PackedStringArray = []
	if character.is_empty() or ScriptRun.refuses(user_root, "ConfigTree"):
		return written
	var core: String = core_path(user_root)
	DirAccess.make_dir_recursive_absolute(character_path(user_root, character).get_base_dir())
	if not FileAccess.file_exists(core) and AtomicFile.write_text(core, FileAccess.get_file_as_string(TEMPLATES.path_join(CORE + ".txt"))) == OK:
		written.append(core)
	var into: String = character_path(user_root, character)
	if FileAccess.file_exists(into):
		return written
	var from: String = character_path(user_root, from_character) if not from_character.is_empty() else ""
	if from.is_empty() or from == into or not FileAccess.file_exists(from):
		from = template_path(class_id) if valid(class_id) else ""
	var body: String = InputProfile.only_kinds(FileAccess.get_file_as_string(from), kinds) if not from.is_empty() and FileAccess.file_exists(from) else ""
	if AtomicFile.write_text(into, "#include %s\n%s" % [CORE, body]) == OK:
		written.append(into)
	return written
