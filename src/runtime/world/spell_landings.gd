class_name SpellLandings
extends RefCounted

const CUE: String = "cast/land"
const HEALS: PackedStringArray = ["cure light", "cure serious", "cure critic", "heal"]

var _told: Dictionary[String, bool] = {}
var _told_before: Dictionary[String, bool] = {}
var _owed: Array[Dictionary] = []

func tell(effect: String) -> void:
	_told[effect] = true

func owe(caster: EntityView, spell: String, who: String, own: bool) -> Array[Dictionary]:
	var landing: Array[Dictionary] = []
	var named: String = Spells.named(spell)
	if named.is_empty() or named in CombatDirector.SPELLS:
		return landing
	var owed: Dictionary = {"spell": named, "caster": caster, "who": who}
	if not own:
		_owed.append(owed)
	elif not told(_told, named) and not told(_told_before, named):
		landing.append(owed)
	return landing

func take() -> Array[Dictionary]:
	var landing: Array[Dictionary] = []
	for owed: Dictionary in _owed:
		if not told(_told, str(owed["spell"])):
			if not is_instance_valid(owed["caster"]):
				owed["caster"] = null
			landing.append(owed)
	_told_before = _told.duplicate()
	_told.clear()
	_owed.clear()
	return landing

func forget() -> void:
	_told.clear()
	_told_before.clear()
	_owed.clear()

static func told(lines: Dictionary[String, bool], spell: String) -> bool:
	return lines.has("heal" if spell in HEALS else spell)
