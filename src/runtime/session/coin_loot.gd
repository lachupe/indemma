class_name CoinLoot
extends RefCounted

const MATCH_SECONDS: float = 2.0
const EXPIRE_SECONDS: float = 20.0

var clock := SessionClock.new()
var enabled: bool = false
var room: String = ""
var victim: String = ""
var _look_until: float = -INF
var looking: bool = false
var command: String = ""
var _snapshot: String = ""
var _had_coins: bool = false
var _had_corpse: bool = false
var _xp: float = -INF
var _death: float = -INF
var _gone: float = -INF
var _npc: String = ""
var _loose: bool = false

func configure(args: String) -> String:
	match args.strip_edges().to_lower():
		"on":
			enabled = true
		"off":
			enabled = false
			cancel()
		"", "status":
			pass
		_:
			return "#coinloot on|off|status"
	return "Coin looting is on for this session." if enabled else "Coin looting is off."

func listen(link: MumeLink, people: RoomChars) -> void:
	people.occupant_removed.connect(removed)
	var router := PackageRouter.of(link)
	router.on_each([Protocol.EVENT_MOVED, Protocol.ROOM_INFO, Protocol.MMAPPER_ROOM_CONTENTS, Protocol.MMAPPER_CHAR_ITEM, Protocol.MMAPPER_COMBAT_EVENT], receive)
	router.on_link_state(func(state: String) -> void:
		if state == "disconnected":
			reset())
	router.on_session_state(func(payload: Dictionary) -> void:
		var state := SessionState.of(payload)
		if state.gone() or (not state.game.is_empty() and not state.playing):
			reset()
		elif state.role != "driving":
			cancel())

func cancel() -> void:
	_xp = -INF
	_gone = -INF
	victim = ""
	_npc = ""
	command = ""
	looking = false

func reset() -> void:
	enabled = false
	change_room("")

func change_room(id: String) -> void:
	cancel()
	room = id
	_snapshot = ""

func removed(_id: int, mob: Dictionary) -> void:
	if not enabled or room.is_empty():
		return
	var at: float = clock.seconds()
	if at - _gone <= MATCH_SECONDS or RoomChars.kind(mob) != RoomChars.TYPE_NPC or str(mob.get("name", "")).contains("*"):
		cancel()
		return
	_npc = RoomChars.bare_name(mob).to_lower()
	_gone = at

func receive(package: String, payload: Variant) -> void:
	if package == Protocol.EVENT_MOVED:
		change_room("")
		return
	if not payload is Dictionary:
		return
	var fields: Dictionary = payload
	match package:
		Protocol.ROOM_INFO:
			var id: String = Protocol.room_id_of(fields)
			if id != room or id in RoomChars.NO_ROOM:
				change_room(id if id not in RoomChars.NO_ROOM else "")
		Protocol.MMAPPER_ROOM_CONTENTS:
			listing(fields)
		Protocol.MMAPPER_CHAR_ITEM:
			cancel()
		Protocol.MMAPPER_COMBAT_EVENT:
			if enabled and not _snapshot.is_empty():
				combat(fields)

func combat(event: Dictionary) -> void:
	var now: float = clock.seconds()
	if event.get("kind") == Protocol.COMBAT_KIND_EXPERIENCE:
		_xp = now
	elif event.get("kind") == Protocol.COMBAT_KIND_DEATH:
		var actor: String = str(event.get("actor", ""))
		var name: String = RoomChars.bare_name({"name": actor}).to_lower()
		if not actor.contains("*") and name == victim and now - _death <= MATCH_SECONDS and _loose == (event.get("detail") == "disappeared"):
			_xp = -INF
			return
		if now - _xp > MATCH_SECONDS or actor.contains("*") or actor.is_empty() or not victim.is_empty():
			cancel()
			return
		_xp = -INF
		_loose = event.get("detail") == "disappeared"
		if (_had_coins if _loose else _had_corpse):
			cancel()
			return
		victim = name
		_death = now

func begin_look() -> void:
	looking = true
	_look_until = clock.seconds() + 5.0

func eligible() -> bool:
	if victim.is_empty():
		return false
	var age: float = clock.seconds() - _death
	if (looking and command.is_empty() and clock.seconds() > _look_until) or age > EXPIRE_SECONDS or (age > MATCH_SECONDS and not matched()):
		cancel()
		return false
	return matched()

func matched() -> bool:
	return victim == _npc and absf(_gone - _death) <= MATCH_SECONDS

func listing(fields: Dictionary) -> void:
	var snapshot: String = fields.snapshotId if fields.get("snapshotId") is String else ""
	if room.is_empty() or MumeLink.server_token(fields) != room or snapshot.is_empty() or fields.get("seen") != true or Protocol.cut_short(fields):
		change_room(room)
		return
	var fresh: bool = snapshot != _snapshot and fields.get("entered") == true
	_snapshot = snapshot
	var corpses: Array[Dictionary] = []
	var coins: Array[Dictionary] = []
	for row: Dictionary in fields.get("objects", []):
		if row.get("keyword") == "corpse":
			corpses.append(row)
		elif row.get("keyword") == "coins":
			coins.append(row)
	_had_corpse = not corpses.is_empty()
	_had_coins = not coins.is_empty()
	if not looking:
		return
	if not fresh or not command.is_empty() or clock.seconds() > _look_until:
		cancel()
		return
	var targets: Array[Dictionary] = coins if _loose else corpses
	if targets.size() != 1 or int(targets[0].get("count", 1)) != 1:
		cancel()
		return
	var item: Dictionary = targets[0]
	if _loose and item.get("target") == "coins" and not TypedRead.flag(item, "container", true):
		command = "get coins"
	elif not _loose and item.get("target") == "corpse" and TypedRead.flag(item, "container"):
		var label: String = str(item.get("line", "")).to_lower()
		var owner: String = label.trim_prefix("the corpse of ").trim_suffix(" is lying here.")
		if not label.contains("*") and RoomChars.bare_name({"name": owner}).to_lower() == victim:
			command = "get coins corpse"
	if command.is_empty():
		cancel()
