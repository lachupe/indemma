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
var aims: Dictionary[int, int] = {}
var knots: Dictionary[int, int] = {}
var ended: bool = false

var _hit_until: Dictionary[int, int] = {}
var _named: Dictionary[int, bool] = {}
var _struck_by: Dictionary[int, int] = {}
var _stale: Dictionary[int, int] = {}
var _rescued: Dictionary[int, bool] = {}
var _taken_part: Dictionary[int, bool] = {}
var _fought_until: int = 0
var _fighting: bool = false
var _due: int = 0
var _aimed_until: Dictionary[int, int] = {}
var _whose: Dictionary[int, FriendRules.Whose] = {}
var _last_known: Dictionary[int, FriendRules.Whose] = {}
var _settled: Dictionary[int, Camp] = {}
var _settled_known: Dictionary[int, Camp] = {}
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
	_last_known.clear()

func names_changed() -> void:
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
	_settled.clear()
	_settled_known.clear()
	_last_known.clear()
	aims.clear()
	knots = {}
	_aimed_until.clear()
	_fighting = false
	_fought_until = 0
	_due = 0

func struck(occ: RoomOccupants, id: int, striker: int) -> void:
	var unit: int = RoomOccupantsFight.unit_of(occ, id)
	_hit_until[unit] = now() + HOLD_MSEC
	_fought_until = maxi(_fought_until, _hit_until[unit])
	_struck_by[unit] = RoomOccupantsFight.unit_of(occ, striker)
	if _struck_by[unit] != unit:
		aim(_struck_by[unit], unit)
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
				aims.erase(RoomOccupantsFight.unit_of(occ, id))
		if player_foe == behind:
			_stale[PLAYER] = behind
			aims.erase(PLAYER)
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
	var at_x: int = Time.get_ticks_usec()
	var got_x: bool = refresh_x(occ)
	RoomOccupantsDrawn.spent("refresh", at_x)
	return got_x

func refresh_x(occ: RoomOccupants) -> bool:
	if occ.chars == null:
		return false
	var before_camps: Dictionary[int, Camp] = camps.duplicate()
	var before_fronts: Dictionary[int, bool] = fronts.duplicate()
	var before_leads: Dictionary[Camp, int] = leads.duplicate()
	var before_knots: Dictionary[int, int] = knots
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
			tie_knots(living)
	set_due()
	return camps != before_camps or fronts != before_fronts or leads != before_leads or knots != before_knots

func bodies(occ: RoomOccupants) -> Dictionary[int, bool]:
	var living: Dictionary[int, bool] = {PLAYER: true}
	_riders.clear()
	var own: EntityView = occ.own_mount_view()
	for id: int in occ.chars.order:
		if not occ.views.has(id) or occ.is_dead(id) or occ.views[id] == own:
			continue
		var unit: int = RoomOccupantsFight.unit_of(occ, id)
		living[unit] = true
		if unit != id:
			_riders[unit] = id
	for unit: int in camps.keys():
		if not living.has(unit):
			camps.erase(unit)
			_settled.erase(unit)
			_settled_known.erase(unit)
	for id: int in _last_known.keys():
		if not id in occ.chars.order:
			_last_known.erase(id)
	return living

func who_fights_whom(occ: RoomOccupants, living: Dictionary[int, bool]) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var named: Dictionary[int, bool] = {}
	var own: EntityView = occ.own_mount_view()
	for id: int in occ.chars.order:
		if occ.is_dead(id) or (own != null and occ.views.get(id) == own):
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
			aim(unit, target)
	player_foe = NOBODY
	var opponent: int = occ.targets.opponent_id() if occ.targets != null else NOBODY
	if opponent >= 0 and occ.views.has(opponent) and not occ.is_dead(opponent):
		player_foe = RoomOccupantsFight.unit_of(occ, opponent)
		if _stale.get(PLAYER, NOBODY) != player_foe:
			_stale.erase(PLAYER)
		if living.has(player_foe) and player_foe != PLAYER and not _stale.has(PLAYER):
			named[player_foe] = true
			found.append(Vector2i(PLAYER, player_foe))
			aim(PLAYER, player_foe)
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

func aim(unit: int, target: int) -> void:
	aims[unit] = target
	_aimed_until[unit] = now() + HOLD_MSEC

func others_fight() -> bool:
	return aims.keys().any(func(unit: int) -> bool: return unit != PLAYER and aims[unit] != PLAYER)

func tie_knots(living: Dictionary[int, bool]) -> void:
	var links: Dictionary[int, Array] = {}
	for unit: int in aims.keys():
		var target: int = aims[unit]
		if _aimed_until[unit] <= now() or not living.has(unit) or not living.has(target):
			aims.erase(unit)
			continue
		link(links, unit, target)
		link(links, target, unit)
	var tied: Dictionary[int, int] = {}
	var seen: Dictionary[int, bool] = {}
	for unit: int in links:
		if not seen.has(unit):
			var group: Array[int] = strand(links, unit, seen)
			for one: int in group:
				tied[one] = group[0]
	knots = tied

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
	return unit == PLAYER or RoomOccupantsParty.party_role(occ, unit) != RoomOccupants.Party.NONE

func known(occ: RoomOccupants, unit: int) -> Camp:
	if is_company(occ, unit):
		return Camp.OURS
	if not sides.is_valid():
		return Camp.NONE
	var id: int = _riders.get(unit, unit)
	if not _whose.has(id):
		_whose[id] = sides.call(id)
		if _whose[id] == FriendRules.Whose.NOBODYS:
			_whose[id] = _last_known.get(id, FriendRules.Whose.NOBODYS)
	if _whose[id] != FriendRules.Whose.NOBODYS:
		_last_known[id] = _whose[id]
	match _whose[id]:
		FriendRules.Whose.OURS:
			return Camp.OURS
		FriendRules.Whose.ENEMYS:
			return Camp.THEIRS
	return Camp.NONE

func take_sides(occ: RoomOccupants, living: Dictionary[int, bool], blows: Array[Vector2i]) -> void:
	var links: Dictionary[int, Array] = {}
	for blow: Vector2i in blows:
		_taken_part[blow.x] = true
		_taken_part[blow.y] = true
		link(links, blow.x, blow.y)
		link(links, blow.y, blow.x)
	var seen: Dictionary[int, bool] = {}
	var units: Array[int] = []
	units.assign(links.keys())
	units.sort()
	for unit: int in units:
		if not seen.has(unit):
			settle(occ, strand(links, unit, seen), links, blows)
	join_sides(occ, living)
	close_up(Camp.THEIRS)
	close_up(Camp.OURS)

func link(links: Dictionary[int, Array], from: int, to: int) -> void:
	if not links.has(from):
		var near: Array[int] = []
		links[from] = near
	if not to in links[from]:
		links[from].append(to)

func strand(links: Dictionary[int, Array], start: int, seen: Dictionary[int, bool]) -> Array[int]:
	var found: Array[int] = [start]
	seen[start] = true
	var at: int = 0
	while at < found.size():
		var near: Array[int] = links[found[at]]
		at += 1
		for other: int in near:
			if not seen.has(other):
				seen[other] = true
				found.append(other)
	found.sort()
	return found

func settle(occ: RoomOccupants, group: Array[int], links: Dictionary[int, Array], blows: Array[Vector2i]) -> void:
	var fixed: Dictionary[int, Camp] = {}
	for unit: int in group:
		if is_company(occ, unit):
			fixed[unit] = Camp.OURS
	if fixed.is_empty():
		fixed = still_settled(occ, group, links)
	if fixed.is_empty():
		fixed = by_known_foes(occ, group, links)
	var certain: bool = not fixed.is_empty()
	if fixed.is_empty():
		fixed = by_facts(occ, group, links)
	if fixed.is_empty():
		for unit: int in group:
			if camps.has(unit):
				fixed[unit] = camps[unit]
	if fixed.is_empty():
		fixed = provisional(group, blows)
	var masks: Dictionary[int, int] = {}
	for unit: int in fixed:
		masks[unit] = 1 << int(fixed[unit])
	for turn: int in range(SETTLE_TURNS):
		var grown: Dictionary[int, int] = {}
		for unit: int in group:
			if fixed.has(unit):
				continue
			var mask: int = masks.get(unit, 0)
			var near: Array[int] = links[unit]
			for other: int in near:
				if masks.has(other):
					mask |= 1 << int(opposite(occ, unit, other, side_of(masks[other])))
			if mask != masks.get(unit, 0):
				grown[unit] = mask
		if grown.is_empty():
			break
		masks.merge(grown, true)
	for unit: int in group:
		camps[unit] = side_of(masks.get(unit, 0))
		if certain:
			_settled[unit] = camps[unit]
			_settled_known[unit] = known(occ, unit)

func still_settled(occ: RoomOccupants, group: Array[int], links: Dictionary[int, Array]) -> Dictionary[int, Camp]:
	var found: Dictionary[int, Camp] = {}
	var turned: bool = false
	var learned: bool = false
	for unit: int in group:
		if not _settled.has(unit):
			continue
		found[unit] = _settled[unit]
		learned = learned or known(occ, unit) not in [_settled[unit], _settled_known[unit]]
		var near: Array[int] = links[unit]
		turned = turned or (_settled[unit] != Camp.THIRD and near.any(func(other: int) -> bool: return _settled.get(other, Camp.NONE) == _settled[unit]))
	if not turned and not learned:
		return found
	for unit: int in group:
		_settled.erase(unit)
		_settled_known.erase(unit)
		if turned:
			camps.erase(unit)
	found.clear()
	return found

func by_known_foes(occ: RoomOccupants, group: Array[int], links: Dictionary[int, Array]) -> Dictionary[int, Camp]:
	var found: Dictionary[int, Camp] = {}
	for unit: int in group:
		var side: Camp = known(occ, unit)
		var near: Array[int] = links[unit]
		if side != Camp.NONE and near.any(func(other: int) -> bool: return known(occ, other) not in [Camp.NONE, side]):
			found[unit] = Camp.THIRD if near.any(func(other: int) -> bool: return other < unit and found.has(other) and known(occ, other) == side) else side
	return found

func by_facts(occ: RoomOccupants, group: Array[int], links: Dictionary[int, Array]) -> Dictionary[int, Camp]:
	var found: Dictionary[int, Camp] = {}
	for unit: int in group:
		var side: Camp = known(occ, unit)
		if side == Camp.NONE:
			continue
		var flank: bool = false
		var near: Array[int] = links[unit]
		for other: int in near:
			flank = flank or (other < unit and known(occ, other) == side)
		found[unit] = Camp.THIRD if flank else side
	return found

func provisional(group: Array[int], blows: Array[Vector2i]) -> Dictionary[int, Camp]:
	var first: Vector2i = Vector2i.ZERO
	var chosen: bool = false
	for blow: Vector2i in blows:
		if group.has(blow.x) and (not chosen or blow.x < first.x or (blow.x == first.x and blow.y < first.y)):
			first = blow
			chosen = true
	var theirs: int = first.y if _riders.has(first.y) and not _riders.has(first.x) else first.x
	var found: Dictionary[int, Camp] = {}
	found[theirs] = Camp.THEIRS
	found[first.y if theirs == first.x else first.x] = Camp.OURS
	return found

func opposite(occ: RoomOccupants, unit: int, other: int, other_side: Camp) -> Camp:
	var mine: Camp = known(occ, unit)
	if mine != Camp.NONE and mine != known(occ, other):
		return mine
	return Camp.OURS if other_side == Camp.THEIRS else Camp.THEIRS

func side_of(mask: int) -> Camp:
	var ours: bool = (mask & (1 << int(Camp.OURS))) != 0
	var theirs: bool = (mask & (1 << int(Camp.THEIRS))) != 0
	if ours and theirs:
		return Camp.THIRD
	if ours:
		return Camp.OURS
	if theirs:
		return Camp.THEIRS
	return Camp.THIRD if (mask & (1 << int(Camp.THIRD))) != 0 else Camp.NONE

func join_sides(occ: RoomOccupants, living: Dictionary[int, bool]) -> void:
	var open: Dictionary[Camp, bool] = {}
	for unit: int in camps:
		var side: Camp = known(occ, unit)
		if side != Camp.NONE and _taken_part.has(unit):
			open[side] = true
	for unit: int in living:
		if not camps.has(unit) and open.has(known(occ, unit)):
			camps[unit] = known(occ, unit)

func close_up(empty: Camp) -> void:
	if camps.values().has(empty):
		return
	for unit: int in camps:
		if camps[unit] == Camp.THIRD:
			camps[unit] = empty

func take_lines(living: Dictionary[int, bool], blows: Array[Vector2i]) -> void:
	fronts.clear()
	var last: Dictionary[Camp, int] = {}
	for unit: int in living:
		if camps.has(unit) and _hit_until.has(unit):
			fronts[unit] = true
			var side: Camp = camps[unit]
			if not last.has(side) or hit_later(unit, last[side], side):
				last[side] = unit
	for side: Camp in [Camp.OURS, Camp.THEIRS, Camp.THIRD]:
		if last.has(side):
			leads[side] = last[side]
			continue
		var lead: int = leads.get(side, NOBODY)
		if lead == NOBODY or camp_of(lead) != side or _rescued.has(lead):
			lead = first_of(side, living, blows)
		if lead == NOBODY:
			leads.erase(side)
		else:
			leads[side] = lead

func hit_later(unit: int, other: int, side: Camp) -> bool:
	if _hit_until[unit] != _hit_until[other]:
		return _hit_until[unit] > _hit_until[other]
	var kept: int = leads.get(side, NOBODY)
	if unit == kept or other == kept:
		return unit == kept
	return unit < other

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
