class_name MadeFor
extends RefCounted

# Which model was made for which mob (FEAT.507, ADR 0254): data/mobs/made_for.json, the one owner of the model a bound
# mob is drawn with. The user, 2026-12-04: "There must be a line somewhere demon wolf -> exactly this model. Only if
# file load fails (warning) it may be replaced by some generic. The game should not try to look for some matches, if we
# made a model specially for it."
#
# A bound mob is drawn with its model before anything else is asked: MobDatabase.assignment() lays it over a hand's
# look (archetype, height, tint, clips stay the hand's), NotableMobs.look_of() over a notable's. A hand choice, a
# notable, a name match, an archetype or a zone model chooses the body only for a mob no line binds. A bound model whose
# file is missing gives the generic body (what the mob would be drawn as unbound) and one warning naming it.

const PATH: String = "res://data/mobs/made_for.json"

## Mob key (data/mobs/mobs.json) -> model.
var by_mob: Dictionary = {}
## Notable key (data/mobs/notables.json) -> model.
var by_notable: Dictionary = {}

static var _shared: MadeFor = null
## Models (and hand choices) already warned about, so that each is said once a run.
static var _warned: Dictionary = {}

## The table the game reads, loaded once.
static func shared() -> MadeFor:
	if _shared == null:
		_shared = MadeFor.new()
		_shared.load_table(PATH)
	return _shared

func load_table(path: String) -> void:
	by_mob.clear()
	by_notable.clear()
	var table: Dictionary = TypedRead.dict_of(JsonFile.read(path) if FileAccess.file_exists(path) else null)
	if table.is_empty():
		push_warning("MadeFor: no table at %s: no mob is bound to the model made for it" % path)
		return
	for item: Variant in TypedRead.arr(table, "bindings"):
		var binding: Dictionary = TypedRead.dict_of(item)
		var model: String = str(binding.get("model", ""))
		for key: Variant in TypedRead.arr(binding, "mobs"):
			by_mob[str(key)] = model
		for key: Variant in TypedRead.arr(binding, "notables"):
			by_notable[str(key)] = model

## The model made for the first of `keys` (mob keys) that has one, or "".
func model_of_mob(keys: Array) -> String:
	for key: Variant in keys:
		if by_mob.has(str(key)):
			return str(by_mob[str(key)])
	return ""

func model_of_notable(key: String) -> String:
	return str(by_notable.get(key, ""))

## `choice` (a hand's look, or {}) drawn with `model`, the model made for `who`: its "model" is the bound one and
## "made_for" names it. A hand choice naming another model is overridden and warned about once. A model whose file is
## missing is left out (the caller's generic body) with one warning.
static func bind(choice: Dictionary, model: String, who: String) -> Dictionary:
	if model.is_empty():
		return choice
	var bound: Dictionary = choice.duplicate()
	var other: String = str(choice.get("model", ""))
	if not other.is_empty() and other != model:
		warn_once("%s|%s" % [who, other], "MadeFor: %s is bound to %s; the hand choice %s is not drawn (data/mobs/made_for.json)"
			% [who, model.get_file(), other.get_file()])
	if not loads(model):
		warn_once(model, "MadeFor: %s, made for %s, does not load: drawn with the generic body" % [model, who])
		bound.erase("model")
		return bound
	bound["model"] = model
	bound["made_for"] = model
	return bound

static func loads(model: String) -> bool:
	return ResourceLoader.exists(model)

static func warn_once(key: String, text: String) -> void:
	if _warned.has(key):
		return
	_warned[key] = true
	push_warning(text)
