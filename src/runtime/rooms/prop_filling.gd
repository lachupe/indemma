class_name PropFilling
extends StandingSet

const FLOOR_KINDS: Array[String] = ["table", "bench"]
const SPREADS: Array[Array] = [[-6.0, -2.6, 2.6, 6.0], [-5.4, 0.0, 5.4], [-4.3, 4.3]]

var bare: int = 0

static func said(where: String, thing: String, told: Dictionary) -> bool:
	return TypedRead.flag(told, "plural") and FLOOR_KINDS.has(thing) and WordLists.rx("prop_arrangement.KIND_FILL").search(where) != null

static func layouts(along: Vector3) -> Array[Array]:
	var across := Vector3(along.z, 0.0, along.x)
	var yaw: float = PI / 2.0 if along.z != 0.0 else 0.0
	var found: Array[Array] = []
	for lines: Array in SPREADS:
		for steps: Array in SPREADS:
			var slots: Array[Dictionary] = []
			for step: float in steps:
				for line: float in lines:
					slots.append({"position": along * step + across * line, "yaw": yaw, "side": -1})
			found.append(slots)
	return found

static func evenest(among: Array[Array], wanted: int, exact: bool, stands: Callable) -> Array[Dictionary]:
	var best: Array[Dictionary] = []
	var score: int = 0
	for layout: Array in among:
		var standing: Array[Dictionary] = []
		standing.assign(stands.call(layout))
		var worth: int = mini(standing.size(), wanted) * 2 + int(standing.size() == layout.size() and standing.size() <= wanted)
		if worth > score:
			score = worth
			best = standing
	return nearest(best, wanted, exact)

static func nearest(standing: Array[Dictionary], wanted: int, exact: bool) -> Array[Dictionary]:
	var left: Array[Dictionary] = standing.duplicate()
	left.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return reach_of(one) < reach_of(other) - 0.01)
	while left.size() > wanted:
		var furthest: float = reach_of(left[-1])
		var ring: int = left.filter(func(slot: Dictionary) -> bool: return reach_of(slot) > furthest - 0.01).size()
		if not exact and left.size() <= PropArrangement.MOST and (left.size() - wanted) * 2 <= ring:
			break
		left.resize(left.size() - (1 if exact else ring))
	return left

static func reach_of(slot: Dictionary) -> float:
	var at: Vector3 = slot["position"]
	return at.length()

func lay_out(most: int) -> bool:
	var began: int = Time.get_ticks_usec()
	if room.sky == BakedRooms.OPEN and not room.terrain in ["CITY", "INDOORS"]:
		return false
	var stretch: Vector2 = catalogue.layout.dims_of(room.id)
	var stated: int = TypedRead.int_of(plan, "stated")
	var wanted: int = stated
	if stated < 2:
		wanted = maxi(TypedRead.int_of(plan, "count"), roundi(most * maxf(stretch.x, 1.0) * maxf(stretch.y, 1.0)))
	var open: Array[bool] = []
	for side: int in range(4):
		open.append((side < room.open_sides.size() and room.open_sides[side]) or TypedRead.flag(BakedEdges.closure_on(catalogue, room.id, side), "opening"))
	radius = TypedRead.num(spec, "footprint", 0.5)
	appearance = PropLooks.culture_appearance(spec, PropNames.appearance_of(name), room.things_culture)
	var foot: float = radius / maxf(1.0, minf(stretch.x, stretch.y))
	seats = evenest(layouts(PropArrangement.axis(open)), mini(wanted, PropArrangement.MOST), stated > 1, func(layout: Array) -> Array[Dictionary]:
		return MapProps.standing_at(room, layout, spec, foot, taken, stretch, true))
	if seats.size() < 2:
		return false
	plan["kind"] = "fill"
	plan["usec"] = Time.get_ticks_usec() - began
	return true

func _stand(slot: Dictionary) -> void:
	var holder: Node3D = PropSlots.tried(group, spec, appearance, slot, item, room)
	if holder == null:
		push_warning("PropFilling: a %s of room %s finds no floor at %s; its place in the row stays empty" % [name, room.id, slot["position"]])
		return
	bare += int((holder.get_meta("pieces", []) as Array).is_empty())
	MapProps.seat(holder, room)
	_keep(holder, slot, spec)

func _finish() -> void:
	if bare > 0:
		push_warning("PropFilling: the %s of room %s has no model; %d places stay empty" % [name, room.id, bare])
	group.set_meta("arranged_" + kind, plan)
