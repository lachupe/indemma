class_name OpsGroups
extends RefCounted

# A miniature made a group (sdraw group: its rooms' lines rewritten in the frame it is drawn in, its footprint nested)
# and a group scaled (sscale), moved out of GeometryOps (docs/current/architecture.md, "Split files";
# docs/current/editor-and-map-edits.md, "The commands", docs/current/map-layout.md, "Groups, macros and the relax
# solver"). GeometryOps holds the state; everything here is a static function given the ops, keeping nothing between
# calls. Callers call them here directly: GeometryOps' forwarders went in FEAT.83 step 6 (R8).

## Makes a miniature a group, as one step (`sdraw group`): writes what MapLayout.realise() drew of it as ordinary
## lines of the frame it is drawn in -- the world's, or an instance's -- and takes its frame away. For each of its
## rooms: `position.at` its centre there and its storey, `was` the cell MMapper gives it where that frame is the
## world's (an instance's own layout is not known until it is laid out again, and `was` is left out); its size
## there, and its `scale` where that is not the square root of its area up to 1; its lift off the storey as
## its `elevation` for a loft or a cellar, standing over the same rectangle (MapLayout.group_lifts()), and none
## otherwise, since its floors were level. The lines it had in the miniature's frame go. A room standing where
## MMapper has it at one cell's size is kept there ({"keep": true}), out of the rules' way, as it was in the
## miniature. The space's entry says `display: "group"` and loses its footprint, scale and ground. Each space
## entered from one of its rooms -- a house inside a village -- stood in the miniature's units, which become the
## frame's: its footprint is written where it was drawn, in the frame's units (nested_footprint()). Refused for a
## space that is not a miniature entered across a side of its anchor, one nested in another miniature (group that
## one first), and one drawn turned, whose rooms would not stand as rectangles where they were drawn.
static func group_space(ops: GeometryOps, id: StringName, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ": sselect ID, or click one in Spaces.", [], sel)
	if ops.layout.is_group(id):
		return GeometryOps.said("Nothing to change: %s is a group already." % ops.space_name(id), sel)
	var not_laid: GeometryOps.OpResult = ops.unlaid(id, sel)
	if not_laid != null:
		return not_laid
	var record: Dictionary = ops.layout.space(id)
	if not ops.layout.miniature_space(id):
		var why: String = "it is drawn as %s, whose rooms have a frame of their own" % ops.drawn_word(id).to_lower()
		if str(record.get("display", "")) == "miniature":
			why = "it is entered by its way %s and drawn apart, over or under the room it is entered from, not as rooms of the frame round it" % str(ops.layout.front_way(id).get("dir", ""))
		return GeometryOps.refused(&"invalid_value", "only a miniature's rooms stand in the frame round it, and %s is not one: %s." % [ops.space_name(id), why], [id], sel)
	var parent: StringName = record["parent"]
	if ops.layout.miniature_space(parent):
		return GeometryOps.refused(&"not_in_frame", "%s is nested in the miniature %s: sdraw group that one first, and its rooms and this one's stand in the frame round both." % [
			ops.space_name(id), ops.space_name(parent)], [id, parent], sel)
	var frame: StringName = ops.layout.drawn_frame(id)
	var into: Transform3D = RectIndex.frame_in(ops.layout, id, frame)
	if absf(into.basis.x.z) > 0.0001 or absf(into.basis.z.x) > 0.0001 or into.basis.x.x < 0.0 or into.basis.z.z < 0.0:
		return GeometryOps.refused(&"invalid_value", "%s is drawn turned (facing %d), and a room is never turned: its rooms would not stand where they are drawn. Turn it to face its door (sface) first, or keep it a miniature." % [
			ops.space_name(id), roundi(LayoutPlacement.fit_facing(record))], [id], sel)
	var frame_word: String = "" if frame == MapLayout.WORLD else str(frame)
	var evidence: String = "sdraw group %s" % id
	var rooms_changed: Dictionary = {}
	var written_rooms: int = 0
	for room: String in record["members"]:
		if not ops.layout.realised(room):
			continue
		var before: Dictionary = ops.overlay.room_entry(room)
		var after: Dictionary = before.duplicate(true)
		var centre: Vector2 = ops.layout.centre_of(room)
		var storey: int = ops.layout.storey_of(room)
		var dims: Vector2 = ops.layout.dims_of(room)
		var base: Vector3i = ops.layout.mmapper_cell(room)
		var at := Vector3(snappedf(centre.x, 0.001), snappedf(centre.y, 0.001), storey)
		var position: Dictionary = {}
		if frame == MapLayout.WORLD and at.is_equal_approx(Vector3(base)):
			position = {"keep": true}
		else:
			position = {"at": GeometryOps.cell_array(at)}
			if frame == MapLayout.WORLD:
				position["was"] = [base.x, base.y, base.z]
		position["origin"] = "macro"
		position["evidence"] = evidence
		SpaceSchema.put_place(after, frame_word, position)
		if dims.is_equal_approx(Vector2.ONE):
			SpaceSchema.put_size(after, frame_word, {})
		else:
			SpaceSchema.put_size(after, frame_word, {"cells": [OverlayIO.whole_or_float(snappedf(dims.x, 0.001)), OverlayIO.whole_or_float(snappedf(dims.y, 0.001))],
				"origin": "macro", "evidence": evidence})
		var scale: float = ops.layout.scale_of(room)
		if absf(scale - minf(1.0, sqrt(dims.x * dims.y))) > 0.001:
			after["scale"] = OverlayIO.whole_or_float(snappedf(scale, 0.001))
		else:
			after.erase("scale")
		var lift: float = ops.layout.ground.band_lift(room)
		if absf(lift) > 0.005:
			after["elevation"] = snappedf(clampf(lift, -9.2, 9.2), 0.01)
		else:
			after.erase("elevation")
		rooms_changed[room] = [before, ops.tidy(room, after)]
		written_rooms += 1
	var spaces_changed: Dictionary = {}
	var space_before: Dictionary = ops.overlay.space_entry(str(id))
	var space_after: Dictionary = space_before.duplicate(true)
	space_after["display"] = "group"
	# Its parent stored, the frame it stands in (FEAT.105: a group takes it from the record, not from a room).
	space_after["parent"] = str(ops.layout.space(id).get("parent", MapLayout.WORLD))
	for field: String in ["scale", "ground"]:
		space_after.erase(field)
	# A group stands nowhere of its own: its front Portal keeps no fit.
	var fitted: Dictionary = SpaceSchema.portal_said(space_after, OpsPortals.front_key(space_after))
	for field: String in ["at", SpaceSchema.OFFSET, "size", "facing", "own"]:
		fitted.erase(field)
	SpaceSchema.put_portal(space_after, OpsPortals.front_key(space_after), fitted)
	spaces_changed[id] = [space_before, space_after]
	var loose: Array[String] = []
	var nested: int = 0
	for other: StringName in SpaceNesting.space_ids(ops.layout):
		if ops.layout.space(other).get("parent", &"") != id:
			continue
		var change: Dictionary = nested_footprint(ops, other, into)
		if change.has("entry"):
			spaces_changed[other] = [ops.overlay.space_entry(str(other)), change["entry"]]
			nested += 1
		if change.has("why"):
			loose.append("%s %s" % [ops.space_name(other), change["why"]])
	if not loose.is_empty():
		ops.warning = "Inside it: %s." % "; ".join(PackedStringArray(loose))
	return ops.written("Draw %s as a group: its %d rooms written as rooms of %s where they are drawn%s" % [ops.space_name(id), written_rooms,
		"the world" if frame == MapLayout.WORLD else ops.space_name(frame), ", %d space%s inside it written in its units" % [nested, "" if nested == 1 else "s"] if nested > 0 else ""],
		rooms_changed, spaces_changed, sel)

## The entry of a space nested in a miniature being made a group (group_space()), `into` the miniature's units into
## the frame it is drawn in: {"entry"} with its footprint where it was drawn, absolute in that frame (its front Portal's
## rectangle there -- its middle carried through `into`, its size by the miniature's scale along each axis, its
## facing as it stood (the miniature was not turned) -- its display as it was drawn, and a scale only where the
## size alone would not give the one drawn: the layout gives a footprint a hand sized the largest scale it holds
## its rooms at, stretched along its longer side (MapLayout.place()), so an entry that states no scale keeps the
## miniature's stretch too, where a stated scale would lose it. {"why"} beside it where the scale drawn cannot be
## written exactly, or instead of it where the space is not moved at all (hidden, or entered up or down).
static func nested_footprint(ops: GeometryOps, id: StringName, into: Transform3D) -> Dictionary:
	var record: Dictionary = ops.layout.space(id)
	var front: Dictionary = ops.layout.front_way(id)
	if str(front.get("room", "")).is_empty():
		return {"why": "(hidden: it has no footprint)"}
	if str(front.get("dir", "")) in MapLayout.VERTICAL:
		return {"why": "(entered by its way %s, drawn over or under the room it is entered from)" % str(front["dir"])}
	# The front Portal's rectangle (LayoutPlacement.put_fit()), in the units of the frame it stands in.
	var fit: Dictionary = record["front_fit"]
	var centre: Vector2 = (fit["at"] as Vector2) * Grid.SIZE
	var middle: Vector3 = into * Vector3(centre.x, 0.0, -centre.y)
	var across := Vector2(into.basis.x.length(), into.basis.z.length())
	var size_now: Vector2 = LayoutPlacement.fit_units(record, Vector2.ZERO) * across
	var facing: float = fposmod(LayoutPlacement.fit_facing(record), 360.0)
	var before: Dictionary = ops.overlay.space_entry(str(id))
	var after: Dictionary = before.duplicate(true)
	var stated: Dictionary = SpaceSchema.portal_said(after, OpsPortals.front_key(after))
	stated.erase("own")
	stated.erase(SpaceSchema.OFFSET)
	# Its front Portal's middle, absolute in the frame it is drawn in now (FEAT.83, OpsPortals), its size in cells.
	stated["at"] = [snappedf(middle.x / Grid.SIZE, 0.0001), snappedf(-middle.z / Grid.SIZE, 0.0001)]
	stated["size"] = [snappedf(snappedf(size_now.x, 0.01) / SpaceSchema.UNITS, 0.0001), snappedf(snappedf(size_now.y, 0.01) / SpaceSchema.UNITS, 0.0001)]
	stated["facing"] = OverlayIO.whole_or_float(snappedf(facing, 0.01))
	SpaceSchema.put_portal(after, OpsPortals.front_key(after), stated)
	if not after.has("display") or str(after["display"]) == OverlaySchema.AUTO:
		after["display"] = SpaceSchema.written_display(str(record["display"]))
	# The scale drawn, in the frame's units, and what the layout makes of the new footprint.
	var drawn: Basis = RectIndex.frame_in(ops.layout, id, ops.layout.drawn_frame(id)).basis
	var wanted := Vector3(drawn.x.length(), drawn.y.length(), drawn.z.length())
	var result: Dictionary = {}
	if before.has("scale") and str(before["scale"]) != OverlaySchema.AUTO:
		# A scale a hand gave has no stretch, and keeps none: the miniature's is lost where it had one.
		after["scale"] = snappedf(clampf(wanted.y, 0.01, 1.0), 0.0001)
		if absf(wanted.x - wanted.z) > 0.001:
			result["why"] = "(drawn at the scale a hand gave it, it loses the miniature's stretch: its rooms stand %.3f by %.3f where they stood %.3f by %.3f)" % [
				wanted.y, wanted.y, wanted.x, wanted.z]
	else:
		var made: Vector3 = fitted_basis(ops, record, Vector2(stated["size"][0], stated["size"][1]), facing)
		if made.distance_to(wanted) > 0.001:
			if absf(wanted.x - wanted.z) <= 0.001 and absf(wanted.x - wanted.y) <= 0.001:
				after["scale"] = snappedf(clampf(wanted.y, 0.01, 1.0), 0.0001)
			elif Vector2(made.x, made.z).distance_to(Vector2(wanted.x, wanted.z)) <= 0.001:
				result["why"] = "(its rooms stand where they did, their contents drawn at %.3f where they were at %.3f)" % [made.y, wanted.y]
			else:
				result["why"] = "(its footprint does not hold it as it was drawn: %.3f by %.3f where it was %.3f by %.3f)" % [made.x, made.z, wanted.x, wanted.z]
	result["entry"] = after
	return result

## The scale along east, up and north a footprint of `size` room units facing `facing` holds a space's rooms at
## where no hand gives the scale, as MapLayout.place() works it out: the largest that holds them, stretched along
## the longer side up to `max_stretch` (RuleSettings).
static func fitted_basis(ops: GeometryOps, record: Dictionary, size: Vector2, facing: float) -> Vector3:
	var miniature: bool = str(record.get("display", "")) == "miniature"
	var box: Dictionary = record["box"]
	var span: Vector3i = (box["high"] as Vector3i) - (box["low"] as Vector3i) + Vector3i.ONE
	var rotation: float = facing - MapLayout.BEARINGS[int(record["door"])]
	var quarter: bool = posmod(roundi(rotation / 90.0), 2) == 1
	var east_span: float = float(span.y if quarter else span.x)
	var north_span: float = float(span.x if quarter else span.y)
	var east: float = minf(size.x / Grid.SIZE / east_span, 1.0)
	var north: float = minf(size.y / Grid.SIZE / north_span, 1.0)
	var scale: float = minf(east, north)
	if not miniature:
		return Vector3.ONE * scale
	var stretch := Vector2(clampf((north if quarter else east) / scale, 1.0, ops.catalogue.rule_settings.max_stretch),
		clampf((east if quarter else north) / scale, 1.0, ops.catalogue.rule_settings.max_stretch))
	return Vector3(scale * stretch.x, scale, scale * stretch.y)

## Scales a group's rooms about its middle by `factor`, as one step (sscale on a group): each room's centre moves
## away from or toward the middle of the rectangle round them all, its size and any `scale` a hand gave its
## contents grow or shrink by as much. Refused where a room would be smaller than a quarter of a cell or larger
## than six, or would stand where a room not of the group does (place_rects()).
static func scale_group(ops: GeometryOps, id: StringName, factor: float, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var rooms: Array[String] = SpaceNesting.members_of(ops.layout, id)
	if rooms.is_empty():
		return GeometryOps.refused(&"nothing_selected", "%s has no rooms." % ops.space_name(id), [id], sel)
	var middle: Vector2 = ops.group_rect(rooms).get_center()
	var wanted: Dictionary = {}
	for room: String in rooms:
		var now: Rect2 = ops.rect_now(room)
		var centre: Vector2 = middle + (now.get_center() - middle) * factor
		var size: Vector2 = now.size * factor
		wanted[room] = [Rect2(centre - size * 0.5, size), ops.cell_now(room).z]
	var scales: Dictionary = {}
	for room: String in rooms:
		var stated: Variant = ops.overlay.room_entry(room).get("scale")
		if stated != null and OverlaySchema.finite_number(stated):
			scales[room] = clampf(float(stated) * factor, 0.01, 1.0)
	return OpsRooms.place_rects(ops, wanted, "Draw %s at %s about its middle" % [ops.space_name(id), str(OverlayIO.whole_or_float(factor))], sel, "", scales)
