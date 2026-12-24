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
	var partners: Dictionary[int, int] = partners_of(occ)
	var own: int = occ.chars.own_mount()
	var first: Array[int] = everyone.filter(func(id: int) -> bool: return id == own)
	first.append_array(everyone.filter(func(id: int) -> bool: return id != own and RoomChars.fights_you(occ.chars.occupants[id])))
	var drawn: Array[int] = everyone.filter(func(id: int) -> bool: return occ.views.has(id))
	for group: Array[int] in [first, drawn] as Array[Array]:
		take(found, group, occ.drawn_most)
		var beside: Array[int] = []
		for id: int in group:
			if found.has(id) and partners.has(id):
				beside.append(partners[id])
		take(found, beside, occ.drawn_most)
	for id: int in everyone:
		if not found.has(id):
			var pair: Array[int] = [id]
			if partners.has(id):
				pair.append(partners[id])
			take(found, pair, occ.drawn_most)
	return found

static func take(found: Dictionary[int, bool], ids: Array[int], most: int) -> void:
	for id: int in ids:
		if found.size() >= most:
			return
		found[id] = true

static func partners_of(occ: RoomOccupants) -> Dictionary[int, int]:
	var partners: Dictionary[int, int] = {}
	var pairs: Dictionary[int, int] = occ.chars.mount_pairs()
	for rider: int in pairs:
		var mount: int = pairs[rider]
		if occ.chars.occupants.has(rider) and occ.chars.occupants.has(mount):
			partners[rider] = mount
			partners[mount] = rider
	return partners

static func settle(occ: RoomOccupants, newcomer: int = -1) -> void:
	if undrawn(occ) == 0:
		return
	var wanted: Dictionary[int, bool] = chosen(occ)
	var making_room: bool = false
	for id: int in occ.views.keys():
		if occ.chars.occupants.has(id) and not wanted.has(id):
			take_off(occ, id)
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

static func take_off(occ: RoomOccupants, id: int) -> void:
	RoomOccupantsDeparture.leave_alone(occ, id)
	var view: EntityView = occ.views[id]
	if view.saddle.mount != null:
		view.saddle.set_mounted(null)
	var rider: int = occ.partner_of(id)
	if rider >= 0:
		occ.views[rider].saddle.set_mounted(null)
	occ.drop_figure(id)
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
