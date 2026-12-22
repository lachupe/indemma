class_name CharConfigCopy
extends RefCounted

const BACKUP: String = ".bak"

static var problem: String = ""

static func backup_path(path: String) -> String:
	return path + BACKUP

static func keep(path: String) -> bool:
	problem = ""
	if not ConfigTree.has(path):
		return true
	var now: String = ConfigTree.text_at(path)
	var kept: String = backup_path(path)
	if ConfigTree.has(kept):
		var before: String = ConfigTree.text_at(kept)
		if before == now:
			return true
		var older: String = older_path(kept, before)
		if not ConfigTree.wrote(older, before):
			return failed(older)
	return ConfigTree.wrote(kept, now) or failed(kept)

static func failed(path: String) -> bool:
	problem = "%s cannot be written" % path.get_file()
	return false

static func replace_all(texts: Dictionary[String, String]) -> PackedStringArray:
	var written: PackedStringArray = []
	var before: Dictionary[String, String] = {}
	for path: String in texts:
		if not keep(path):
			return PackedStringArray()
		if ConfigTree.has(path):
			before[path] = ConfigTree.text_at(path)
	var done: PackedStringArray = []
	for path: String in texts:
		if not ConfigTree.wrote(path, texts[path]):
			for back: String in done:
				if before.has(back):
					ConfigTree.wrote(back, before[back])
				else:
					DirAccess.remove_absolute(back)
			failed(path)
			return PackedStringArray()
		done.append(path)
		if before.has(path):
			written.append(backup_path(path))
		written.append(path)
	return written

static func kept_files(path: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var file: String = backup_path(path)
	var number: int = 0
	while ConfigTree.has(file):
		out.append(file)
		number += 1
		file = "%s-%d" % [backup_path(path), number]
	return out

static func restore(user_root: String, character: String, kept: String) -> PackedStringArray:
	problem = ""
	if character.is_empty() or not ConfigTree.has(kept) or ScriptRun.refuses(user_root, "CharConfigCopy"):
		problem = "%s is not there" % kept.get_file()
		return PackedStringArray()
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

static func set_up(user_root: String, character: String, class_id: String, empty: bool) -> PackedStringArray:
	problem = ""
	if ScriptRun.refuses(user_root, "CharConfigCopy"):
		return PackedStringArray()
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
	IoQueue.settle(here)
	if not DirAccess.dir_exists_absolute(here):
		return out
	for file: String in ConfigTree.files_under(here):
		out.append(file.get_basename())
	return out

static func restart(user_root: String, character: String, class_id: String, from_character: String = "") -> PackedStringArray:
	problem = ""
	if character.is_empty() or ScriptRun.refuses(user_root, "CharConfigCopy"):
		return PackedStringArray()
	var into: String = ConfigTree.character_path(user_root, character)
	if not from_character.is_empty() and (into == ConfigTree.character_path(user_root, from_character)
			or not ConfigTree.has(ConfigTree.character_path(user_root, from_character))):
		problem = "%s has no file to copy" % from_character
		return PackedStringArray()
	var texts: Dictionary[String, String] = {
		into: ConfigTree.start_text(user_root, character, class_id, InputProfile.KINDS, from_character)}
	if not ConfigTree.has(ConfigTree.core_path(user_root)):
		texts[ConfigTree.core_path(user_root)] = core_template()
	return replace_all(texts)
