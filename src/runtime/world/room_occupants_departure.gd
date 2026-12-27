class_name RoomOccupantsDeparture
extends RefCounted

# How a figure leaves the room: walked out, the pair of a rider and its mount going as one, the corpse left
# lying a moment. Moved out of room_occupants.gd as a group; the state stays on the RoomOccupants it is handed.

## Leaving is walked rather than cut: someone vanishing where they stood reads as a bug,
## and MUME tells us they left before anything else does.
static func remove_occupant(occ: RoomOccupants, id: int, mob: Dictionary) -> void:
	var view: EntityView = occ.views.get(id)
	if view == null:
		return
	var direction: String = RoomOccupantsHints.take_hint(occ, "out", mob)
	var exit_point: Vector3 = occ.way_point(direction) if occ.doors.has(direction) else occ.door_point(id, mob)
	occ._knocked.erase(id)
	if view == occ.own_mount_view():
		# The player's mount going without the player: the player is left standing where it was.
		occ.seat_player(null)
	elif view.saddle.mount != null and view.saddle.mount == occ.own_mount_view():
		view.saddle.set_mounted(null)
	var partner: int = occ.partner_of(id)
	if occ._held.has(id):
		leave_together(occ, id, view, direction, occ._held[id], mob)
		return
	if partner >= 0 and not occ._dead.has(id) and not occ._dead.has(partner):
		occ.views.erase(id)
		occ.forget(id)
		occ._held[partner] = {"id": id, "view": view, "mob": mob, "direction": direction, "at": Time.get_ticks_msec()}
		if occ.is_inside_tree():
			occ.get_tree().create_timer(RoomOccupants.PAIR_WAIT_SECONDS).timeout.connect(leave_alone.bind(occ, partner))
		return
	occ.views.erase(id)
	occ.forget(id)
	if occ._dead.has(id):
		# A corpse is what is left behind. It stays down a moment, then goes; it is MUME's
		# object list, not its character list, that has it from here.
		occ._dead.erase(id)
		occ.note_corpse(view, mob)
		lie_fallen(occ, view)
		occ.relayout(true)
		return
	occ.relayout(true)
	var player_leaving: bool = str(mob.get("type", "")) == "player"
	go_out(occ, view, direction, exit_point, [RoomOccupants.who(mob)], null, [id], player_leaving)

## A corpse out of Room.Chars lies where it fell (FIX.187) until MUME lists the room's objects again
## (RoomOccupants.contents_listed()): the corpse drawn for that listing takes its place where it lay, and one the
## listing leaves out has been taken. MUME prints no room listing after a kill, so the fallen figure is the corpse
## until the next one -- it went after DEAD_LINGER_SECONDS before, and the room had no corpse until it was entered
## again. A listing that comes sooner leaves it its moment (DEAD_LINGER_SECONDS) all the same. Another
## room (RoomOccupants.rebuild()) takes it too.
static func lie_fallen(occ: RoomOccupants, view: EntityView) -> void:
	occ._fallen.append(view)
	view.set_meta(&"fell_at", Time.get_ticks_msec())
	if occ.is_inside_tree():
		occ.get_tree().create_timer(RoomOccupants.DEAD_LINGER_SECONDS).timeout.connect(linger_over.bind(occ, view))

## The fallen figure's moment is over: it goes if a listing has come since it fell, and lies on otherwise.
## Untyped as corpse_gone()'s are: either may have been freed.
static func linger_over(room: Variant, view: Variant) -> void:
	if not is_instance_valid(room) or not is_instance_valid(view):
		return
	var occ: RoomOccupants = room
	if view in occ._fallen and (view as EntityView).has_meta(&"listed_since_fall"):
		corpse_gone(occ, view)

## MUME has listed the room's objects (RoomOccupants.contents_listed()): each fallen figure whose moment is over
## goes, and the rest go when it is.
static func listing_came(occ: RoomOccupants) -> void:
	var now: int = Time.get_ticks_msec()
	for fallen: EntityView in occ._fallen.duplicate():
		if not is_instance_valid(fallen):
			continue
		fallen.set_meta(&"listed_since_fall", true)
		if now - int(fallen.get_meta(&"fell_at", 0)) >= int(RoomOccupants.DEAD_LINGER_SECONDS * 1000.0):
			corpse_gone(occ, fallen)

## A corpse's moment is over and it goes, and whoever was kept off the place it lay in closes up.
## `view` and `room` are untyped because either may have been freed already. It fades where it lies rather than vanishing.
static func corpse_gone(room: Variant, view: Variant) -> void:
	# The room's figures may be gone before the corpse's moment is over (the window closed, the map left): the timer
	# is the tree's, not theirs, and a freed object given to a typed argument is an engine error at the signal
	# (tests/rooster_death_smoke.gd, 2026-10-08). The corpse went with them.
	if not is_instance_valid(room):
		return
	var occ: RoomOccupants = room
	occ._fallen = occ._fallen.filter(func(fallen: Variant) -> bool: return is_instance_valid(fallen) and fallen != view)
	if is_instance_valid(view):
		fade_away(view as EntityView, RoomOccupants.UNSEEN_FADE_SECONDS)
	occ.relayout(true)

static func track_departing(occ: RoomOccupants, ids: Array[int], view: EntityView, names: Array[String], player: bool,
		rider: EntityView = null) -> Dictionary:
	var clean_ids: Array[int] = []
	for item_id: int in ids:
		if item_id >= 0 and item_id not in clean_ids:
			clean_ids.append(item_id)
	var matched: Array[String] = []
	for named: String in names:
		var clean: String = RoomOccupants.match_name(named)
		if not clean.is_empty() and clean not in matched:
			matched.append(clean)
	for entry: Dictionary in occ.departing:
		if entry.get("view") == view:
			var merged: Array[int] = entry.get("ids", []) as Array[int]
			for item_id: int in clean_ids:
				if item_id not in merged:
					merged.append(item_id)
			entry["ids"] = merged
			if not matched.is_empty():
				entry["names"] = matched
			entry["player"] = bool(entry.get("player", false)) or player
			if rider != null:
				entry["rider"] = rider
			return entry
	var entry: Dictionary = {"ids": clean_ids, "names": matched, "player": player, "view": view, "rider": rider, "cancelled": false}
	occ.departing.append(entry)
	return entry

static func find_departing(occ: RoomOccupants, view: EntityView) -> Dictionary:
	for entry: Dictionary in occ.departing:
		if entry.get("view") == view:
			return entry
	return {}

static func drop_departing(occ: RoomOccupants, view: EntityView) -> void:
	for index: int in range(occ.departing.size() - 1, -1, -1):
		if occ.departing[index].get("view") == view:
			occ.departing[index]["cancelled"] = true
			occ.departing.remove_at(index)

static func clear_departing(occ: RoomOccupants) -> void:
	for entry: Dictionary in occ.departing:
		entry["cancelled"] = true
		for raw: Variant in [entry.get("view"), entry.get("rider")]:
			if is_instance_valid(raw) and raw is EntityView and not (raw as EntityView).is_queued_for_deletion():
				var figure: EntityView = raw
				figure.stop_moving(false)
				figure.retire()
	occ.departing.clear()

static func cancel_departing(occ: RoomOccupants, id: int, mob: Dictionary) -> void:
	var incoming: String = RoomOccupants.match_name(RoomOccupants.who(mob))
	var is_player: bool = str(mob.get("type", "")) == "player"
	for index: int in range(occ.departing.size() - 1, -1, -1):
		var entry: Dictionary = occ.departing[index]
		var same_id: bool = id >= 0 and id in (entry.get("ids", []) as Array)
		var same_player: bool = is_player and bool(entry.get("player", false)) and not incoming.is_empty() \
			and incoming in (entry.get("names", []) as Array)
		if not same_id and not same_player:
			continue
		entry["cancelled"] = true
		occ.departing.remove_at(index)
		var view: Variant = entry.get("view")
		if is_instance_valid(view) and view is EntityView:
			occ.cancel_unrouted_out(view as EntityView)
		for raw: Variant in [view, entry.get("rider")]:
			if is_instance_valid(raw) and raw is EntityView and not (raw as EntityView).is_queued_for_deletion():
				var figure: EntityView = raw
				figure.stop_moving(false)
				figure.retire()

static func fade_away(view: EntityView, seconds: float, rider: EntityView = null, walker: Dictionary = {},
		departing: Dictionary = {}, occ: RoomOccupants = null) -> void:
	if view.moving():
		view.stop_moving()
	for figure: EntityView in [view, rider]:
		if figure != null and is_instance_valid(figure):
			figure.fader.fade_to(1.0, seconds)
	var held: Array[WeakRef] = [weakref(view)]
	if rider != null and is_instance_valid(rider):
		held.append(weakref(rider))
	var occ_ref: WeakRef = weakref(occ) if occ != null else null
	var gone: Callable = func() -> void:
		if bool(walker.get("routed", false)) or bool(departing.get("cancelled", false)):
			return
		var still_occ: RoomOccupants = occ_ref.get_ref() as RoomOccupants if occ_ref != null else null
		if still_occ != null and not departing.is_empty():
			still_occ.departing.erase(departing)
		for kept: WeakRef in held:
			var figure: EntityView = kept.get_ref() as EntityView
			if figure != null:
				figure.retire()
	if view.is_inside_tree():
		view.get_tree().create_timer(seconds).timeout.connect(gone)
	else:
		gone.call()

## MUME's death line names `name`, and a figure of that name was taken out of the room a moment before and not yet
## sent anywhere: MUME takes the dead out of Room.Chars before it says they died ("Room.Chars.Remove 3" at 11:13:28.828,
## "A rooster is dead! R.I.P." 3 ms later, in the live test of 2026-10-03), so that is the one that died, not a
## look-alike still in the room, which the death used to be pinned on (TODO FIX.28). It stays and lies dead as
## a corpse in the room does (DEAD_LINGER_SECONDS), and is returned; null where nobody of that name is leaving.
static func die_leaving(occ: RoomOccupants, name: String) -> EntityView:
	var named: String = RoomOccupants.match_name(name)
	if named.is_empty():
		return null
	for index: int in range(occ._unrouted.size() - 1, -1, -1):
		var walker: Dictionary = occ._unrouted[index]
		if walker["way"] != "out" or bool(walker.get("routed", false)) or not named in (walker["names"] as Array):
			continue
		var view: Variant = walker["view"]
		if not is_instance_valid(view) or (view as EntityView).is_queued_for_deletion():
			continue
		var figure: EntityView = view
		occ._unrouted.remove_at(index)
		walker["routed"] = true
		drop_departing(occ, figure)
		figure.stop_moving(false)
		figure.fader.fade_to(0.0, 0.0)
		# The words that had it leaving name it as match_name() has it, which is the name MUME's
		# corpse line will name it by.
		var leaving: Array = walker["names"]
		occ.note_corpse(figure, {"name": str(leaving[0]) if not leaving.is_empty() else ""})
		lie_fallen(occ, figure)
		occ.relayout(true)
		return figure
	return null

static func leave_together(occ: RoomOccupants, id: int, view: EntityView, direction: String, held: Dictionary,
		mob: Dictionary = {}) -> void:
	occ._held.erase(id)
	occ.views.erase(id)
	occ.forget(id)
	var other: EntityView = held["view"]
	if direction.is_empty():
		direction = str(held["direction"])
	if direction.is_empty():
		direction = RoomOccupantsHints.take_hint(occ, "out", held["mob"])
	var second_mob: Dictionary = mob if not mob.is_empty() else occ.mob_of(id)
	var names: Array[String] = [RoomOccupants.who(held["mob"]), RoomOccupants.who(second_mob)]
	var ids: Array[int] = [int(held.get("id", -1)), id]
	var player: bool = str(held["mob"].get("type", "")) == "player" or str(second_mob.get("type", "")) == "player"
	var mount: EntityView = view if view.saddle.mount == null else view.saddle.mount
	var rider: EntityView = other if mount == view else view
	if not is_instance_valid(mount) or not is_instance_valid(rider):
		occ.relayout(true)
		if is_instance_valid(view):
			go_out(occ, view, direction, bearing_exit(occ, view), names, null, ids, player)
		return
	occ.relayout(true)
	go_out(occ, mount, direction, bearing_exit(occ, mount), names, rider, ids, player)

static func leave_alone(room: Variant, staying: int) -> void:
	if not is_instance_valid(room):
		return
	var occ: RoomOccupants = room
	if not occ._held.has(staying):
		return
	var held: Dictionary = occ._held[staying]
	occ._held.erase(staying)
	var view: EntityView = held["view"]
	if not is_instance_valid(view):
		return
	if view.saddle.mount != null:
		view.saddle.set_mounted(null)
	elif occ.views.has(staying) and occ.views[staying].saddle.mount == view:
		occ.views[staying].saddle.set_mounted(null)
	occ.relayout(true)
	var direction: String = str(held["direction"])
	if direction.is_empty():
		direction = RoomOccupantsHints.take_hint(occ, "out", held["mob"])
	var ids: Array[int] = [int(held.get("id", -1))]
	var player: bool = str(held["mob"].get("type", "")) == "player"
	go_out(occ, view, direction, bearing_exit(occ, view), [RoomOccupants.who(held["mob"])], null, ids, player)

## Where a figure no longer in the rows walks out when nobody said which way: just inside the wall
## on the bearing it stands on from the anchor.
static func bearing_exit(occ: RoomOccupants, view: EntityView) -> Vector3:
	var bearing: Vector3 = view.position - occ.anchor
	bearing.y = 0.0
	return occ.anchor + (bearing.normalized() if bearing.length() > 0.01 else Vector3.FORWARD) * RoomOccupants.ENTRY_RADIUS * occ.room_scale

## Takes a figure out of the room: through the side `direction` names, or with no side said yet,
## after LATE_HINT_SECONDS towards `fallback`, unless the line saying which way comes first. A line
## coming while it waits or walks re-aims it (reroute()). `names` are what the line may call it: the
## figure, and for a mount carrying `rider` out, the rider too. Someone who has just tried to flee
## runs (FLEE_SECONDS).
static func go_out(occ: RoomOccupants, view: EntityView, direction: String, fallback: Vector3, names: Array[String],
		rider: EntityView = null, ids: Array[int] = [], player: bool = false) -> void:
	if view.saddle.mount != null and is_instance_valid(view.saddle.mount):
		rider = view
		view = view.saddle.mount
	var fled: bool = false
	for named: String in names:
		fled = fled or RoomOccupantsHints.fleeing(occ, named)
	if fled:
		for runner: EntityView in [view, RoomOccupants.mover(view), rider]:
			if runner != null and is_instance_valid(runner):
				runner.set_hurry(true)
	track_departing(occ, ids, view, names, player, rider)
	if occ.doors.has(direction):
		walk_off(occ, view, occ.way_point(direction), rider)
		return
	var walker: Dictionary = {"view": view, "rider": rider, "names": names, "way": "out",
		"fallback": fallback, "routed": false, "at": Time.get_ticks_msec()}
	occ._unrouted.append(walker)
	if not occ.is_inside_tree():
		set_off(occ, walker)
		return
	var held: WeakRef = weakref(occ)
	occ.get_tree().create_timer(RoomOccupants.LATE_HINT_SECONDS).timeout.connect(func() -> void:
		var still: RoomOccupants = held.get_ref() as RoomOccupants
		if still != null:
			set_off(still, walker))

static func set_off(occ: RoomOccupants, walker: Dictionary) -> void:
	if bool(walker["routed"]) or not is_instance_valid(walker["view"]):
		return
	var rider: Variant = walker.get("rider")
	var view: EntityView = walker["view"]
	var carried: EntityView = rider if is_instance_valid(rider) and rider is EntityView else null
	if view.saddle.mount != null and is_instance_valid(view.saddle.mount):
		carried = view
		view = view.saddle.mount
	var departing: Dictionary = find_departing(occ, view)
	fade_away(view, RoomOccupants.UNSEEN_FADE_SECONDS, carried, walker, departing, occ)

static func walk_off(occ: RoomOccupants, view: EntityView, exit_point: Vector3, rider: EntityView = null) -> void:
	if view.saddle.mount != null and is_instance_valid(view.saddle.mount):
		rider = view
		view = view.saddle.mount
	var departing: Dictionary = find_departing(occ, view)
	if view.is_down():
		fade_away(view, RoomOccupants.UNSEEN_FADE_SECONDS, rider, {}, departing, occ)
		return
	RoomOccupants.face(view, exit_point - view.position)
	var seconds: float = occ.entrance_seconds(view.position, exit_point) * (RoomOccupants.RUN_SHARE if view.hurry else 1.0)
	view.move_to(exit_point, seconds)
	for figure: EntityView in [view, rider]:
		if figure != null and is_instance_valid(figure):
			figure.fader.fade_to(0.0, 0.0)
			figure.fader.fade_to(1.0, minf(RoomOccupants.FADE_SECONDS, seconds), maxf(seconds - RoomOccupants.FADE_SECONDS, 0.0))
	var occ_ref: WeakRef = weakref(occ)
	var view_ref: WeakRef = weakref(view)
	var rider_ref: WeakRef = weakref(rider) if rider != null else null
	var gone: Callable = func() -> void:
		if bool(departing.get("cancelled", false)):
			return
		var still_occ: RoomOccupants = occ_ref.get_ref() as RoomOccupants
		if still_occ != null and not departing.is_empty():
			still_occ.departing.erase(departing)
		var v: EntityView = view_ref.get_ref() as EntityView
		if v != null:
			v.retire()
		var r: EntityView = rider_ref.get_ref() as EntityView if rider_ref != null else null
		if r != null:
			r.retire()
	if view.motion != null and view.motion.is_running():
		view.motion.finished.connect(gone)
	else:
		gone.call()
