class_name CharConfigCopy
extends RefCounted

const BACKUP: String = ".bak"
const NOT_HERE: String = "the files cannot be written here"

class Outcome extends RefCounted:
	var files: PackedStringArray = []
	var why: String = ""

	func _init(reason: String = "") -> void:
		why = reason

static func backup_path(path: String) -> String:
	return path + BACKUP

static func keep(path: String) -> String:
	if not ConfigTree.has(path):
		return ""
	var now: String = ConfigTree.text_at(path)
	var kept: String = backup_path(path)
	if ConfigTree.has(kept):
		var before: String = ConfigTree.text_at(kept)
		if before == now:
			return ""
		var older: String = older_path(kept, before)
		if not ConfigTree.wrote(older, before):
			return unwritten(older)
	return "" if ConfigTree.wrote(kept, now) else unwritten(kept)

static func keep_all(paths: PackedStringArray) -> String:
	for path: String in paths:
		var why: String = keep(path)
		if not why.is_empty():
			return why
	return ""

static func unwritten(path: String) -> String:
	return "%s cannot be written" % path.get_file()

static func replace_all(texts: Dictionary[String, String]) -> Outcome:
	var before: Dictionary[String, String] = {}
	for path: String in texts:
		var why: String = keep(path)
		if not why.is_empty():
			return Outcome.new(why)
		if ConfigTree.has(path):
			before[path] = ConfigTree.text_at(path)
	var made := Outcome.new()
	var done: PackedStringArray = []
	for path: String in texts:
		if not ConfigTree.wrote(path, texts[path]):
			for back: String in done:
				if before.has(back):
					ConfigTree.wrote(back, before[back])
				else:
					DirAccess.remove_absolute(back)
			return Outcome.new(unwritten(path))
		done.append(path)
		if before.has(path):
			made.files.append(backup_path(path))
		made.files.append(path)
	return made

static func import_all(user_root: String, texts: Dictionary[String, String]) -> Outcome:
	var core: String = ConfigTree.core_path(user_root)
	if not texts.has(core) and not ConfigTree.has(core):
		texts[core] = ConfigTree.EMPTY_CORE
	return replace_all(texts)

static func kept_files(path: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var file: String = backup_path(path)
	var number: int = 0
	while ConfigTree.has(file):
		out.append(file)
		number += 1
		file = "%s-%d" % [backup_path(path), number]
	return out

static func restore(user_root: String, character: String, kept: String) -> Outcome:
	if character.is_empty() or not ConfigTree.has(kept) or ScriptRun.refuses(user_root, "CharConfigCopy"):
		return Outcome.new("%s is not there" % kept.get_file())
	var texts: Dictionary[String, String] = {ConfigTree.character_path(user_root, character): ConfigTree.text_at(kept)}
	return replace_all(texts)

static func older_path(kept: String, text: String) -> String:
	var number: int = 1
	while ConfigTree.has("%s-%d" % [kept, number]) and ConfigTree.text_at("%s-%d" % [kept, number]) != text:
		number += 1
	return "%s-%d" % [kept, number]

static func players_files(user_root: String, character: String) -> PackedStringArray:
	var out: PackedStringArray = []
	if ConfigTree.core_is_own(user_root):
		out.append(ConfigTree.core_path(user_root).get_file())
	if str(ConfigTree.setup_of(user_root, character)["state"]) == "own":
		out.append(ConfigTree.character_path(user_root, character).get_file())
	return out

static func standing(user_root: String, character: String, with_kept: bool) -> Dictionary:
	var kept: Dictionary[String, int] = {}
	if with_kept:
		var path: String = ConfigTree.character_path(user_root, character)
		for file: String in kept_files(path):
			var held: int = ConfigTree.rules_in(ConfigTree.text_at(file))
			if held > 0 and ConfigTree.text_at(file) != ConfigTree.text_at(path):
				kept[file] = held
	return {"setup": ConfigTree.setup_of(user_root, character), "kept": kept, "characters": characters(user_root)}

static func set_up(user_root: String, character: String, class_id: String, empty: bool) -> Outcome:
	if ScriptRun.refuses(user_root, "CharConfigCopy"):
		return Outcome.new(NOT_HERE)
	var texts: Dictionary[String, String] = {
		ConfigTree.core_path(user_root): ConfigTree.EMPTY_CORE if empty else core_template()}
	if not character.is_empty():
		texts[ConfigTree.character_path(user_root, character)] = ConfigTree.start_text(user_root, character,
			"" if empty else class_id, InputProfile.KINDS, "")
	return replace_all(texts)

static func core_template() -> String:
	return ConfigTree.text_at(ConfigTree.TEMPLATES.path_join(ConfigTree.CORE + ".txt"))

static func characters(user_root: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var here: String = ConfigTree.folder(user_root).path_join(ConfigTree.CHARACTERS)
	if not DirAccess.dir_exists_absolute(here):
		return out
	for file: String in ConfigTree.files_under(here):
		out.append(file.get_basename())
	return out

static func restart(user_root: String, character: String, class_id: String, from_character: String = "") -> Outcome:
	if character.is_empty() or ScriptRun.refuses(user_root, "CharConfigCopy"):
		return Outcome.new(NOT_HERE)
	var into: String = ConfigTree.character_path(user_root, character)
	if not from_character.is_empty() and (into == ConfigTree.character_path(user_root, from_character)
			or not ConfigTree.has(ConfigTree.character_path(user_root, from_character))):
		return Outcome.new("%s has no file to copy" % from_character)
	var texts: Dictionary[String, String] = {
		into: ConfigTree.start_text(user_root, character, class_id, InputProfile.KINDS, from_character)}
	if not ConfigTree.has(ConfigTree.core_path(user_root)):
		texts[ConfigTree.core_path(user_root)] = core_template()
	return replace_all(texts)
