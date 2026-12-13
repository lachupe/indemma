class_name CharConfigCopy
extends RefCounted

const BACKUP: String = ".bak"

static func backup_path(path: String) -> String:
	return path + BACKUP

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
		IoQueue.replace(backup_path(into), ConfigTree.text_at(into))
		IoQueue.settle(backup_path(into))
		IoQueue.settle(into)
		written.append(backup_path(into))
		DirAccess.remove_absolute(into)
	for path: String in ConfigTree.start_character(user_root, character, class_id, InputProfile.KINDS, from_character):
		if path == into:
			IoQueue.settle(into)
			written.append(path)
	return written
