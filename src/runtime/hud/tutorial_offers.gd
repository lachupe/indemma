class_name TutorialOffers
extends RefCounted

const MANDOS_ROOMS: Array[int] = [10578781, 4489332]

var pk_switch: PkSwitch = null
var _shown_on: Hud = null
var _hint_labels: PackedStringArray = []
var _mandos_labels: PackedStringArray = []
var _last_room: int = 0
var _last_race: String = ""
var _last_subrace: String = ""

func bind_pk(switch: PkSwitch, hud: Hud) -> void:
	pk_switch = switch
	_shown_on = hud
	if pk_switch != null:
		pk_switch.register(&"tutorial_offers", _on_pk_changed)

func release() -> void:
	pk_switch = null
	_shown_on = null

func _on_pk_changed(on: bool) -> void:
	if on:
		clear(_shown_on)

func pk_active() -> bool:
	return pk_switch != null and pk_switch.active()

func hear_log(hud: Hud, entry: Dictionary) -> void:
	if hud == null or pk_active() or TypedRead.flag(entry, "local"):
		return
	var tags: PackedStringArray = TypedRead.strings(entry, "tags")
	if "echo" in tags:
		return
	var plain: String = AnsiText.strip(TypedRead.text(entry, "plain", TypedRead.text(entry, "text"))).strip_edges()
	if plain.is_empty():
		return
	if plain == "You say 'yes'":
		_take(hud, "Say yes")
		return
	if plain.begins_with("You nod in agreement"):
		_take(hud, "Nod Gandalf")
		return
	if plain.begins_with("Gandalf says '"):
		_hear_gandalf(hud, plain)
		return
	if plain.begins_with("An old man says '"):
		_take(hud, "Open exit")
		return
	if _has_comm(tags):
		return
	_hear_hint(hud, plain)

func _hear_gandalf(hud: Hud, plain: String) -> void:
	var pri: int = QuickButtons.PRIORITY_USUAL + 1
	if "Do you agree to join me and take up this quest?" in plain:
		_offer(hud, "Nod Gandalf", "nod gandalf", pri, 60.0)
	elif plain == "Gandalf says 'Good!'":
		_take(hud, "Nod Gandalf")
		_take(hud, "Say yes")
	elif "Check your worn equipment" in plain:
		_offer(hud, "Equipment", "equipment", pri, 60.0)
	elif plain.begins_with("Gandalf says 'Looks like you're ready"):
		_take(hud, "Equipment")
	elif plain.begins_with("Gandalf says 'Follow me"):
		_offer(hud, "Follow Gandalf", "follow gandalf", pri, 60.0)
	elif "Consider fighting the snake." in plain or "consider your opponent before striking!" in plain:
		_offer(hud, "Consider snake", "consider snake", pri, 60.0)
	elif plain.begins_with("Gandalf says 'Perhaps we do not need to resort to violence"):
		_take(hud, "Consider snake")
	elif "prepare a campfire" in plain:
		_offer(hud, "Camp", "camp", pri, 60.0)
	elif plain.begins_with("Gandalf says 'Please rest,"):
		_offer(hud, "Rest", "rest", pri, 60.0)
	elif plain.begins_with("Gandalf says 'Ride behind me,"):
		_offer(hud, "Ride horse", "ride horse", pri, 60.0)
	elif plain.begins_with("Gandalf says 'Please dismount,"):
		_offer(hud, "Dismount", "dismount", pri, 60.0)

func _hear_hint(hud: Hud, plain: String) -> void:
	var pri: int = QuickButtons.PRIORITY_USUAL + 1
	if plain == "#   Press enter to skip the introduction.":
		_offer(hud, "Skip intro", "#send", pri, 45.0, {CommandEngine.KEPT_TEXT: "Enter"})
	elif plain == "#   Type look to see where you are." or plain == "#   type look to continue.":
		_offer(hud, "Look", "look", pri, 60.0)
	elif plain.begins_with("#   Type open exit "):
		_offer(hud, "Open exit", "open exit", pri, 60.0)
	elif plain.begins_with("#   Type say yes "):
		_offer(hud, "Say yes", "say yes", pri, 60.0)
	elif plain.begins_with("#   Type pray "):
		_offer(hud, "Skip to Mandos", "pray", QuickButtons.PRIORITY_USUAL - 1, 60.0)
	elif plain == "Are you sure? Please type pray again if you wish to skip the tutorial.":
		_take(hud, "Skip to Mandos")
		_offer(hud, "Confirm pray", "pray", QuickButtons.PRIORITY_MOST - 1, 30.0)
	elif plain.begins_with("#   You may also type south ") or plain.begins_with("#   Type south to leave the tutorial"):
		_offer(hud, "South (Black Hill)", "south", pri, 60.0)
	elif plain.begins_with("#   Welcome to MUME! Type look sign"):
		if not _has_present(hud, "Look sign"):
			_offer(hud, "Look sign", "look sign", pri, 60.0)
	elif "You wake with a start" in plain:
		_take(hud, "Skip intro")
	elif "A slithering snake is at " in plain:
		_take(hud, "Consider snake")
	elif "You start making your camp" in plain or "You finish gathering the wood" in plain:
		_take(hud, "Camp")
	elif "You sit down and rest" in plain:
		_take(hud, "Rest")
	elif plain.begins_with("You gasp and find yourself in the Halls of Mandos"):
		_clear_hints(hud)
	elif "You blink, you vanish!" in plain:
		clear(hud)

func note_following(hud: Hud, following: FollowersState) -> void:
	if hud == null or following == null or following.followed.is_empty():
		return
	if following.followed.to_lower() == "gandalf":
		_take(hud, "Follow Gandalf")

func note_ride(hud: Hud, detail: String) -> void:
	if hud == null:
		return
	if detail == "mount":
		_take(hud, "Ride horse")
	elif detail == "dismount":
		_take(hud, "Dismount")

func sync_room(hud: Hud, server_id: int, profile: Dictionary, table: ProfileRaces) -> void:
	if hud == null:
		return
	if pk_active():
		clear(hud)
		return
	if server_id <= 0:
		return
	if server_id != _last_room:
		_take(hud, "Skip intro")
		_take(hud, "Look")
		_take(hud, "Open exit")
		_take(hud, "South (Black Hill)")
	if not (server_id in MANDOS_ROOMS):
		_clear_mandos(hud)
		_last_room = server_id
		_last_race = ""
		_last_subrace = ""
		return
	_take(hud, "Skip to Mandos")
	_take(hud, "Confirm pray")
	var race_id: String = TypedRead.text(profile, "race")
	var subrace_id: String = TypedRead.text(profile, "subrace")
	if _mandos_current(hud, server_id, race_id, subrace_id):
		return
	_clear_mandos(hud)
	_last_room = server_id
	_last_race = race_id
	_last_subrace = subrace_id
	var race_data: Dictionary = table.race(race_id) if table != null else {}
	var is_shadow: bool = TypedRead.text(race_data, "side") == "shadow"
	var max_buttons: int = QuickButtons.MOST - 1
	var added: int = 0
	for item: Variant in TypedRead.arr(race_data, "pray"):
		if added >= max_buttons:
			break
		if not (item is Dictionary):
			continue
		var dest: Dictionary = item
		var subraces: PackedStringArray = TypedRead.strings(dest, "subraces")
		if not subraces.is_empty() and not (subrace_id in subraces):
			continue
		var town: String = TypedRead.text(dest, "name")
		if town.is_empty():
			continue
		var label: String = "Pray " + town
		var cmd: String = "pray to the tower hills" if town == "Tower Hills" else "pray " + _pray_target(town)
		var pri: int = QuickButtons.PRIORITY_USUAL - 1 if town == "Tower Hills" else QuickButtons.PRIORITY_USUAL - 2
		if hud.quick.put(label, cmd, pri):
			_mandos_labels.append(label)
			added += 1
	if added == 0 and not race_id.is_empty() and not is_shadow:
		if hud.quick.put("Pray Tower Hills", "pray to the tower hills", QuickButtons.PRIORITY_USUAL - 1):
			_mandos_labels.append("Pray Tower Hills")

func clear(hud: Hud) -> void:
	if hud != null:
		_clear_hints(hud)
		_clear_mandos(hud)
	else:
		_hint_labels.clear()
		_mandos_labels.clear()
	_last_room = 0
	_last_race = ""
	_last_subrace = ""

func _mandos_current(hud: Hud, server_id: int, race_id: String, subrace_id: String) -> bool:
	if server_id != _last_room or race_id != _last_race or subrace_id != _last_subrace:
		return false
	for label: String in _mandos_labels:
		if hud.quick.entry_of(label) == null:
			return false
	return not _mandos_labels.is_empty()

func _offer(hud: Hud, label: String, command: String, priority: int, seconds: float, values: Dictionary = {}) -> void:
	if hud.quick.put(label, command, priority, seconds, values) and not (label in _hint_labels):
		_hint_labels.append(label)

func _take(hud: Hud, label: String) -> void:
	var idx: int = _hint_labels.find(label)
	if idx < 0:
		return
	_hint_labels.remove_at(idx)
	hud.quick.take(label)

func _clear_hints(hud: Hud) -> void:
	for label: String in _hint_labels:
		hud.quick.take(label)
	_hint_labels.clear()

func _clear_mandos(hud: Hud) -> void:
	for label: String in _mandos_labels:
		hud.quick.take(label)
	_mandos_labels.clear()

static func _has_present(hud: Hud, label: String) -> bool:
	for entry: QuickButtons.Entry in hud.quick.present:
		if entry.label == label:
			return true
	return false

static func _pray_target(town: String) -> String:
	return ProfileRaces.plain(town).trim_prefix("the ")

static func _has_comm(tags: PackedStringArray) -> bool:
	for tag: String in tags:
		if tag == "comm" or tag.begins_with("comm."):
			return true
	return false
