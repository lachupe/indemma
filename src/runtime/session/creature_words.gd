class_name CreatureWords
extends RefCounted

const USING: String = " is using:"

static var _condition: RegEx = RegEx.create_from_string("^(?![a-z])(.+?)(?: seems [^.]+? and)? (?:is in (?:a |an )?(?:excellent|awful|very bad) (?:condition|shape)|looks pretty hurt|has (?:a few|quite a few|several|some|many|small|big)(?: \\w+)* (?:scratches|bruises|wounds)(?: and \\w+)*|is bleeding awfully(?: \\w+)*)\\.$")
static var _label: RegEx = RegEx.create_from_string(" *\\([^()]*\\)$")
static var _sentence_end: RegEx = RegEx.create_from_string("[.!?\"')]$")

static func split(reply: String) -> Dictionary:
	var lines: PackedStringArray = []
	var equipment: Array[String] = []
	var wearer: String = ""
	for line: String in reply.split("\n"):
		var said: String = line.strip_edges()
		if not wearer.is_empty():
			if said.begins_with("<"):
				equipment.append(said)
		elif said.ends_with(USING):
			wearer = said.trim_suffix(USING)
		else:
			lines.append(said)
	while not lines.is_empty() and lines[-1].is_empty():
		lines.resize(lines.size() - 1)
	var owner: String = ""
	var condition: String = ""
	for taken: int in [1, 2]:
		if taken > lines.size() or (taken == 2 and _sentence_end.search(lines[-2]) != null):
			break
		var said: String = " ".join(lines.slice(lines.size() - taken))
		var found: RegExMatch = _condition.search(said)
		if found != null:
			owner = found.get_string(1)
			condition = said
			lines.resize(lines.size() - taken)
			break
	return {"description": "\n".join(lines).strip_edges(), "condition": condition, "owner": owner, "wearer": wearer,
		"equipment": equipment}

static func owner_key(owner: String) -> String:
	return MobDatabase.key_of(_label.sub(owner, ""))

static func names_owner(owner: String, names: PackedStringArray, another: bool) -> bool:
	if owner.is_empty():
		return false
	for given: String in names:
		if given == owner or given.begins_with(owner + " ") or given.begins_with(owner + ",") or owner.begins_with(given + " the "):
			return true
	if another:
		return false
	for given: String in names:
		if given.ends_with(" " + owner) or owner.ends_with(" " + given):
			return true
	return false
