extends RefCounted

# What a weapon MUME names is, from its name alone: its kind (a sword, a spear, a bow), the damage
# class its blows belong to, whether it is held in both hands, how long it is against its bearer,
# what it is made of, and which of the figure's clips answer a blow with it. See docs/current/assets-and-models.md, "Weapons",
# "Design"; the names and their counts come from the census there.
#
# MUME writes a weapon as "<adjective> [material-,] <noun>", the head noun last ("engraved
# broadsword", "huge, black mace"), or "X of Y" and "X with Z", classed by the word before "of" or
# "with" ("hammer of belegost", "elven shortsword with a runic inscription"). The rules below are
# tried top to bottom and the first hit wins: phrases of more than one word anywhere in the name,
# then single words as the head noun, then as its ending ("warhammer", "handaxe", "backsword"). A
# name nothing answers is "" and is drawn as before: no weapon, today's swing.
#
# MUME's blow verb is the damage type of the weapon that dealt it (pound for a hammer, slash for a
# sword, stab for a spear), so a blow's verb chooses the swing where it is known, and the kind's
# own class where it is not.
#
# Everything here is static and allocates nothing but its answers; preload it as
# `const WeaponKinds = preload("res://src/runtime/data/weapon_kinds.gd")`.

## The colours of what a weapon is made of, which BodyProps' own names (WOOD, IRON, DARK_IRON, LEATHER, BONE) read
## from here: this table imports nothing (the data layer), so the colours it answers with are kept in it.
const WOOD: Color = Color(0.36, 0.25, 0.16)
const IRON: Color = Color(0.42, 0.42, 0.43)
const DARK_IRON: Color = Color(0.2, 0.2, 0.22)
const LEATHER: Color = Color(0.3, 0.2, 0.13)
const BONE: Color = Color(0.76, 0.72, 0.6)

const KINDS: PackedStringArray = ["sword", "greatsword", "dagger", "curved", "rapier", "axe", "greataxe",
	"hammer", "mace", "flail", "club", "staff", "spear", "polearm", "bow", "crossbow", "sling", "whip",
	"shield", "light", "odd"]

## MUME's damage classes, as its blows name them; crush is its concussion. Each kind belongs to one
## (class_of_kind()), and one model per class stands in for every kind without its own (the user,
## 2026-09-30: "one model per class for now").
const CLASSES: PackedStringArray = ["slash", "pierce", "stab", "cleave", "crush", "whip", "missile"]

## The kind a class is shown as where only the class is known: a figure whose weapon MUME never
## named, learnt from its blows (EntityView.learn_class()).
const CLASS_KINDS: Dictionary[String, String] = {"slash": "sword", "pierce": "dagger", "stab": "spear",
	"cleave": "axe", "crush": "mace", "whip": "whip", "missile": "bow"}

## The rules, best first: kind, phrases of several words found anywhere, then words matched as the
## head noun and, from four letters, as its ending. A flat list of rows, as EntityView's clip tables
## are.
const RULES: Array[Array] = [
	["shield", ["wall shield", "full shield"], ["shield", "buckler", "targe", "pavise"]],
	["crossbow", [], ["crossbow", "arbalest"]],
	["bow", [], ["bow", "longbow", "shortbow"]],
	["sling", [], ["sling"]],
	["whip", [], ["whip", "scourge", "lash"]],
	["flail", ["morning star"], ["morningstar", "flail"]],
	["mace", [], ["mace", "sceptre", "scepter"]],
	["hammer", ["war hammer"], ["hammer", "warhammer", "maul", "sledge", "mattock", "sledgehammer"]],
	["staff", ["walking stick"], ["staff", "quarterstaff", "stave", "pole", "rod", "wand", "crook"]],
	["club", [], ["club", "cudgel", "truncheon", "bludgeon", "stick", "cane", "branch", "bone", "log", "bat"]],
	["greatsword", ["two-handed sword", "great sword", "bastard sword", "two handed sword"],
		["claymore", "zweihander", "greatsword", "warsword", "flamberge"]],
	["curved", ["curved sword", "curved blade"], ["scimitar", "sabre", "saber", "cutlass", "tulwar",
		"falchion", "shamshir", "katana"]],
	["rapier", [], ["rapier", "estoc", "foil", "smallsword"]],
	["dagger", [], ["dagger", "knife", "dirk", "stiletto", "eket", "kukri", "wightblade", "fang", "thorn",
		"shiv", "poniard"]],
	["polearm", ["pole axe", "pole-axe"], ["halberd", "glaive", "pike", "lance", "bardiche", "poleaxe",
		"scythe", "partisan", "voulge"]],
	["greataxe", ["two-handed axe", "great axe", "battle axe", "war axe", "two handed axe"],
		["greataxe", "waraxe", "battleaxe"]],
	["axe", [], ["axe", "hatchet", "handaxe", "pick", "pickaxe", "pick-axe", "sickle", "shovel", "hoe"]],
	["spear", [], ["spear", "longspear", "javelin", "trident", "pitchfork", "assegai"]],
	["sword", ["elven blade"], ["sword", "blade", "backsword", "longsword", "shortsword", "broadsword",
		"gladius"]],
	["light", [], ["torch", "lantern", "lamp", "candle"]],
	["odd", [], ["battle-standard", "standard", "banner", "pan", "spoon", "ladle"]],
]

## Words that are not part of the name: the article, the "You wield" message's skill adverb.
const ARTICLES: PackedStringArray = ["a", "an", "the", "his", "her", "its", "their", "some"]
const ADVERBS: PackedStringArray = ["awkwardly", "confidently", "decisively", "skillfully", "skilfully",
	"masterfully"]
## Where a name ends and MUME's words about it begin: the wield mode, the hand, a flourish.
const TAILS: PackedStringArray = [" as two-handed weapon", " as a two-handed weapon", ", prepared ",
	", having ", " in his right hand", " in her right hand", " in its right hand", " ready to "]

## The names the logs show wielded in both hands although their kind is one-handed.
const TWO_HANDED_NAMES: PackedStringArray = ["great warsword", "axe of durin", "war mattock",
	"heavy warhammer", "very large wooden club"]
const TWO_HANDED_KINDS: PackedStringArray = ["greatsword", "greataxe", "polearm", "bow", "crossbow"]

## Length, pommel to point, as a share of the bearer's height, so that a hobbit's sword is a
## hobbit's and a troll's club a troll's. A shield's is its breadth; a bow's from tip to tip.
const LENGTHS: Dictionary[String, float] = {"sword": 0.62, "greatsword": 0.88, "dagger": 0.22,
	"curved": 0.58, "rapier": 0.62, "axe": 0.46, "greataxe": 0.8, "hammer": 0.48, "mace": 0.44,
	"flail": 0.46, "club": 0.52, "staff": 1.05, "spear": 1.1, "polearm": 1.3, "bow": 0.78,
	"crossbow": 0.42, "sling": 0.3, "whip": 0.6, "shield": 0.34, "light": 0.22, "odd": 1.2}

## Words in a name that make a weapon longer or shorter than its kind's length (length_for()), and how
## far all of them together may take it. A word beginning "war" (warhammer, waraxe, war mattock) is a
## little longer.
const LENGTH_WORDS: Dictionary[String, float] = {"short": 0.8, "shortsword": 0.8, "shortbow": 0.8,
	"shortspear": 0.8, "small": 0.8, "little": 0.8, "shiv": 0.8, "long": 1.15, "longsword": 1.15,
	"longspear": 1.15, "longbow": 1.15, "great": 1.2, "huge": 1.2, "large": 1.2, "heavy": 1.2, "giant": 1.2}
const WAR_LENGTH: float = 1.1
const LENGTH_RANGE: Vector2 = Vector2(0.75, 1.25)

## Where a long haft is held, as a share of its length from its butt: a spear or a staff a third of
## the way up. The kit models are made with their origin there (data/weapons.json, "notes"); the
## stand-ins are moved to it (WeaponProps.build()).
const GRIPS: Dictionary[String, float] = {"staff": 0.4, "spear": 0.35, "polearm": 0.42, "odd": 0.35}

## Colours for what a name says a weapon is made of, besides the five above. Muted: a blade reads as
## metal by its shape, not by shining.
const STEEL: Color = Color(0.60, 0.62, 0.64)
const GILT: Color = Color(0.64, 0.52, 0.28)
const STONE: Color = Color(0.44, 0.42, 0.39)
## Kinds made mostly of wood, whose tint is the wood's; the rest are iron.
const WOODEN: PackedStringArray = ["club", "staff", "bow", "crossbow"]

## MUME's blow verbs by the class they name. Hit is any blow at all; bite, claw, sting and charge
## are a body's own ("natural").
const VERB_CLASSES: Dictionary[String, String] = {
	"slash": "slash", "slice": "slash", "cut": "slash",
	"pierce": "pierce", "thrust": "pierce", "prick": "pierce",
	"stab": "stab", "impale": "stab",
	"cleave": "cleave", "chop": "cleave", "hack": "cleave",
	"pound": "crush", "crush": "crush", "smash": "crush", "smite": "crush", "bash": "crush", "bludgeon": "crush",
	"whip": "whip", "lash": "whip",
	"shoot": "missile", "shot": "missile",
	"bite": "natural", "claw": "natural", "sting": "natural", "charge": "natural", "gore": "natural",
	"butt": "natural", "kick": "natural", "trample": "natural", "peck": "natural", "maul": "natural",
}

## MUME's name without the article, the condition, the flags or the wield message's words, in lower
## case: "a great warsword (flawless); it glows blue" is "great warsword".
static func clean(name: String) -> String:
	var text: String = name.strip_edges().to_lower()
	for cut: String in [" (", ";", "\t"]:
		var at: int = text.find(cut)
		if at > 0:
			text = text.substr(0, at)
	for tail: String in TAILS:
		var at: int = text.find(tail)
		if at > 0:
			text = text.substr(0, at)
	for mode: String in [" one-handed", " two-handed"]:
		if text.ends_with(mode):
			text = text.substr(0, text.length() - mode.length())
	var words: PackedStringArray = text.split(" ", false)
	while not words.is_empty() and (words[0] in ARTICLES or words[0] in ADVERBS):
		words.remove_at(0)
	while not words.is_empty() and words[-1] in ADVERBS:
		words.remove_at(words.size() - 1)
	return " ".join(words).strip_edges().trim_suffix("!").trim_suffix(".").strip_edges()

## The part of the name that says what it is: all of it, or what comes before " of ", " with " or
## " inlaid " ("hammer of belegost" is a hammer, "staff inlaid with gems" a staff).
static func head_phrase(name: String) -> String:
	var text: String = clean(name)
	for joint: String in [" of ", " with ", " inlaid "]:
		var at: int = text.find(joint)
		if at > 0:
			text = text.substr(0, at)
	return text.strip_edges()

## The kind of weapon a name is, one of KINDS, or "" where nothing in it says.
static func kind_of(name: String) -> String:
	var phrase: String = head_phrase(name)
	if phrase.is_empty():
		return ""
	var spaced: String = " %s " % phrase.replace(",", " ")
	for rule: Array in RULES:
		for many: Variant in rule[1]:
			if (" %s " % str(many)) in spaced:
				return str(rule[0])
	var words: PackedStringArray = phrase.replace(",", " ").split(" ", false)
	if words.is_empty():
		return ""
	var head: String = words[-1]
	for rule: Array in RULES:
		var heads: Array = rule[2]
		if head in heads:
			return str(rule[0])
	for rule: Array in RULES:
		for word: Variant in rule[2]:
			var ending: String = str(word)
			if ending.length() >= 4 and head.ends_with(ending):
				return str(rule[0])
	return ""

## The damage class a kind's blows belong to, one of CLASSES, or "" for a shield and a light.
static func class_of_kind(kind: String) -> String:
	match kind:
		"sword", "curved", "greatsword":
			return "slash"
		"dagger", "rapier":
			return "pierce"
		# The orkish battle-standard, the odd weapon MUME's players wield most, is borne like a spear.
		"spear", "polearm", "odd":
			return "stab"
		"axe", "greataxe":
			return "cleave"
		"hammer", "mace", "flail", "club", "staff":
			return "crush"
		"whip":
			return "whip"
		"bow", "crossbow", "sling":
			return "missile"
	return ""

## The class a blow's verb names: one of CLASSES, "natural" for a body's own blow (a bite, a claw),
## or "" for a blow that says nothing about the weapon ("hit"). Smite is a heavy blow, most often a
## two-hander's; where only the verb is known it is taken for a crushing one.
static func class_of_verb(verb: String) -> String:
	var root: String = verb_root(verb)
	return VERB_CLASSES[root] if not root.is_empty() else ""

static func verb_root(verb: String) -> String:
	var word: String = verb.strip_edges().to_lower()
	if VERB_CLASSES.has(word):
		return word
	for ending: String in ["es", "s"]:
		if word.ends_with(ending) and VERB_CLASSES.has(word.trim_suffix(ending)):
			return word.trim_suffix(ending)
	return ""

## The kind a class is shown as (CLASS_KINDS), or "".
static func kind_of_class(damage: String) -> String:
	return str(CLASS_KINDS.get(damage, ""))

## Whether a weapon is held in both hands where nobody says (only the player's Char.Equipment does):
## by its kind, and by the names the logs show wielded two-handed.
static func two_handed_default(name: String, kind: String) -> bool:
	if kind in TWO_HANDED_KINDS:
		return true
	var cleaned: String = clean(name)
	for known: String in TWO_HANDED_NAMES:
		if cleaned.ends_with(known):
			return true
	return false

## How long a kind is, as a share of its bearer's height (LENGTHS).
static func length_of(kind: String) -> float:
	return TypedRead.num(LENGTHS, kind, 0.6)

## How long a weapon called `name` of `kind` is, as a share of its bearer's height: its kind's length,
## longer or shorter by the words of its name (LENGTH_WORDS), within LENGTH_RANGE of it. A model may
## keep its own length instead (data/weapons.json "lengths", WeaponProps.size_of()).
static func length_for(name: String, kind: String) -> float:
	var factor: float = 1.0
	for word: String in clean(name).replace(",", " ").split(" ", false):
		if LENGTH_WORDS.has(word):
			factor *= LENGTH_WORDS[word]
		elif word.begins_with("war") and word.length() > 3 and word != "warg" or word == "war":
			factor *= WAR_LENGTH
	return length_of(kind) * clampf(factor, LENGTH_RANGE.x, LENGTH_RANGE.y)

## Where a kind is held, from its butt (GRIPS).
static func grip_at(kind: String) -> float:
	return TypedRead.num(GRIPS, kind, 0.0)

## The colour of the working part -- blade, head, limbs, face -- by what the name says it is made of,
## else by the kind: iron, or wood for the wooden kinds, leather for a whip or a sling.
static func tint_of(name: String, kind: String) -> Color:
	var words: PackedStringArray = clean(name).replace(",", " ").replace("-", " ").split(" ", false)
	for word: String in words:
		match word:
			"black", "dark", "blackened", "darkened", "morgul", "fell":
				return DARK_IRON
			"silvery", "silver", "steel", "gleaming", "shiny", "mithril", "elven":
				return STEEL
			"golden", "gilded", "gold", "bejewelled", "ceremonial":
				return GILT
			"bone", "horn", "dragonskull", "ivory":
				return BONE
			"stone", "flint":
				return STONE
			"wooden", "oak", "wood", "yew", "gnarled", "knotted", "branch", "tree":
				return WOOD
	if kind in WOODEN:
		return WOOD
	if kind == "whip" or kind == "sling":
		return LEATHER
	return IRON

## How a figure stands to fight: "ranged" with a bow, "heavy" with something in both hands,
## "shield" behind a shield, "sword" with anything else in hand, and "unknown" where the kind is.
## An empty-handed fighter is "unarmed", which EntityView decides, since only it knows that MUME said
## so rather than nothing. "Both hands" is `two_handed` alone: a caller that does not know takes
## two_handed_default(), which holds the great kinds in both, and one that does (MUME's "wielded" against
## "wielded two-handed", a mob's usual gear) is believed, so a battle axe wielded with a shield is not.
static func stance_of(kind: String, two_handed: bool, shield: bool) -> String:
	if kind in ["bow", "crossbow", "sling"]:
		return "ranged"
	if kind.is_empty():
		return "shield" if shield else "unknown"
	if two_handed:
		return "heavy"
	if shield:
		return "shield"
	return "sword"

## The actions (EntityView.ACTION_CLIPS) that show `intent` -- swing, parry, aim, shoot, reload,
## draw, sheathe -- with a weapon of `kind` in `stance`, best first; EntityView plays the first its body
## has, then falls back on attack and attack_unarmed. A swing follows the blow's verb where it names
## a class and the kind's own class where not: a slash sweeps, a pierce or a stab thrusts, a cleave
## chops, a crush bashes; a heavy stance swings heavy, a bow shoots. A bow is drawn and loosed with
## KayKit's bow clips (aim_bow, shoot_bow) where the body has them, a crossbow's otherwise. A body's own
## blow (a bite, a claw) and a bare-handed fighter's are left to the fallbacks.
static func actions_for(intent: String, verb: String, kind: String, stance: String) -> PackedStringArray:
	match intent:
		"parry":
			return PackedStringArray(["block", "parry"]) if stance == "shield" else PackedStringArray(["parry"])
		"aim":
			return PackedStringArray(["aim_bow", "aim"]) if kind == "bow" else PackedStringArray(["aim"])
		"shoot":
			if kind == "bow":
				return PackedStringArray(["shoot_bow", "shoot"])
			return PackedStringArray(["shoot_sling", "shoot"]) if kind == "sling" else PackedStringArray(["shoot"])
		"reload":
			return PackedStringArray(["reload"])
		"draw":
			return PackedStringArray(["draw"])
		"sheathe":
			return PackedStringArray(["sheathe", "draw"])
		"swing":
			pass
		_:
			return PackedStringArray()
	if stance == "unarmed":
		return PackedStringArray()
	var damage: String = class_of_verb(verb)
	if damage == "natural":
		return PackedStringArray()
	var found: PackedStringArray = []
	if stance == "ranged":
		if kind == "sling":
			found.append("shoot_sling")
		elif kind == "bow":
			found.append("shoot_bow")
		found.append("shoot")
		if damage.is_empty() or damage == "missile":
			return found
	if damage.is_empty() or damage == "missile":
		damage = class_of_kind(kind)
	var heavy: bool = stance == "heavy" or verb.to_lower().begins_with("smit")
	match damage:
		"slash", "whip":
			if heavy:
				found.append("attack_heavy")
			found.append("attack_slash")
		"pierce", "stab":
			# A thrust in both hands is still a thrust, not a heavy swing.
			if stance == "heavy":
				found.append("attack_thrust_heavy")
			found.append("attack_thrust")
		"cleave":
			if heavy:
				found.append("attack_heavy")
			found.append("attack_chop")
		"crush":
			if heavy:
				found.append("attack_heavy")
			found.append("attack_bash")
			found.append("attack_chop")
	return found

## Real names from the census, up to six per kind, for the demo studio and the tests. The rare kinds
## have only the few the logs hold.
static func examples() -> Dictionary:
	return {
		"sword": ["engraved broadsword", "dark broadsword", "dunadan blade", "longsword", "shortsword",
			"beorning sword", "backsword"] as Array[String],
		"greatsword": ["great warsword", "steel claymore", "two-handed sword", "bastard sword"] as Array[String],
		"dagger": ["black runed dagger", "double edged eket", "nasty orkish fang", "ceremonial dagger",
			"wightblade", "sharp thorn"] as Array[String],
		"curved": ["scimitar", "great black scimitar", "jagged-edged scimitar", "cutlass", "falchion",
			"sabre"] as Array[String],
		"rapier": ["rapier"] as Array[String],
		"axe": ["mighty dwarven axe", "axe of durin", "pick", "darkened orkish axe", "woodsman's axe",
			"handaxe"] as Array[String],
		"greataxe": ["battle axe", "heavy runed waraxe", "black waraxe", "two-handed axe"] as Array[String],
		"hammer": ["ornate, steel-shafted warhammer", "steel-shafted mattock", "war mattock",
			"hammer of belegost", "engraved warhammer", "heavy warhammer"] as Array[String],
		"mace": ["cruelly-spiked mace", "iron-shod mace", "mace", "huge, black mace",
			"black runed sceptre"] as Array[String],
		"flail": ["heavy morningstar", "fine silvery morningstar", "morningstar"] as Array[String],
		"club": ["very large wooden club", "stone club", "spiked war club", "gnarled wooden club",
			"very heavy branch", "cudgel"] as Array[String],
		"staff": ["bejewelled oak staff", "oak staff", "black metal staff", "reinforced oak staff",
			"istari wand", "quarterstaff"] as Array[String],
		"spear": ["short spear", "blackened spear", "steel-shafted spear", "broad spear", "giant spear",
			"elven hunting-spear"] as Array[String],
		"polearm": ["halberd", "lance", "pike", "poleaxe"] as Array[String],
		"bow": ["longbow", "embellished longbow", "black horn shortbow", "orkish shortbow",
			"yew longbow"] as Array[String],
		"crossbow": ["crossbow", "light crossbow"] as Array[String],
		"sling": ["sling"] as Array[String],
		"whip": ["whip", "scourge", "black many-tailed whip"] as Array[String],
		"shield": ["bejewelled shield", "tower shield", "ancient dwarven shield", "metal wall shield",
			"gilded round shield", "metal buckler"] as Array[String],
		"light": ["torch", "lantern"] as Array[String],
		"odd": ["orkish battle-standard", "pan of doom", "big spoon"] as Array[String],
	}
