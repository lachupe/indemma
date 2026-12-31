class_name PlaceFronts
extends RefCounted
## What stands at the way into a place that has no model of its own (FEAT.144 T14; the user, 2026-11-08, D5 answer 6: "Places with no
## model (At the Base of a Large Tree): the look from the place's words (a hollow in the tree, a hedge gap ...); only the track when
## the words give nothing. No bare door frame.").
## The bake lays no frame at a way into a space; the front is the bake's: the edge's `portal.front` (the bake's door look, from the words of the front room and of the place's first room),
## drawn from the shapes PortalIcon already has:
##   hollow    the forest's roots mouth, a dark opening low under an old tree (variant "roots");
##   gap       the forest's thicket gap (variant "thicket");
##   tower, gate, cave, hut, house, door   a building word on open ground (a built place has its own walls, and shows none beside them);
##   ""        no object, the way's own track.
## A place a hand gave an icon or a model, or whose icon the rules chose from its kind (a path, a tower), is left as it is.

## The footprint a front is drawn on, in cells across and deep: a small spot at the way in, not the place's own.
const SPOT: float = 0.5

## Whether the way into `space` is drawn by a front of this kind at all: a space drawn as a miniature, with no model and no hand icon,
## whose icon the rules did not take from its kind (a path).
static func wants(record: Dictionary) -> bool:
	return str(record.get("display", "")) == "miniature" and str(record.get("icon_by", "")) != "hand" \
		and str(record.get("kind", "")) != "path" and not record.has("model") and str(record.get("icon_by", "")) != "rule"

## The look of the way into the space across side `side` of room `id`: the bake's `front` on the edge's portal (the bake's door look), "" where
## the way has no such front (not the main way of a space that wants one, or the words gave nothing).
static func look_at(catalogue: MapCatalogue, edge: EdgeWay, id: String, side: int) -> String:
	if edge == null or space_across(catalogue, id, side).is_empty():
		return ""
	return str(edge.portal.get("front", ""))

static func space_across(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	if catalogue == null or catalogue.layout == null:
		return {}
	var direction: String = BakedRooms.SIDES[side]
	var far: String = KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue))
	if far.is_empty() or not catalogue.room_table.has(far):
		return {}
	var space: StringName = catalogue.layout.space_of(far)
	if str(space).is_empty() or space == MapLayout.WORLD or space == catalogue.layout.space_of(id):
		return {}
	var record: Dictionary = catalogue.layout.space(space)
	var front: Dictionary = catalogue.layout.front_way(space)
	if not wants(record) or str(front.get("room", "")) != id or str(front.get("dir", "")) != direction:
		return {}
	return record

## The record PortalIcon draws the front `look` from, over the space's own: the forest's roots mouth for a hollow, its thicket gap for a gap,
## else the icon the building word names, its own shape (EntranceModels.BUILT: no model of a catalogue). What the way in SHOWS, a copy for
## PortalIcon (`icon_by` "words": the bake's front look chose the shape): a look of the portal (facts row wayin.look), never written back
## to the space, whose own icon stays SpaceKind's.
static func icon_record(space: Dictionary, look: String) -> Dictionary:
	var shown: Dictionary = space.duplicate()
	shown["icon"] = "thicket" if look in ["hollow", "gap"] else look
	shown["kind"] = shown["icon"]
	shown["icon_by"] = "words"
	shown["variant"] = {"hollow": "roots", "gap": "thicket"}.get(look, "")
	shown["ruin"] = false
	shown["model"] = EntranceModels.BUILT
	shown["front_fit"] = {"at": Vector2.ZERO, "size": Vector2.ONE * SPOT, "facing": 0.0, "toward": Vector2.ZERO}
	shown.erase("box")
	shown.erase("stairwell")
	return shown

## Stands the front at side `side`'s way in, or nothing. `plane` the side's middle, `lift` the side's rise.
static func stand(view: MapRoomView, catalogue: MapCatalogue, surface: Node3D, side: int, plane: Vector3, lift: float) -> PortalIcon:
	var look: String = look_at(catalogue, view.room_build.edge_at(view.id, side) if view.room_build != null else null, view.id, side)
	if look.is_empty():
		return null
	var record: Dictionary = icon_record(space_across(catalogue, view.id, side), look)
	if str(record["icon"]) in OldKit.BUILT_ICONS and not OldKit.front_stands(catalogue, StringName(str(record.get("id", "")))):
		return null
	var normal: Vector3 = view.normals[side]
	var icon := PortalIcon.new()
	surface.add_child(icon)
	icon.name = "PlaceFront"
	icon.set_meta("look", look)
	icon.build(record, {"tint": view.kit_tint, "saturation": view.kit_saturation})
	var deep: float = Grid.SIZE * SPOT
	var at: Vector3 = plane + normal * deep * 0.5
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	at.y += RoomGroundFrame.lowest_ground(view, at, deep * 0.5, tangent, normal) - lift
	icon.transform = Transform3D(Basis(Vector3.UP, atan2(normal.x, normal.z)), at)
	return icon
