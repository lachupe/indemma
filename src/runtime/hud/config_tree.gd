class_name ConfigTree
extends RefCounted

signal saved(answer: RuleSave.Answer)
signal settled

const SYSTEM: String = "res://data/config/system"
const TEMPLATES: String = "res://data/config/templates"
const FOLDER: String = "config"
const CORE: String = "core"
const INCLUDES: String = "include"
const CHARACTERS: String = "characters"
const IMPORTS: String = "import"
const EMPTY_CORE: String = "# Shared by all your characters. Your own lines go here, in Settings › Client Settings or by hand.\n"
const UNREADABLE: String = ":-1"
const MAX_DEPTH: int = 8
const MIRROR_HEADER: String = "# A copy of what this release ships, here to read and compare. The game never reads this file and writes it\n" \
	+ "# again when the release changes: an edit here is lost. Your own lines go in core.txt and characters/NAME.txt.\n"

var root: String = "":
	set(value):
		if value != root:
			root = value
			forget()
var notices: PackedStringArray = []
var _shipped: Array[InputProfile] = []
var _kept: Dictionary[String, InputProfile] = {}
var _faults: Dictionary[String, PackedStringArray] = {}
var _asked: Dictionary[String, bool] = {}
var _saves: Dictionary[String, RuleSave] = {}

func _init(user_root: String = "") -> void:
	root = user_root
	ready_parsers()

static func ready_parsers() -> void:
	LineFates.load_native()

static func valid(name: String) -> bool:
	return not name.is_empty() and InputProfile.slug(name) == name and not (name[0] >= "0" and name[0] <= "9")

static func folder(user_root: String) -> String:
	return user_root.path_join(FOLDER)

static func automated_path(user_root: String, path: String, writing: bool) -> String:
	var base: String = ProjectSettings.globalize_path(folder(user_root)).replace("\\", "/").simplify_path()
	var target: String = ProjectSettings.globalize_path(path).replace("\\", "/").simplify_path()
	if not target.begins_with(base + "/"):
		return ""
	var current: String = base.get_base_dir()
	for part: String in target.trim_prefix(current + "/").split("/"):
		if part.is_empty() or ":" in part or part.strip_edges() in [".", ".."]:
			return ""
		var parent := DirAccess.open(current)
		if parent == null and DirAccess.dir_exists_absolute(current):
			return ""
		current = current.path_join(part)
		if parent != null and (parent.is_link(current) or (writing and current == target and parent.is_link(AtomicFile.staging_path(target)))):
			return ""
	return target

static func core_path(user_root: String) -> String:
	return folder(user_root).path_join(CORE + ".txt")

static func character_path(user_root: String, character: String) -> String:
	return folder(user_root).path_join(CHARACTERS).path_join(InputProfile.slug(character) + ".txt")

static func own_include_path(user_root: String, name: String) -> String:
	return folder(user_root).path_join(INCLUDES).path_join(name + ".txt")

static func template_path(class_id: String) -> String:
	return TEMPLATES.path_join(CHARACTERS).path_join(class_id + ".txt")

static func has(path: String) -> bool:
	return IoQueue.has_file(path)

static func text_at(path: String) -> String:
	return IoQueue.read_text(path)

static func wrote(path: String, text: String) -> bool:
	return IoQueue.write_replace(path, text) and holds(path, text)

static func holds(path: String, text: String) -> bool:
	return FileAccess.file_exists(path) and FileAccess.get_file_as_string(path) == text

static func whole_text(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var length: int = file.get_length()
	var bytes: PackedByteArray = file.get_buffer(length)
	return bytes.get_string_from_utf8() if bytes.size() == length else null

static func unread(path: String) -> String:
	return "%s cannot be read" % path.get_file()

static func stamp_of(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	return "%d%s" % [FileAccess.get_modified_time(path), ":%d" % file.get_length() if file != null else UNREADABLE]

func include_path(name: String) -> String:
	if not valid(name):
		return ""
	if not root.is_empty() and has(own_include_path(root, name)):
		return own_include_path(root, name)
	return ""

static func files_under(base: String, inside: String = "") -> PackedStringArray:
	var out: PackedStringArray = []
	var here: String = base.path_join(inside) if not inside.is_empty() else base
	if not DirAccess.dir_exists_absolute(here):
		return out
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

func system() -> Array[InputProfile]:
	if _shipped.is_empty():
		_shipped = read_system()
	var out: Array[InputProfile] = []
	out.assign(_shipped)
	return out

func forget() -> void:
	_kept.clear()
	_faults.clear()

func missing_paths() -> PackedStringArray:
	var out: PackedStringArray = []
	for name: String in _kept:
		if _kept[name] == null and not root.is_empty():
			out.append(own_include_path(root, name))
	return out

static func read_system() -> Array[InputProfile]:
	var layer := InputProfile.new()
	layer.name = Reactions.SYSTEM_LAYER
	layer.path = SYSTEM
	var names: PackedStringArray = DirAccess.get_files_at(SYSTEM)
	names.sort()
	for name: String in names:
		if name.ends_with(".txt"):
			for line: String in layer.read_text(FileAccess.get_file_as_string(SYSTEM.path_join(name)), name):
				push_warning("%s: %s" % [SYSTEM, line])
	var shipped := ConfigTree.new()
	var out: Array[InputProfile] = shipped.nested(layer, null, [], {})
	for line: String in shipped.notices:
		push_warning("shipped config: " + line)
	return out

func read_core() -> InputProfile:
	forget()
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
	if not has(path):
		return
	var text: String = text_at(path)
	if text.is_empty() and FileAccess.file_exists(path) and whole_text(path) == null:
		notices.append("%s: its rules are not in use" % unread(path))
		return
	layer.clear()
	layer.seen = text
	notices.append_array(layer.read_text(text, path.get_file()))

func laid(core: InputProfile, character: InputProfile) -> Array[InputProfile]:
	var seen: Dictionary[String, bool] = {}
	for layer: InputProfile in system():
		if layer.name.begins_with("include:"):
			seen[layer.name.trim_prefix("include:")] = true
	var top: InputProfile = core if character == null or character.character.is_empty() else character
	_asked.clear()
	var out: Array[InputProfile] = nested(top, core, [], seen)
	for name: String in _kept.keys():
		if not _asked.has(name):
			_kept.erase(name)
			_faults.erase(name)
	return out

func nested(file: InputProfile, core: InputProfile, chain: Array[String], seen: Dictionary[String, bool]) -> Array[InputProfile]:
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
		for layer: InputProfile in nested(made, core, deeper, seen):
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
	_asked[name] = true
	if not _kept.has(name):
		_kept[name] = _read_include(name)
	var made: InputProfile = _kept[name]
	if made == null:
		notices.append("%s: #include %s: no include file of that name (%s), skipped" % [file.name, name,
			own_include_path(root, name) if not root.is_empty() else "-"])
		return null
	seen[name] = true
	made.under = file.under if not file.under.is_empty() else file.name
	notices.append_array(_faults[name])
	return made

func _read_include(name: String) -> InputProfile:
	var path: String = include_path(name)
	if path.is_empty():
		return null
	var made := InputProfile.new()
	made.name = "include:" + name
	made.path = path
	made.seen = text_at(path)
	var faults: PackedStringArray = made.read_text(made.seen, path.get_file())
	faults.append_array(made.refuse_scripts(path.get_file()))
	_faults[name] = faults
	return made

func save(layer: InputProfile, then: Callable = Callable()) -> void:
	var path: String = own_path(layer)
	var refused := RuleSave.Answer.new()
	refused.path = path
	if ScriptRun.refuses(root, "ConfigTree"):
		refused.fail("%s: a script run may not write the player's rules (FIX.697)" % root)
	elif layer.name.begins_with("include:") or layer.name == "system":
		refused.fail("%s is read only: its lines are changed in core.txt or a character's file" % layer.name)
	if not refused.error.is_empty():
		if then.is_valid():
			then.call(refused)
		else:
			refused.said.append(refused.error)
		saved.emit(refused)
		return
	layer.path = path
	if _saves.has(path) and _saves[path].layer != layer:
		finish_one(path)
	if not _saves.has(path):
		_saves[path] = RuleSave.new(path, layer)
		_saves[path].answered.connect(_answered)
	_saves[path].ask(then)

func _answered(answer: RuleSave.Answer) -> void:
	saved.emit(answer)
	if not saving():
		settled.emit.call_deferred()

func saving(path: String = "") -> bool:
	for held: String in _saves:
		if (path.is_empty() or held == path) and _saves[held].saving():
			return true
	return false

func finish_one(path: String) -> void:
	if not _saves.has(path):
		return
	var held: RuleSave = _saves[path]
	while held.saving():
		IoQueue.settle(path)
		held.deliver()
	_saves.erase(path)

func finish() -> void:
	for path: String in _saves.keys():
		finish_one(path)

func own_path(layer: InputProfile) -> String:
	return core_path(root) if layer.character.is_empty() else character_path(root, layer.character)

func origin_path(layer: InputProfile, key: String = "") -> String:
	if layer.name != "system":
		return layer.path if layer.name.begins_with("include:") else own_path(layer)
	for name: String in files_under(SYSTEM):
		if ConfigText.places(FileAccess.get_file_as_string(SYSTEM.path_join(name))).has(key):
			return folder(root).path_join("system").path_join(name)
	return folder(root).path_join("system")

static func places_of(layer: InputProfile) -> Dictionary[String, Dictionary]:
	var out: Dictionary[String, Dictionary] = {}
	if layer.path == SYSTEM:
		for name: String in files_under(SYSTEM):
			out.merge(ConfigText.places(FileAccess.get_file_as_string(SYSTEM.path_join(name)), out.size()), true)
	else:
		out = ConfigText.places(layer.text_now())
	return out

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
			if has(path) and FileAccess.get_file_as_string(path) == text:
				continue
			IoQueue.replace(path, text)
			written.append(path)
		for name: String in files_under(into):
			if name not in shipped:
				DirAccess.remove_absolute(into.path_join(name))
	for name: String in ClientDocs.NAMES:
		var source: String = ClientDocs.source_of(name)
		var path: String = folder(user_root).path_join(name)
		var text: String = FileAccess.get_file_as_string(source)
		if not FileAccess.file_exists(source) or (has(path) and FileAccess.get_file_as_string(path) == text):
			continue
		IoQueue.replace(path, text)
		written.append(path)
	return written

static func template_classes() -> PackedStringArray:
	var out: PackedStringArray = []
	for file: String in files_under(TEMPLATES, CHARACTERS):
		out.append(file.get_file().get_basename())
	return out

static func template_for(class_id: String, race_id: String = "") -> String:
	for id: String in [race_id, class_id]:
		if valid(id) and has(template_path(id)):
			return id
	return ""

static func setup_of(user_root: String, character: String) -> Dictionary:
	var path: String = character_path(user_root, character)
	if character.is_empty() or not has(path):
		return {"state": "none", "id": "", "rules": 0}
	var text: String = text_at(path)
	var head: String = "#include %s\n" % CORE
	if text.strip_edges() == head.strip_edges() or text.strip_edges().is_empty():
		return {"state": "bare", "id": "", "rules": 0}
	for id: String in template_classes():
		if text == head + text_at(template_path(id)):
			return {"state": "template", "id": id, "rules": 0}
	return {"state": "own", "id": "", "rules": rules_in(text)}

static func rules_in(text: String) -> int:
	var held := InputProfile.new()
	held.read_text(text)
	return held.keys().size() - held.includes.size()

static func core_is_own(user_root: String) -> bool:
	var path: String = core_path(user_root)
	return has(path) and not text_at(path).strip_edges().is_empty() \
		and text_at(path) not in [EMPTY_CORE, text_at(TEMPLATES.path_join(CORE + ".txt"))]

static func start_character_text(user_root: String, character: String, text: String) -> PackedStringArray:
	var written: PackedStringArray = []
	if character.is_empty() or ScriptRun.refuses(user_root, "ConfigTree"):
		return written
	var core: String = core_path(user_root)
	if not has(core):
		IoQueue.replace(core, FileAccess.get_file_as_string(TEMPLATES.path_join(CORE + ".txt")))
		written.append(core)
	var into: String = character_path(user_root, character)
	if has(into):
		return written
	IoQueue.replace(into, "#include %s\n" % CORE + str(ConfigText.cleaned(text, into.get_file())["text"]))
	written.append(into)
	return written

static func start_character(user_root: String, character: String, class_id: String, kinds: Array[String] = InputProfile.KINDS,
		from_character: String = "") -> PackedStringArray:
	var written: PackedStringArray = []
	if character.is_empty() or ScriptRun.refuses(user_root, "ConfigTree"):
		return written
	var core: String = core_path(user_root)
	if not has(core):
		IoQueue.replace(core, FileAccess.get_file_as_string(TEMPLATES.path_join(CORE + ".txt")))
		written.append(core)
	var into: String = character_path(user_root, character)
	if has(into):
		return written
	IoQueue.replace(into, start_text(user_root, character, class_id, kinds, from_character))
	written.append(into)
	return written

static func start_text(user_root: String, character: String, class_id: String, kinds: Array[String], from_character: String) -> String:
	var from: String = character_path(user_root, from_character) if not from_character.is_empty() else ""
	if from.is_empty() or from == character_path(user_root, character) or not has(from):
		from = template_path(class_id) if valid(class_id) else ""
	var body: String = InputProfile.only_kinds(text_at(from), kinds) if not from.is_empty() and has(from) else ""
	return "#include %s\n" % CORE + body
