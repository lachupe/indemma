extends RefCounted

const NEW: PackedStringArray = ["brand new", "new", "flawless", "pristine", "perfect"]
const WELL: PackedStringArray = ["well-maintained", "well maintained", "sound", "kept", "excellent", "very good", "good", "fine"]
const USED: PackedStringArray = ["satisfactory", "fair", "used", "average", "old", "ancient", "makeshift"]
const WORN: PackedStringArray = ["worn out", "worn", "neglected", "marred", "dirty", "deteriorating", "dented",
	"ragged", "tattered", "battered", "rusted", "cracked", "broken", "falling apart", "ruined", "rotten", "derelict"]
const TORN: PackedStringArray = ["worn out", "deteriorating", "ragged", "tattered", "cracked", "broken", "falling apart", "ruined", "rotten", "derelict"]
const NAMES: PackedStringArray = ["new", "well-maintained", "used", "worn"]
const MEANINGS: PackedStringArray = [
	"As made; nothing lost.",
	"Kept in order; no loss.",
	"Already weakening: armour protects and weapons hit a little less.",
	"Worn down: armour and weapons now perform clearly worse; mend it.",
]
const MEANING_TORN: String = "Falling apart: protection and edge are largely gone; mend it before the next fight."

static func tier(word: String) -> int:
	var said: String = word.strip_edges().to_lower()
	for at: int in range(NAMES.size()):
		if said in [NEW, WELL, USED, WORN][at]:
			return at
	return -1

static func pristine(word: String) -> bool:
	return tier(word) == 0

static func torn(word: String) -> bool:
	return word.strip_edges().to_lower() in TORN

static func is_poor(word: String) -> bool:
	return tier(word) == 3

static func colour(control: Control, word: String) -> Color:
	var at: int = tier(word)
	if at < 0:
		return HudStyle.ink(control, &"unknown")
	if torn(word):
		return HudStyle.ink(control, &"danger")
	match at:
		0:
			return HudStyle.ink(control, &"good")
		1:
			return HudStyle.ink(control, &"good").lerp(HudStyle.ink(control, &"partial"), 0.4)
		2:
			return HudStyle.ink(control, &"partial")
	return HudStyle.ink(control, &"warning")

static func tone(word: String) -> StringName:
	if torn(word):
		return &"danger"
	return &"warning" if is_poor(word) else &"text"

static func meaning(word: String) -> String:
	var at: int = tier(word)
	if at < 0:
		return ""
	return MEANING_TORN if torn(word) else MEANINGS[at]
