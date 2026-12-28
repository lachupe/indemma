class_name ThingWords
extends RefCounted

static var _somebody: RegEx = RegEx.create_from_string("(?i)\\(linkless\\)|\\bcorpse of\\b")
static var _no_thing: RegEx = RegEx.create_from_string("(?m)\\bis in (an? )?\\w+ condition\\b|^OB: +-?\\d+%|^(- )?\\d+#: |messages? \\(out of")
static var _inside: RegEx = RegEx.create_from_string("(?m)^In .*\\((here|carried|used|worn)\\) ?:")

static func of_somebody(line: String) -> bool:
	return _somebody.search(line) != null

static func of(line: String, reply: String) -> String:
	if of_somebody(line) or _no_thing.search(reply) != null:
		return ""
	var inside: RegExMatch = _inside.search(reply)
	return reply if inside == null else reply.left(inside.get_start()).strip_edges()

static func clean(stored: Dictionary) -> int:
	var changed: int = 0
	for key: String in stored.keys():
		var entry: Dictionary = TypedRead.dict(stored, key)
		var reply: String = TypedRead.text(entry, "description")
		var kept: String = of(key, reply)
		if reply.is_empty() or kept == reply:
			continue
		changed += 1
		if kept.is_empty():
			stored.erase(key)
		else:
			entry["description"] = kept
	return changed
