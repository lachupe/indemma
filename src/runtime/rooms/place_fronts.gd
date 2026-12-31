class_name PlaceFronts
extends RefCounted
const LapSpy_place_fronts = preload("res://tools/lap_spy.gd")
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
	LapSpy_place_fronts.lap("place_fronts:20")
	return str(record.get("display", "")) == "miniature" and str(record.get("icon_by", "")) != "hand" \
		and str(record.get("kind", "")) != "path" and not record.has("model") and str(record.get("icon_by", "")) != "rule"

## The look of the way into the space across side `side` of room `id`: the bake's `front` on the edge's portal (the bake's door look), "" where
## the way has no such front (not the main way of a space that wants one, or the words gave nothing).
static func look_at(catalogue: MapCatalogue, edge: EdgeWay, id: String, side: int) -> String:
	LapSpy_place_fronts.lap("place_fronts:26")
	if edge == null or space_across(catalogue, id, side).is_empty():
		LapSpy_place_fronts.lap("place_fronts:27")
		return ""
	LapSpy_place_fronts.lap("place_fronts:28")
	return str(edge.portal.get("front", ""))

static func space_across(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	LapSpy_place_fronts.lap("place_fronts:31")
	if catalogue == null or catalogue.layout == null:
		LapSpy_place_fronts.lap("place_fronts:32")
		return {}
	LapSpy_place_fronts.lap("place_fronts:33")
	var direction: String = BakedRooms.SIDES[side]
	LapSpy_place_fronts.lap("place_fronts:34")
	var far: String = KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue))
	LapSpy_place_fronts.lap("place_fronts:35")
	if far.is_empty() or not catalogue.room_table.has(far):
		LapSpy_place_fronts.lap("place_fronts:36")
		return {}
	LapSpy_place_fronts.lap("place_fronts:37")
	var space: StringName = catalogue.layout.space_of(far)
	LapSpy_place_fronts.lap("place_fronts:38")
	if str(space).is_empty() or space == MapLayout.WORLD or space == catalogue.layout.space_of(id):
		LapSpy_place_fronts.lap("place_fronts:39")
		return {}
	LapSpy_place_fronts.lap("place_fronts:40")
	var record: Dictionary = catalogue.layout.space(space)
	LapSpy_place_fronts.lap("place_fronts:41")
	var front: Dictionary = catalogue.layout.front_way(space)
	LapSpy_place_fronts.lap("place_fronts:42")
	if not wants(record) or str(front.get("room", "")) != id or str(front.get("dir", "")) != direction:
		LapSpy_place_fronts.lap("place_fronts:43")
		return {}
	LapSpy_place_fronts.lap("place_fronts:44")
	return record

## The record PortalIcon draws the front `look` from, over the space's own: the forest's roots mouth for a hollow, its thicket gap for a gap,
## else the icon the building word names, its own shape (EntranceModels.BUILT: no model of a catalogue). What the way in SHOWS, a copy for
## PortalIcon (`icon_by` "words": the bake's front look chose the shape): a look of the portal (facts row wayin.look), never written back
## to the space, whose own icon stays SpaceKind's.
static func icon_record(space: Dictionary, look: String) -> Dictionary:
	LapSpy_place_fronts.lap("place_fronts:51")
	var shown: Dictionary = space.duplicate()
	LapSpy_place_fronts.lap("place_fronts:52")
	shown["icon"] = "thicket" if look in ["hollow", "gap"] else look
	LapSpy_place_fronts.lap("place_fronts:53")
	shown["kind"] = shown["icon"]
	LapSpy_place_fronts.lap("place_fronts:54")
	shown["icon_by"] = "words"
	LapSpy_place_fronts.lap("place_fronts:55")
	shown["variant"] = {"hollow": "roots", "gap": "thicket"}.get(look, "")
	LapSpy_place_fronts.lap("place_fronts:56")
	shown["ruin"] = false
	LapSpy_place_fronts.lap("place_fronts:57")
	shown["model"] = EntranceModels.BUILT
	LapSpy_place_fronts.lap("place_fronts:58")
	shown["front_fit"] = {"at": Vector2.ZERO, "size": Vector2.ONE * SPOT, "facing": 0.0, "toward": Vector2.ZERO}
	LapSpy_place_fronts.lap("place_fronts:59")
	shown.erase("box")
	LapSpy_place_fronts.lap("place_fronts:60")
	shown.erase("stairwell")
	LapSpy_place_fronts.lap("place_fronts:61")
	return shown

## Stands the front at side `side`'s way in, or nothing. `plane` the side's middle, `lift` the side's rise.
static func stand(view: MapRoomView, catalogue: MapCatalogue, surface: Node3D, side: int, plane: Vector3, lift: float) -> PortalIcon:
	LapSpy_place_fronts.lap("place_fronts:65")
	var look: String = look_at(catalogue, view.room_build.edge_at(view.id, side) if view.room_build != null else null, view.id, side)
	LapSpy_place_fronts.lap("place_fronts:66")
	if look.is_empty():
		LapSpy_place_fronts.lap("place_fronts:67")
		return null
	LapSpy_place_fronts.lap("place_fronts:68")
	var record: Dictionary = icon_record(space_across(catalogue, view.id, side), look)
	LapSpy_place_fronts.lap("place_fronts:69")
	var normal: Vector3 = view.normals[side]
	LapSpy_place_fronts.lap("place_fronts:70")
	var icon := PortalIcon.new()
	LapSpy_place_fronts.lap("place_fronts:71")
	surface.add_child(icon)
	LapSpy_place_fronts.lap("place_fronts:72")
	icon.name = "PlaceFront"
	LapSpy_place_fronts.lap("place_fronts:73")
	icon.set_meta("look", look)
	LapSpy_place_fronts.lap("place_fronts:74")
	icon.build(record, {"tint": view.kit_tint, "saturation": view.kit_saturation})
	LapSpy_place_fronts.lap("place_fronts:75")
	var deep: float = Grid.SIZE * SPOT
	LapSpy_place_fronts.lap("place_fronts:76")
	var at: Vector3 = plane + normal * deep * 0.5
	LapSpy_place_fronts.lap("place_fronts:77")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_place_fronts.lap("place_fronts:78")
	at.y += RoomGroundFrame.lowest_ground(view, at, deep * 0.5, tangent, normal) - lift
	LapSpy_place_fronts.lap("place_fronts:79")
	icon.transform = Transform3D(Basis(Vector3.UP, atan2(normal.x, normal.z)), at)
	LapSpy_place_fronts.lap("place_fronts:80")
	return icon
