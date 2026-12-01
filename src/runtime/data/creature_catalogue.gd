class_name CreatureCatalogue
extends RefCounted

# What to draw for a creature MUME has named.
#
# MUME mob names decompose: "a renegade uruk" and "a dirty uruk" are two uruks, not two
# models. The adjective is flavour and the head noun is the model, so a few dozen archetypes
# cover the overwhelming majority of what is ever in a room, and individuals are told apart
# by tint and size rather than by having their own mesh.
#
# Models are found by scanning assets/creatures rather than by naming files in the table.
# Character packs each have their own file naming, and none of them is known here, so an
# archetype says what words to look for in a filename and pools every model they find. A
# pack can therefore be extracted anywhere beneath assets/creatures, under whatever names it
# ships with, and be used without touching any code. Nothing breaks when a pack is absent:
# an archetype can name a declared stand-in to use until its proper model arrives, a
# humanoid archetype falls back to plain townsfolk, a beast to a silhouette, and a name that
# matches no archetype at all is drawn as one of the townsfolk.

const TABLE_PATH: String = "res://data/creature_catalogue.json"
## Scanned for models. Extract character packs here, in any arrangement of subfolders.
const CREATURE_ROOT: String = "res://assets/creatures"
const FALLBACK_HEIGHT: float = 1.70
const FALLBACK_TINT: Color = Color(0.55, 0.53, 0.48)
## What an archetype, or its stand-in, may say about how its body is drawn beyond which model
## it is: `body_tint` is multiplied into the body's own colours, and `clips` names the model's
## clips for the states and actions EntityView asks for. `rise` lifts the body off the floor by
## that many times its height, for a model whose clips hang below its export pose (the eagle's
## wings); `turn` turns it about the vertical, in degrees, for a model exported facing sideways;
## `girth` widens it, for a stand-in that should read heavier than what it borrows. They belong
## to one model, so none of them outlives a change of model: see with_model().
const LOOK_KEYS: Array[String] = ["body_tint", "clips", "rise", "turn", "girth"]
## Where the plain silhouettes are, one scene per shape (tools/make_silhouettes.gd).
const SILHOUETTE_ROOT: String = "res://assets/creatures/silhouettes"

var archetypes: Dictionary[String, Dictionary] = {}
## Every model found under CREATURE_ROOT.
var model_paths: PackedStringArray = []
## Word to the models it names. A model is indexed by the words in its own filename and in
## the folder holding it, because a pack often says what its creatures are only in the
## folder name: Standout 7's orc pack calls its files Ash_Walker and Bone_Whittler.
var _by_token: Dictionary[String, PackedStringArray] = {}
## The table's `neutral` entry: the words naming plain townsfolk, and how they stand.
var neutral: Dictionary = {}
## The townsfolk a name matching no archetype is drawn as -- players shown by name among them
## -- and what a humanoid archetype with no model of its own falls back to. Found among
## `model_paths`, so these are models of the packs, not a separate set of bodies.
var fallback_models: PackedStringArray = []
## Names that matched no archetype, and how often. This is the art backlog, ordered by what
## is actually being met rather than by what seems likely.
var unresolved: Dictionary[String, int] = {}

## The table's `female_words`: a name carrying one is drawn from an archetype's
## `female_models` where it has any.
var female_words: PackedStringArray = []
## The table's `player_races`: the only archetypes a player's name is matched against.
var player_races: PackedStringArray = []
## The table's `size_words`, word to a factor on a creature's height: "a tiny spider", "a young troll" (every kind).
var size_words: Dictionary = {}
## The smallest a creature's longest side is drawn, in metres: below it a snake or an ant is lost from the map's
## camera (FIX.122; BodyModel.fit_factor()).
const SMALLEST: float = 0.25
## The table's `model_looks`, a model's file name (no extension) to what is always true of
## drawing it, whoever chose it: the Medieval Woman's sword hidden, for one.
var model_looks: Dictionary = {}
## The table's `community_models`: file names (no extension) of Meshy community models, which rank with the packs.
var community: PackedStringArray = []

## Race and beast words (`names`), each tier a word to its archetype. Tried first.
var _keywords: Array[Dictionary] = []
## Plain words for Men (`plain_names`: man, woman, human), which any other race word in the
## same name outranks: an elven woman is an elf.
var _plain_keywords: Array[Dictionary] = []
## Occupations rather than races, consulted only when no race word matched.
var _weak_keywords: Array[Dictionary] = []

static func load_default() -> CreatureCatalogue:
	var catalogue := CreatureCatalogue.new()
	catalogue.load_table(TABLE_PATH)
	catalogue.scan(CREATURE_ROOT)
	return catalogue

func load_table(path: String) -> void:
	if not FileAccess.file_exists(path):
		push_warning("CreatureCatalogue: no table at %s" % path)
		return
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary:
		push_warning("CreatureCatalogue: %s is not an object" % path)
		return
	var data: Dictionary = parsed
	neutral = TypedRead.dict(data, "neutral")
	female_words = TypedRead.strings(data, "female_words")
	player_races = TypedRead.strings(data, "player_races")
	size_words = TypedRead.dict(data, "size_words")
	model_looks = TypedRead.dict(data, "model_looks")
	community = TypedRead.strings(data, "community_models")
	var table: Variant = data.get("archetypes")
	if not table is Dictionary:
		return
	var archetype_table: Dictionary = table
	for key: Variant in archetype_table:
		var entry: Variant = archetype_table[key]
		if entry is Dictionary:
			archetypes[str(key)] = entry
	build_keywords()
	build_fallback()

func build_keywords() -> void:
	_keywords = collect_keywords("names")
	_plain_keywords = collect_keywords("plain_names")
	_weak_keywords = collect_keywords("weak_names")

func collect_keywords(field: String) -> Array[Dictionary]:
	var collected: Array[Dictionary] = []
	for archetype: String in archetypes:
		for word: Variant in archetypes[archetype].get(field, []):
			collected.append({"word": str(word).to_lower(), "archetype": archetype,
				"order": collected.size()})
	# sort_custom is not stable, so words of equal length are kept in table order explicitly.
	# Without that, adding a word anywhere in the table could reshuffle which of two equally
	# long words in one name wins.
	collected.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_length: int = str(a["word"]).length()
		var b_length: int = str(b["word"]).length()
		if a_length != b_length:
			return a_length > b_length
		return TypedRead.int_of(a, "order") < TypedRead.int_of(b, "order"))
	return collected

## Indexes every model under `root`, however deeply nested.
func scan(root: String) -> void:
	model_paths = find_models(root)
	model_paths.sort()
	_by_token.clear()
	for path: String in model_paths:
		# The player bodies (assets/creatures/meshy/players, data/races.json, TODO A.18) are no mob's: a man of the
		# towns stays any of the townsfolk's bodies, not the one warrior a player wears.
		if "/players/" in path:
			continue
		for token: String in tokens_of(path):
			var holders: PackedStringArray = _by_token.get(token, PackedStringArray())
			# A folder and a filename can say the same word -- knight/Knight_01 -- and the
			# model should still be counted once.
			if not path in holders:
				holders.append(path)
			_by_token[token] = holders
	build_fallback()

## Gathers the townsfolk from what the scan found. Called again after every scan and table
## load, so the order they are done in does not matter.
func build_fallback() -> void:
	fallback_models = pool_of(TypedRead.arr(neutral, "models"), TypedRead.arr(neutral, "exclude"))

static func find_models(root: String) -> PackedStringArray:
	var found := PackedStringArray()
	for path: String in find_model_paths(root):
		# A model and its .import sit side by side and name the same resource, so the same
		# path is produced twice and has to be collapsed.
		if not path in found:
			found.append(path)
	return found

static func find_model_paths(root: String) -> PackedStringArray:
	var found := PackedStringArray()
	var directory := DirAccess.open(root)
	if directory == null:
		return found
	directory.list_dir_begin()
	var entry: String = directory.get_next()
	while not entry.is_empty():
		var path: String = root.path_join(entry)
		if directory.current_is_dir():
			if not entry.begins_with("."):
				found.append_array(find_model_paths(path))
		else:
			# An exported build serves imported scenes through a remap; strip the suffix so
			# both a source tree and an export produce the same list.
			var name: String = entry.trim_suffix(".remap").trim_suffix(".import")
			# Godot reads FBX natively, and several packs ship nothing else.
			if name.get_extension().to_lower() in ["glb", "gltf", "fbx"]:
				found.append(root.path_join(name))
		entry = directory.get_next()
	directory.list_dir_end()
	return found

# -- Resolving -------------------------------------------------------------------------

## What to draw for this creature: which archetype it is, the model to use, how tall it
## stands and what colour marks it, and, where the archetype says so, `body_tint` and
## `clips`. `archetype` is empty when nothing matched; the creature is then drawn as one of
## the neutral townsfolk.
func resolve(mob_name: String) -> Dictionary:
	var archetype: String = match_archetype(mob_name)
	if archetype.is_empty():
		var bare: String = mob_name.strip_edges().to_lower()
		if not bare.is_empty():
			unresolved[bare] = TypedRead.int_of(unresolved, bare, 0) + 1
		return townsfolk(mob_name)

	return appearance_of(archetype, mob_name)

## What to draw for a player. A player's name is their own choice, so it is matched against
## race words only (`player_races`): "*a Hobbit*" is a hobbit, while players called Pike, Lark
## or Shade are townsfolk, not a fish, a crow and a wraith.
func resolve_player(player_name: String) -> Dictionary:
	# A player's name is one word; a name of several ("Stray dog", a follower the group packet calls an ally) is a
	# creature's, read as any creature's name is: the user, 2026-10-11, of a stray dog drawn as a man in a vest: "Thats
	# not really a stray dog".
	# An unknown player stays a player ("*a Hobbit*", in asterisks).
	var bare: String = player_name.strip_edges()
	if bare.contains(" ") and not bare.begins_with("*"):
		return resolve(bare)
	var archetype: String = match_in(player_name, player_races, false)
	if archetype.is_empty():
		return townsfolk(player_name)
	var appearance: Dictionary = appearance_of(archetype, player_name)
	# A player has no side: what an orc player wields is its own (EntityView.set_side()).
	appearance.erase("side")
	return appearance

## One of the neutral townsfolk, as an appearance.
func townsfolk(mob_name: String) -> Dictionary:
	return {
		"archetype": "",
		"model": pick_fallback(mob_name),
		"height": TypedRead.num(neutral, "height", FALLBACK_HEIGHT),
		"tint": Color(str(neutral.get("tint", FALLBACK_TINT.to_html(false)))),
	}

## What an archetype looks like, named directly rather than found by matching a creature's
## name. `variation` only decides which of several equally good models is used, so that a
## given creature keeps its appearance; it is not matched against archetype words.
##
## The archetype's own models come first, its `female_models` first of all for a name that says
## a woman. Only when none is installed is its declared stand-in used, with the stand-in's own
## height, body tint and clips, and `stand_in` set in the result. Failing both, a humanoid
## archetype takes one of the townsfolk and a beast its plain silhouette, with `silhouette` set.
## A creature named tiny, young or huge is drawn that much smaller or larger (`size_words`); none is drawn with its
## longest side under SMALLEST (BodyModel.fit_factor()).
func appearance_of(archetype: String, variation: String) -> Dictionary:
	var entry: Dictionary = archetypes.get(archetype, {})
	var model: String = ""
	var woman: bool = says_any(variation, female_words)
	if entry.has("female_models") and woman:
		model = pick_sexed(TypedRead.arr(entry, "female_models"), variation, TypedRead.arr(entry, "exclude"), true,
			TypedRead.flag(entry, "named_first"))
	if model.is_empty():
		model = pick_sexed(TypedRead.arr(entry, "models"), variation, TypedRead.arr(entry, "exclude"), woman,
			TypedRead.flag(entry, "named_first"))
	var appearance: Dictionary = {
		"archetype": archetype,
		"model": model,
		"height": TypedRead.num(entry, "height", FALLBACK_HEIGHT),
		"tint": Color(str(entry.get("tint", "#8a8377"))),
	}
	if entry.has("side"):
		# Whose side the creature is on, "evil" or none: what it may carry (WeaponProps.model_path()).
		appearance["side"] = str(entry["side"])
	add_looks(appearance, entry)
	var stand_in: Variant = entry.get("stand_in", {})
	var substitute: Dictionary = TypedRead.dict_of(stand_in)
	if str(appearance["model"]).is_empty() and not substitute.is_empty():
		var borrowed: String = pick_model(TypedRead.arr(substitute, "models"), variation,
			TypedRead.arr(substitute, "exclude"))
		if not borrowed.is_empty():
			appearance["model"] = borrowed
			appearance["stand_in"] = true
			if substitute.has("height"):
				appearance["height"] = TypedRead.num(substitute, "height")
			# The archetype's clips were written for its proper model, not the substitute.
			for key: String in LOOK_KEYS:
				appearance.erase(key)
			add_looks(appearance, substitute)
	var beast: bool = not TypedRead.flag(entry, "fallback", true)
	if str(appearance["model"]).is_empty() and beast:
		var shape: Variant = entry.get("silhouette", "")
		var spec: Dictionary = shape if shape is Dictionary else {"shape": str(shape)}
		var path: String = SILHOUETTE_ROOT.path_join(str(spec.get("shape", "")) + ".tscn")
		if not str(spec.get("shape", "")).is_empty() and ResourceLoader.exists(path):
			appearance["model"] = path
			appearance["silhouette"] = true
			for key: String in LOOK_KEYS:
				appearance.erase(key)
			add_looks(appearance, spec)
	if str(appearance["model"]).is_empty() and not beast:
		appearance["model"] = pick_fallback(variation)
		for key: String in LOOK_KEYS:
			appearance.erase(key)
	# Every kind, beasts and people alike (the user, 2026-10-09, TODO FIX.122: "For now, probably every kind"): a young
	# troll is smaller than his comrades. Nothing is drawn under SMALLEST, so a snake or an ant can be seen: that is
	# BodyModel.fit_factor()'s, on the body's longest side, since a flat body's height says little of its size.
	appearance["height"] = TypedRead.num(appearance, "height") * size_of(variation, archetype)
	return appearance

func size_of(mob_name: String, archetype: String = "") -> float:
	var entry: Dictionary = archetypes.get(archetype, {})
	var own: Array = TypedRead.arr(entry, "names") + TypedRead.arr(entry, "weak_names")
	for word: String in hyphen_parts(split_words(mob_name)):
		# A word that names the kind itself is not a size: a giant is not a giant giant.
		if size_words.has(word) and not word in own:
			return TypedRead.num(size_words, word)
	return 1.0

static func says_any(mob_name: String, words: PackedStringArray) -> bool:
	if words.is_empty():
		return false
	for word: String in hyphen_parts(split_words(mob_name)):
		if word in words:
			return true
	return false

## Copies the drawing hints of a table entry into an appearance, typed for EntityView.
static func add_looks(appearance: Dictionary, entry: Dictionary) -> void:
	if entry.has("body_tint"):
		appearance["body_tint"] = Color(str(entry["body_tint"]))
	var clips: Dictionary = TypedRead.dict(entry, "clips")
	if not clips.is_empty():
		# A copy, so that nothing the caller does to one figure's clips reaches the table.
		appearance["clips"] = clips.duplicate()
	for key: String in ["rise", "turn", "girth"]:
		if entry.has(key):
			appearance[key] = TypedRead.num(entry, key)

## `appearance` drawn with `model` instead of its own, as when a hand or a notable chooses the
## body. The looks the catalogue gave for its own model -- a stand-in's tint, its clips, a lift
## -- are dropped with it, and so are the stand_in and silhouette marks, because the chosen body
## is neither. Choosing the same model, or none, changes nothing.
static func with_model(appearance: Dictionary, model: String) -> Dictionary:
	if model.is_empty() or model == str(appearance.get("model", "")):
		return appearance
	for key: String in LOOK_KEYS:
		appearance.erase(key)
	appearance.erase("stand_in")
	appearance.erase("silhouette")
	appearance["model"] = model
	return appearance

## `appearance` drawn with the body a hand chose for a creature (its `model` entry in mobs.json): with_model(), and the
## chosen body's own clip names where the hand gave them (`clips`, state or action to clip name, as an archetype's):
## the Tripo kraken's Slam is its bash.
##
## The hand may also set the body apart from others that share its model (2026-10-28, the user: one Tripo body for
## several mobs, told apart cheaply): `body_tint` multiplied into its colours, `girth` to widen it, `height` in metres
## or `size` times the height the catalogue gives, and `accessories` it carries or wears, as a notable's.
static func with_choice(appearance: Dictionary, choice: Dictionary) -> Dictionary:
	appearance = with_model(appearance, str(choice.get("model", "")))
	var clips: Dictionary = TypedRead.dict(choice, "clips")
	if not clips.is_empty():
		appearance["clips"] = clips.duplicate()
	if choice.get("body_tint") is String:
		appearance["body_tint"] = Color(str(choice["body_tint"]))
	if choice.has("girth"):
		appearance["girth"] = TypedRead.num(choice, "girth")
	if choice.has("height"):
		appearance["height"] = TypedRead.num(choice, "height")
	elif choice.has("size"):
		appearance["height"] = TypedRead.num(appearance, "height", FALLBACK_HEIGHT) * TypedRead.num(choice, "size")
	if choice.get("accessories") is Array:
		appearance["accessories"] = worn_of(TypedRead.arr(choice, "accessories"))
	return appearance

## Accessories as a table writes them (a kind, or a Dictionary with a "kind" and its params, its "tint" in hex) as
## EntityView.attach_accessory() takes them, the tint a Color. One without a kind is left out.
static func worn_of(raw: Array) -> Array:
	var worn: Array = []
	for item: Variant in raw:
		var piece: Dictionary = {"kind": item} if item is String else TypedRead.dict_of(item).duplicate()
		if piece.get("tint") is String:
			piece["tint"] = Color(str(piece["tint"]))
		if not str(piece.get("kind", "")).is_empty():
			worn.append(piece)
	return worn

## The archetype a creature's name names.
##
## Races and beasts are looked for before occupations, because MUME names most creatures by
## both: an elven guard is an elf, an orc captain is an orc, and only a creature named by its
## job alone falls back to what that job usually is. The plain words for Men come between, so
## an elven woman is an elf and a dwarf woman a dwarf, not a Man.
##
## Within each of those, the word furthest into the name wins, because English puts the head
## noun last: a cattle egret is an egret, a dwarven statue is a statue, a Rohirrim horse a
## horse. What follows "of" only qualifies what comes before it, so "a horse of the Rohirrim"
## is looked for in "a horse" first, and the whole name only when that finds nothing.
##
## Each is tried against the whole words and then against the parts of hyphenated ones, so
## "Crusher, a huge cave-troll" and "an elite orc-guard" are found while a half-elf, whose whole
## word matches, stays a half-elf. A beast before a trade names the trade, not the beast: a
## horse-thief is a thief and a wolf-hunter a hunter.
func match_archetype(mob_name: String) -> String:
	return match_in(mob_name, PackedStringArray(), true)

## match_archetype() limited to the archetypes in `only` (all when empty), and to race words
## alone unless `with_trades`.
func match_in(mob_name: String, only: PackedStringArray, with_trades: bool) -> String:
	var words: PackedStringArray = split_words(mob_name)
	if words.is_empty():
		return ""
	var scopes: Array[PackedStringArray] = []
	var cut: int = words.find("of")
	if cut > 0:
		scopes.append(words.slice(0, cut))
	scopes.append(words)
	for scope: PackedStringArray in scopes:
		var parts: PackedStringArray = compound_parts(scope)
		var tiers: Array = [_keywords, _plain_keywords, _weak_keywords] if with_trades \
			else [_keywords, _plain_keywords]
		for keywords: Array[Dictionary] in tiers:
			var found: String = last_match(keywords, scope, only)
			if found.is_empty() and parts != scope:
				found = last_match(keywords, parts, only)
			if not found.is_empty():
				return found
	return ""

## The words with every hyphenated one replaced, where it stands, by its pieces. A beast piece
## before a trade is left out, so that the trade is what the compound is found by.
func compound_parts(words: PackedStringArray) -> PackedStringArray:
	var parts := PackedStringArray()
	for word: String in words:
		if not "-" in word:
			parts.append(word)
			continue
		var pieces: PackedStringArray = word.split("-", false)
		var trade: bool = not pieces.is_empty() and is_keyword(_weak_keywords, pieces[-1])
		for index: int in pieces.size():
			if trade and index < pieces.size() - 1 and is_beast(archetype_of_word(pieces[index])):
				continue
			parts.append(pieces[index])
	return parts

func is_beast(archetype: String) -> bool:
	if archetype.is_empty():
		return false
	var entry: Dictionary = archetypes.get(archetype, {})
	return not TypedRead.flag(entry, "fallback", true)

func archetype_of_word(word: String) -> String:
	for keywords: Array[Dictionary] in [_keywords, _plain_keywords]:
		for keyword: Dictionary in keywords:
			if str(keyword["word"]) == word:
				return str(keyword["archetype"])
	return ""

static func is_keyword(keywords: Array[Dictionary], word: String) -> bool:
	return keywords.any(func(keyword: Dictionary) -> bool: return str(keyword["word"]) == word)

## The archetype of the keyword that ends furthest into `words`, limited to `only` when it is
## not empty. Keywords come longest first, so of two ending at the same word, the longer phrase
## ("black widow") wins over the shorter.
static func last_match(keywords: Array[Dictionary], words: PackedStringArray,
		only: PackedStringArray = PackedStringArray()) -> String:
	var best: String = ""
	var best_end: int = -1
	for keyword: Dictionary in keywords:
		var archetype: String = str(keyword["archetype"])
		if not only.is_empty() and not archetype in only:
			continue
		var end: int = ends_at(str(keyword["word"]), words)
		if end > best_end:
			best_end = end
			best = archetype
	return best

## Where the last whole occurrence of a word or phrase in `words` ends, or -1.
static func ends_at(keyword: String, words: PackedStringArray) -> int:
	var pieces: PackedStringArray = keyword.split(" ", false)
	if pieces.is_empty():
		return -1
	for start: int in range(words.size() - pieces.size(), -1, -1):
		var hit: bool = true
		for offset: int in pieces.size():
			if words[start + offset] != pieces[offset]:
				hit = false
				break
		if hit:
			return start + pieces.size() - 1
	return -1

## The archetype of the first keyword, in `keywords`' order, that appears in the words.
static func first_match(keywords: Array[Dictionary], words: PackedStringArray) -> String:
	for keyword: Dictionary in keywords:
		if ends_at(str(keyword["word"]), words) >= 0:
			return str(keyword["archetype"])
	return ""

## Lowercased words. The hyphen and apostrophe are kept because they join a word rather
## than separating two: "half-elf" and "uruk-hai" are each one word, which is what stops a
## half-elf also matching "elf".
static func split_words(mob_name: String) -> PackedStringArray:
	var cleaned: String = ""
	for character: String in mob_name.to_lower():
		cleaned += character if is_word_character(character) else " "
	var words := PackedStringArray()
	for word: String in cleaned.split(" ", false):
		var trimmed: String = word.lstrip("-'").rstrip("-'")
		if not trimmed.is_empty():
			words.append(trimmed)
	return words

## The words followed by the pieces of every hyphenated one, for a second look when the whole
## words matched nothing.
static func hyphen_parts(words: PackedStringArray) -> PackedStringArray:
	var parts: PackedStringArray = words.duplicate()
	for word: String in words:
		if "-" in word:
			for piece: String in word.split("-", false):
				parts.append(piece)
	return parts

static func is_word_character(character: String) -> bool:
	if character in "-'":
		return true
	# A letter changes when its case is flipped; a digit or a mark does not. This keeps the
	# accented letters in names like "Numenorean" spelled the Tolkien way, without having to
	# list them.
	return character.to_upper() != character.to_lower() or character.is_valid_int()

## One of the models named by the archetype's words. Every word's models are pooled, in the
## order the words are listed and without repeats, and those carrying an `excluded` word are
## dropped. Words are matched against whole tokens rather than as substrings, because a
## substring match makes "ant" find the fantasy-heroes folder and "cat" find anything at all.
##
## Where the creature's own name says a word some of the pooled models carry, only those
## are chosen from: "a white horse" is the white one, "a goblin archer" the archer. The
## choice among what is left is made from the name, so a given kind of creature looks the
## same at every meeting while a pack's variants still get used.
func pick_model(wanted: Array, mob_name: String, excluded: Array = [], named_first: bool = false) -> String:
	var pool: PackedStringArray = pool_of(wanted, excluded)
	if pool.is_empty():
		return ""
	return pick_from(pool, mob_name, named_first)

## One of `pool` for `mob_name`: from the best source (best_made()), a body the name's words pick (named_in()) chosen
## within it. With `named_first` (an archetype whose words are different creatures: a slug, an ant, a beetle) the
## name's pick comes first and the best source only chooses among what it picked.
func pick_from(pool: PackedStringArray, mob_name: String, named_first: bool) -> String:
	if named_first:
		var picked: PackedStringArray = named_in(pool, mob_name)
		pool = best_made(picked if not picked.is_empty() else pool)
	else:
		pool = best_made(pool)
		var named: PackedStringArray = named_in(pool, mob_name)
		if not named.is_empty():
			pool = named
	return pool[absi(mob_name.hash()) % pool.size()]

## A model of `wanted` for a creature its name makes a woman or not (2026-10-09, the common bodies of each race): a
## woman's name takes a body whose file says female where the pool has one; any other name never takes such a body
## (a man of the towns is not drawn as a farmwife); a pool with nothing else falls back on the whole pool.
func pick_sexed(wanted: Array, mob_name: String, excluded: Array, woman: bool, named_first: bool = false) -> String:
	if woman:
		var women: PackedStringArray = []
		for path: String in pool_of(wanted, excluded):
			if "female" in tokens_of(path):
				women.append(path)
		if not women.is_empty():
			return pick_from(women, mob_name, named_first)
	var model: String = pick_model(wanted, mob_name, excluded + ["female"], named_first)
	return model if not model.is_empty() else pick_model(wanted, mob_name, excluded, named_first)

## The models of `pool` from the best source it holds (the user, 2026-11-19: "use tripo over meshy, meshy over the
## quaternius models in general"): Tripo's, else our own Meshy ones, else the rest (the packs, Quaternius and the Meshy
## community models of `community`). pick_from() says when a name's words come first.
func best_made(pool: PackedStringArray) -> PackedStringArray:
	var best: int = 0
	for path: String in pool:
		best = maxi(best, made_rank(path))
	var kept := PackedStringArray()
	for path: String in pool:
		if made_rank(path) == best:
			kept.append(path)
	return kept

func made_rank(path: String) -> int:
	if "/tripo/" in path:
		return 2
	return 1 if "/meshy/" in path and not path.get_file().get_basename() in community else 0

## Every model any of `wanted` names, once each, less those carrying an `excluded` word.
func pool_of(wanted: Array, excluded: Array = []) -> PackedStringArray:
	var pool := PackedStringArray()
	for word: Variant in wanted:
		for path: String in _by_token.get(str(word).to_lower(), PackedStringArray()):
			if not path in pool and not carries_any(path, excluded):
				pool.append(path)
	return pool

static func carries_any(path: String, words: Array) -> bool:
	if words.is_empty():
		return false
	var tokens: PackedStringArray = tokens_of(path)
	for word: Variant in words:
		# A word starting with "/" is a folder of the path: "/quaternius/" leaves a whole pack out.
		if str(word).begins_with("/") and str(word) in path:
			return true
		if str(word).to_lower() in tokens:
			return true
	return false

## The models of `pool` that carry the most words of the creature's name, or none when no model
## carries any. Counting rather than asking for any one word is what tells "a white horse"
## the white one: both horses carry "horse", only one also carries "white".
static func named_in(pool: PackedStringArray, mob_name: String) -> PackedStringArray:
	var words: PackedStringArray = hyphen_parts(split_words(mob_name))
	var named := PackedStringArray()
	var best: int = 0
	for path: String in pool:
		var said: Dictionary[String, bool] = {}
		for token: String in tokens_of(path):
			if token in words:
				said[token] = true
		if said.size() > best:
			best = said.size()
			named.clear()
		if said.size() == best and best > 0:
			named.append(path)
	return named

## The words a model is known by: those in its filename and in the name of the folder it
## sits in. Runs of capitals start a new word, because packs name files PascalCase as often
## as they use separators -- "MushroomKing" is a mushroom and a king.
static func tokens_of(path: String) -> PackedStringArray:
	var source: String = path.get_base_dir().get_file() + " " + path.get_file().get_basename()
	var tokens := PackedStringArray()
	var current: String = ""
	var previous_was_lower: bool = false
	for character: String in source:
		var is_letter: bool = character.to_upper() != character.to_lower()
		if not is_letter and not character.is_valid_int():
			if not current.is_empty():
				tokens.append(current.to_lower())
				current = ""
			previous_was_lower = false
			continue
		if is_letter and character == character.to_upper() and previous_was_lower \
				and not current.is_empty():
			tokens.append(current.to_lower())
			current = ""
		current += character
		previous_was_lower = is_letter and character == character.to_lower()
	if not current.is_empty():
		tokens.append(current.to_lower())
	return tokens

## One of the neutral townsfolk, the same one for the same name every time.
func pick_fallback(mob_name: String) -> String:
	if fallback_models.is_empty():
		return ""
	# A woman's name takes a woman's body where the townsfolk have one, any other name a man's (2026-10-09).
	var woman: bool = says_any(mob_name, female_words)
	var sexed: PackedStringArray = []
	for path: String in fallback_models:
		if ("female" in tokens_of(path)) == woman:
			sexed.append(path)
	var pool: PackedStringArray = sexed if not sexed.is_empty() else fallback_models
	return pool[absi(mob_name.hash()) % pool.size()]

## How many models were found, which is the quickest way to tell whether a pack was actually
## extracted where the catalogue looks for it.
func model_count() -> int:
	return model_paths.size()

# -- Drawing ---------------------------------------------------------------------------

## Finishes a figure EntityView has just built from `appearance` (configure_creature or rebody):
## what the appearance says beyond the model, clips and height. `body_tint` is multiplied into
## the body's own colours, per mesh where `mesh_tints` names one; `hide_meshes` hides meshes by
## name; `emission` gives the body a faint glow of that colour and `glow` = 0 puts out one the
## model has; `girth` widens the body, `turn` turns it, and `rise` lifts it, nameplate and all.
## What `model_looks` says of the model is added, whoever chose it.
##
## The materials are copies, set as surface overrides, so the model's own are untouched and
## EntityView's spirit look, which uses the material override, still comes and goes over them.
func dress(view: Node3D, appearance: Dictionary) -> void:
	var looks: Dictionary = appearance.duplicate()
	var extra_looks: Variant = model_looks.get(str(appearance.get("model", "")).get_file().get_basename(), {})
	if extra_looks is Dictionary:
		var extra: Dictionary = extra_looks
		for key: Variant in extra:
			if key == "hide_meshes" and looks.has(key):
				looks[key] = TypedRead.arr(looks, key) + TypedRead.arr(extra, key)
			elif not looks.has(key):
				looks[key] = extra[key]
	var bodies: Array[Node3D] = bodies_of(view)
	var height: float = TypedRead.num(looks, "height", FALLBACK_HEIGHT)
	var girth: float = TypedRead.num(looks, "girth", 1.0)
	var turn: float = TypedRead.num(looks, "turn", 0.0)
	var rise: float = TypedRead.num(looks, "rise", 0.0) * height
	for body: Node3D in bodies:
		body.scale.x *= girth
		body.scale.z *= girth
		body.rotation.y += deg_to_rad(turn)
		body.position.y += rise
	var plate: Variant = view.get("plate")
	if rise != 0.0 and plate is Node3D:
		var plate_node: Node3D = plate
		plate_node.position.y += rise
	var hidden: Array = looks.get("hide_meshes", []) if looks.get("hide_meshes") is Array else []
	var tint: Color = colour_of(looks.get("body_tint"), Color.WHITE)
	var mesh_tints: Dictionary = looks.get("mesh_tints", {}) if looks.get("mesh_tints") is Dictionary else {}
	var has_glow: bool = looks.has("emission")
	var glow: Color = colour_of(looks.get("emission"), Color.BLACK)
	var glow_off: bool = looks.has("glow") and TypedRead.num(looks, "glow") <= 0.0
	for body: Node3D in bodies:
		for node: Node in body.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.mesh == null or not part_of_body(mesh, body):
				continue
			if names_any(mesh, hidden):
				mesh.visible = false
				continue
			var shade: Color = tint
			for name: Variant in mesh_tints:
				if names_any(mesh, [name]):
					shade = colour_of(mesh_tints[name], tint)
			if shade == Color.WHITE and not has_glow and not glow_off:
				continue
			for surface: int in mesh.get_surface_override_material_count():
				var source := mesh.get_active_material(surface) as BaseMaterial3D
				var copy: BaseMaterial3D = source.duplicate() as BaseMaterial3D if source != null \
					else StandardMaterial3D.new()
				copy.albedo_color = copy.albedo_color * shade
				if glow_off:
					copy.emission_enabled = false
				elif has_glow:
					copy.emission_enabled = true
					copy.emission = glow
					copy.emission_energy_multiplier = 0.35
				mesh.set_surface_override_material(surface, copy)

## The nodes EntityView built the body from: everything under the figure but its nameplate, its
## target ring and its selection mark.
static func bodies_of(view: Node3D) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for child: Node in view.get_children():
		var spatial := child as Node3D
		# The figure's rings are its BodyMarks' (EntityView.marks), asked by name: this layer sits below the bodies.
		var marks: Variant = view.get("marks")
		if spatial == null or spatial == view.get("plate"):
			continue
		if marks is Object:
			var marks_object: Object = marks
			if TypedRead.flag_of(marks_object.call("owns", spatial)):
				continue
		if spatial is MeshInstance3D and (spatial as MeshInstance3D).mesh is TorusMesh:
			continue
		found.append(spatial)
	return found

## True for a mesh that is shown and is the body's own: not a prop hung on it by
## attach_accessory() (a `Worn_` attachment, which has its own tint), and not the mannequin a
## retargeted body carries hidden.
static func part_of_body(mesh: MeshInstance3D, body: Node3D) -> bool:
	var walker: Node = mesh
	while walker != null and walker != body:
		if walker is Node3D and not (walker as Node3D).visible:
			return false
		if str(walker.name).begins_with("Worn_"):
			return false
		walker = walker.get_parent()
	return true

## True when the mesh's node or its mesh resource is called one of `names`, or starts with one:
## importers add suffixes ("Cross_001").
static func names_any(mesh: MeshInstance3D, names: Array) -> bool:
	var own: PackedStringArray = [str(mesh.name).to_lower(),
		(mesh.mesh.resource_name if mesh.mesh != null else "").to_lower()]
	for wanted: Variant in names:
		var word: String = str(wanted).to_lower()
		for name: String in own:
			if not word.is_empty() and (name == word or name.begins_with(word + "_") or name.begins_with(word + ".")):
				return true
	return false

static func colour_of(value: Variant, otherwise: Color) -> Color:
	if value is Color:
		return value
	if value is String:
		var text: String = value
		if not text.is_empty():
			return Color(text)
	return otherwise
