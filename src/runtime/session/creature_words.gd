class_name CreatureWords
extends RefCounted

const USING: String = " is using:"

const CONDITION: String = "^(?![a-z])(.+?)(?: seems [^.]+? and)? (?:is in (?:a |an )?(?:excellent|awful|very bad) (?:condition|shape)|looks pretty hurt|has (?:a few|quite a few|several|some|many|small|big)(?: \\w+)* (?:scratches|bruises|wounds)(?: and \\w+)*|is bleeding awfully(?: \\w+)*)\\.$"
const LABEL: String = " *\\([^()]*\\)$"
const SENTENCE_END: String = "[.!?\"')]$"
const WEAR: String = "[ \\t]*\\((?:%s)\\)$"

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
	var tails: Array[String] = _tails(lines)
	for at: int in range(tails.size()):
		if not wearer.is_empty() and tails[at].begins_with(wearer + " "):
			owner = wearer
			condition = tails[at]
			lines.resize(lines.size() - at - 1)
			break
	if condition.is_empty():
		for at: int in range(tails.size()):
			var found: RegExMatch = WordLists.compiled(CONDITION).search(tails[at])
			if found != null:
				owner = found.get_string(1)
				condition = tails[at]
				lines.resize(lines.size() - at - 1)
				break
	return {"description": "\n".join(lines).strip_edges(), "condition": condition, "owner": owner, "wearer": wearer,
		"equipment": equipment}

static func _tails(lines: PackedStringArray) -> Array[String]:
	var tails: Array[String] = []
	if not lines.is_empty():
		tails.append(lines[-1])
	if lines.size() > 1 and WordLists.compiled(SENTENCE_END).search(lines[-2]) == null:
		tails.append(lines[-2] + " " + lines[-1])
	return tails

static func unworn(equipment: Array) -> Array[String]:
	var kept: Array[String] = []
	var wear: RegEx = WordLists.compiled(WEAR % "|".join(ThingWords.NEW + ThingWords.WELL + ThingWords.USED + ThingWords.WORN))
	for line: Variant in equipment:
		kept.append(wear.sub(str(line), ""))
	return kept

static func squeezed(text: String) -> String:
	return " ".join(text.replace("\n", " ").replace("\r", " ").replace("\t", " ").split(" ", false))

static func owner_key(owner: String) -> String:
	return MobDatabase.key_of(WordLists.compiled(LABEL).sub(owner, ""))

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
