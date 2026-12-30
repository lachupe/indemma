class_name RoomOccupantsDrawn
extends RefCounted

static func listed(occ: RoomOccupants) -> Array[int]:
	var found: Array[int] = []
	if occ.chars == null:
		return found
	for id: int in occ.chars.order:
		if occ.chars.occupants.has(id) and not occ.is_self(occ.chars.occupants[id]):
			found.append(id)
	return found

static func undrawn(occ: RoomOccupants) -> int:
	var at_x: int = Time.get_ticks_usec()
	var got_x: int = undrawn_x(occ)
	RoomOccupantsDrawn.spent("undrawn", at_x)
	return got_x

static func undrawn_x(occ: RoomOccupants) -> int:
	var count: int = 0
	for id: int in listed(occ):
		if not occ.views.has(id):
			count += 1
	return count

static func chosen(occ: RoomOccupants) -> Dictionary[int, bool]:
	var found: Dictionary[int, bool] = {}
	var everyone: Array[int] = listed(occ)
	if everyone.size() <= occ.drawn_most:
		for id: int in everyone:
			found[id] = true
		return found
	var present: Dictionary[int, bool] = {}
	for id: int in everyone:
		present[id] = true
	var partners: Dictionary[int, int] = partners_of(occ, present)
	for id: int in by_claim(occ, everyone):
		if present.has(id) and not found.has(id):
			take(found, id, partners.get(id, -1), occ.drawn_most)
	return found

static func by_claim(occ: RoomOccupants, everyone: Array[int]) -> Array[int]:
	var fighting: Array[int] = everyone.filter(func(id: int) -> bool: return RoomChars.fights_you(occ.chars.occupants[id]))
	var drawn: Array[int] = everyone.filter(func(id: int) -> bool: return occ.views.has(id))
	var claims: Array[int] = [occ.chars.own_mount()]
	if occ.targets != null:
		claims.append_array([occ.targets.target_id(), occ.targets.opponent_id()] as Array[int])
	claims.append_array(fighting.filter(func(id: int) -> bool: return occ.views.has(id)))
	claims.append_array(fighting)
	claims.append_array(RoomOccupantsParty.own_people(occ))
	claims.append_array(drawn.filter(func(id: int) -> bool: return occ.fought.has(id)))
	claims.append_array(drawn)
	claims.append_array(everyone)
	return claims

static func take(found: Dictionary[int, bool], id: int, partner: int, most: int) -> void:
	if found.size() + (2 if partner >= 0 else 1) > most:
		return
	found[id] = true
	if partner >= 0:
		found[partner] = true

static func partners_of(occ: RoomOccupants, present: Dictionary[int, bool]) -> Dictionary[int, int]:
	var partners: Dictionary[int, int] = {}
	var pairs: Dictionary[int, int] = occ.chars.mount_pairs()
	for rider: int in pairs:
		var mount: int = pairs[rider]
		if present.has(rider) and present.has(mount):
			partners[rider] = mount
			partners[mount] = rider
	return partners

static func remember_fighters(occ: RoomOccupants) -> void:
	var at_x: int = Time.get_ticks_usec()
	remember_fighters_x(occ)
	RoomOccupantsDrawn.spent("remember_fighters", at_x)

static func remember_fighters_x(occ: RoomOccupants) -> void:
	var fighting: bool = occ.targets != null and occ.targets.vitals != null and occ.targets.vitals.engaged()
	for id: int in listed(occ):
		if RoomChars.fights_you(occ.chars.occupants[id]):
			occ.fought[id] = true
			fighting = true
	if not fighting:
		occ.fought.clear()
	elif occ.targets != null:
		for id: int in [occ.targets.target_id(), occ.targets.opponent_id()]:
			if occ.chars.occupants.has(id):
				occ.fought[id] = true

static func settle(occ: RoomOccupants, newcomer: int = -1) -> void:
	var at_x: int = Time.get_ticks_usec()
	settle_x(occ, newcomer)
	RoomOccupantsDrawn.spent("settle", at_x)

static func settle_x(occ: RoomOccupants, newcomer: int = -1) -> void:
	remember_fighters(occ)
	if undrawn(occ) > 0:
		draw_chosen(occ, newcomer)
	if occ.line.refresh(occ):
		occ.relayout(true)

static func draw_chosen(occ: RoomOccupants, newcomer: int) -> void:
	var wanted: Dictionary[int, bool] = chosen(occ)
	var making_room: bool = false
	for id: int in occ.views.keys():
		if occ.views.has(id) and occ.chars.occupants.has(id) and not wanted.has(id):
			take_off(occ, id, wanted)
			making_room = true
	var late: Array[int] = []
	for id: int in occ.chars.order:
		if wanted.has(id) and not occ.views.has(id) and id != newcomer:
			late.append(id)
	if not late.is_empty():
		draw_late(occ, late)
	elif making_room:
		occ.relayout(true)
	if wanted.has(newcomer) and not occ.views.has(newcomer):
		occ.add_occupant(newcomer, occ.chars.occupants[newcomer])
	if making_room or not late.is_empty():
		occ.drawn_changed.emit()

static func draw_late(occ: RoomOccupants, ids: Array[int]) -> void:
	for id: int in ids:
		occ.make_figure(id, occ.chars.occupants[id])
	for id: int in ids:
		occ.sync_pairs(id)
	occ.relayout(true)
	for id: int in ids:
		var partner: int = occ.partner_of(id)
		if partner < 0 or partner in ids:
			occ.place(id)
		var view: EntityView = occ.views[id]
		view.fader.fade_to(1.0, 0.0)
		view.fader.fade_to(0.0, RoomOccupants.UNSEEN_FADE_SECONDS)
		occ.figure_drawn.emit(id)

static func take_off(occ: RoomOccupants, id: int, wanted: Dictionary[int, bool]) -> void:
	RoomOccupantsDeparture.leave_alone(occ, id)
	var partner: int = occ.partner_of(id)
	var view: EntityView = occ.drop_figure(id)
	if partner >= 0 and occ.chars.occupants.has(partner) and not wanted.has(partner):
		var other: EntityView = occ.drop_figure(partner)
		var mounted: bool = view.saddle.mount == other
		RoomOccupantsDeparture.fade_away(other if mounted else view, RoomOccupants.UNSEEN_FADE_SECONDS, view if mounted else other)
		return
	if view.saddle.mount != null:
		view.saddle.set_mounted(null)
	elif partner >= 0:
		occ.views[partner].saddle.set_mounted(null)
	RoomOccupantsDeparture.fade_away(view, RoomOccupants.UNSEEN_FADE_SECONDS)

static func restated(occ: RoomOccupants) -> void:
	for id: int in occ.views.keys():
		if not occ.chars.occupants.has(id):
			continue
		if occ.is_dead(id):
			occ.drop_figure(id).retire()
		else:
			occ.repose(id, false)
	settle(occ)

static var used: Dictionary[String, Array] = {}

static func spent(name: String, from: int) -> void:
	var row: Array = used.get(name, [0, 0])
	used[name] = [int(row[0]) + 1, int(row[1]) + Time.get_ticks_usec() - from]
