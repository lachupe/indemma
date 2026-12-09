class_name ConfigMove
extends RefCounted

const MARK: String = "rules-migrated-feat575"
const OLD_INCLUDES: String = "include"
const RETIRED: Array[String] = ["aza", "doors", "gear"]
const ADOPTED: String = "azazello"

static func run(root: String) -> PackedStringArray:
	var said: PackedStringArray = []
	var mark: String = root.path_join(MARK)
	if FileAccess.file_exists(mark) or not DirAccess.dir_exists_absolute(root) or ScriptRun.refuses(root, "ConfigMove"):
		return said
	var adopted: Array[bool] = [false]
	var owners: Dictionary[String, PackedStringArray] = flat_files(root)
	for owner: String in owners:
		var into: String = ConfigTree.core_path(root) if owner.is_empty() else ConfigTree.folder(root).path_join(ConfigTree.CHARACTERS).path_join(owner + ".txt")
		var text: String = composed(root, owner, owners[owner], adopted)
		DirAccess.make_dir_recursive_absolute(into.get_base_dir())
		if not FileAccess.file_exists(into):
			AtomicFile.write_text(into, text)
		for name: String in owners[owner]:
			keep(root.path_join(name))
		said.append("%s moved into %s (each file before is kept as NAME.bak)" % [", ".join(owners[owner]), into.trim_prefix(root).trim_prefix("/")])
	var old: String = root.path_join(OLD_INCLUDES)
	for name: String in DirAccess.get_files_at(old) if DirAccess.dir_exists_absolute(old) else PackedStringArray():
		if not name.ends_with(".txt"):
			continue
		var into: String = ConfigTree.own_include_path(root, name.trim_suffix(".txt"))
		DirAccess.make_dir_recursive_absolute(into.get_base_dir())
		if not FileAccess.file_exists(into):
			var rows: PackedStringArray = []
			for raw: String in FileAccess.get_file_as_string(old.path_join(name)).split("\n"):
				var named: String = include_named(raw)
				rows.append(raw if named.is_empty() else "#include " + mapped(root, named, adopted))
			AtomicFile.write_text(into, "\n".join(rows))
		keep(old.path_join(name))
		said.append("include/%s moved into %s" % [name, into.trim_prefix(root).trim_prefix("/")])
	if adopted[0]:
		var into: String = ConfigTree.own_include_path(root, ADOPTED)
		DirAccess.make_dir_recursive_absolute(into.get_base_dir())
		if not FileAccess.file_exists(into):
			AtomicFile.write_text(into, FileAccess.get_file_as_string(ConfigTree.TEMPLATES.path_join(ConfigTree.CORE + ".txt")))
		said.append("the shipped include files aza, doors and gear are your own %s now" % into.trim_prefix(root).trim_prefix("/"))
	AtomicFile.write_text(mark, "Rules moved once into the config folder: core.txt, characters/NAME.txt, include/NAME.txt.\n")
	return said

static func flat_files(root: String) -> Dictionary[String, PackedStringArray]:
	var owners: Dictionary[String, PackedStringArray] = {}
	var names: PackedStringArray = DirAccess.get_files_at(root)
	names.sort()
	for kind: String in InputProfile.KINDS:
		for name: String in names:
			if not name.ends_with(".txt"):
				continue
			var base: String = name.trim_suffix(".txt")
			if base != kind and not base.begins_with(kind + "-"):
				continue
			var owner: String = base.substr(kind.length() + 1) if base != kind else ""
			if not owners.has(owner):
				owners[owner] = PackedStringArray()
			owners[owner].append(name)
	return owners

static func include_named(raw: String) -> String:
	var line: String = raw.strip_edges()
	return line.trim_prefix("#include").strip_edges() if line.begins_with("#include ") else ""

static func mapped(root: String, named: String, adopted: Array[bool]) -> String:
	if named in RETIRED and not FileAccess.file_exists(root.path_join(OLD_INCLUDES).path_join(named + ".txt")):
		adopted[0] = true
		return ADOPTED
	return named

static func composed(root: String, owner: String, files: PackedStringArray, adopted: Array[bool]) -> String:
	var includes: PackedStringArray = []
	if not owner.is_empty():
		includes.append(ConfigTree.CORE)
	var sections: PackedStringArray = []
	for kind: String in InputProfile.KINDS:
		var name: String = kind + ("-" + owner if not owner.is_empty() else "") + ".txt"
		if name not in files:
			continue
		var body: PackedStringArray = []
		for raw: String in FileAccess.get_file_as_string(root.path_join(name)).split("\n"):
			var named: String = include_named(raw)
			if named.is_empty():
				body.append(raw)
			elif mapped(root, named, adopted) not in includes:
				includes.append(mapped(root, named, adopted))
		while not body.is_empty() and body[body.size() - 1].strip_edges().is_empty():
			body.remove_at(body.size() - 1)
		if not body.is_empty():
			sections.append("# --- %s\n%s" % [InputProfile.KIND_TITLES[kind], "\n".join(body)])
	var head: String = "# %s Moved here from %s; each of those files is kept as NAME.bak.\n" % [
		"What all your characters share." if owner.is_empty() else "This character's own lines, over core.txt.", ", ".join(files)]
	for named: String in includes:
		head += "#include %s\n" % named
	return head + ("\n" + "\n\n".join(sections) + "\n" if not sections.is_empty() else "")

static func keep(path: String) -> void:
	var bak: String = path + ".bak"
	if FileAccess.file_exists(bak):
		bak = path + ".moved.bak"
	DirAccess.rename_absolute(path, bak)
