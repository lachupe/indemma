class_name PkSwitch
extends RefCounted

signal changed(on: bool)

class Reply:
	var text: String = ""
	var bad: bool = false

	func _init(said: String = "", wrong: bool = false) -> void:
		text = said
		bad = wrong

var manual: bool = false
var auto: bool = false
var vitals: CharVitals = null
var chars: RoomChars = null
var features: Dictionary[StringName, Callable] = {}

func active() -> bool:
	return manual or auto

func watch(character_vitals: CharVitals, room_chars: RoomChars) -> void:
	if vitals != null and vitals.vitals_changed.is_connected(refresh):
		vitals.vitals_changed.disconnect(refresh)
	if chars != null and chars.people_changed.is_connected(refresh):
		chars.people_changed.disconnect(refresh)
	vitals = character_vitals
	chars = room_chars
	if vitals != null:
		vitals.vitals_changed.connect(refresh)
	if chars != null:
		chars.people_changed.connect(refresh)
	refresh()

static func holds_nothing(on_change: Callable) -> bool:
	return on_change.is_null() or on_change.is_standard()

func register(feature: StringName, on_change: Callable = Callable()) -> void:
	if not holds_nothing(on_change):
		push_error("PkSwitch: %s must register a plain method: a lambda or a bound Callable holds what it names, and the switch never lets go" % feature)
		return
	features[feature] = on_change

func registered_features() -> Array[StringName]:
	var names: Array[StringName] = []
	for key: StringName in features:
		names.append(key)
	return names

func set_manual(on: bool) -> void:
	if manual == on:
		return
	manual = on
	_notify()

func toggle() -> bool:
	set_manual(not manual)
	return active()

func refresh() -> void:
	var detected: bool = player_fight_detected()
	if auto == detected:
		return
	auto = detected
	_notify()

func forget() -> void:
	var had: bool = manual or auto
	manual = false
	auto = false
	if had:
		_notify()

func player_fight_detected() -> bool:
	if vitals != null and vitals.engaged():
		var opponent: String = vitals.opponent()
		if RoomChars.is_player({"name": opponent}):
			return true
		if chars != null:
			var wanted: String = RoomChars.bare_name({"name": opponent}).to_lower()
			if not wanted.is_empty():
				for id: int in chars.occupants:
					var mob: Dictionary = chars.occupants[id]
					if RoomChars.is_player(mob) and RoomChars.bare_name(mob).to_lower() == wanted:
						return true
	if chars != null:
		for id: int in chars.occupants:
			var mob: Dictionary = chars.occupants[id]
			if RoomChars.is_player(mob) and RoomChars.fights_you(mob):
				return true
	return false

func status_words() -> String:
	if manual and auto:
		return "PK mode on (manual + player fight)."
	if auto:
		return "PK mode on (player fight)."
	if manual:
		return "PK mode on (manual)."
	return "PK mode off."

func run_command(args: String) -> Reply:
	var word: String = args.strip_edges().to_lower()
	match word:
		"":
			toggle()
			return Reply.new(status_words(), false)
		"on":
			set_manual(true)
			return Reply.new(status_words(), false)
		"off":
			set_manual(false)
			return Reply.new(status_words(), false)
		"status":
			return Reply.new(status_words(), false)
		_:
			return Reply.new("#pk expects on, off, or status.", true)

func _notify() -> void:
	var on: bool = active()
	changed.emit(on)
	for feature: StringName in features:
		var callback: Callable = features[feature]
		if callback.is_valid():
			callback.call(on)
