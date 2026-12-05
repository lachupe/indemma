extends SceneTree

# Which mobs have a body, which bodies can do what, and what the super mobs should look like.
#
#     ./run.sh --headless --script tools/model_coverage.gd
#     ./run.sh --headless --script tools/model_coverage.gd -- --out=/some/folder/model-coverage.md
#
# Writes the overview (default <storage>/reports/model-coverage/model-coverage.md, tools/store_paths.py reports)
# and the full per-mob list beside it (model-coverage-mobs.md, which tools/model_writeup.py reads), in three parts:
#
# 1. Every mob in data/mobs/mobs.json and every notable in data/mobs/notables.json, resolved the
#    way RoomOccupants.appearance_for() does -- a body chosen by hand in mobs.json first, then the
#    notable table, then the creature catalogue by name -- and classed by what it is drawn with:
#    `model` (a model of its own kind), `stand-in` (another kind's model, declared as a stand-in),
#    `townsfolk` (the neutral pool a name matching nothing falls back to), `silhouette`, `none`.
# 2. Every model the catalogue's scan finds, against the main list of actions. A body that takes
#    the animation library (RetargetedBody.wants_library) covers what the library's clips and the
#    pose library's held poses answer; an animal covers what its own clip names answer. Clip names
#    are matched the way EntityView.bind_clips() matches them, with the catalogue's `clips`
#    overrides for the archetypes whose pool holds the model.
# 3. The super mobs (the `wiki:super mobs` source): what each draws with today, and a proposal
#    for its body, kept in SMOBS below, since which body suits which smob is a judgement.
#
# Nothing is drawn; models are instanced only to read their skeletons and clip lists.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MOBS_PATH: String = "res://data/mobs/mobs.json"
const DEFAULT_OUT: String = "model-coverage.md"  # in <storage>/reports/model-coverage/
const NotableMobs = preload("res://src/runtime/features/notable_mobs.gd")
const CLASSES: Array[String] = ["model", "stand-in", "townsfolk", "silhouette", "none"]
## The held poses PoseLibrary builds for every body on the library.
const POSE_CLIPS: Array[String] = ["Pose_Sit", "Pose_Rest", "Pose_Lie", "Pose_Kneel", "Pose_Ride"]
## Room lines are resolved too, but a line-only entry becomes its creature's once it is met, so it
## is marked.
const LINE_PREFIX: String = "line:"
## The per-mob list goes to its own file past this many rows.
const INLINE_ROWS: int = 300

## The main list of actions: the label, the EntityView.POSE_CLIPS rows and ACTION_CLIPS rows that
## answer it, and the clip names that only stand in for it -- a walk played for a run, a hit
## reaction for a knockdown, a duck for a block. A stand-in clip is marked `~`, not covered.
const MAIN_ACTIONS: Array[Array] = [
	["idle", ["idle"], [], []],
	["walk", ["walk"], [], []],
	["run", ["run", "jog"], [], ["walk", "walking", "walk_a"]],
	["swim", ["swim", "swim_idle"], [], []],
	["sit", ["sit"], [], ["duck", "crouch", "idle_headlow", "idle_2_headlow", "sitting_idle"]],
	["rest/lie", ["rest", "down"], [], ["eating"]],
	["sleep", ["sleep"], [], []],
	["ride", ["ride"], [], []],
	["attack", [], ["attack", "attack_unarmed"], []],
	["hit", [], ["hit_head", "hit_body", "flinch"], []],
	["parry/block", [], ["parry"], ["duck"]],
	["knockdown", [], ["knockdown"], ["hitreact", "hitrecieve", "idle_hitreact1", "idle_hitreact2"]],
	["cast", ["cast"], ["cast_start", "cast_release"], []],
	["die", ["die"], ["die"], []],
	["get up", [], ["get_up", "stand_up"], []],
]

## The Meshy bodies (the Standout 7 pack the proposals first named was removed, 2026-10-10).
const MY: String = "res://assets/creatures/meshy/"
const QN: String = "res://assets/creatures/quaternius/"

## The super mobs and what to draw them with. `key` is the mobs.json entry; `boss` the name MUME
## shows for the mob that page is about (for a zone page, its chief mob); `kinds` the archetypes
## that are the right kind for it; `archetype` and `file` the proposed body; `source` how to get
## it; `look` the size, tint and prop for the special treatment; `hand_on` the mobs.json key a
## hand entry would go under ("" where none is wanted: a zone page, a notable, or a name that
## already resolves right); `sure` false where the proposal is a guess about what the mob is.
## Quoted room lines are from the map's saved contents (MMapper's export, $(tools/store_paths.py map)).
const SMOBS: Array = [
	{"key": "broghha", "boss": "Broghha", "kinds": ["dunlending"], "archetype": "dunlending",
		"file": MY + "Dunlending_Soldier_Male_Meshy.glb", "sure": true,
		"source": "Thug (stopgap); builder: Universal male, chest 1.15, height 1.9, fur-and-leather outfit, earth-red palette",
		"look": "1.95, girth 1.4; #6b5240; circlet (bronze), cloak (fur, #5a4a3a)", "hand_on": "broghha",
		"note": "'Broghha the enormously fat Dunlending chieftain is here.' (the map's saved contents)"},
	{"key": "chief of tharbad", "boss": "The Chief of Tharbad", "kinds": ["brigand", "man"], "archetype": "brigand",
		"file": MY + "Brigand_Chief_Male_Meshy.glb", "sure": true,
		"source": "Poacher", "look": "1.8; #4a4038; cloak (#2e2a26)", "hand_on": "chief of tharbad",
		"note": "chief of the thieves of Tharbad"},
	{"key": "dead knight", "boss": "The Dead Knight", "kinds": ["wraith", "skeleton", "undead"], "archetype": "wraith",
		"file": MY + "Skeleton_Warrior_Meshy.glb", "sure": false,
		"source": "Skeleton Army Skeleton (installing)", "look": "2.0; #b9c0c8; circlet (silver), cloak (#2a2c30)",
		"hand_on": "dead knight", "note": "'The Dead Knight stands before you wielding a great sword.', in Celepharn's hall with skeletal warriors; 'dead knight' is a wraith word today"},
	{"key": "dunland orc caves / orkish chieftain", "boss": "An orkish chieftain", "kinds": ["orc", "uruk"], "archetype": "orc",
		"file": MY + "Uruk_Captain_Meshy.glb", "sure": true,
		"source": "Ironbound_Marauder", "look": "1.8; #48533a; crown (iron, #4a4a4a)", "hand_on": "orkish chieftain",
		"note": "the name already resolves to an orc; the hand entry only fixes the heaviest orc body"},
	{"key": "dunland vellum place", "boss": "A spirit", "zone": true, "kinds": ["wraith"], "archetype": "wraith",
		"file": MY + "Wraith_Ghost_Hooded_Meshy.glb", "sure": false,
		"source": "Horror Ghost (installing); its stone guardians: Golem Rock_Golem", "look": "1.9; #9aa4b0 with a faint emission",
		"hand_on": "", "note": "a zone page: a spirit, stone guardians and wraiths behind the sarcophagus; the spirit's MUME name is unknown"},
	{"key": "dwarven statue", "boss": "A dwarven statue", "kinds": ["construct"], "archetype": "construct",
		"file": MY + "players/Dwarf_Warrior_Male_Meshy.glb", "sure": false,
		"source": "Dwarf_Warrior in stone; or Golem Rock_Golem (installing)", "look": "2.0; #8c8a84 (stone)",
		"hand_on": "dwarven statue", "note": "a statue of a dwarf that comes to life; the stone tint needs notables.json, not mobs.json"},
	{"key": "east evil priest", "boss": "An evil priest", "kinds": ["wizard", "numenorean"], "archetype": "wizard",
		"file": MY + "Necromancer_Sorcerer_Male_Meshy.glb", "sure": true,
		"source": "Necromancer", "look": "1.85; #3a3440; staff (#1e1c1a)", "hand_on": "evil priest",
		"note": "a perma-sanced, blinding priest behind orc guards"},
	{"key": "eblees", "boss": "Eblees", "kinds": ["plant", "wraith"], "archetype": "plant",
		"file": "res://assets/creatures/treant/Tree02_FBX.fbx", "sure": false,
		"source": "Treant Tree02, darkened (installing); wanted: a dark forest spirit", "look": "3.0; #3a3a30; ember emission",
		"hand_on": "eblees", "note": "master of Mirkwood's tree-horrors; what he is, is a guess"},
	{"key": "ebon wraith", "boss": "An ebon wraith", "kinds": ["wraith"], "archetype": "wraith",
		"file": MY + "Wraith_Ghost_Hooded_Meshy.glb", "sure": true,
		"source": "Horror Ghost, near-black (installing)", "look": "2.0; #1e1e24; cloak (#141418)",
		"hand_on": "", "note": "resolves to wraith by name, so the Horror pack alone replaces the stand-in"},
	{"key": "fangorn trees", "boss": "A black alder", "zone": true, "kinds": ["plant"], "archetype": "plant",
		"file": "res://assets/creatures/treant/Tree01_FBX.fbx", "sure": true,
		"source": "Treant Tree01 and Tree02 (installing)", "look": "3.0-4.0; per-tree tints (alder dark, birch pale)",
		"hand_on": "", "note": "a zone page: a dozen named trees; all resolve to plant by name"},
	{"key": "ghostly captain", "boss": "The ghostly captain", "kinds": ["wraith", "undead"], "archetype": "wraith",
		"file": MY + "Wraith_Ghost_Hooded_Meshy.glb", "sure": true,
		"source": "Horror Ghost (installing)", "look": "1.9; #aab4c0 with a faint emission; cloak",
		"hand_on": "ghostly captain", "note": "'ghostly' is not a wraith word, so the name finds the soldier's 'captain'"},
	{"key": "kraken", "boss": "Kraken", "kinds": ["beast"], "archetype": "beast",
		"file": "", "sure": true,
		"source": "wanted: an octopus with tentacle clips (swim idle, attack, die)", "look": "3.0; #3a4a50",
		"hand_on": "", "note": "a mound silhouette today"},
	{"key": "light shields", "boss": "Malardil", "zone": true, "kinds": ["numenorean", "man", "soldier"], "archetype": "numenorean",
		"file": MY + "Man_Noble_Male_Meshy.glb", "sure": false,
		"source": "Knight_02", "look": "1.85; #4a4a52; circlet (silver)",
		"hand_on": "", "note": "a zone page: Malardil's castle and Bill Ferny's house; Malardil is not in mobs.json"},
	{"key": "master assassin", "boss": "The assassin master", "kinds": ["brigand"], "archetype": "brigand",
		"file": MY + "Brigand_Cutthroat_Male_Meshy.glb", "sure": true,
		"source": "Scavenger, darkened", "look": "1.75; #2e2a28; cloak (#1a1818)", "hand_on": "assassin master",
		"note": "resolves to brigand by 'assassin'; a hand entry only to fix the Scavenger"},
	{"key": "mirkwood", "boss": "A darkly gnarled tree", "zone": true, "kinds": ["plant"], "archetype": "plant",
		"file": "res://assets/creatures/treant/Tree02_FBX.fbx", "sure": true,
		"source": "Treant Tree02, darkened (installing)", "look": "3.5; #34382c",
		"hand_on": "", "note": "a zone page: gnarled trees, a dark oak, vines and roots, Eblees and the ebon wraith"},
	{"key": "mithnaur the dragon", "boss": "Mithnaur the Dragon", "kinds": ["dragon"], "archetype": "dragon",
		"file": "", "sure": true,
		"source": "wanted: a dragon; the staged Cethiel dragon (A.3, four clips) is the nearest", "look": "5.0; #5a4a44",
		"hand_on": "", "note": "a notable (mithnaur) on the dragon silhouette"},
	{"key": "mormaeg the spider", "boss": "Mormaeg", "kinds": ["spider"], "archetype": "spider",
		"file": QN + "enemies/Spider.glb", "sure": true,
		"source": "Easy Enemy Spider", "look": "1.2; #1e1a1c", "hand_on": "mormaeg",
		"note": "'Moving silently and adeptly along his webs, Mormaeg senses you.'; the name alone matches nothing"},
	{"key": "morthan blacksoul", "boss": "Morthan Blacksoul", "kinds": ["brigand", "man"], "archetype": "brigand",
		"file": MY + "Brigand_Chief_Male_Meshy.glb", "sure": true,
		"source": "Poacher, black", "look": "1.8; #2a2826; cloak (#161414)", "hand_on": "morthan blacksoul",
		"note": "the highwaymen's leader on the Greenway"},
	{"key": "nagash the dark", "boss": "Nagash the Dark", "kinds": ["wizard", "numenorean"], "archetype": "wizard",
		"file": MY + "Necromancer_Sorcerer_Male_Meshy.glb", "sure": true,
		"source": "Necromancer; or Wizard pack Wizard, black (installing)", "look": "1.9; #242028; staff (black metal, #1a1a1c)",
		"hand_on": "nagash the dark", "note": "a sorcerer with a black metal staff and a sacrificial knife"},
	{"key": "nagrorh the abomination", "boss": "Nagrorh", "kinds": ["wraith", "undead"], "archetype": "undead",
		"file": MY + "Nagrorh_The_Vampire_Male_Meshy.glb", "sure": false,
		"source": "Horror Vampire (installing)", "look": "1.9; #4a4048; red emission (flaming eyes)",
		"hand_on": "nagrorh", "note": "'looking at you with flaming red eyes', 'prays to whatever dark forces control him'; robed, summons spectres; the wiki calls it humanoid"},
	{"key": "necromancer", "boss": "The Necromancer", "kinds": ["wizard"], "archetype": "wizard",
		"file": MY + "Necromancer_Sorcerer_Male_Meshy.glb", "sure": true,
		"source": "Necromancer", "look": "1.9; staff", "hand_on": "", "note": "the Necromancer of Nen-i-Sul"},
	{"key": "noc area vellum place", "boss": "A mountain troll", "zone": true, "kinds": ["troll"], "archetype": "troll",
		"file": MY + "Olog_Hai_Warrior_Meshy.glb", "sure": true,
		"source": "Stone_Troll (installing)", "look": "2.6", "hand_on": "",
		"note": "a zone page: a mountain troll and ologs guard a noble prisoner"},
	{"key": "old man willow", "boss": "Old-Man Willow", "kinds": ["plant"], "archetype": "plant",
		"file": "res://assets/creatures/treant/Tree02_FBX.fbx", "sure": true,
		"source": "Treant Tree02, willow-grey (installing)", "look": "6.0; #7a8468",
		"hand_on": "", "note": "a notable: change its `models` in notables.json rather than add a hand entry"},
	{"key": "overseer", "boss": "A dwarven overseer", "kinds": ["dwarf"], "archetype": "dwarf",
		"file": MY + "players/Dwarf_Warrior_Male_Meshy.glb", "sure": true,
		"source": "Dwarf_Warrior", "look": "1.3; circlet (iron)", "hand_on": "", "note": "resolves to dwarf by name"},
	{"key": "scaly beast", "boss": "The scaly beast", "kinds": ["dragon"], "archetype": "dragon",
		"file": "", "sure": false,
		"source": "wanted: a large lizard or wingless drake with dig and bite clips; until then the dragon silhouette over the mound", "look": "2.5; #4a5040",
		"hand_on": "scaly beast", "note": "'A scaly, lizard-like beast is here, raking the ground...', slept by 'drake-slumber' lore; 'beast' draws the mound today"},
	{"key": "spirit knight", "boss": "The Spirit Knight", "kinds": ["wraith"], "archetype": "wraith",
		"file": MY + "Azure_Crest_Knight_Meshy.glb", "sure": true,
		"source": "Army Knight, pale blue with emission (installing)", "look": "1.95; #b0c4d8, faint blue emission",
		"hand_on": "spirit knight", "note": "'An evil Spirit Knight is here, feeding on your fear.'"},
	{"key": "tall orc", "boss": "A tall orc", "kinds": ["uruk"], "archetype": "uruk",
		"file": MY + "Uruk_Captain_Meshy.glb", "sure": true,
		"source": "Ironbound_Marauder at uruk height", "look": "1.9", "hand_on": "tall orc",
		"note": "'A tall orc of the White Hand glares through squinted eyes.': an uruk of Isengard"},
	{"key": "theddin's mines", "boss": "A great, dark spider", "zone": true, "kinds": ["spider"], "archetype": "spider",
		"file": QN + "enemies/Spider.glb", "sure": true,
		"source": "Easy Enemy Spider", "look": "1.0; #201c1e", "hand_on": "", "note": "a zone page; resolves to spider by name"},
	{"key": "unqalome the great dark", "boss": "Unqalome", "kinds": ["wraith"], "archetype": "wraith",
		"file": MY + "Wraith_Ghost_Hooded_Meshy.glb", "sure": false,
		"source": "Horror Ghost, black, large (installing); wanted: a shapeless shadow", "look": "2.8; #101014",
		"hand_on": "unqalome", "note": "the wiki calls it a spirit; fire hurts it"},
	{"key": "visored helmet zone", "boss": "A dwarven statue", "zone": true, "kinds": ["construct"], "archetype": "construct",
		"file": MY + "players/Dwarf_Warrior_Male_Meshy.glb", "sure": false,
		"source": "as the dwarven statue", "look": "2.0; stone", "hand_on": "", "note": "a zone page for the dwarven statue"},
	{"key": "wight captain", "boss": "The wight captain", "kinds": ["undead", "skeleton", "wraith"], "archetype": "undead",
		"file": MY + "Skeleton_Warrior_Meshy.glb", "sure": true,
		"source": "Skeleton Army Skeleton (installing)", "look": "1.85; #c8c4b4; circlet (gold), cloak (#2a2a2e)",
		"hand_on": "wight captain", "note": "a barrow-wight; A.1 gives the Skeleton Army to the barrow undead"},
	{"key": "wight lord", "boss": "The wight-lord", "kinds": ["undead", "skeleton", "wraith"], "archetype": "undead",
		"file": MY + "Skeleton_Warrior_Meshy.glb", "sure": true,
		"source": "Skeleton Army Skeleton (installing)", "look": "2.1; #d0ccbc; crown (gold), cloak (#1e1e22)",
		"hand_on": "wight lord", "note": "the barrow-wights' lord"},
	{"key": "willow soul", "boss": "The Willow's Soul", "kinds": ["wraith", "plant"], "archetype": "wraith",
		"file": MY + "Wraith_Ghost_Hooded_Meshy.glb", "sure": false,
		"source": "Horror Ghost, bark-green (installing)", "look": "1.9; #7a8468, faint green emission",
		"hand_on": "willow soul", "note": "the spirit fought inside Old Man Willow"},
	{"key": "wuda", "boss": "Wuda", "kinds": ["dunlending", "man"], "archetype": "dunlending",
		"file": MY + "Dunlending_Soldier_Male_Meshy.glb", "sure": false,
		"source": "Thug (stopgap); builder: Universal male, height 1.85, leather outfit, earth palette", "look": "1.85; circlet (bronze), an axe wanted",
		"hand_on": "wuda", "note": "'Wuda, wielding a woodsman's axe, is standing here.', in a yard of warriors near Hollin; his people are a guess"},
	{"key": "wyrdda", "boss": "Wyrdda", "kinds": ["dunlending"], "archetype": "dunlending",
		"file": MY + "Brigand_Cutthroat_Male_Meshy.glb", "sure": true,
		"source": "Scavenger (stopgap); builder: Universal male, height 1.85, fur outfit, earth palette", "look": "1.85; cloak (fur)",
		"hand_on": "wyrdda", "note": "his village calls Dunlending trappers and hunters"},
]

var catalogue: CreatureCatalogue
var notables: NotableMobs
var mobs: Dictionary = {}
## Name key to the mobs.json entry it is filed under, as MobDatabase.reindex() builds it.
var index: Dictionary = {}
var library_clips: Dictionary = {}
var smob_keys: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var out: String = DEFAULT_OUT
	out = HeadlessWorld.argument("out", out)
	if not out.is_absolute_path() and not out.begins_with("res://"):
		out = reports_folder().path_join(out)
	var mobs_out: String = out.get_basename() + "-mobs.md"

	catalogue = CreatureCatalogue.load_default()
	notables = NotableMobs.new()
	notables.load_table()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MOBS_PATH))
	mobs = (parsed as Dictionary).get("mobs", {}) if parsed is Dictionary else {}
	build_index()
	for smob: Dictionary in SMOBS:
		smob_keys[str(smob["key"])] = true
		smob_keys[MobDatabase.key_of(str(smob["boss"]))] = true

	var rows: Array[Dictionary] = mob_rows()
	var models: Array[Dictionary] = model_rows()
	var smobs: Array[Dictionary] = smob_rows()

	var doc := PackedStringArray()
	doc.append("# Model coverage")
	doc.append("")
	doc.append("Generated by `tools/model_coverage.gd` on %s from `data/mobs/mobs.json`, `data/mobs/notables.json`, `data/creature_catalogue.json` and the models under `assets/creatures`; do not edit by hand. Rerun with" % Time.get_date_string_from_system())
	doc.append("")
	doc.append("    ./run.sh --headless --script tools/model_coverage.gd")
	doc.append("")
	doc.append("It answers three questions: which mobs have a body of their own kind and which borrow one, which bodies can play the main actions, and what the super mobs should be drawn with.")
	doc.append("")
	var mob_lines: PackedStringArray = mob_section(rows, mobs_out)
	doc.append_array(mob_lines)
	doc.append_array(model_section(models))
	doc.append_array(smob_section(smobs))
	write(out, doc)
	write(mobs_out, mob_list(rows))

	var counts: Dictionary = class_counts(rows)
	print("mobs: %s" % ", ".join(PackedStringArray(CLASSES.map(func(name: String) -> String: return "%s %d" % [name, int(counts.get(name, 0))]))))
	var complete: int = models.filter(func(row: Dictionary) -> bool: return (row["missing"] as Array).is_empty()).size()
	print("models: %d of %d cover every main action" % [complete, models.size()])
	var verdicts: Dictionary = {}
	for row: Dictionary in smobs:
		verdicts[row["verdict"]] = int(verdicts.get(row["verdict"], 0)) + 1
	print("smobs: %s" % str(verdicts))
	print("wrote %s and %s" % [out, mobs_out])
	notables.free()
	quit(0)

# -- Resolving ---------------------------------------------------------------------------------

func build_index() -> void:
	for key: String in mobs:
		if not key.begins_with(LINE_PREFIX):
			index[key] = key
	for key: String in mobs:
		if key.begins_with(LINE_PREFIX):
			continue
		for shown: Variant in (mobs[key] as Dictionary).get("names", []):
			var alias: String = MobDatabase.key_of(str(shown))
			if not alias.is_empty() and not index.has(alias):
				index[alias] = key
		var seen: Variant = ((mobs[key] as Dictionary).get("sources", {}) as Dictionary).get("seen", [])
		if seen is Array:
			for record: Variant in seen:
				if record is Dictionary:
					for shown: Variant in (record as Dictionary).get("names", []):
						var alias: String = MobDatabase.key_of(str(shown))
						if not alias.is_empty() and not index.has(alias):
							index[alias] = key

## Which model was made for which mob (FEAT.507), as MobDatabase reads it.
var made_for: MadeFor = MadeFor.load_default()

## What `name` is drawn with, as RoomOccupants.appearance_for() decides for an NPC: a hand's choice
## in mobs.json, then a notable, then the catalogue. `line` is its room line, which a notable may
## be found by. Returns the appearance with `how` (hand, notable, name), `notable` and `class`.
func draw(name: String, line: String = "") -> Dictionary:
	var identity: String = RoomChars.bare_name({"name": name})
	var filed: String = str(index.get(MobDatabase.key_of(name), ""))
	var choice: Variant = (mobs.get(filed, {}) as Dictionary).get("model") if not filed.is_empty() else null
	# The model made for the mob first (MadeFor, FEAT.507), as MobDatabase.assignment() lays it.
	if not filed.is_empty():
		choice = made_for.bind(choice if choice is Dictionary else {}, made_for.model_of_mob([filed]), filed)
	var appearance: Dictionary
	var how: String = "name"
	var notable: String = ""
	var chosen: bool = false
	if choice is Dictionary and not (choice as Dictionary).is_empty():
		var archetype: String = str((choice as Dictionary).get("archetype", ""))
		appearance = catalogue.appearance_of(archetype, identity) if not archetype.is_empty() \
			else catalogue.resolve(identity)
		var model: String = str((choice as Dictionary).get("model", ""))
		appearance = CreatureCatalogue.with_model(appearance, model)
		chosen = not model.is_empty()
		how = "hand"
	else:
		notable = notables.match_key({"name": name, "desc": line, "type": "npc"}, "")
		if not notable.is_empty():
			appearance = notable_look(notable, identity)
			chosen = appearance.has("chosen")
			how = "notable"
		else:
			appearance = catalogue.resolve(identity)
	appearance["how"] = how
	appearance["notable"] = notable
	appearance["class"] = class_of(appearance, chosen, notable)
	return appearance

func notable_look(key: String, identity: String) -> Dictionary:
	var answer: Dictionary = notables.look_of(key)
	var named: String = str(answer.get("archetype", ""))
	var looks: Dictionary = catalogue.appearance_of(named, identity) if not named.is_empty() \
		else catalogue.resolve(identity)
	var model: String = str(answer.get("model", ""))
	looks = CreatureCatalogue.with_model(looks, model)
	looks.merge(answer, true)
	if not model.is_empty():
		looks["chosen"] = true
	return looks

func class_of(appearance: Dictionary, chosen: bool, notable: String) -> String:
	var model: String = str(appearance.get("model", ""))
	if model.is_empty():
		return "none"
	if bool(appearance.get("silhouette", false)):
		return "silhouette"
	if bool(appearance.get("stand_in", false)):
		return "stand-in"
	if not notable.is_empty() and (notables.notables.get(notable, {}) as Dictionary).has("stand_in"):
		return "stand-in"
	if chosen:
		return "model"
	var archetype: String = str(appearance.get("archetype", ""))
	if archetype.is_empty():
		return "townsfolk"
	if model in catalogue.fallback_models and not model in own_pool(archetype):
		return "townsfolk"
	return "model"

func own_pool(archetype: String) -> PackedStringArray:
	var entry: Dictionary = catalogue.archetypes.get(archetype, {})
	var pool: PackedStringArray = catalogue.pool_of(entry.get("models", []), entry.get("exclude", []))
	for path: String in catalogue.pool_of(entry.get("female_models", []), entry.get("exclude", [])):
		if not path in pool:
			pool.append(path)
	return pool

# -- 1. Mobs -----------------------------------------------------------------------------------

func mob_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var matched_notables: Dictionary = {}
	var keys: Array = mobs.keys()
	keys.sort()
	for key: String in keys:
		var entry: Dictionary = mobs[key]
		var name: String = key.trim_prefix(LINE_PREFIX)
		var names: Array = entry.get("names", [])
		var seen: Variant = (entry.get("sources", {}) as Dictionary).get("seen", [])
		if seen is Array and not (seen as Array).is_empty() and seen[0] is Dictionary \
				and not ((seen[0] as Dictionary).get("names", []) as Array).is_empty():
			name = str((seen[0] as Dictionary)["names"][0])
		elif not names.is_empty() and not key.begins_with(LINE_PREFIX):
			name = str(names[0])
		var lines: Array = entry.get("room", [])
		var line: String = str(lines[0]) if not lines.is_empty() else ""
		var appearance: Dictionary = draw(name, line)
		if not str(appearance["notable"]).is_empty():
			matched_notables[appearance["notable"]] = true
		var sources: Dictionary = entry.get("sources", {})
		rows.append(row_of(key, appearance, "db" + (" line" if key.begins_with(LINE_PREFIX) else ""),
			sources.has("wiki:super mobs") or smob_keys.has(key)))
	var notable_keys: Array = notables.notables.keys()
	notable_keys.sort()
	for key: String in notable_keys:
		if matched_notables.has(key):
			continue
		var entry: Dictionary = notables.notables[key]
		var identity: String = str((entry.get("names", []) as Array)[0]) if not (entry.get("names", []) as Array).is_empty() \
			else str((entry.get("lines", [key]) as Array)[0])
		var appearance: Dictionary = notable_look(key, identity)
		appearance["how"] = "notable"
		appearance["notable"] = key
		appearance["class"] = class_of(appearance, appearance.has("chosen"), key)
		rows.append(row_of("notable:" + key, appearance, "notable", smob_keys.has(key)))
	return rows

func row_of(key: String, appearance: Dictionary, source: String, smob: bool) -> Dictionary:
	var model: String = str(appearance.get("model", ""))
	return {
		"key": key, "class": appearance["class"], "archetype": str(appearance.get("archetype", "")),
		"model": model, "file": short(model), "how": appearance["how"], "notable": appearance["notable"],
		"source": source, "smob": smob,
	}

static func short(path: String) -> String:
	if path.is_empty():
		return "--"
	return path.trim_prefix(CreatureCatalogue.CREATURE_ROOT + "/").trim_prefix("res://")

func class_counts(rows: Array[Dictionary]) -> Dictionary:
	var counts: Dictionary = {}
	for row: Dictionary in rows:
		counts[row["class"]] = int(counts.get(row["class"], 0)) + 1
	return counts

func mob_section(rows: Array[Dictionary], mobs_out: String) -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("## 1. Mobs: who has a body")
	lines.append("")
	lines.append("Every entry of `data/mobs/mobs.json` (%d) and every notable no entry matches, resolved as the client does: a body chosen by hand (mobs.json `model`), else the notable table, else the catalogue by name. Classes:" % mobs.size())
	lines.append("")
	lines.append("- **model**: a model of its own kind: the archetype's own pool, or a body a hand or a notable chose.")
	lines.append("- **stand-in**: another kind's model, declared as a stand-in in the catalogue or the notable table (orcs for trolls, the wolf for bears).")
	lines.append("- **townsfolk**: the neutral pool (Blacksmith, Hunter, Adventurer, Monk): a name that matches no archetype.")
	lines.append("- **silhouette**: a plain shape from `assets/creatures/silhouettes`, with no clips.")
	lines.append("- **none**: nothing to draw.")
	lines.append("")
	lines.append("| class | mobs.json | of them room lines | notables only | smobs | total |")
	lines.append("| --- | ---: | ---: | ---: | ---: | ---: |")
	var total: Dictionary = {"db": 0, "line": 0, "notable": 0, "smob": 0, "all": 0}
	for name: String in CLASSES:
		var db: int = 0
		var line: int = 0
		var only: int = 0
		var smob: int = 0
		for row: Dictionary in rows:
			if row["class"] != name:
				continue
			if str(row["source"]).begins_with("db"):
				db += 1
				if str(row["source"]).ends_with("line"):
					line += 1
			else:
				only += 1
			if row["smob"]:
				smob += 1
		lines.append("| %s | %d | %d | %d | %d | %d |" % [name, db, line, only, smob, db + only])
		total["db"] += db
		total["line"] += line
		total["notable"] += only
		total["smob"] += smob
		total["all"] += db + only
	lines.append("| **all** | %d | %d | %d | %d | %d |" % [total["db"], total["line"], total["notable"], total["smob"], total["all"]])
	lines.append("")
	lines.append("Room lines are entries the importer could not name (`line:...`), resolved by the words of the line; they become their creature's entry once it is met. \"smobs\" counts the `wiki:super mobs` pages and the mobs section 3 names for them. The full list, one row per mob, is in [`%s`](%s)." % [mobs_out.get_file(), mobs_out.get_file()])
	lines.append("")
	for name: String in CLASSES:
		var of_class: Array = rows.filter(func(row: Dictionary) -> bool: return row["class"] == name)
		lines.append("### %s (%d)" % [name, of_class.size()])
		lines.append("")
		if of_class.is_empty():
			lines.append("Nobody.")
			lines.append("")
			continue
		lines.append("| archetype | mobs | drawn with | smobs | examples |")
		lines.append("| --- | ---: | --- | --- | --- |")
		var groups: Dictionary = {}
		for row: Dictionary in of_class:
			var group: String = str(row["archetype"]) if not str(row["archetype"]).is_empty() else "(unmatched)"
			if not groups.has(group):
				groups[group] = []
			(groups[group] as Array).append(row)
		var order: Array = groups.keys()
		order.sort_custom(func(a: String, b: String) -> bool:
			var size_a: int = (groups[a] as Array).size()
			var size_b: int = (groups[b] as Array).size()
			return a < b if size_a == size_b else size_a > size_b)
		for group: String in order:
			var members: Array = groups[group]
			var files: Dictionary = {}
			var smobs := PackedStringArray()
			var examples := PackedStringArray()
			for row: Dictionary in members:
				var file: String = str(row["file"]).get_file() if str(row["file"]) != "--" else "--"
				files[file] = int(files.get(file, 0)) + 1
				if row["smob"]:
					smobs.append(label(row))
				elif examples.size() < 8:
					examples.append(label(row))
			var drawn := PackedStringArray()
			for file: String in files:
				drawn.append("%s (%d)" % [file, files[file]] if files.size() > 1 else file)
			var more: int = members.size() - smobs.size() - examples.size()
			lines.append("| %s | %d | %s | %s | %s%s |" % [group, members.size(), ", ".join(drawn), ", ".join(smobs),
				", ".join(examples), (", and %d more" % more) if more > 0 else ""])
		lines.append("")
	return lines

static func label(row: Dictionary) -> String:
	var text: String = str(row["key"]).trim_prefix(LINE_PREFIX)
	if str(row["key"]).begins_with(LINE_PREFIX):
		text = "\"%s\"" % (text.left(40) + ("..." if text.length() > 40 else ""))
	if row["how"] == "hand":
		text += " (hand)"
	elif row["how"] == "notable" and not str(row["key"]).begins_with("notable:"):
		text += " (notable)"
	return text.replace("|", "/")

func mob_list(rows: Array[Dictionary]) -> PackedStringArray:
	var lines := PackedStringArray()
	lines.append("# Model coverage: every mob")
	lines.append("")
	lines.append("Generated by `tools/model_coverage.gd` on %s; the summary is in [model-coverage.md](model-coverage.md). One row per mobs.json entry and per notable no entry matches, by class and archetype. `how` says what decided the body: `hand` (mobs.json `model`), `notable` (notables.json) or `name` (the catalogue). **smob** marks a super mob." % Time.get_date_string_from_system())
	lines.append("")
	for name: String in CLASSES:
		var of_class: Array = rows.filter(func(row: Dictionary) -> bool: return row["class"] == name)
		of_class.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if a["archetype"] != b["archetype"]:
				return str(a["archetype"]) < str(b["archetype"])
			return str(a["key"]) < str(b["key"]))
		lines.append("## %s (%d)" % [name, of_class.size()])
		lines.append("")
		if of_class.is_empty():
			continue
		lines.append("| mob | archetype | model | how | smob |")
		lines.append("| --- | --- | --- | --- | --- |")
		for row: Dictionary in of_class:
			var how: String = str(row["how"])
			if how == "notable":
				how += " " + str(row["notable"])
			lines.append("| %s | %s | %s | %s | %s |" % [str(row["key"]).replace("|", "/"),
				str(row["archetype"]) if not str(row["archetype"]).is_empty() else "(unmatched)",
				row["file"], how, "**smob**" if row["smob"] else ""])
		lines.append("")
	return lines

# -- 2. Models and the main actions ------------------------------------------------------------

func model_rows() -> Array[Dictionary]:
	library_clips = available_of(library_names())
	var overrides: Dictionary = clip_overrides()
	var rows: Array[Dictionary] = []
	for path: String in catalogue.model_paths:
		var scene: Resource = load(path)
		var rig: String = "none"
		var own := PackedStringArray()
		if scene is PackedScene:
			var body: Node = (scene as PackedScene).instantiate()
			for node: Node in body.find_children("*", "AnimationPlayer", true, false):
				own.append_array((node as AnimationPlayer).get_animation_list())
			if RetargetedBody.wants_library(body):
				rig = "library"
			elif not own.is_empty():
				rig = "own clips"
			body.free()
		var available: Dictionary = library_clips if rig == "library" else available_of(own)
		var marks: Array[String] = []
		var missing: Array[String] = []
		for action: Array in MAIN_ACTIONS:
			var mark: String = mark_of(action, available, overrides.get(path, {}))
			marks.append(mark)
			if mark != "x":
				missing.append(str(action[0]) + ("~" if mark == "~" else ""))
		var relative: String = short(path)
		var parts: PackedStringArray = relative.split("/")
		rows.append({"path": path, "file": relative.get_file(), "pack": "/".join(parts.slice(0, parts.size() - 1)),
			"rig": rig, "marks": marks, "missing": missing, "clips": own.size()})
	return rows

## The library's clip names, UAL1 and UAL2 merged as RetargetedBody.rebuild_library() merges them,
## with the held poses PoseLibrary adds.
func library_names() -> PackedStringArray:
	var names := PackedStringArray()
	for path: String in [RetargetedBody.LIBRARY, RetargetedBody.EXTRA_LIBRARY]:
		if not ResourceLoader.exists(path):
			continue
		var scene: Node = (load(path) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "AnimationPlayer", true, false):
			for clip: String in (node as AnimationPlayer).get_animation_list():
				if not clip in names:
					names.append(clip)
		scene.free()
	names.append_array(POSE_CLIPS)
	return names

## Bare clip names, as EntityView.bind_clips() offers them: "Armature|Idle" as idle, and an animal
## pack's Spider_Walk as walk too.
static func available_of(clips: PackedStringArray) -> Dictionary:
	var available: Dictionary = {}
	for clip: String in clips:
		var bare: String = clip.get_file().split("|")[-1].to_lower()
		if not available.has(bare):
			available[bare] = bare
	for bare: String in available.keys():
		var cut: int = bare.find("_")
		if cut > 0 and cut < bare.length() - 1 and not available.has(bare.substr(cut + 1)):
			available[bare.substr(cut + 1)] = available[bare]
	return available

## Each model's `clips` from the catalogue: the archetypes whose own pool holds it, and the
## stand-ins that are in use because the archetype has no model of its own.
func clip_overrides() -> Dictionary:
	var overrides: Dictionary = {}
	for archetype: String in catalogue.archetypes:
		var entry: Dictionary = catalogue.archetypes[archetype]
		var pool: PackedStringArray = own_pool(archetype)
		var clips: Variant = entry.get("clips", {})
		var substitute: Variant = entry.get("stand_in", {})
		if pool.is_empty() and substitute is Dictionary and not (substitute as Dictionary).is_empty():
			pool = catalogue.pool_of((substitute as Dictionary).get("models", []), (substitute as Dictionary).get("exclude", []))
			clips = (substitute as Dictionary).get("clips", {})
		if not clips is Dictionary:
			continue
		for path: String in pool:
			var into: Dictionary = overrides.get(path, {})
			for key: Variant in clips:
				if not into.has(str(key)):
					into[str(key)] = str(clips[key]).to_lower()
			overrides[path] = into
	return overrides

## `x` where the body has a clip of its own for the action, `~` where only a stand-in clip answers
## it (a walk for a run, or the idle itself, which the catalogue names for a rat's sit), "" where
## nothing does.
func mark_of(action: Array, available: Dictionary, overrides: Dictionary) -> String:
	var substitutes: Array = (action[3] as Array).duplicate()
	if str(action[0]) != "idle":
		var idle: String = bound("idle", EntityView.POSE_CLIPS, available, overrides)
		if not idle.is_empty():
			substitutes.append(idle)
	var best: String = ""
	for pose: Variant in action[1]:
		best = better(best, bound(str(pose), EntityView.POSE_CLIPS, available, overrides), substitutes)
	for act: Variant in action[2]:
		best = better(best, bound(str(act), EntityView.ACTION_CLIPS, available, overrides), substitutes)
	return best

static func better(best: String, clip: String, substitutes: Array) -> String:
	if clip.is_empty() or best == "x":
		return best
	return "~" if clip in substitutes else "x"

## The clip a state or action binds to, as bind_clips() and override_clips() leave it, or "".
static func bound(row_name: String, table: Array[Array], available: Dictionary, overrides: Dictionary) -> String:
	if overrides.has(row_name) and available.has(str(overrides[row_name])):
		return str(overrides[row_name])
	for row: Array in table:
		if str(row[0]) != row_name:
			continue
		for index: int in range(1, row.size()):
			if available.has(str(row[index])):
				return str(row[index])
	return ""

func model_section(rows: Array[Dictionary]) -> PackedStringArray:
	var lines := PackedStringArray()
	var complete: Array = rows.filter(func(row: Dictionary) -> bool: return (row["missing"] as Array).is_empty())
	var by_rig: Dictionary = {}
	for row: Dictionary in rows:
		by_rig[row["rig"]] = int(by_rig.get(row["rig"], 0)) + 1
	lines.append("## 2. Models and the main actions")
	lines.append("")
	lines.append("Every model the catalogue's scan finds (%d: %s). **library** bodies have a rig RetargetedBody knows and no clips of their own (or the Modular people's, which it prefers the library over); they play the Universal Animation Library (UAL1 and UAL2, %d clips) and the pose library's Pose_Sit, Pose_Rest, Pose_Lie, Pose_Kneel and Pose_Ride. **own clips** bodies are Quaternius's animals and creatures, which keep their own. Clip names are matched as `EntityView.bind_clips()` matches them, with the catalogue's `clips` for the archetypes that use the model." % [
		rows.size(), ", ".join(PackedStringArray(by_rig.keys().map(func(rig: String) -> String: return "%d %s" % [by_rig[rig], rig]))),
		library_clips.size()])
	lines.append("")
	lines.append("`x`: a clip for it. `~`: only a clip that stands in for it (a walk played for a run, a hit reaction for a knockdown, a duck for a block, the head-low idle for a sit). Blank: nothing, and EntityView falls back (`POSE_FALLBACK`: sleep to rest to sit to idle) or shows no animation. Silhouettes (%d shapes) are not models and have no clips at all. Riding, casting, blocking and swimming are not asked of an animal; the gaps that show on animals in play are sleep, getting up and a real knockdown." % Array(DirAccess.get_files_at(CreatureCatalogue.SILHOUETTE_ROOT)).filter(func(file: String) -> bool: return file.ends_with(".tscn")).size())
	lines.append("")
	lines.append("**%d of %d models cover every main action** (%s)." % [complete.size(), rows.size(),
		"all of them library bodies" if complete.all(func(row: Dictionary) -> bool: return row["rig"] == "library") else "see the table"])
	lines.append("")
	lines.append("Commonest gaps (models without an `x`, of %d):" % rows.size())
	lines.append("")
	lines.append("| action | missing | of them `~` |")
	lines.append("| --- | ---: | ---: |")
	var gaps: Array[Array] = []
	for index: int in MAIN_ACTIONS.size():
		var missing: int = 0
		var partial: int = 0
		for row: Dictionary in rows:
			var mark: String = (row["marks"] as Array)[index]
			if mark != "x":
				missing += 1
			if mark == "~":
				partial += 1
		gaps.append([str(MAIN_ACTIONS[index][0]), missing, partial])
	gaps.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
	for gap: Array in gaps:
		if int(gap[1]) > 0:
			lines.append("| %s | %d | %d |" % gap)
	lines.append("")
	var header := PackedStringArray(["model", "pack", "rig"])
	var rule := PackedStringArray(["---", "---", "---"])
	for action: Array in MAIN_ACTIONS:
		header.append(str(action[0]))
		rule.append(":-:")
	header.append("missing")
	rule.append("---")
	lines.append("| " + " | ".join(header) + " |")
	lines.append("| " + " | ".join(rule) + " |")
	var sorted: Array = rows.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["rig"] != b["rig"]:
			return str(a["rig"]) < str(b["rig"])
		return str(a["pack"]) + str(a["file"]) < str(b["pack"]) + str(b["file"]))
	for row: Dictionary in sorted:
		var cells := PackedStringArray([str(row["file"]), str(row["pack"]), str(row["rig"])])
		for mark: String in row["marks"]:
			cells.append(mark)
		cells.append(", ".join(row["missing"]) if not (row["missing"] as Array).is_empty() else "--")
		lines.append("| " + " | ".join(cells) + " |")
	lines.append("")
	return lines

# -- 3. The super mobs -------------------------------------------------------------------------

func smob_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var listed: Dictionary = {}
	for smob: Dictionary in SMOBS:
		listed[smob["key"]] = true
		rows.append(smob_row(smob))
	# A super mob the table does not know yet is still listed, with nothing proposed.
	for key: String in mobs:
		if ((mobs[key] as Dictionary).get("sources", {}) as Dictionary).has("wiki:super mobs") and not listed.has(key):
			rows.append(smob_row({"key": key, "boss": key, "kinds": [], "archetype": "", "file": "", "sure": false,
				"source": "not in SMOBS yet", "look": "", "hand_on": "", "note": ""}))
	return rows

func smob_row(smob: Dictionary) -> Dictionary:
	var today: Dictionary = draw(str(smob["boss"]))
	var kinds: Array = smob.get("kinds", [])
	var verdict: String = "stand-in"
	var drawn: String = str(today["class"])
	if drawn in ["silhouette", "none"]:
		verdict = "nothing"
	elif drawn == "model" and str(today.get("archetype", "")) in kinds:
		verdict = "acceptable"
	var file: String = str(smob.get("file", ""))
	var hand: String = ""
	var hand_on: String = str(smob.get("hand_on", ""))
	if not hand_on.is_empty():
		var already: bool = str(today.get("archetype", "")) == str(smob["archetype"]) \
			and (file.is_empty() or str(today.get("model", "")) == file)
		if not already:
			var value: Dictionary = {"archetype": smob["archetype"], "by": "hand", "at": Time.get_date_string_from_system()}
			if not file.is_empty():
				value["model"] = file
			hand = "`\"%s\": %s`" % [hand_on, JSON.stringify(value, "", true)]
	return {
		"key": smob["key"], "boss": smob["boss"], "zone": bool(smob.get("zone", false)),
		"class": drawn, "archetype": str(today.get("archetype", "")), "file": short(str(today.get("model", ""))),
		"how": today["how"], "notable": today["notable"], "verdict": verdict,
		"source": str(smob.get("source", "")), "proposed": file,
		"installed": file.is_empty() or ResourceLoader.exists(file),
		"look": str(smob.get("look", "")), "hand": hand, "sure": bool(smob.get("sure", true)),
		"note": str(smob.get("note", "")),
	}

func smob_section(rows: Array[Dictionary]) -> PackedStringArray:
	var lines := PackedStringArray()
	var verdicts: Dictionary = {}
	for row: Dictionary in rows:
		verdicts[row["verdict"]] = int(verdicts.get(row["verdict"], 0)) + 1
	lines.append("## 3. The super mobs")
	lines.append("")
	lines.append("The %d pages of the wiki's super mobs (`wiki:super mobs` in mobs.json). Several are zone pages rather than mobs (marked *zone*); for those the row is about the zone's chief mob. **Today** resolves the name MUME shows for it (the *boss* column) as the client would. **Verdict**: *acceptable* is a model of the right kind, *stand-in* is anything else with a body (another kind's model, a declared stand-in, the townsfolk), *nothing* is a silhouette or no model." % rows.size())
	lines.append("")
	lines.append("**%d acceptable, %d stand-ins, %d with nothing.** %d proposals name a file that is not installed in this tree yet (the packs being installed now: Standout 7 Army, Elf, Wizard, Skeleton, Golem, Troll, Horror; Treant; Low World; Easy Enemy Frog and Wasp; the Farm Sheep)." % [
		int(verdicts.get("acceptable", 0)), int(verdicts.get("stand-in", 0)), int(verdicts.get("nothing", 0)),
		rows.filter(func(row: Dictionary) -> bool: return not row["installed"]).size()])
	lines.append("")
	lines.append("| smob | boss | today | verdict | proposed source | size; tint; prop | note |")
	lines.append("| --- | --- | --- | --- | --- | --- | --- |")
	for row: Dictionary in rows:
		var today: String = "%s: %s%s" % [row["class"], str(row["archetype"]) if not str(row["archetype"]).is_empty() else "(unmatched)",
			", " + str(row["file"]).get_file() if str(row["file"]) != "--" else ""]
		if row["how"] != "name":
			today += " (by %s)" % ("hand" if row["how"] == "hand" else "notable " + str(row["notable"]))
		var proposed: String = str(row["source"])
		if not str(row["proposed"]).is_empty():
			proposed += ": `%s`%s" % [short(str(row["proposed"])), "" if row["installed"] else " (not here yet)"]
		lines.append("| %s%s | %s | %s | %s | %s | %s | %s%s |" % [row["key"], " *(zone)*" if row["zone"] else "",
			row["boss"], today, row["verdict"], proposed.replace("|", "/"), row["look"],
			row["note"], "" if row["sure"] else " **Unsure.**"])
	lines.append("")
	var hands: Array = rows.filter(func(row: Dictionary) -> bool: return not str(row["hand"]).is_empty())
	lines.append("### Hand entries for mobs.json")
	lines.append("")
	lines.append("%d smobs need a hand entry to get the proposed body, because their name resolves to another kind or another file. Each is the `model` value to set on the mobs.json entry named (the F7 mob panel writes the same). The key must be the name MUME shows, reduced as `MobDatabase.key_of()` does; where MUME's full name is longer (\"Broghha the dunlending chieftain\"), the entry filed under it is the one to set. Unverified: the smob names were taken from the wiki, not from Room.Chars." % hands.size())
	lines.append("")
	for row: Dictionary in hands:
		lines.append("- %s" % row["hand"])
	lines.append("")
	lines.append("### The special treatment")
	lines.append("")
	lines.append("A super mob is one creature, met on purpose, so it should get a body of its own rather than its kind's pool: a hand-assigned model, drawn larger than its kind (the size column: a chieftain a head taller than his guards, a dragon or a willow several times a man), a tint that sets it apart from its followers, and one distinctive prop from `src/runtime/bodies/body_props.gd` -- a crown or a circlet for a chief or a lord, a staff for a sorcerer or a priest, a cloak for a captain or a wraith; `emission` gives a spirit or a pair of burning eyes a glow without a light. Where this is stored today: mobs.json `model` holds only `archetype` and `model` (the body), so it cannot carry size, tint or props; `data/mobs/notables.json` holds the whole look (`models`, `height`, `body_tint`, `mesh_tints`, `emission`, `accessories`, `title`) and already does it for Old Man Willow and Mithnaur. Note that `RoomOccupants.appearance_for()` consults the notable table only when mobs.json has no hand choice for the mob, so a hand entry hides a notable's look: a smob that gets the full treatment belongs in notables.json (role `notable`, with the names above), and the hand entries listed are the quick fix for the body alone. Either the smobs go into notables.json, or mobs.json `model` learns `height`, `body_tint` and `accessories`, which would let the F7 panel set them.")
	lines.append("")
	return lines

# -- Output ------------------------------------------------------------------------------------

## <storage>/reports/model-coverage (tools/store_paths.py reports): generated, never into docs/.
func reports_folder() -> String:
	var found: Array = []
	var dir: String = "/tmp"
	if OS.execute("python3", [ProjectSettings.globalize_path("res://tools/store_paths.py"), "reports"], found) == 0 and found.size() > 0:
		dir = String(found[0]).strip_edges()
	dir = dir.path_join("model-coverage")
	DirAccess.make_dir_recursive_absolute(dir)
	return dir

func write(path: String, lines: PackedStringArray) -> void:
	var target: String = path if path.begins_with("res://") or path.begins_with("/") else "res://" + path
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		push_error("model_coverage: cannot write %s" % target)
		return
	file.store_string("\n".join(lines).strip_edges() + "\n")
	file.close()
