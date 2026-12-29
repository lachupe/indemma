class_name CharMoments
extends RefCounted

signal experience_changed(delta: int)
signal happened(key: String, phase: String, words: String, at: float)

const DEATH: String = "death"
const LEVEL: String = "level"
const EXPERIENCE: String = "experience"
const ACHIEVEMENT: String = "achievement"
const SECRET: String = "secret"

var default_clock := SessionClock.new()
var clock: Callable = default_clock.wall
var vitals: CharVitals = null
var feed: CombatFeed = null
var _epoch: int = -1
var _who: String = ""
var _level: int = -1
var _xp: float = -1.0

func watch(source: CharVitals, fight: CombatFeed) -> void:
	if vitals != null:
		for each: Signal in [vitals.vitals_changed, vitals.status_changed]:
			if each.is_connected(on_vitals):
				each.disconnect(on_vitals)
	if feed != null and feed.you_died.is_connected(on_died):
		feed.you_died.disconnect(on_died)
	vitals = source
	feed = fight
	if vitals != null:
		vitals.vitals_changed.connect(on_vitals)
		vitals.status_changed.connect(on_vitals)
	if feed != null:
		feed.you_died.connect(on_died)
	_take_in()

func on_died(_event: Dictionary) -> void:
	say(DEATH, MessagePlaces.GOT, "You are dead")

func on_vitals() -> void:
	if vitals == null:
		return
	var level_now: int = vitals.level()
	var xp_now: float = CharVitals.number(vitals.vitals.get("xp"), -1.0)
	if vitals.character_epoch != _epoch or vitals.character.to_lower() != _who:
		_take_in()
		return
	if xp_now != _xp:
		var difference: int = roundi(xp_now - _xp) if xp_now >= 0.0 and _xp >= 0.0 else 0
		_xp = xp_now
		experience_changed.emit(difference)
		if difference < 0:
			say(EXPERIENCE, MessagePlaces.LOST, "%s experience lost" % CharVitals.grouped(-difference))
	if level_now >= 0 and _level >= 0 and level_now != _level:
		if level_now > _level:
			say(LEVEL, MessagePlaces.GOT, "Level gained: now %d" % level_now)
		else:
			say(LEVEL, MessagePlaces.LOST, "Level lost: now %d" % level_now)
	_level = level_now

func say(key: String, phase: String, words: String) -> void:
	happened.emit(key, phase, words, float(clock.call()))

func _take_in() -> void:
	_epoch = vitals.character_epoch if vitals != null else -1
	_who = vitals.character.to_lower() if vitals != null else ""
	_level = vitals.level() if vitals != null else -1
	_xp = CharVitals.number(vitals.vitals.get("xp"), -1.0) if vitals != null else -1.0
	experience_changed.emit(0)
