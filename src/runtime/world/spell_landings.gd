class_name SpellLandings
extends RefCounted

const CUE: String = "cast/land"
const HEALS: PackedStringArray = ["cure light", "cure serious", "cure critic", "heal"]

var _told: Dictionary[String, bool] = {}
var _owed: Array[Dictionary] = []

func tell(effect: String) -> void:
	_told[effect] = true

func owe(caster: EntityView, spell: String, who: String) -> void:
	var named: String = Spells.named(spell)
	if not named.is_empty() and not named in CombatDirector.SPELLS:
		_owed.append({"spell": named, "caster": caster, "who": who})

func take() -> Array[Dictionary]:
	var landing: Array[Dictionary] = []
	for owed: Dictionary in _owed:
		var spell: String = owed["spell"]
		if not _told.has("heal" if spell in HEALS else spell):
			if not is_instance_valid(owed["caster"]):
				owed["caster"] = null
			landing.append(owed)
	forget()
	return landing

func forget() -> void:
	_told.clear()
	_owed.clear()
