class_name ThingWords
extends RefCounted

const NEW: PackedStringArray = ["brand new", "new", "flawless", "pristine", "perfect"]
const WELL: PackedStringArray = ["well-maintained", "well maintained", "sound", "kept", "excellent", "very good", "good", "fine"]
const USED: PackedStringArray = ["satisfactory", "fair", "used", "average", "old", "ancient", "makeshift"]
const WORN: PackedStringArray = ["worn out", "worn", "neglected", "marred", "dirty", "deteriorating", "dented",
	"ragged", "tattered", "battered", "rusted", "cracked", "broken", "falling apart", "ruined", "rotten", "derelict"]

const FILLED: String = "(?m)^It(?:'s| is)(?: [\\w ]+)? full of [^.\n]*liquid\\.[ \t]*$\n?"

static var _somebody: RegEx = RegEx.create_from_string("(?i)\\(linkless\\)|\\bcorpse of\\b")
static var _no_thing: RegEx = RegEx.create_from_string("(?m)^.+ (is in (an excellent|awful) condition|is in very bad shape|looks pretty hurt|has (a few|several|some)( \\w+)* (scratches|bruises|wounds))\\.|\\bis using:|^OB: +-?\\d+%|^(- )?\\d+#: |messages? \\(out of")
static var _inside: RegEx = RegEx.create_from_string("(?m)^(In|On) .*\\((here|carried|used|worn)\\) ?:")

static func of_somebody(line: String) -> bool:
	return _somebody.search(line) != null

static func of(line: String, reply: String) -> String:
	if of_somebody(line) or _no_thing.search(reply) != null:
		return ""
	var inside: RegExMatch = _inside.search(reply)
	var kept: String = reply if inside == null else reply.left(inside.get_start()).strip_edges()
	var filled: RegEx = WordLists.compiled(FILLED)
	return kept if filled.search(kept) == null else filled.sub(kept, "", true).strip_edges()

static func private(key: String, entry: Dictionary) -> bool:
	var reply: String = TypedRead.text(entry, "description")
	return of_somebody(key) or (not reply.is_empty() and of(key, reply) != reply)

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
