class_name OpsSpaceFields
extends RefCounted

# A space's own fields -- its name, kind, how it is drawn, -- and turning it down, taking it back or resetting it, with
# sshow's text, moved out of GeometryOps (docs/current/architecture.md, "Split files"; docs/current/editor-and-map-
# edits.md, "The commands"). Which rooms a space holds is OpsMembership's, its Portals OpsPortals'. GeometryOps holds
# the state; everything here is a static function given the ops, keeping nothing between calls. Callers call them here
# directly: GeometryOps' forwarders went in FEAT.83 step 6 (R8).

## A space in a few lines: its name and id, how it is drawn, its rooms, its size and footprint, its way in and
## what it stands in; or why it is not laid out.
static func space_text(ops: GeometryOps, id: StringName) -> String:
	if id.is_empty():
		return "No" + GeometryOps.NO_SPACE.substr(2) + "."
	var record: Dictionary = ops.layout.space(id)
	if record.is_empty():
		return "%s  (%s)\nNot laid out: %s." % [ops.space_name(id), id, ops.unlaid_reason(id)]
	if ops.layout.is_group(id):
		var parent_frame: StringName = record.get("parent", MapLayout.WORLD)
		var bounds: Rect2 = ops.group_rect(SpaceNesting.members_of(ops.layout, id))
		return "%s  (%s)\nGroup · %d rooms, drawn as rooms of %s · %.2f × %.2f cells, its middle at %.2f, %.2f" % [record["name"], id,
			(record["members"] as Array).size(), "the world" if parent_frame == MapLayout.WORLD else "%s (%s)" % [ops.space_name(parent_frame), ops.drawn_word(parent_frame).to_lower()],
			bounds.size.x, bounds.size.y, bounds.get_center().x, bounds.get_center().y]
	# Where the steps not laid out yet put its footprint.
	var footprint: Dictionary = OpsPortals.footprint_now(ops, id)
	var at: Vector2 = footprint["at"]
	var size: Vector2 = footprint["size"]
	# How many rooms across its own frame is, east by north, and how many storeys.
	var span := Vector3i.ONE
	var box: Dictionary = record.get("box", {})
	if box.has("low") and box.has("high"):
		span = (box["high"] as Vector3i) - (box["low"] as Vector3i) + Vector3i.ONE
	var inside: int = 0
	for other: StringName in SpaceNesting.space_ids(ops.layout):
		if ops.layout.space(other).get("parent", &"") == id:
			inside += 1
	var miniature: bool = record["display"] == "miniature"
	var lines: PackedStringArray = ["%s  (%s)" % [record["name"], id]]
	lines.append("%s%s · %d rooms%s" % [ops.drawn_word(id), " at %.2f" % float(record["scale"]) if miniature else ", a %s" % str(record.get("icon", "")).replace("_", " "),
		(record["members"] as Array).size(), " · %d spaces inside" % inside if inside > 1 else " · 1 space inside" if inside == 1 else ""])
	# Its front Portal's middle where ssetx and ssety put it: the frame's own cells, as a room's X and Y after the panel's
	# arrow (FEAT.83: the file keeps it absolute, OpsPortals).
	var front: Dictionary = ops.layout.front_way(id)
	var door: String = str(front.get("room", ""))
	var from: Vector3i = ops.authored_now(door) if ops.catalogue.rooms.has(door) else Vector3i.ZERO
	lines.append("%d × %d rooms%s · footprint %.2f × %.2f cells, its middle at %.2f, %.2f, facing %d (%s)" % [span.x, span.y,
		", %d storeys" % span.z if span.z > 1 else "", size.x / Grid.SIZE, size.y / Grid.SIZE,
		from.x + at.x / Grid.SIZE, from.y + at.y / Grid.SIZE, roundi(float(footprint["facing"])), str(record.get("footprint_by", ""))])
	if door.is_empty():
		lines.append("Entered from nowhere: hidden")
	else:
		var way: String = str(front.get("dir", ""))
		var by: String = "by its way %s" % way if way in MapLayout.VERTICAL else "on its %s side" % way
		var ways: int = ops.layout.portals_of(id).size()
		lines.append("Entered from %s %s, into %s%s" % [ops.label_of([door]), by, ops.label_of([str(front.get("to", ""))]) if ops.catalogue.rooms.has(str(front.get("to", ""))) else "?",
			" (%d ways in)" % ways if ways > 1 else ""])
	var aliases: Array = record.get("entry", {}).get("aliases", []) if record.get("entry") is Dictionary else []
	if not aliases.is_empty():
		lines.append("Also called %s" % ", ".join(PackedStringArray(aliases)))
	var parent: StringName = record.get("parent", MapLayout.WORLD)
	lines.append("In %s" % ("the world" if parent == MapLayout.WORLD else "%s (%s)" % [ops.space_name(parent), ops.drawn_word(parent).to_lower()]))
	return "\n".join(lines)

## Changes one field of the entry of the space a step acts on (target_space()), as one step; null or "" hands
## the field back to the rules and the fit. Over a value a layer under the file says, the file says "auto"
## where the overlay takes that word (OverlaySchema.space_error()); where it does not, it is refused, since a
## field left out of the file is not saved (MapOverlay.difference()) and the layer's word would come back at
## the next load.
static func set_space_field(ops: GeometryOps, field: String, value: Variant, label: String, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	var id: StringName = ops.target_space(sel)
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ": sselect ID, or click one in Spaces.", [], sel)
	var before: Dictionary = ops.overlay.space_entry(str(id))
	var after: Dictionary = before.duplicate(true)
	if value == null or (value is String and (value as String).is_empty()):
		var under: Dictionary = ops.overlay.space_under(str(id))
		if under.has(field) and OverlaySchema.space_error({field: "auto"}).is_empty():
			after[field] = "auto"
		elif under.has(field):
			return GeometryOps.refused(&"invalid_value", "a layer under the file being edited says %s %s for %s, and a file cannot yet say auto over it (a field left out is not saved); give another value, or sreset for that layer's." % [
				field, str(under[field]), ops.space_name(id)], [id], sel)
		else:
			after.erase(field)
	else:
		after[field] = value
	if field == "display":
		# As a layer says it (overlay schema 4, SpaceSchema): an "instance" for a portal and for a legend's home, whose front
		# Portal then looks "door"; any other display takes that door away.
		var key: String = OpsPortals.front_key(after)
		var front: Dictionary = SpaceSchema.portal_said(after, key)
		var said: String = str(after.get("display", ""))
		if after.has("display") and said != OverlaySchema.AUTO:
			after["display"] = SpaceSchema.written_display(said)
		if said == LayoutPlacement.LEGEND_HOME:
			front["look"] = SpaceSchema.LOOK_DOOR
		elif str(front.get("look", "")) == SpaceSchema.LOOK_DOOR:
			front.erase("look")
		SpaceSchema.put_portal(after, key, front)
	return ops.written(label, {}, {id: [before, after]}, sel)

## salias add|remove NAME (FEAT.83, docs/tasks/archive/space-model/DESIGN.md 4.3): a nickname players use for a space ("vellum" for
## the troll place west of the Slag Pit, where the vellum scroll loads), kept in the hand's layer as its `aliases`; every
## space lookup -- sselect, mframe, the map's search -- finds the space by it as by its name (SpaceNames). The list is the
## edited file's, over whatever a layer under it says.
static func set_alias(ops: GeometryOps, id: StringName, alias: String, add: bool, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ": sselect ID, or click one in Spaces.", [], sel)
	if ops.layout.space(id).is_empty() and not ops.known_space(id):
		return GeometryOps.refused(&"no_such_space", "no space %s is laid out or named in the overlay." % id, [id], sel)
	var word: String = alias.strip_edges()
	var before: Dictionary = ops.overlay.space_entry(str(id))
	var after: Dictionary = before.duplicate(true)
	var aliases: Array = (after.get("aliases", []) as Array).duplicate() if after.get("aliases") is Array else []
	var at: int = -1
	for index: int in range(aliases.size()):
		if str(aliases[index]).to_lower() == word.to_lower():
			at = index
	if add:
		if at >= 0:
			return GeometryOps.said("Nothing to change: %s is called %s already." % [ops.space_name(id), word], sel)
		aliases.append(word)
	else:
		if at < 0:
			return GeometryOps.refused(&"invalid_value", "%s is not called %s in the file being edited." % [ops.space_name(id), word], [id], sel)
		aliases.remove_at(at)
	if aliases.is_empty():
		after.erase("aliases")
	else:
		after["aliases"] = aliases
	var label: String = ("Call %s also %s" if add else "No longer call %s %s") % [ops.space_name(id), word]
	return ops.written(label, {}, {id: [before, after]}, sel)

## sreject: turns a rule's space, or one a layer under the file names, down, or dissolves a hand's own, its
## rooms handed back to the space round it (hand_back()). One turned down stays selected, so that srestore
## takes it straight back; one dissolved is no longer selected.
static func reject_space(ops: GeometryOps, id: StringName, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ".", [], sel)
	if ops.layout.space(id).is_empty():
		return GeometryOps.refused(&"no_such_space", "%s is not laid out: %s." % [ops.space_name(id), ops.unlaid_reason(id)], [id], sel)
	var label: String = ("Turn %s down" if ops.layout.derived.has(id) else "Dissolve %s") % ops.space_name(id)
	var spaces_changed: Dictionary[StringName, Array] = {id: [ops.overlay.space_entry(str(id)), OpsMembership.dissolved(ops, id)]}
	var rooms_changed: Dictionary[String, Array] = {}
	OpsMembership.hand_back(ops, id, SpaceNesting.members_of(ops.layout, id), true, spaces_changed, rooms_changed)
	var result: GeometryOps.OpResult = ops.written(label, rooms_changed, spaces_changed, sel)
	if not GeometryOps.diff_empty(result.diff) and (spaces_changed[id][1] as Dictionary).is_empty():
		result.selection.space = &""
	return result

## srestore: takes a space turned down back. Where the file being edited turned it down its line goes; where a
## layer under the file did -- the spaces that ship turn seven down -- the file says `accepted` over it, since a
## field taken out is not saved and the layer's rejection would come back at the next load.
static func restore_space(ops: GeometryOps, id: StringName, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + "; sselect ID selects one turned down as well.", [], sel)
	var before: Dictionary = ops.overlay.space_entry(str(id))
	if not ops.turned_down(id):
		return GeometryOps.refused(&"invalid_value", "%s is not turned down." % ops.space_name(id), [id], sel)
	var after: Dictionary = before.duplicate(true)
	if SpaceIds.is_rejected(ops.overlay.space_under(str(id))):
		after["state"] = SpaceSchema.ACCEPTED
	else:
		after.erase("state")
	return ops.written("Take %s back" % ops.space_name(id), {}, {id: [before, after]}, sel)

static func reset_space(ops: GeometryOps, id: StringName, sel: GeometryOps.Selection) -> GeometryOps.OpResult:
	if id.is_empty():
		return GeometryOps.refused(&"nothing_selected", GeometryOps.NO_SPACE + ".", [], sel)
	return ops.written("Reset %s" % ops.space_name(id), {}, {id: [ops.overlay.space_entry(str(id)), ops.overlay.space_under(str(id))]}, sel)
