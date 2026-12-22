class_name CharConfigCopy
extends RefCounted

const BACKUP: String = ".bak"

static func backup_path(path: String) -> String:
	return path + BACKUP

static func keep(path: String) -> String:
	if not ConfigTree.has(path):
		return ""
	var now: String = ConfigTree.text_at(path)
	var kept: String = backup_path(path)
	if ConfigTree.has(kept) and ConfigTree.text_at(kept) != now:
		var older: String = older_path(kept, ConfigTree.text_at(kept))
		IoQueue.replace(older, ConfigTree.text_at(kept))
		IoQueue.settle(older)
	IoQueue.replace(kept, now)
	IoQueue.settle(kept)
	return kept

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
	var written: PackedStringArray = []
	if ScriptRun.refuses(user_root, "CharConfigCopy"):
		return written
	var core: String = ConfigTree.core_path(user_root)
	var kept: String = keep(core)
	if not kept.is_empty():
		written.append(kept)
	IoQueue.replace(core, ConfigTree.EMPTY_CORE if empty else ConfigTree.text_at(ConfigTree.TEMPLATES.path_join(ConfigTree.CORE + ".txt")))
	written.append(core)
	written.append_array(restart(user_root, character, "" if empty else class_id))
	return written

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
	var written: PackedStringArray = []
	if character.is_empty() or ScriptRun.refuses(user_root, "CharConfigCopy"):
		return written
	var into: String = ConfigTree.character_path(user_root, character)
	if not from_character.is_empty() and (into == ConfigTree.character_path(user_root, from_character)
			or not ConfigTree.has(ConfigTree.character_path(user_root, from_character))):
		return written
	if ConfigTree.has(into):
		written.append(keep(into))
		IoQueue.settle(into)
		DirAccess.remove_absolute(into)
	for path: String in ConfigTree.start_character(user_root, character, class_id, InputProfile.KINDS, from_character):
		if path == into:
			IoQueue.settle(into)
			written.append(path)
	return written
