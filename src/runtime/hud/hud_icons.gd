class_name HudIcons
extends RefCounted

# The generated spell, skill and effect pictures (assets/ui/generated/v1, catalogue.json), found by the names the
# HUD already uses: an effect's word ("armour", "breath of briskness", "poison", "wounds"), a skill's or a spell's
# command word ("bash", "cure light"). One picture serves an action slot and the effect it leaves (the README:
# "Base artwork is shared between action buttons and effect presentation"); frames, rings, the gained, refreshed
# and lost phases and the self, ally and enemy badges are drawn by the HUD over it in the palette's tokens.
#
# The pictures are 1254 px squares; their .import files cap them at 128 px (process/size_limit), so the GPU holds
# a small mipmapped texture and the originals stay in the repository. Hud owns one HudIcons and hands it to the
# components that draw pictures; textures are loaded on first use and kept.

const ROOT: String = "res://assets/ui/generated/v1/"
const CATALOGUE: String = ROOT + "catalogue.json"

## The HUD's own words that are not the catalogue's ids, to the id that pictures them.
const ALIASES: Dictionary[String, String] = {
	"poison": "effect.poisoned",
	"blind": "spell.blindness",
	# The live flag "wound" is MUME's bleeding (EffectBubbles.EFFECTS: "Bleeding"); an affect "wound" is a wound.
	"wound": "effect.bleeding",
	"bleeding": "effect.bleeding",
	"wounds": "effect.wounded",
	"hunger": "effect.hungry",
	"disease": "effect.diseased",
	"thirst": "effect.thirsty",
	"slept": "spell.sleep",
	"snared": "effect.entangled",
	"armor": "spell.armour",
	"cure critical": "spell.cure-critic",
	"cure critic": "spell.cure-critic",
	"pick lock": "skill.pick",
	"flee": "skill.escape",
	"rescue": "skill.rescue",
}

const ITEM_FOLDER: String = "res://assets/items/icons/"
const ITEM_PICTURES: Dictionary[String, String] = {
	"orkish draught": "Potion5_Filled", "potion": "Potion2_Filled", "miruvor": "Chalice", "growth": "Potion4_Filled",
	"invisibility": "Ring2", "panic": "Skull2",
	"noquit": "Padlock", "novoid": "Padlock", "unable to quit": "Padlock",
}

## The kinds searched, in this order, for a bare name: an action slot's word finds the skill before a spell of
## the same name, an effect's word the condition before the spell that causes it.
const KINDS: PackedStringArray = ["skill", "spell", "effect", "legacy"]

## Catalogue id -> the picture's res:// path, read once.
var _paths: Dictionary[String, String] = {}
var _textures: Dictionary[String, Texture2D] = {}
## Catalogue id -> the class MUME's help names for it ("Magic User", "Cleric", "Shaman"); skills have none.
var _classes: Dictionary[String, String] = {}

## The class MUME's help gives an id, or "".
func class_of(id: String) -> String:
	read()
	return _classes.get(id, "")
var _read: bool = false

## The catalogue id for a name the HUD uses, or "" when no picture is known. A full id ("spell.shield") is taken
## as it is; `prefer` names the kind looked at first (an effect strip asks "effect" first).
func id_of(name_of: String, prefer: String = "") -> String:
	read()
	var word: String = name_of.strip_edges().to_lower()
	if word.is_empty():
		return ""
	if _paths.has(word):
		return word
	if ALIASES.has(word):
		return ALIASES[word]
	var slug: String = word.replace(" ", "-").replace("_", "-")
	var kinds: PackedStringArray = PackedStringArray([prefer]) if not prefer.is_empty() else PackedStringArray()
	kinds.append_array(KINDS)
	for kind: String in kinds:
		if _paths.has(kind + "." + slug):
			return kind + "." + slug
	return ""

## The picture for a name or an id, or null when there is none.
func texture(name_of: String, prefer: String = "") -> Texture2D:
	var id: String = id_of(name_of, prefer)
	if id.is_empty():
		return null
	if not _textures.has(id):
		var path: String = _paths[id]
		_textures[id] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _textures[id]

func effect_picture(effect: String, prefer: String = "effect") -> Texture2D:
	var found: Texture2D = texture(effect, prefer)
	if found != null or not ITEM_PICTURES.has(effect):
		return found
	return load(ITEM_FOLDER + ITEM_PICTURES[effect] + ".png") as Texture2D

## Whether a picture is known for the name.
func has(name_of: String, prefer: String = "") -> bool:
	return not id_of(name_of, prefer).is_empty()

## Every catalogue id of one kind ("skill", "spell", "effect", "legacy"), sorted.
func ids_of(kind: String) -> PackedStringArray:
	read()
	var found := PackedStringArray()
	for id: String in _paths:
		if id.begins_with(kind + "."):
			found.append(id)
	found.sort()
	return found

func read() -> void:
	if _read:
		return
	_read = true
	if not FileAccess.file_exists(CATALOGUE):
		push_warning("HudIcons: no %s" % CATALOGUE)
		return
	var data: Variant = JsonFile.read(CATALOGUE)
	if not data is Dictionary:
		return
	for row: Variant in (data as Dictionary).get("rows", []):
		if not row is Dictionary:
			continue
		var id: String = str((row as Dictionary).get("id", ""))
		var path: String = str((row as Dictionary).get("file", ""))
		if not id.is_empty() and not path.is_empty():
			_paths[id] = ROOT + path
			var meta: Variant = (row as Dictionary).get("help_metadata")
			if meta is Dictionary and (meta as Dictionary).get("class") is String:
				_classes[id] = str((meta as Dictionary)["class"])
