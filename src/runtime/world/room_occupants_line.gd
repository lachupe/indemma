class_name RoomOccupantsLine
extends RefCounted

enum Camp { NONE, OURS, THEIRS, THIRD }

const HOLD_MSEC: int = 10000
const PLAYER: int = RoomChars.PLAYER
const NOBODY: int = -1
const SETTLE_TURNS: int = 200

var sides: Callable
var clock: Callable = Time.get_ticks_msec
var camps: Dictionary[int, Camp] = {}
var fronts: Dictionary[int, bool] = {}
var leads: Dictionary[Camp, int] = {}
var player_foe: int = NOBODY
var ended: bool = false

var _hit_until: Dictionary[int, int] = {}
var _named: Dictionary[int, bool] = {}
var _struck_by: Dictionary[int, int] = {}
var _stale: Dictionary[int, int] = {}
var _rescued: Dictionary[int, bool] = {}
var _taken_part: Dictionary[int, bool] = {}
var _turned: Dictionary[int, bool] = {}
var _against: Dictionary[int, int] = {}
var _fought_until: int = 0
var _fighting: bool = false
var _due: int = 0
var _whose: Dictionary[int, FriendRules.Whose] = {}
var _riders: Dictionary[int, int] = {}

func camp_of(unit: int) -> Camp:
	return camps.get(unit, Camp.NONE)

func is_hit(unit: int) -> bool:
	return fronts.has(unit)

func stands_first(unit: int) -> bool:
	return camps.has(unit) and (fronts.has(unit) or leads.get(camps[unit], NOBODY) == unit)

func due() -> bool:
	return _due > 0 and now() >= _due

func now() -> int:
	return clock.call()

func forget_sides() -> void:
	_whose.clear()

func clear() -> void:
	end()
	ended = false
	_stale.clear()
	_whose.clear()
	player_foe = NOBODY

func end() -> void:
	ended = ended or not camps.is_empty()
	camps.clear()
	fronts.clear()
	leads.clear()
	_hit_until.clear()
	_named.clear()
	_struck_by.clear()
	_rescued.clear()
	_taken_part.clear()
	_turned.clear()
	_against.clear()
	_fighting = false
	_fought_until = 0
	_due = 0

func struck(occ: RoomOccupants, id: int, striker: int) -> void:
	var unit: int = RoomOccupantsFight.unit_of(occ, id)
	_hit_until[unit] = now() + HOLD_MSEC
	_fought_until = maxi(_fought_until, _hit_until[unit])
	_struck_by[unit] = RoomOccupantsFight.unit_of(occ, striker)
	_rescued.erase(unit)
	_stale.erase(striker)
	if refresh(occ):
		occ.relayout(true)

func rescued(occ: RoomOccupants, saver: int, saved: int) -> void:
	if saved != NOBODY:
		var behind: int = RoomOccupantsFight.unit_of(occ, saved)
		for id: int in occ.chars.order:
			var foe: int = occ.foe_of(id)
			if foe != NOBODY and RoomOccupantsFight.unit_of(occ, foe) == behind:
				_stale[id] = behind
		if player_foe == behind:
			_stale[PLAYER] = behind
		_hit_until.erase(behind)
		_named.erase(behind)
		_struck_by.erase(behind)
		_rescued[behind] = true
	if saver != NOBODY:
		var ahead: int = RoomOccupantsFight.unit_of(occ, saver)
		_hit_until[ahead] = now() + HOLD_MSEC
		_rescued.erase(ahead)
		if saved != NOBODY:
			stand_together(ahead, RoomOccupantsFight.unit_of(occ, saved))
	if refresh(occ):
		occ.relayout(true)

func stand_together(saver: int, saved: int) -> void:
	for pair: Vector2i in [Vector2i(saver, saved), Vector2i(saved, saver)]:
		if camps.has(pair.y) and not camps.has(pair.x):
			camps[pair.x] = camps[pair.y]
			_taken_part[pair.x] = true

func refresh(occ: RoomOccupants) -> bool:
	if occ.chars == null:
		return false
	var before_camps: Dictionary[int, Camp] = camps.duplicate()
	var before_fronts: Dictionary[int, bool] = fronts.duplicate()
	var before_leads: Dictionary[Camp, int] = leads.duplicate()
	var living: Dictionary[int, bool] = bodies(occ)
	var blows: Array[Vector2i] = who_fights_whom(occ, living)
	hold(living)
	if not _fighting and (camps.is_empty() or now() >= _fought_until):
		end()
	else:
		take_sides(occ, living, blows)
		if camps_standing() < 2:
			end()
		else:
			take_lines(living, blows)
	set_due()
	return camps != before_camps or fronts != before_fronts or leads != before_leads

func bodies(occ: RoomOccupants) -> Dictionary[int, bool]:
	var living: Dictionary[int, bool] = {PLAYER: true}
	_riders.clear()
	var own: EntityView = occ.own_mount_view()
	for id: int in occ.chars.order:
		if not occ.views.has(id) or occ._dead.has(id) or occ.views[id] == own:
			continue
		var unit: int = RoomOccupantsFight.unit_of(occ, id)
		living[unit] = true
		if unit != id:
			_riders[unit] = id
	for unit: int in camps.keys():
		if not living.has(unit):
			camps.erase(unit)
	return living

func who_fights_whom(occ: RoomOccupants, living: Dictionary[int, bool]) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var named: Dictionary[int, bool] = {}
	var own: EntityView = occ.own_mount_view()
	for id: int in occ.chars.order:
		if occ._dead.has(id) or (own != null and occ.views.get(id) == own):
			continue
		var foe: int = RoomOccupantsFight.engaged_foe(occ, id)
		if foe == NOBODY:
			_stale.erase(id)
			continue
		var said: bool = occ.foe_of(id) != NOBODY
		var target: int = RoomOccupantsFight.unit_of(occ, foe)
		if said and _stale.get(id, NOBODY) == target:
			continue
		_stale.erase(id)
		if said:
			named[target] = true
		var unit: int = RoomOccupantsFight.unit_of(occ, id)
		if living.has(unit) and living.has(target) and unit != target:
			found.append(Vector2i(unit, target))
	player_foe = NOBODY
	var opponent: int = occ.targets.opponent_id() if occ.targets != null else NOBODY
	if opponent >= 0 and occ.views.has(opponent) and not occ._dead.has(opponent):
		player_foe = RoomOccupantsFight.unit_of(occ, opponent)
		if _stale.get(PLAYER, NOBODY) != player_foe:
			_stale.erase(PLAYER)
		if living.has(player_foe) and player_foe != PLAYER and not _stale.has(PLAYER):
			named[player_foe] = true
			found.append(Vector2i(PLAYER, player_foe))
	var lasting: int = now() + HOLD_MSEC
	for unit: int in _named:
		_hit_until[unit] = lasting
	for unit: int in named:
		_hit_until[unit] = lasting
		_rescued.erase(unit)
	_named = named
	if _fighting or not found.is_empty():
		_fought_until = lasting
	_fighting = not found.is_empty()
	for unit: int in _struck_by.keys():
		if _hit_until.get(unit, 0) <= now() or not living.has(unit) or not living.has(_struck_by[unit]):
			_struck_by.erase(unit)
		elif _struck_by[unit] != unit:
			found.append(Vector2i(_struck_by[unit], unit))
	return found

func hold(living: Dictionary[int, bool]) -> void:
	for unit: int in _hit_until.keys():
		if _hit_until[unit] <= now() or not living.has(unit):
			_hit_until.erase(unit)

func set_due() -> void:
	_due = 0
	if not _fighting and not camps.is_empty():
		_due = _fought_until
	for unit: int in _hit_until:
		if not _named.has(unit) and (_due == 0 or _hit_until[unit] < _due):
			_due = _hit_until[unit]

func camps_standing() -> int:
	var found: Dictionary[Camp, bool] = {}
	for unit: int in camps:
		found[camps[unit]] = true
	return found.size()

func is_company(occ: RoomOccupants, unit: int) -> bool:
	return unit == PLAYER or occ._party_players.has(unit) or occ._party_followers.has(unit) \
		or (_riders.has(unit) and (occ._party_players.has(_riders[unit]) or occ._party_followers.has(_riders[unit])))

func known(occ: RoomOccupants, unit: int) -> Camp:
	if is_company(occ, unit):
		return Camp.OURS
	if _turned.has(unit) or not sides.is_valid():
		return Camp.NONE
	var id: int = _riders.get(unit, unit)
	if not _whose.has(id):
		_whose[id] = sides.call(id)
	match _whose[id]:
		FriendRules.Whose.OURS:
			return Camp.OURS
		FriendRules.Whose.ENEMYS:
			return Camp.THEIRS
	return Camp.NONE

func take_sides(occ: RoomOccupants, living: Dictionary[int, bool], blows: Array[Vector2i]) -> void:
	for blow: Vector2i in blows:
		var own: Camp = known(occ, blow.x)
		if own != Camp.NONE and own == known(occ, blow.y):
			if not is_company(occ, blow.x):
				_turned[blow.x] = true
			elif not is_company(occ, blow.y):
				_turned[blow.y] = true
	for blow: Vector2i in blows:
		for unit: int in [blow.x, blow.y]:
			_taken_part[unit] = true
			var side: Camp = known(occ, unit)
			if side != Camp.NONE:
				camps[unit] = side
	for turn: int in range(SETTLE_TURNS):
		var changed: bool = false
		for blow: Vector2i in blows:
			changed = oppose(occ, blow.x, blow.y) or changed
			changed = oppose(occ, blow.y, blow.x) or changed
		if not changed and not open_sides(blows):
			break
	join_sides(occ, living)
	close_up(Camp.THEIRS, Camp.OURS)
	close_up(Camp.OURS, Camp.THEIRS)

func oppose(occ: RoomOccupants, unit: int, other: int) -> bool:
	if not camps.has(other) or known(occ, unit) != Camp.NONE:
		return false
	var was: Camp = camp_of(unit)
	if was == Camp.THIRD:
		return false
	if camps[other] == Camp.THIRD:
		if was == Camp.NONE:
			camps[unit] = Camp.THEIRS
			return true
		return false
	_against[unit] = int(_against.get(unit, 0)) | (1 << int(camps[other]))
	var ours: bool = (_against[unit] & (1 << int(Camp.OURS))) != 0
	var theirs: bool = (_against[unit] & (1 << int(Camp.THEIRS))) != 0
	var side: Camp = Camp.THIRD if ours and theirs else (Camp.THEIRS if ours else Camp.OURS)
	camps[unit] = side
	return side != was

func open_sides(blows: Array[Vector2i]) -> bool:
	for blow: Vector2i in blows:
		if camps.has(blow.x) or camps.has(blow.y):
			continue
		var theirs: int = blow.y if _riders.has(blow.y) and not _riders.has(blow.x) else blow.x
		camps[theirs] = Camp.THEIRS
		camps[blow.y if theirs == blow.x else blow.x] = Camp.OURS
		return true
	return false

func join_sides(occ: RoomOccupants, living: Dictionary[int, bool]) -> void:
	var open: Dictionary[Camp, bool] = {}
	for unit: int in camps:
		var side: Camp = known(occ, unit)
		if side != Camp.NONE and _taken_part.has(unit):
			open[side] = true
	for unit: int in living:
		if not camps.has(unit) and open.has(known(occ, unit)):
			camps[unit] = known(occ, unit)

func close_up(empty: Camp, other: Camp) -> void:
	if camps.values().has(empty):
		return
	for unit: int in camps:
		if camps[unit] == Camp.THIRD:
			camps[unit] = empty
			_against[unit] = 1 << int(other)

func take_lines(living: Dictionary[int, bool], blows: Array[Vector2i]) -> void:
	fronts.clear()
	var held: Dictionary[Camp, bool] = {}
	for unit: int in living:
		if camps.has(unit) and _hit_until.has(unit):
			fronts[unit] = true
			held[camps[unit]] = true
	for side: Camp in [Camp.OURS, Camp.THEIRS, Camp.THIRD]:
		if held.has(side):
			leads.erase(side)
			continue
		var lead: int = leads.get(side, NOBODY)
		if lead == NOBODY or camp_of(lead) != side or _rescued.has(lead):
			lead = first_of(side, living, blows)
		if lead == NOBODY:
			leads.erase(side)
		else:
			leads[side] = lead

func first_of(side: Camp, living: Dictionary[int, bool], blows: Array[Vector2i]) -> int:
	if side == camp_of(PLAYER) and _taken_part.has(PLAYER) and not _rescued.has(PLAYER):
		return PLAYER
	for blow: Vector2i in blows:
		if camp_of(blow.x) == side and not _rescued.has(blow.x):
			return blow.x
	var any: int = NOBODY
	for unit: int in living:
		if camp_of(unit) != side:
			continue
		if _taken_part.has(unit) and not _rescued.has(unit):
			return unit
		if any == NOBODY:
			any = unit
	return any
