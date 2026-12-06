class_name OpsClashes
extends RefCounted

# Clashes (CONTEXT.md, "Clash"; FEAT.78): two rooms a rough move left standing in the same place -- the rectangles of
# two rooms of one frame, one storey and one storey band sharing some area, one of them placed or sized by hand. While
# an Edit pack is open the editor's moves are rough (GeometryOps.rough): mset, the steps, msize, a drag and mput may
# stand a room on another, never on a space's footprint or a side way's model. Each clash is shown (the editor's red
# grid and its Squeeze button), listed (mclashes) and resolved before the pack closes (tools/geo.gd clashes);
# msqueeze runs mpack on the rooms of one. The macros, mrelax and the layout's rules never make one
# (OpsRooms.place_rects() is never rough; the layout applies a hand's place as it says). Everything here is a static
# function given the ops, keeping nothing between calls, reading the steps not laid out yet as the other families do.
# A bridge's deck over the room under it is no clash (by_design()).

## Every clash once the steps not laid out yet are, in the order of their rooms' map ids: {"rooms": [the room whose
## rectangle msqueeze keeps, the other], "frame", "storey", "at": the middle of the area they share, in cells of the
## frame}. Only rooms a hand placed, sized or moved since the layout are looked from (hand_placed()), so the map's
## own rooms MMapper drew in one cell are none.
static func find(ops: GeometryOps) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if ops.catalogue == null or ops.layout == null:
		return found
	var seen: Dictionary[String, bool] = {}
	var ids: Array = ops.catalogue.rooms.keys()
	ids.sort()
	for key: Variant in ids:
		var room: String = str(key)
		if not hand_placed(ops, room):
			continue
		var frame: StringName = ops.layout.space_of(room)
		var rect: Rect2 = ops.rect_now(room)
		var storey: int = ops.cell_now(room).z
		for other: String in OpsOccupancy.rooms_over(ops, frame, rect, storey, ops.layout.ground.raise_of(room)):
			if other == room or ops.layout.space_of(other) != frame or by_design(ops, room, other):
				continue
			var pair: String = "%s %s" % ([room, other] if room < other else [other, room])
			if seen.has(pair):
				continue
			seen[pair] = true
			var shared: Rect2 = rect.intersection(ops.rect_now(other))
			found.append({"rooms": ordered(ops, room, other), "frame": frame, "storey": storey,
				"at": Vector3(shared.get_center().x, shared.get_center().y, storey)})
	return found

## Whether two rooms stand in one place by design: a bridge's or a deck's room over the room under it (a river, a
## ledge, a ravine: the user's "below the bridge ... It must be below"; MapLayout.is_bridge(), is_deck()), and a river
## under what stands in its cell over it, a ferry afloat included (LayoutLand.under_bridge(), FIX.113), which a hand
## places there on purpose (FIX.63, MAPEDIT.49); and a deck over the water its own way down leads to (deck_over()).
static func by_design(ops: GeometryOps, a: String, b: String) -> bool:
	return ops.layout.is_bridge(a) or ops.layout.is_bridge(b) or ops.layout.is_deck(a) or ops.layout.is_deck(b) \
		or LayoutLand.under_bridge(ops.layout, a) == b or LayoutLand.under_bridge(ops.layout, b) == a \
		or deck_over(ops.layout, a, b) or deck_over(ops.layout, b, a)

## Whether `deck`, a dry room, stands over `water`, a room of water whose place it shares, by its own way down to it: a pier
## over the shallows it steps down into (MAPEDIT.568, the user, 2026-11-12: "The pier is above 110704", Narrow Pier 110713 over
## Shallow Shoreline 110704; the found run accepts it, LayoutLand.across()). The exit says it is above (FIX.501).
static func deck_over(layout: MapLayout, deck: String, water: String) -> bool:
	return not layout.water(deck) and layout.water(water) and water in ExitRule.of_room(layout.rooms, deck, "down")

## Whether a hand placed or sized a room -- its `position`, its `local`, a `size` in the frame it stands in -- or a step
## not laid out yet wrote it: the rooms a clash is looked for from.
static func hand_placed(ops: GeometryOps, room: String) -> bool:
	if ops.pending_room(room) or not ops.layout.hand_local(room).is_empty():
		return true
	var hand: Dictionary = ops.layout.hand_position(room)
	if not hand.is_empty() and not bool(hand["keep"]):
		return true
	return not RoomPositions.hand_size_line(ops.layout, room, ops.layout.space_of(room)).is_empty()

## The two rooms of a clash, the one whose rectangle msqueeze keeps first: the one no hand placed, else the larger,
## else the lower id.
static func ordered(ops: GeometryOps, a: String, b: String) -> Array[String]:
	var hand_a: bool = hand_placed(ops, a)
	var hand_b: bool = hand_placed(ops, b)
	if hand_a != hand_b:
		return [b, a] if hand_a else [a, b]
	var area_a: float = ops.rect_now(a).get_area()
	var area_b: float = ops.rect_now(b).get_area()
	if not is_equal_approx(area_a, area_b):
		return [a, b] if area_a > area_b else [b, a]
	return [a, b] if a < b else [b, a]

## One line for a clash: "A (id) and B (id) at x, y, z in FRAME".
static func clash_line(ops: GeometryOps, clash: Dictionary) -> String:
	var at: Array = GeometryOps.cell_array(clash["at"])
	var frame: StringName = clash["frame"]
	return "%s and %s at %s, %s, %s in %s" % [ops.label_of([str(clash["rooms"][0])]), ops.label_of([str(clash["rooms"][1])]), at[0], at[1], at[2],
		"the world" if frame == MapLayout.WORLD else ops.space_name(frame)]

## mclashes: every clash numbered, as msqueeze N takes them, or that there is none.
static func report(ops: GeometryOps) -> String:
	var clashes: Array[Dictionary] = find(ops)
	if clashes.is_empty():
		return "No clashes: no two rooms stand in the same place."
	var lines: PackedStringArray = ["%d clash%s, each to resolve before the pack closes (msqueeze N, or move a room off):" % [clashes.size(), "" if clashes.size() == 1 else "es"]]
	for index: int in range(clashes.size()):
		lines.append("%d. %s" % [index + 1, clash_line(ops, clashes[index])])
	return "\n".join(lines)

## The rooms msqueeze lays out for a clash: its two and every room clashing with one of them in turn, the room whose
## rectangle they share first, the rest from west to east (then south to north) as they stand.
static func group_of(ops: GeometryOps, clashes: Array[Dictionary], clash: Dictionary) -> Array[String]:
	var first: String = clash["rooms"][0]
	var rest: Array[String] = [clash["rooms"][1]]
	var grew: bool = true
	while grew:
		grew = false
		for other: Dictionary in clashes:
			var pair: Array = other["rooms"]
			for index: int in range(2):
				var mine: String = str(pair[index])
				var theirs: String = str(pair[1 - index])
				if (mine == first or mine in rest) and theirs != first and not theirs in rest:
					rest.append(theirs)
					grew = true
	rest.sort_custom(func(a: String, b: String) -> bool:
		var at_a: Vector3 = ops.centre_now(a)
		var at_b: Vector3 = ops.centre_now(b)
		return at_a.x < at_b.x or (is_equal_approx(at_a.x, at_b.x) and (at_a.y < at_b.y or (is_equal_approx(at_a.y, at_b.y) and a < b))))
	var group: Array[String] = [first]
	group.append_array(rest)
	return group

## msqueeze [N]: mpack on the rooms of clash N as mclashes numbers them, or, with no N, of the first clash a room
## selected or looked at is in, else the first. Refused where there is none, or as mpack refuses.
static func squeeze(ops: GeometryOps, number: int, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var clashes: Array[Dictionary] = find(ops)
	if clashes.is_empty():
		return GeometryOps.said("No clashes to squeeze.", sel)
	if number > clashes.size():
		return GeometryOps.refused(&"invalid_value", "there %s %d clash%s (mclashes lists them)." % ["is" if clashes.size() == 1 else "are", clashes.size(),
			"" if clashes.size() == 1 else "es"], [], sel)
	var chosen: Dictionary = clashes[0]
	if number > 0:
		chosen = clashes[number - 1]
	else:
		var near: Array[String] = sel.rooms.duplicate()
		if not sel.looked_at.is_empty():
			near.append(sel.looked_at)
		for clash: Dictionary in clashes:
			if str(clash["rooms"][0]) in near or str(clash["rooms"][1]) in near:
				chosen = clash
				break
	return OpsMacros.pack_macro(ops, group_of(ops, clashes, chosen), sel)
