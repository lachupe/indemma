class_name LocalSpaceRoot
extends Node3D

# One local space as the frame it stands in draws it (docs/current/map-layout.md, "Drawing a space"), a child of
# MapWindow for each space of the frame the body is in whose front room the window holds.
#
# A portal is its PortalIcon on the footprint, placed by MapLayout.footprint_transform(). A
# miniature's rooms are rectangles of the frame it is entered from (MapLayout.realise(), R3 of
# docs/current/map-layout.md, "Frames and local spaces"), which the window builds as its own; what the miniature has besides them
# stands here, in the miniature's own frame (its authoring frame) under MapLayout.frame_transform():
# the lids of its buildings over the storeys drawn, the rock over a cave drawn in place, the closed
# masses in its holes, and the ground of the footprint round its rooms.
#
# The storeys drawn follow the body (MapLayout.shown_storeys(), which the window's rooms follow too):
# from the entrance's up to the body's, as a building is cut open at the storey the body is on, or a
# storey under the entrance's -- a cellar -- alone, open to the sky, with the footprint's ground and the
# storeys over it taken off (follow()). What is over the room the body is in comes off (update_lids()).
#
# Both stand on the ground of their footprint where it has a cell of its own, with the roads that
# lead across into the space painted on it, so a gate on the Old East Road has the road running
# through it.
#
# A space entered by a way up or down stands over or under the room it is entered from, on a storey
# the window does not draw, whether it is a miniature there or a portal. What stands for it is its
# marker at that room's stairwell, placed and turned as the room's own way up or down is
# (RoomLayout's "exit:up" or "exit:down"), and of that way's kind: the head of a stair over a flight
# or a slope, the rim of a shaft over a ladder, a rope, a hole or a climb (stairwell_model()).

var space: StringName = &""
## The space as MapLayout.space() describes it.
var record: Dictionary = {}
## The way in this root stands at, as the Portal read model says it (FEAT.83 step 1b, docs/tasks/archive/space-model/DESIGN.md
## A7, A8): for a space's root its main way (MapLayout.front_way(): "room", "dir", "to"), for the model at another way in
## that way's Portal (configure_portal()). The ground, the palette, the rock face, the seat floor and the region of what is
## drawn here are read from its room outside (outside_room()), and nothing of it from the space's front room.
var entry: Dictionary = {}
## What MapRoof.build() reads off its parent for the area a lid stands in.
var catalogue: MapCatalogue
## The window whose frame this root stands in, set by LocalSpaces before the root is added; null on a root that stands
## alone (a probe's), which then reads no window (ARCH.14).
var window: WindowSurface
var overlay: MapOverlay
var buildings: MapBuildings
## "portal" or "miniature".
var display: String = ""
## The rooms of a miniature drawn with the body where it is (follow()): what its lids stand over.
var wanted: Array[String] = []
## The storeys of the miniature drawn, lowest and highest, in its frame's levels: the entrance's, or
## with the body in it, as follow() says.
var levels := Vector2i.ZERO
## The room of the miniature the body stands in, or "".
var body_room: String = ""
var roofs: Dictionary[String, MapRoof] = {}
## The closed building masses in the cells of a miniature's storey its nested spaces took.
var masses: Array[Node3D] = []
## Whether this miniature is a natural place (NaturalSpace): rock from outside, no lid, no vacated house.
var natural: bool = false
var icon: PortalIcon
## The ground of the footprint, one piece a cell, in the parent's units.
var ground: Node3D
## The rock over a miniature of rooms under rock -- a cave, a delving -- in place of a lid, and
## whether it is see-through just now.
var cap: MeshInstance3D
var cap_faded: bool = false
## When the rock last stood in the way, and how long it stays see-through after, so that a camera moving
## along its edge does not flick it (update_lids()); and how far round its rooms it counts as in the way.
var _cap_clear_at: int = 0
const CAP_HOLD_MS: int = 600
const CAP_MARGIN: float = 1.5
## The kinds of way (RoomWays) that are a flight to walk, whose head is a stair's; every other kind is climbed, its head a shaft's rim.
const STAIR_WAYS: Array[String] = ["stairs", "winding", "slope"]
## The only models at the stairwell of a space entered by a way up or down, whatever its own icon (FIX.518).
const STAIRWELL_ICONS: Array[String] = ["stair", "shaft"]
## A hand's `stairwell_model` is as wide and deep as the stairwell times this, at least STAIRWELL_LEAST on a side.
const STAIRWELL_ROOM: float = 1.3
const STAIRWELL_LEAST: float = 3.0

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## The model standing at the stairwell of the room a space entered by a way up or down is entered
## from: the head of a stair over a flight, a winding stair or a slope, and the rim of a shaft over
## anything climbed, as that room's own way `way_kind` is built (RoomWays), so that the two agree; a hand's or the rules' icon
## stands only where it is one of STAIRWELL_ICONS (a hand's "cave" stood a cave mouth upright over the floor's hole).
static func stairwell_model(record: Dictionary, way_kind: String) -> String:
	var icon: String = str(record.get("icon", ""))
	if icon in STAIRWELL_ICONS and (way_kind.is_empty() or str(record.get("icon_by", "")) == "hand"):
		return icon
	return "stair" if way_kind in STAIR_WAYS else "shaft"

## The way up or down a space's main way is (MapLayout.front_way()), "" for one across a side.
static func vertical_of(way: Dictionary) -> String:
	var direction: String = str(way.get("dir", ""))
	return direction if direction in MapLayout.VERTICAL else ""

## stairwell_model() for a space as the map and the overlay say its main way (MapLayout.front_way()) is, for what
## reports a space rather than draws it. RoomWays keeps a cache: the main thread only.
static func stairwell_model_of(map: MapCatalogue, visuals: MapOverlay, record: Dictionary) -> String:
	var front: Dictionary = map.layout.front_way(StringName(str(record.get("id", ""))))
	var way: String = vertical_of(front)
	var room: String = str(front.get("room", ""))
	if way.is_empty() or not map.rooms.has(room):
		return str(record.get("icon", ""))
	return "cave" if not BankMouth.way_of(map, StringName(str(record.get("id", ""))), record, front).is_empty() else stairwell_model(record, str(RoomWays.way_of(map, visuals, room, way).get("kind", "")))   # FIX.636

## Whether the room a space entered by a way up or down stands by (its main way, MapLayout.front_way()) has that way into
## it, one a body can take: an exit of that room in the way's direction to a room of the space, or of a space inside it.
## Not where the space is reached only by a one-way exit out of it -- the Escape Passage's chamber, whose way up comes
## out on a road through the Grey Mountains that has no way down -- and there nothing marks that room's
## floor: "what is this squarish thing in the left southern corner". True for a space entered from a side.
static func way_leads_in(map: MapCatalogue, record: Dictionary) -> bool:
	var id: StringName = StringName(str(record.get("id", "")))
	var front: Dictionary = map.layout.front_way(id)
	var way: String = vertical_of(front)
	var room: String = str(front.get("room", ""))
	if way.is_empty() or not map.rooms.has(room):
		return true
	for target: String in map.targets(room, way):
		var holder: StringName = map.layout.space_of(target)
		while holder != MapLayout.WORLD and not str(holder).is_empty():
			if holder == id:
				return true
			holder = StringName(str(map.layout.space(holder).get("parent", MapLayout.WORLD)))
	return false

## The room outside the way in this root stands at (`entry`): the room its model, its ground and its palette go by.
func outside_room() -> String:
	return str(entry.get("room", ""))

## Sets the root up for a space, from the window's origin, and builds what is not rooms: the model at its main way in
## (MapLayout.front_way(); stand_model(), the one path the models at its other ways in take too, configure_portal()), and
## the ground. A miniature's rooms are built one at a time with build_room(), as the window streams rooms. `outer` is the
## frame the window draws: the space's parent, or for a space nested in a miniature drawn in it, the frame that miniature
## stands in, through every frame between (RectIndex.frame_in()).
func configure(map: MapCatalogue, visuals: MapOverlay, id: StringName, index: MapBuildings, origin: Vector3i,
		outer: StringName = MapLayout.WORLD) -> void:
	catalogue = map
	overlay = visuals
	space = id
	buildings = index
	record = map.layout.space(id)
	entry = map.layout.front_way(id)
	display = str(record.get("display", "portal"))
	name = "Space_" + str(id).replace(":", "_")
	set_meta("space", str(id))
	set_meta("origin", str(record.get("origin", "")))
	var parent: StringName = record.get("parent", MapLayout.WORLD)
	var to_window := Transform3D(Basis.IDENTITY, -RectIndex.units(origin))
	# Where the parent stands in the frame drawn: nowhere else to go for a space of that frame, and
	# for one nested in a miniature, the miniature's own placement, and its parent's.
	var to_parent: Transform3D = to_window * RectIndex.frame_in(map.layout, parent, outer)
	var way: String = vertical_of(entry)
	if not way.is_empty():
		# Entered by a way up or down, the space stands over or under the room it is entered from, on a storey the window does not draw, as it
		# draws no other storey of a frame. What stands for it here is the head of its stair or the rim of its shaft, at that room's stairwell --
		# where the room has that way into it: a space left only by a one-way exit into the room has nothing to mark (way_leads_in()).
		display = "portal"
		var place: Dictionary = RoomLayout.resolve(map, visuals, outside_room(), [way]).get("exit:" + way, {})
		var room: Transform3D = RectIndex.room_transform(map.layout, outside_room(), outer, origin)
		# Where the room's stairwell is, at its own shape in a room a hand sized over several cells.
		var unsized: Basis = RectIndex.size_basis(map.layout, outside_room()).inverse()
		transform = Transform3D(room.basis * unsized * Basis(Vector3.UP, RoomLayout.exit_turn(way, place)),
			room * RoomLayout.point(place)) if not place.is_empty() else to_parent * RectIndex.footprint_transform(map.layout, id)
		var shown: Dictionary = record.duplicate()
		shown["stairwell"] = {"way": way, "size": RoomWays.size_of(place), "hole": RoomWays.hole(place),
			"kind": str(place.get("way", ""))}
		# A legend's home's way up or down is a small hatch there, nothing more (LayoutPlacement.door_only()).
		shown["icon"] = LayoutPlacement.LEGEND_DOOR if LayoutPlacement.door_only(record) else stairwell_model(record, str(place.get("way", "")))
		# The head of the stair or the rim of the shaft, never the model file of the space's outside; or a model a hand stands there
		# (`stairwell_model`): the ruined catacomb entrance over a way down into a crypt (the user, 2026-10-10: "Added ruin catacom, may be a
		# great entrance to underground 'ruin' places. Exit down."), as wide and deep as the stairwell and a little more, at least a body's way through.
		shown.erase("model")
		var head: String = "" if LayoutPlacement.door_only(record) else str(record.get("stairwell_model", ""))
		if not head.is_empty():
			var well: Vector2 = shown["stairwell"]["size"]
			shown["model"] = head
			shown["front_fit"] = LayoutPlacement.spot_fit(Vector2.ZERO, Vector2(maxf(well.x, STAIRWELL_LEAST), maxf(well.y, STAIRWELL_LEAST)) * STAIRWELL_ROOM, 0.0)
		if not way_leads_in(map, record):
			return
		# A ladder off a bridge's deck down to the water under it (RoomLayout.off_deck_way()) is the bridge room's own way: no stair head or shaft rim stands for the space on the deck (8537 A Creaking Bridge); nor at an outside piece's door (RoomExits.in_piece()).
		if bool(place.get("off_deck", false)) or RoomExits.in_piece(map, visuals, outside_room(), way):
			return
		# A way down out of water into the rooms under it is the room's own dark mouth on the bed under the surface
		# (GroundWayBuilder.mouth()): no rim at the water's face on a foot of rock down to the bed (MapLayout.water_down()).
		if map.layout.water_down(outside_room(), way):
			return
		# A cave entered up out of a river stands its mouth on the bank side, never at the stairwell in the stream (BankMouth, FIX.636).
		var bank: Dictionary = BankMouth.way_of(map, id, record, entry)
		if bank.is_empty(): stand_model(shown, origin)
		else: configure_portal(map, visuals, bank, index, origin, outer)
		return
	# Where the layout stands it, and nowhere else: a space inside its front room stands on that room's
	# ground at its spot, which slopes up or down to the rooms beside it, and the layout's transforms say
	# so (MapLayout.stand()), so that what is picked and walked is where it is drawn.
	if display == "miniature":
		transform = to_parent * map.layout.frame_transform(id)
		levels = Vector2i.ONE * int(record.get("front_level", 0))
		wanted = SpaceNesting.members_at(map.layout, id, levels.x)
		wanted = wanted.filter(func(room: String) -> bool: return map.drawn(room))
		# A natural place (NaturalSpace) is rock from outside: no vacated houses, no lids, the rock over it whatever the land of its rooms (review 23: the Tower Hills chimney stood as a walled house under a pyramid roof).
		natural = NaturalSpace.of(map, record, record.get("members", wanted))
		# A delving -- a cave, a mine (RectIndex.delving()) -- is rock from outside too, whatever the sky of its rooms:
		# A Gory Cave's two rooms stood as a walled box with a stone floor (the user, 2026-10-23, FEAT.92).
		var delving: bool = RectIndex.delving(record)
		if not natural and not delving:
			build_masses()
		build_shell()
		PalisadeRing.stand(self, map, visuals, id)   # a palisaded settlement's one ring on its footprint (FEAT.201)
		if (natural or delving or under_rock()) and shell == null and not cap_refused():
			build_cap()
	else:
		transform = to_parent * RectIndex.footprint_transform(map.layout, id)
		if LayoutPlacement.legend_house(record):   # a legend's home with room beside its way in: the town's own roofed house (LegendHouse)
			LegendHouse.build(self, map, visuals, record)
			return
		# Nothing of the place at its way in where a hand says so (its entry's `outside`: "none", Avallone over the sea off the White
		# Ship's deck: the user, 2026-10-08), or where a drawn gem is its front (GemStand.fronts(), FEAT.287: the Dunlending camp south of
		# 12998 stands whole in its socket, its palisade the bake's): no model, no ground and no ring of its own.
		if str(record.get("outside", "")) == "none" or GemStand.fronts(map.layout, id):
			return
		if str(record.get("icon", "")) == "ship":
			# A ship floats: its hull at the sea's level, and no ground of its own under it (FIX.74).
			add_icon(record)
			icon.position.y = ship_seat(map, visuals, id)
			return
		stand_model(CaveMouth.front_shown(map, visuals, record), origin, true)
		PalisadeRing.stand(self, map, visuals, id)   # an instance's palisade round its footprint, as a miniature's
		return
	build_ground()
	# One footing for every model (ModelFooting): on the lowest ground under what is really drawn.
	ModelFooting.seat(self, origin, look())

## The model at a way in, `shown` (the space's record as PortalIcon reads it, with what this way changes), built and seated:
## the one path of the model at a space's main way (configure()) and at its other ways (configure_portal()). A door standing
## free on the land is a hut (free_door_as_hut()); `ground`, the footprint's own ground under it (build_ground()). None: an unlaid mouth.
## A building's model, once stood, goes on the distance dial (BuildingFront.mark_structure(), FEAT.297).
func stand_model(shown: Dictionary, origin: Vector3i, ground_too: bool = false) -> void:
	if CaveMouth.undrawn(catalogue, record, entry, overlay): return
	if BuildingFront.in_course(self):   # a course gate: the land's side hangs the gate; the place's hut stands behind it where the bake laid one
		if BuildingFront.stand_front(self, BuildingFront.course_shown(shown), origin, ground_too):
			BuildingFront.mark_structure(self)
		return
	if not BuildingFront.stand_front(self, shown, origin, ground_too):
		add_icon(shown)
		ModelFooting.at_side(self, origin, not shown.has("stairwell"))   # at the side its way leaves the room by, a free door a hut (FIX.531)
		if ground_too:
			build_ground()
		# One footing for every model (ModelFooting): on the lowest ground under what is really drawn.
		ModelFooting.seat(self, origin, look()); ModelFooting.knob_on_land(self, origin)
	BuildingFront.mark_structure(self)

## The model `shown` as this root's PortalIcon.
func add_icon(shown: Dictionary) -> void:
	icon = PortalIcon.new()
	add_child(icon)
	icon.build(BuildingFront.with_entrance(shown, EntranceModels.way_of(catalogue, record, entry)), look())   # the bake's pick of the way's look

## A door standing free on the land, no rock face behind it (ModelFooting.face_behind()), is no slab of wall with a door in it but a
## hut (review 2026-10-18 point 11: the way into 17788 west of 8344 End of the Path stood as "a wall slab sticking out of a pale square
## patch"): its model is built again as a hut, which then stands LEVEL (ModelFooting.seat()). A barrow keeps its mound.
func free_door_as_hut(origin: Vector3i) -> void:
	if icon == null or icon.kind != "door" or str(record.get("kind", "")) == "barrow" or str(record.get("model", "")) != "" \
			or not ModelFooting.applies(self) or ModelFooting.face_behind(self, origin):
		return
	record = record.duplicate()
	record["icon"] = "hut"
	record["model"] = EntranceModels.BUILT
	remove_child(icon)
	icon.free()
	icon = PortalIcon.new()
	add_child(icon)
	icon.build(record, look())

## How far over (or under) its footprint's ground a ship's waterline stands, in the parent's units (FIX.74): the
## parent frame's sea level on the storey of the room it is boarded from (its main way's, MapLayout.front_way();
## SeaLevel.sea_level(), SEA_DROP under the quays), or where the parent has none, SEA_DROP under that room's own floor, as
## the sea stands under a waterfront. A wreck (MAPEDIT.6) does not float: it lies on its footprint's ground, the sea bed
## (ShipModel.wreck_pieces() sinks its keel into it).
static func ship_seat(map: MapCatalogue, visuals: MapOverlay, id: StringName) -> float:
	var layout: MapLayout = map.layout
	var record: Dictionary = layout.space(id)
	if ShipModel.is_wreck(record):
		return 0.0
	var parent: StringName = record.get("parent", MapLayout.WORLD)
	var front_room: String = str(layout.front_way(id).get("room", ""))
	var footing: float = RectIndex.footprint_transform(layout, id).origin.y
	var sea: float = NAN
	if parent != MapLayout.WORLD and not front_room.is_empty():
		sea = SeaLevel.sea_level(map, parent, RectIndex.authored_cell(layout, front_room).z, visuals)
	if is_nan(sea) and not front_room.is_empty():
		sea = RectIndex.room_transform(layout, front_room, parent, Vector3i.ZERO).origin.y - SeaLevel.SEA_DROP
	return sea - footing if not is_nan(sea) else 0.0

## How much of a room the model at a portal's other way in takes where it stands inside the room, against
## its side: less than a small building's own spot (MapLayout.INSIDE_SPOT), whose door stood a step from
## the middle of the room, in the face of whoever stood there.
const SIDE_DOOR_SPOT: float = 5.5
## The models of a way in at a room's side that stand no lower than that room's floor but by SEATED_LOWEST (configure_portal()).
const SEATED_ON_FLOOR: Array[String] = ["cave", "gate", "door"]
const SEATED_LOWEST: float = 0.5
## How much of a hand-sized outside's depth stands inside the room it is entered from (side_door_stand()).
const SIZED_FRONT: float = 0.3

## Where the model at a space's other way in, the Portal `way` (MapLayout.side_portal(): look "model", not the front)
## stands and which way its door looks: {"at": [east, north] from the middle of its room outside, "facing": a bearing in
## degrees, "inside"}. In the cell across the way's side, or inside the room against it, looking into the room. Where a
## hand put it (the room's `place`, "exit:west": {"at": [east, north]}), for a model inside the room, it stands there and
## looks at the room's middle: "add cave like or pathway to the N W corner of the room 5706, so that it appears like the
## western exit leads into the castle" (the user, 2026-10-07, at Forest under the Ridge). Put in the corner it kept
## looking east, along the room's northern edge, and from the room's middle and from the map camera south of it the mouth
## showed its flank: "no cave mouth is made out" (the off-screen pictures of 2026-10-08). Empty for no such Portal.
static func side_door_stand(map: MapCatalogue, _visuals: MapOverlay, way: Dictionary) -> Dictionary:
	if way.is_empty():
		return {}
	var room: String = way["room"]
	var side: int = MapLayout.HORIZONTAL.find(str(way["dir"]))
	var inside: bool = way["inside"]
	var normal: Vector3i = Grid.OFFSETS[side]
	var reach: float = Grid.SIZE if not inside else Grid.SIZE * 0.5 - SIDE_DOOR_SPOT * 0.5
	# A hand's size for the outside (the space's `outsides`, `size`: a great gate): it stands in the side itself, its
	# front SIDED_FRONT of its depth inside the room and the rest beyond the side, in the mountain's face.
	if way.has("sized"):
		# In the room's own frame, which a room a hand sized is stretched from (RectIndex.size_basis()): the side lies
		# half a frame out, the model's depth is its own.
		var stretch: Basis = RectIndex.size_basis(map.layout, room)
		var along: float = maxf(absf(stretch.x.x) if normal.x != 0 else absf(stretch.z.z), 0.05)
		# A hand's `front` (the share of its depth inside the room) stands it further out of the face where the rock
		# beside it hides it: the East Gate of Moria behind the foot of 16435's cliff (FIX, 2026-10-10).
		reach = Grid.SIZE * 0.5 + float(way["sized"]) * (0.5 - float(way.get("sized_front", SIZED_FRONT))) / along
	var at := Vector2(normal.x, normal.y) * reach
	var facing: float = MapLayout.BEARINGS[(side + 2) % 4]
	# Where along its side a hand stood the way (the Portal's `hand_front` `along`: a room place "exit:<side>" with `at`, FIX.555, or
	# the hand's `hand_at`): there, facing the room square, where the bake lays its pocket or front (bake/mouth_land.py,
	# bake/building_fronts.py); one place for game and bake.
	var front: Dictionary = way["hand_front"] if way.get("hand_front") is Dictionary else {}
	if front.has("along"):
		var half: float = Grid.SIZE * 0.5 - SIDE_DOOR_SPOT * 0.5
		at += Vector2(absf(normal.y), absf(normal.x)) * clampf(float(front["along"]), -half, half)
	# Where a hand stood and turned the model in the editor (FEAT.84, the Portal's `hand_at` in cells of the frame,
	# `hand_facing`): round the room's middle, in units.
	if way.get("hand_at") is Vector2:
		at = ((way["hand_at"] as Vector2) - map.layout.centre_of(room)) * Grid.SIZE
	if way.has("hand_facing"):
		facing = float(way["hand_facing"])
	return {"at": at, "facing": facing, "inside": inside, "hand": way.has("sized") or way.get("hand_at") is Vector2 or way.has("hand_facing") or front.has("along")}   # `hand`: a hand stood it (to_side() leaves it)

## Where a body come in by the way across side `side` of `room` stands, in the room's own frame (x east, z south, on its
## floor): before its model's door (side_door_stand(), the Portal MapLayout.side_portal() says), `clear` from its spot's
## edge. The side's middle otherwise (Walker.spot_in_room()). A model a hand sized (`sized`) is that deep, as side_door_stand()
## stands it: its door is half of it from its middle, not half a spot (MAPEDIT.1112, Before the Gate 5567: "When leaving the
## castle and going into THIS room, i end up being drawn inside the castle gate").
static func side_door_front(map: MapCatalogue, visuals: MapOverlay, room: String, side: int, clear: float) -> Vector3:
	var way: Dictionary = map.layout.side_portal(room, side)
	var stands: Dictionary = side_door_stand(map, visuals, way)
	var at: Vector2 = stands["at"]
	var bearing: float = deg_to_rad(float(stands["facing"]))
	var depth: float = float(way["sized"]) if way.has("sized") else SIDE_DOOR_SPOT
	var front: Vector2 = at + Vector2(sin(bearing), cos(bearing)) * (depth * 0.5 + clear)
	var half: float = Grid.SIZE * 0.5 - 0.5
	return Vector3(clampf(front.x, -half, half), 0.0, -clampf(front.y, -half, half))

## Sets the root up for the model at one of a space's other ways in, the Portal `way` (MapLayout.side_portal(); placed by
## SpaceEntries.place_side_doors()), across a side of its room outside, of the frame drawn: what the way leads into -- a
## cave's mouth into tunnels, a hobbit-hole's front or a hut into a house -- in the cell across that side, or inside the
## room against it where the cell is taken, as a small building's model stands (side_door_stand()). Only the model, on
## the land there, by the same path as the model at the space's main way (stand_model()): none of the space's rooms, and
## no ground of its own. Everything of it is the Portal's: its room, its way's room inside, the hand's icon and size.
func configure_portal(map: MapCatalogue, visuals: MapOverlay, way: Dictionary, index: MapBuildings,
		origin: Vector3i, outer: StringName = MapLayout.WORLD) -> void:
	catalogue = map
	overlay = visuals
	buildings = index
	entry = way
	var layout: MapLayout = map.layout
	var room: String = outside_room()
	var side: int = MapLayout.HORIZONTAL.find(str(way["dir"]))
	space = StringName(way["space"])
	display = "portal"
	name = "SideDoor_%s_%s_%d" % [str(space).replace(":", "_"), room, side]
	set_meta("space", str(space))
	set_meta("side_door", room)
	set_meta("sized_door", way.has("sized"))
	var member: String = way["to"]
	var inside: bool = way["inside"]
	var stands: Dictionary = side_door_stand(map, visuals, way)
	var at: Vector2 = stands["at"]
	var facing: float = stands["facing"]
	# What PortalIcon reads of the space, with this way's model over it.
	var shown: Dictionary = layout.space(space).duplicate()
	shown.merge({"inside": inside, "footprint_by": "hand" if bool(stands.get("hand", false)) else "side"}, true)   # whose place (to_side())
	shown["front_fit"] = LayoutPlacement.spot_fit(at, Vector2.ONE * (float(way["sized"]) if way.has("sized") else Grid.SIZE if not inside else SIDE_DOOR_SPOT), facing)
	# The bake's piece for the way in (portal `piece`, FEAT.224 package 2; never the land): a mouth cut or a built doorway in rock (cut, inset: CaveMouth.build_cave()'s inset), a hut or a hobbit-hole, the waymark, a fort's gate; none where a drawn gem draws the way (GemStand.way_piece()).
	var piece: String = GemStand.way_piece(layout, EdgeWays.portal_on(map, visuals, room, str(way["dir"]), null, str(space)), str(space), room)
	if piece == GemStand.FRONTED: return
	shown["icon"] = "cave" if piece in CaveMouth.SET_IN_PIECES or way.has(BankMouth.SILL) else "hut"
	shown["smial_rooms"] = [member]
	# The way in it is, never the model file of the space's outside (PortalIcon.build_model()) nor a Meshy model of what the place
	# is (EntranceModels): the icon's own shape. But a fort's gate is the castle wherever it stands (its model chosen as the place's
	# own is), and a way into open land, a street or water a waymark, no copy of the place (PortalIcon.build_waymark()).
	if piece == PortalIcon.WAYMARK:
		shown["icon"] = PortalIcon.WAYMARK
		shown.erase("smial_rooms")
		shown.erase("kind")
		shown["model"] = EntranceModels.BUILT
	elif piece == "gate":
		shown["icon"] = "gate"
		shown["kind"] = "keep"
		shown.erase("model")
	else:
		shown["model"] = EntranceModels.BUILT
	# An outside a hand gave the place at this way in (the space's `outsides`, TODO FEAT.4): the icon it names, a town
	# at Forlond's North Gate, as its model file where it names one, else in the icon's own shape.
	var hand_outside: bool = str(way["by"]) == "hand"
	if hand_outside:
		shown["icon"] = str(way["icon"])
		shown.erase("smial_rooms")
		if not str(way["model"]).is_empty():
			shown["model"] = str(way["model"])
	# On the land of the cell across, or on the room's own ground where it stands inside it.
	var height: float = 0.0
	if way.has("sized"):
		# A hand-sized outside stands in the room's side, on the room's own floor, or sunk under it by a hand's `sink`: the
		# height of its own platform, whose paving is then the room's floor (the user, 2026-10-15, of the East Gate of Moria:
		# "The gate should be the floor of the room", MAPEDIT.13).
		height = -float(way.get("sink", 0.0))
	elif not inside and layout.has_land() and outer == MapLayout.WORLD:
		height = layout.ground.at_cell(way["cell"]) - layout.ground.room_floor(room)
		# A hand's outside stands no lower than the room it is entered from: where the land's bake has the sea in its
		# cell (south of Before the North Gate of Forlond, until the coast is fitted) it would stand in the water.
		if hand_outside:
			height = maxf(height, 0.0)
		# A cave's mouth or a gate on a side facing a hollow or rising land stands no lower than the room's floor it is entered from
		# (review 14, the user, 2026-10-17, of 8604 High Ledge: "no sign of the city icon, entrance or even just exit east"):
		# the cell across lies lower than the ledge, the hill rises beyond, and the mouth stood 6 under the floor, inside the hill.
		# It is seated on the room's level and ModelFooting gives it a foot of rock down to the lowest ground.
		elif str(shown.get("icon", "")) in SEATED_ON_FLOOR:
			height = maxf(height, -SEATED_LOWEST)
			# And no higher than it: over rising land the mouth is set into the face at the floor (ModelFooting: INTO_FACE).
			if height > SEATED_LOWEST:
				height = 0.0
	elif inside:
		# On the room's ground as its floor is drawn, eased edge included (R.3 P1; relief_height() left it out).
		var indoor: bool = MapPresentation.is_indoor(map, visuals, room)
		var relief: PackedFloat32Array = TerrainFacts.relief_of(map, room, not indoor)
		height = ModelFooting.on_bank(layout, room, way, at, facing, GroundHeight.room_drawn_at(relief, PackedFloat32Array() if indoor else TerrainFacts.land_edge(map, room), Vector2(at.x, -at.y)), outer)
	var placement := Transform3D(Basis(Vector3.UP, -deg_to_rad(facing)), Vector3(at.x, height, -at.y))
	shown["placement"] = placement
	record = shown
	# At its own shape in a room a hand sized over several cells, where the stretched room has the spot.
	var in_room: Transform3D = RectIndex.room_transform(layout, room, outer, origin)
	transform = Transform3D(in_room.basis * RectIndex.size_basis(layout, room).inverse() * placement.basis, in_room * placement.origin)
	stand_model(shown, origin)

## Whether the model at a portal's other way in is the architecture of the room `current` the body stands in, and so
## never faded for being in the look (update_lids()): a hand-sized outside (`size`, a great gate) at a side of that
## very room. Its porch is the room's floor and reaches over where the body stands, so the look from the camera to the
## body always crossed its bounds (PortalIcon.blocks()) and the whole gate went see-through whenever the body was in
## The Great Gates (17903): "it should be part of the terrain, not fading away when you enter the room" (the user,
## 2026-10-15, MAPEDIT.13).
func architecture_of(current: String) -> bool:
	return not current.is_empty() and has_meta("side_door") and str(get_meta("side_door")) == current \
		and bool(get_meta("sized_door", false))

## Whether most of the rooms a miniature draws are under rock, which is what earns it a rock cap
## rather than a lid (docs/current/map-layout.md, "Drawing a space").
func under_rock() -> bool:
	var rock: int = 0
	for id: String in wanted:
		if RoomSky.sky_of(catalogue, overlay, id) == RoomSky.UNDERGROUND:
			rock += 1
	return rock * 2 > wanted.size()

# Words of a room's name that put it under rock wherever it stands, and of its description that put it in a hill or the rock.
# (the list: data/vocab/room_words.json, "local_space_root.ROCK_NAME")

## Whether a miniature under rock gets no rock over it: it stands in a town or a settlement -- a space nested in a town's or a
## village's, the room outside it in the town (CITY), a cell the settlement holds (Settlement.settled()) -- and none of its rooms' words
## say it lies under rock (ROCK_NAME, ROCK_TEXT: a cellar dug into a hill, a cave). A town's cellar or vault is under its
## house, not under a hill: the rock stood massive over the streets (the user, 2026-10-18: "applied even in the cities, where
## they become massive"). A natural place (NaturalSpace) is rock from outside wherever it is.
func cap_refused() -> bool:
	if natural or SpaceNesting.house_model(catalogue.layout, StringName(str(record.get("id", "")))):      # a house drawn as a model is its own outside: no rock over its rooms (FEAT.271)
		return not natural
	return in_town() and not words_say_rock()

## Whether the space stands in a town or a settlement (cap_refused()).
func in_town() -> bool:
	var layout: MapLayout = catalogue.layout
	var outside: String = outside_room()
	if catalogue.rooms.has(outside) and layout.terrain_of(outside) in Settlement.SETTLED_TERRAIN:
		return true
	var holder: StringName = StringName(str(record.get("parent", MapLayout.WORLD)))
	while holder != MapLayout.WORLD and not str(holder).is_empty():
		var outer: Dictionary = layout.space(holder)
		if str(outer.get("icon", "")) in Settlement.SETTLED_ICONS or str(outer.get("kind", "")) in Settlement.SETTLED_ICONS:
			return true
		holder = StringName(str(outer.get("parent", MapLayout.WORLD)))
	if catalogue.rooms.has(outside) and layout.frame_of(outside) == MapLayout.WORLD:
		return Settlement.settled(layout, layout.cell_of(outside))
	return false

## Whether a room of the space's says by its words that it lies under rock (cap_refused()).
func words_say_rock() -> bool:
	var name_rule := WordLists.rx("local_space_root.ROCK_NAME")
	var text_rule := WordLists.rx("local_space_root.ROCK_TEXT")
	for id: Variant in record.get("members", wanted):
		var room: String = str(id)
		if not catalogue.rooms.has(room):
			continue
		if name_rule.search(str(catalogue.rooms[room].get("name", "")).to_lower()) != null \
				or text_rule.search(catalogue.field(room, "description", "").to_lower()) != null:
			return true
	return false

## The rock's colour, from the place (the user, 2026-10-18: "They currently have one and the same color ... Color, material
## variance?"): the stone of the country the rock stands in -- the mountains', the hills', else a cavern's (the terrains'
## ground colours, data/overlays/regions.json over GroundModel.COLOURS), as a hue over the mountains' grey -- the stone its
## rooms' words name (STONE_WORDS: granite, limestone, sandstone, dark or grey rock), under its room outside's palette (`tint`, the
## region's) and RockMass.ROCK_TONE, and a small variance seeded by the space, so no two hills are one colour.
const STONE_WORDS: Dictionary = {
	"\\b(?:limestone|chalk|chalky|white rock|white stone|pale rock|pale stone|marble)\\b": Color(1.13, 1.11, 1.05),
	"\\b(?:sandstone|sandy|ochre|red rock|red stone|reddish|rust)\\b": Color(1.1, 0.97, 0.83),
	"\\b(?:granite)\\b": Color(1.04, 0.97, 0.96),
	"\\b(?:dark rock|dark stone|black rock|black stone|basalt|obsidian|blackened)\\b": Color(0.72, 0.72, 0.76),
	"\\b(?:grey rock|gray rock|grey stone|gray stone|slate|flint)\\b": Color(0.95, 0.98, 1.03),
	"\\b(?:moss|mossy|moss-covered|lichen)\\b": Color(0.93, 1.01, 0.9),
}
func rock_colour(tint: Color) -> Color:
	var layout: MapLayout = catalogue.layout
	var outside: String = outside_room()
	var country: String = layout.terrain_of(outside) if catalogue.rooms.has(outside) else "FIELD"
	var stone: String = country if country in ["MOUNTAINS", "HILLS"] else "CAVERN"
	var grey: Color = terrain_colour("MOUNTAINS")
	var own: Color = terrain_colour(stone)
	var mean: float = (grey.r + grey.g + grey.b) / 3.0
	var hue := Color(own.r / mean, own.g / mean, own.b / mean)
	var words: String = ""
	for id: Variant in record.get("members", wanted):
		if catalogue.rooms.has(str(id)):
			words += " %s %s" % [str(catalogue.rooms[str(id)].get("name", "")), catalogue.field(str(id), "description", "")]
	words = RoomWords.normalize(words)
	for pattern: String in STONE_WORDS:
		if WordLists.compiled(pattern).search(words) != null:
			hue *= STONE_WORDS[pattern] as Color
			break
	# Seeded by the space's stored number (SpaceSchema.seed_of(), FEAT.106), as every look a space seeds.
	var seed: int = absi(SpaceSchema.seed_of((catalogue.layout if catalogue != null else null), str(space)).hash())
	var value: float = 1.0 + 0.08 * ((seed % 1000) / 500.0 - 1.0)
	var warm: float = 0.03 * (((seed / 1000) % 1000) / 500.0 - 1.0)
	var colour: Color = tint * RockMass.ROCK_TONE * hue * value * Color(1.0 + warm, 1.0, 1.0 - warm)
	return Color(clampf(colour.r, 0.0, 1.0), clampf(colour.g, 0.0, 1.0), clampf(colour.b, 0.0, 1.0))

## A terrain's ground colour: the regions file's (MapOverlay `terrain`), else GroundModel.COLOURS.
func terrain_colour(terrain: String) -> Color:
	var patch: Variant = overlay.terrains().get(terrain) if overlay != null else null
	if patch is Dictionary and (patch as Dictionary).has("ground_color"):
		return Color(str((patch as Dictionary)["ground_color"]))
	return Color(str(GroundModel.COLOURS.get(terrain, GroundModel.COLOUR_NONE)))

## The rock over a miniature under rock: a rocky hill over the cells of the rooms it draws and, for a cave
## drawn in place in the world, over the free cells behind and beside them (cap_massif()), coming down to the
## ground round it, with the cave's mouth a dark opening in its face (RockMass). It was a block of rock over
## each cell with the kit's flat slab on top, which from outside was a flat-roofed building, and then a
## mound over the room's own cell, which read as a bunker.
func build_cap() -> void:
	# With Discovery mode on the rock over a cave stands once its way in is known, as a model does.
	if wanted.is_empty() or not catalogue.discovery.space_drawn(catalogue, space):
		return
	var layout: MapLayout = catalogue.layout
	var cells: Array[Vector2i] = []
	var mouths: Array[Dictionary] = []
	var doors: Array[Dictionary] = []
	for id: String in wanted:
		# In the miniature's own frame (RectIndex.authored_cell()), which this node is placed by.
		var cell: Vector3i = RectIndex.authored_cell(layout, id)
		var flat := Vector2i(cell.x, cell.y)
		# Every cell of a room a hand sized over several.
		for covered: Vector3i in RectIndex.authored_cells_under(layout, id):
			if not Vector2i(covered.x, covered.y) in cells:
				cells.append(Vector2i(covered.x, covered.y))
		for side: int in range(4):
			var edge: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side)
			if bool(edge.get("mouth", false)):
				mouths.append({"cell": flat, "side": side})
			elif cap_door(id, side, edge):
				doors.append({"cell": flat, "side": side})
	# A place under rock whose only way in is a door has its opening where the door is: the rock stood over it
	# whole, and nothing showed where the way in was ("The hut has no entrance", the user, 2026-10-07, at the Warm
	# Cave north of Base of a Cliff). A door not found yet is no way the map shows (MapCatalogue.exits_of()), and
	# with Discovery mode on the rock itself stands only once its way in is known (above).
	if mouths.is_empty():
		mouths = doors
	var entrance: int = int(record.get("front_level", 0))
	var level: float = RectIndex.units(Vector3i(0, 0, entrance)).y
	var parent: StringName = record.get("parent", MapLayout.WORLD)
	var placed: Transform3D = layout.frame_transform(space)
	# Drawn cell for cell in the frame it stands in -- a cave drawn in place -- the rock knows what stands in
	# the cells round it there and how high the ground stands; a miniature drawn smaller does not.
	var even: bool = placed.basis.is_equal_approx(Basis.IDENTITY)
	var massif: Array[Vector2i] = []
	if even:
		massif = cap_massif(cells, mouths)
	elif natural:
		massif = natural_massif(cells, mouths)
	var inside: Array[Vector2i] = cells.duplicate()
	inside.append_array(massif)
	# The cave's floor in the units of the frame it stands in, which the ground round it is measured from.
	var base: float = cap_floor()
	# Which of the rock's edges have a room beyond them in the frame the miniature stands in, whose floor its
	# flank must leave clear; which cells round it hold a room or another space's model; and how high the
	# ground stands in each, off the cave's floor.
	var crowded: Array[Dictionary] = []
	var floors: Array[Vector2i] = []
	var ground: Dictionary[Vector2i, float] = {}
	var seen: Dictionary[Vector2i, bool] = {}
	for flat: Vector2i in inside:
		for dy: int in range(-2, 3):
			for dx: int in range(-2, 3):
				var near := Vector2i(flat.x + dx, flat.y + dy)
				if seen.has(near):
					continue
				seen[near] = true
				var there: Vector3i = cap_parent_cell(placed, near)
				var standing: String = "" if near in cells else cap_cell(parent, there)
				# A road or water on the land beside it keeps the rock to a close flank too, as a room's floor does.
				if standing == "" and even and parent == MapLayout.WORLD and layout.has_land() and not near in inside:
					var land: Color = LayoutLand.land_kind(layout, there)
					if land.a > 0.15 or land.b > 0.3:
						standing = "road"
				if standing != "" and absi(dx) <= 1 and absi(dy) <= 1 and not near in inside:
					floors.append(near)
				if even:
					ground[near] = cap_ground(parent, there, standing, near in cells) - base
		for side: int in range(4):
			var beyond: Vector2i = flat + RockMass.CELL_STEPS[side]
			if not beyond in inside and cap_cell(parent, cap_parent_cell(placed, beyond)) == "room":
				crowded.append({"cell": flat, "side": side})
	var entered_from: String = outside_room()
	var known: bool = catalogue.rooms.has(entered_from)
	var country: String = catalogue.field(entered_from, "terrain", "FIELD") if known else "FIELD"
	var turf: Color = Color(str((overlay.resolve(catalogue, entered_from) if known else {}).get("ground_color",
		MapRoomView.COLORS.get(country, "6a7357"))))
	var outside: Dictionary = look()
	var shown: Dictionary = {"rock_colour": rock_colour(outside["tint"] as Color), "turf_colour": turf * Color(1.04, 1.06, 1.0),
		"tint": (outside["tint"] as Color) * Color(0.86, 0.85, 0.84), "saturation": outside["saturation"]}
	# A crag or a tor where the words of the room it is entered from say so, else by that room's country.
	var words: String = "%s %s" % [catalogue.rooms[entered_from]["name"], catalogue.field(entered_from, "description", "")] if known else ""
	# Drawn in place on the world's land, the rock's flanks come down to the land as it is drawn (RockMass.Field.land).
	var land_at := Callable()
	if even and parent == MapLayout.WORLD and layout.has_land():
		var ground_of: GroundHeight = layout.ground
		land_at = func(x: float, z: float) -> float:
			var at: Vector3 = placed * Vector3(x, 0.0, z)
			return ground_of.land_at_point(at.x, at.z) - base
	cap = RockMass.build(cells, mouths, crowded, SpaceSchema.seed_of((catalogue.layout if catalogue != null else null), str(space)).hash(), "crag" if natural else RockMass.style_for(country, words), shown, massif, ground,
		floors, land_at)
	cap.position = Vector3(0.0, level, 0.0)
	# What the rock audit reads (tools/rock_lids_probe.gd): the cells it stands over, its massif, the rooms' floors beside it.
	cap.set_meta("cells", cells.size())
	cap.set_meta("massif", massif)
	cap.set_meta("floors", floors.size() + crowded.size())
	add_child(cap)

## Whether a side of a room under the rock is a door out of the place the rock stands over (build_cap()): the side
## is open by a door as it is drawn (MapPresentation.boundary(), which leaves out a secret door not found), and the
## room's own way by that side leads to a room that is not the place's nor of a space nested in it.
func cap_door(id: String, side: int, edge: Dictionary) -> bool:
	if not bool(edge.get("opening", false)) or not bool(edge.get("door", false)):
		return false
	var layout: MapLayout = catalogue.layout
	for target: Variant in catalogue.exits_of(id).get(MapPresentation.SIDES[side], {}).get("outgoing", []):
		if catalogue.rooms.has(str(target)) and not SpaceNesting.within(layout, layout.space_of(str(target)), space):
			return true
	return false

## The free cells of the world a cave drawn in place raises its rock over besides its own (build_cap()): of
## the cells beyond its rooms' sides where nothing stands -- no room, no road, no other space's footprint or
## model, no water, and land no more than RockMass.MASSIF_GROUND off the cave's floor -- those behind the
## mouth first, then one beside it, the one whose land stands higher, and the corner between two taken; never
## one in front of a mouth, and no more than RockMass.MASSIF_CELLS. None for a cave drawn anywhere but in the
## world.
func cap_massif(cells: Array[Vector2i], mouths: Array[Dictionary]) -> Array[Vector2i]:
	var massif: Array[Vector2i] = []
	var layout: MapLayout = catalogue.layout
	if StringName(str(record.get("parent", MapLayout.WORLD))) != MapLayout.WORLD or not layout.has_land():
		return massif
	var placed: Transform3D = layout.frame_transform(space)
	var floor_height: float = cap_floor()
	var claims: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	# How far in front of the mouths a cell lies: above 0 in front of one, 0 beside, less behind.
	var ahead := func(cell: Vector2i) -> int:
		var most: int = -1 if not mouths.is_empty() else 0
		for mouth: Dictionary in mouths:
			var out: Vector2i = RockMass.CELL_STEPS[int(mouth["side"])]
			var off: Vector2i = cell - (mouth["cell"] as Vector2i)
			most = maxi(most, off.x * out.x + off.y * out.y)
		return most
	var land := func(cell: Vector2i) -> float:
		var there: Vector3i = cap_parent_cell(placed, cell)
		return layout.ground.at_cell(there) + there.z * Grid.LEVEL_HEIGHT
	var free := func(cell: Vector2i) -> bool:
		if cell in cells or cell in massif or int(ahead.call(cell)) > 0:
			return false
		var there: Vector3i = cap_parent_cell(placed, cell)
		if cap_cell(MapLayout.WORLD, there) != "":
			return false
		# A cell beside another place's cells is that place's to raise its rock over where its id is the lower: two rocks side
		# by side join over the cells between them as one hill, the cell raised once, not stacked (the rock lids' audit,
		# 2026-10-18: Mossy Cavern's and Watery Brown Cave's massifs took the same cells).
		for step: Vector2i in RockMass.CELL_STEPS:
			var claim: Variant = claims.get(there + Vector3i(step.x, step.y, 0))
			if claim != null and StringName(str(claim)) != space and SpaceSchema.precedes(layout, str(claim), str(space)) \
					and str(layout.space(StringName(str(claim))).get("icon", "")) == "cave":
				return false
		var kind: Color = LayoutLand.land_kind(layout, there)
		return kind.a < 0.05 and kind.b < 0.25 and absf(float(land.call(cell)) - floor_height) <= RockMass.MASSIF_GROUND
	var behind: Array[Vector2i] = []
	var beside: Array[Vector2i] = []
	for cell: Vector2i in cells:
		for side: int in range(4):
			var beyond: Vector2i = cell + RockMass.CELL_STEPS[side]
			if beyond in behind or beyond in beside or not free.call(beyond):
				continue
			if int(ahead.call(beyond)) < 0:
				behind.append(beyond)
			else:
				beside.append(beyond)
	# Where the land stands higher the hill goes on rising.
	beside.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return float(land.call(a)) > float(land.call(b)))
	for cell: Vector2i in behind + beside:
		if massif.size() >= RockMass.MASSIF_CELLS or (cell in beside and massif.size() > behind.size()):
			break
		massif.append(cell)
	for cell: Vector2i in cells:
		for corner: Vector2i in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var across := Vector2i(cell.x + corner.x, cell.y + corner.y)
			if massif.size() < RockMass.MASSIF_CELLS and Vector2i(across.x, cell.y) in massif and Vector2i(cell.x, across.y) in massif \
					and free.call(across):
				massif.append(across)
	return massif

## The cells of its own frame a natural miniature drawn smaller than the land (a chimney) raises its rock over besides its
## rooms', so that it stands as a crag of rock and not as a lone cell's pyramid: those behind the mouth first, then
## beside it, no more than RockMass.MASSIF_CELLS, none in front of a mouth. Its frame has nothing else in it.
func natural_massif(cells: Array[Vector2i], mouths: Array[Dictionary]) -> Array[Vector2i]:
	var massif: Array[Vector2i] = []
	var behind: Array[Vector2i] = []
	var beside: Array[Vector2i] = []
	for cell: Vector2i in cells:
		for side: int in range(4):
			var beyond: Vector2i = cell + RockMass.CELL_STEPS[side]
			if beyond in cells or beyond in behind or beyond in beside:
				continue
			var most: int = -1 if not mouths.is_empty() else 0
			for mouth: Dictionary in mouths:
				var out: Vector2i = RockMass.CELL_STEPS[int(mouth["side"])]
				var off: Vector2i = beyond - (mouth["cell"] as Vector2i)
				most = maxi(most, off.x * out.x + off.y * out.y)
			if most > 0:
				continue
			if most < 0:
				behind.append(beyond)
			else:
				beside.append(beyond)
	for cell: Vector2i in behind + beside:
		if massif.size() >= RockMass.MASSIF_CELLS or (cell in beside and massif.size() > behind.size()):
			break
		massif.append(cell)
	return massif

## The cell of the frame the miniature stands in that a cell of its own frame falls in, on the storey of its
## entrance: the frame's transform lifts it onto the land, which is no storey.
func cap_parent_cell(placed: Transform3D, flat: Vector2i) -> Vector3i:
	var there: Vector3 = placed * RectIndex.units(Vector3i(flat.x, flat.y, int(record.get("front_level", 0))))
	var lifted: float = float(record.get("land", 0.0)) + float(record.get("relief", 0.0))
	return Vector3i(roundi(there.x / Grid.SIZE), roundi(-there.z / Grid.SIZE),
		roundi((there.y - lifted) / Grid.LEVEL_HEIGHT))

## What stands in a cell of the frame the miniature stands in, for its rock: "room" where a room of that
## frame does -- not one of its own, nor of a space nested in it, which are the frame's too
## (MapLayout.realise()) -- "taken" where another space's footprint or model does, and "" where nothing does.
func cap_cell(parent: StringName, there: Vector3i) -> String:
	var layout: MapLayout = catalogue.layout
	for room: Variant in layout.rooms_at(parent, there):
		if not SpaceNesting.within(layout, layout.space_of(str(room)), space):
			return "room"
	var claim: Variant = SpaceNesting.footprints(layout, parent).get(there)
	if claim != null and StringName(str(claim)) != space:
		return "taken"
	if claim == null and not layout.cell_free(parent, there):
		return "taken"
	return ""

## How high the ground stands in a cell of the frame the miniature stands in, in that frame's units: the
## floor of the room standing there, the cave's own floor in its own cells, else the land.
func cap_ground(parent: StringName, there: Vector3i, standing: String, own: bool) -> float:
	var layout: MapLayout = catalogue.layout
	var storey: float = there.z * Grid.LEVEL_HEIGHT
	if not own and standing == "room":
		for room: Variant in layout.rooms_at(parent, there):
			if not SpaceNesting.within(layout, layout.space_of(str(room)), space):
				return storey + layout.ground.room_floor(str(room))
	if not own and parent == MapLayout.WORLD and layout.has_land():
		return storey + layout.ground.at_cell(there)
	return cap_floor()

## The cave's floor, on its entrance's storey, in the units of the frame the miniature stands in.
func cap_floor() -> float:
	var level: float = RectIndex.units(Vector3i(0, 0, int(record.get("front_level", 0)))).y
	return (catalogue.layout.frame_transform(space) * Vector3(0.0, level, 0.0)).y

## The colours of the room the space stands by: the palette of the room outside its way in (outside_room()).
func look() -> Dictionary:
	var outside: String = outside_room()
	var colours: Array = Palette.for_room(overlay.resolve(catalogue, outside) if catalogue.rooms.has(outside) else {})
	return {"tint": colours[0], "saturation": float(colours[1])}

## The scale the space's rooms are drawn at in the frame it stands in.
func drawn_scale() -> float:
	return float(record.get("scale", 1.0)) if display == "miniature" else 1.0

## The scale the space's own frame is drawn at in the window, which its lids, its rock and its masses stand
## in: drawn_scale(), and for a space nested in a miniature, times the scales of the miniatures round it.
func window_scale() -> float:
	# Its height's scale: a miniature stretched to fill its footprint (MapLayout.place()) is longer one way
	# than the other, and its height, and its people, keep the scale.
	return transform.basis.get_scale().y if display == "miniature" else 1.0

## Whether every room the miniature draws is built: the window builds them (MapLayout.realise()).
func complete() -> bool:
	return true

## Keeps the shapes of what stands in a room drawn `stretch` times longer east and north than it is, at
## the room's `scale`: the room itself is drawn so, what stands in it at its own shape where it stands, and as
## much smaller as the room's scale (docs/current/map-layout.md, "Rooms as rectangles"). A room a
## hand sized over several cells or into less than one (MapLayout.dims_of()), and a room of a miniature.
static func unstretch_by(view: MapRoomView, stretch: Vector2, scale: float = 1.0) -> void:
	# A room of steep country drawn as a mild miniature (ReliefScale, TODO R.2 L4-B) is drawn that much smaller east and
	# north (RectIndex.size_basis()) than the rectangle its caller passes (MapLayout.dims_of(), the cell): its contents
	# are turned back from the stretch it is drawn at. Its ground needs nothing here: it stands in the view's Ground, which
	# is drawn at the land's scale (MapRoomView.ground, R.3 P2) -- the floor, the faces, the ways up and down and the rest
	# of what meets the ground -- so that it fills the cell and meets the land at the cell's edge as before. (Until R.3 P2
	# the ground's pieces were built at the room's scale and drawn back out here one by one, by name, and the ways, the
	# steep marks and the faces' own shapes stayed at the room's scale: the audit's class e.)
	var relief: float = view.ground_facts.relief_scale
	var back: Basis = RectIndex.shape_back(stretch, scale, relief)
	if back == Basis.IDENTITY:
		return
	var things: Array[Node3D] = []
	var props := view.get_node_or_null("Props") as Node3D
	if props != null:
		for child: Node in props.get_children():
			if child is Node3D:
				things.append(child as Node3D)
	# The mobs that in theory belong in it (RoomMobs) keep their shape and are drawn at the room's scale, as its props.
	var mobs := view.get_node_or_null("Mobs") as Node3D
	if mobs != null:
		# Stood later, when the room first comes into view (RoomMobs.stand()): each then takes this.
		mobs.set_meta("back", back)
	# The ways up and down, and their lids, keep their shape in a room drawn stretched, and are drawn at its scale; a mild
	# miniature's stand on its ground at the land's scale (MapRoomView.ground), and their lids with them. A ledge (a way
	# on a side, up the face to the room beside: RoomWays.is_ledge()) is ground too: laid from the side in, the whole
	# rise between the two floors, it is drawn stretched with the room's ground and at the floors' heights. Kept to its
	# shape at the room's scale it was squeezed off the side and short of the floor over it: the marble stair of the
	# Threshold of Moria (16350, 0.625 of a cell, drawn at 0.79) stopped 0.96 under the terrace of The Great Gates and
	# its lip hung over the stair (the user, 2026-10-15, MAPEDIT.13).
	if relief >= 1.0:
		for direction: String in view.stair_frames:
			things.append(view.stair_frames[direction])
	for child: Node in view.get_children():
		var name: String = str(child.name)
		if child is Node3D and name.begins_with("Hatch_") and relief >= 1.0:
			things.append(child as Node3D)
		# The warning post of a way to death (RoomExits.stand_death_post()) and the road signs (stand_signs()) keep their shape where they stand.
		if name.begins_with("ExitWarning_") or name.begins_with("ExitManner_") or name.begins_with("ExitSign_"):
			var post := child.get_node_or_null(RoomExits.POST_NAME) as Node3D
			if post != null:
				things.append(post)
			var marks := child.get_node_or_null("Marks")
			if marks != null:
				for road: Node in marks.get_children():
					if road is Node3D and str(road.name).begins_with(RoomExits.SIGN_PREFIX):
						things.append(road as Node3D)
		# A street's fronts and what a settlement leaves in it, one by one where they stand.
		if name in ["Frontage", "TownProps"]:
			for piece: Node in child.get_children():
				if piece is Node3D:
					things.append(piece as Node3D)
	# The turn back is the view's own axes', taken into each thing's parent's frame: a way's pieces stand in its well, turned to
	# its facing (MapRoomView.build_vertical_exit()), and the stretch turned back along the well's own axes doubled a flight
	# turned a quarter in a room three cells long, 12 units of stair along the field beside it (96836, 8037; the user, 2026-10-18).
	for thing: Node3D in things:
		var carry := Basis.IDENTITY
		var walk: Node = thing.get_parent()
		while walk != null and walk != view:
			if walk is Node3D:
				carry = (walk as Node3D).basis * carry
			walk = walk.get_parent()
		var way := thing.get_node_or_null("Way") as Node3D   # a way's frame turns back about its way's pivot, not its origin (2733's tree stood 2.5 off)
		var pivot: Vector3 = thing.position + thing.basis * way.position if way != null else Vector3.ZERO
		thing.basis = carry.inverse() * (DeckShape.turned(thing, carry, back) if thing.get_parent() == props else back) * carry * thing.basis
		if way != null: thing.position = pivot - thing.basis * way.position
	for child: Node in view.get_children():
		var patch := child as MultiMeshInstance3D
		if patch == null or patch.multimesh == null:
			continue
		# The patch's own, so that a room drawn elsewhere at full size keeps its plants as they are. Made
		# afresh rather than duplicated: a duplicate is handed its buffer before its size.
		var source: MultiMesh = patch.multimesh
		var plants := MultiMesh.new()
		plants.transform_format = source.transform_format
		plants.use_colors = source.use_colors
		plants.use_custom_data = source.use_custom_data
		plants.mesh = source.mesh
		plants.instance_count = source.instance_count
		for i: int in range(source.instance_count):
			var placed: Transform3D = source.get_instance_transform(i)
			plants.set_instance_transform(i, Transform3D(back * placed.basis, placed.origin))
			if source.use_colors:
				plants.set_instance_color(i, source.get_instance_color(i))
			if source.use_custom_data:
				plants.set_instance_custom_data(i, source.get_instance_custom_data(i))
		patch.multimesh = plants

## Where one of the miniature's rooms stands in its own frame, in its own units (MapLayout.authored_placement()):
## what its lids, its rock and its ground measure against.
func room_placement(id: String) -> Transform3D:
	return RectIndex.authored_placement(catalogue.layout, id)

## Follows the body, with `current` the room it stands in: the storeys drawn (MapLayout.shown_storeys()), and
## the rooms of the miniature drawn with them, which its lids stand over. Outside the miniature the entrance's
## storey is drawn. Inside, on a storey at or over the entrance's the storeys from the entrance's up to the
## body's are; on one under it only the body's is, and nothing over it -- no storey, no lid, no ground of the
## footprint -- so that the cellar is seen from over it, the world round it drawn as it was.
func follow(current: String) -> void:
	if display != "miniature":
		return
	var layout: MapLayout = catalogue.layout
	var entrance: int = int(record.get("front_level", 0))
	var shown: Vector2i = Storeys.shown_storeys(layout, space, current) + Vector2i.ONE * entrance
	body_room = current if catalogue.rooms.has(current) and layout.space_of(current) == space else ""
	if shown == levels and _followed:
		return
	_followed = true
	levels = shown
	wanted.clear()
	for level: int in range(shown.x, shown.y + 1):
		wanted.append_array(SpaceNesting.members_at(layout, space, level))
	wanted = wanted.filter(func(id: String) -> bool: return catalogue.drawn(id))
	# The lids stand over the highest storey drawn.
	for key: String in roofs:
		remove_child(roofs[key])
		roofs[key].queue_free()
	roofs.clear()
	for id: String in wanted:
		add_lid_for(id)
	var entrance_drawn: bool = shown.x <= entrance and entrance <= shown.y
	for mass: Node3D in masses:
		mass.visible = entrance_drawn
	if ground != null:
		ground.visible = entrance_drawn

## Which of the miniature's rooms, and of it and its nested spaces, were drawn when it was built
## (LocalSpaces.drawn_signature()): built again when that changes.
var drawn_signature: int = 0

## Whether follow() has run once: the lids are built there.
var _followed: bool = false

## Whether the miniature draws only a storey under its entrance's, with the body in its cellar.
func cellar_only() -> bool:
	return display == "miniature" and levels.y < int(record.get("front_level", 0))

## Opens the ground of the footprint over a space nested in the miniature, or closes it again: while
## the nested one draws only its cellar (cellar_only()), the ground over it would cover it, as its own
## ground would (follow()). `nested` is that space as MapLayout.space() describes it.
func open_ground(nested: Dictionary, open: bool) -> void:
	if ground == null:
		return
	for piece: Node in ground.get_children():
		var part := piece as Node3D
		if part != null and covers(nested, ground.transform * part.position):
			part.visible = not open

## Whether the cell of ground whose middle is `at`, in the units of a space's parent, lies over any
## of the space's footprint -- all of it, for a footprint inside its front room.
static func covers(space_record: Dictionary, at: Vector3) -> bool:
	var centre: Vector3 = space_record.get("footprint_centre", Vector3.INF)
	var size: Vector2 = LayoutPlacement.fit_units(space_record, Vector2.ZERO)
	var reach: float = maxf(size.x, size.y) * 0.5 + Grid.SIZE * 0.5
	return absf(at.x - centre.x) < reach and absf(at.z - centre.z) < reach \
		and absf(at.y - centre.y) < Grid.LEVEL_HEIGHT * 0.5

## The room of a miniature the body has come into (MapWindow.welcome_body()): lit as the window's rooms are,
## its lamp's reach -- and the daylight in a cave's mouth -- at the room's scale, and its exit labels shown.
static func welcome(view: MapRoomView, scale: float) -> void:
	RoomExits.set_exit_labels_visible(view, true)
	# The daylight in a cave's mouth, as the window's own cave rooms have it.
	view.build_mouth_lights(scale)
	if view.has_node("RoomLamp"):
		return
	view.miniature = false
	view.build_lamp()
	view.miniature = true
	var lamp: OmniLight3D = view.get_node_or_null("RoomLamp")
	if lamp != null:
		# Its reach is in the world's units, over a room drawn at its scale and stretched over its rectangle.
		var stretched: Vector3 = view.transform.basis.get_scale()
		lamp.scale = Vector3(1.0 / maxf(stretched.x, 0.01), 1.0, 1.0 / maxf(stretched.z, 0.01))
		# Its height and reach as build_lamp() gave them (a roofed room's, or the lamp its words name), at the scale.
		lamp.position.y *= scale
		lamp.omni_range *= scale

## The room the body has left: its lamp and any daylight at its mouth out, and its labels off again.
static func leave(view: MapRoomView) -> void:
	RoomExits.set_exit_labels_visible(view, false)
	for light: Node in view.get_children():
		if light.name == "RoomLamp" or str(light.name).begins_with("MouthLight"):
			view.remove_child(light)
			light.queue_free()

## The closed building masses of a miniature: in the cells of its storey that a room of it stood in
## and left -- a house nested in a town, drawn from inside the town only -- where the town's streets
## flank them (MapLayout.holes), as the window stands them in its own frame. Without them a town's
## miniature showed a gap wherever one of its houses is a space of its own.
func build_masses() -> void:
	var level: int = int(record.get("front_level", 0))
	for cell: Vector3i in SpaceNesting.holes(catalogue.layout, space):
		if cell.z != level or not catalogue.discovery.hole_drawn(catalogue, space, cell):
			continue
		var mass := Node3D.new()
		mass.name = "VacatedMass_%d_%d_%d" % [cell.x, cell.y, cell.z]
		mass.set_meta("origin", "vacated")
		mass.set_meta("evidence", "a room of %s stood in this cell and is drawn with a space nested in it" % space)
		add_child(mass)
		mass.position = RectIndex.units(cell)
		var flank: String = ""
		var flanking: Array = []
		for side: int in range(4):
			for room: String in catalogue.layout.rooms_at(space, cell + Grid.OFFSETS[side]):
				flanking.append(room)
				if flank.is_empty():
					flank = room
		var colours: Array = Palette.for_room(overlay.resolve(catalogue, flank) if not flank.is_empty() else {})
		var tint: Color = (colours[0] as Color).lerp(Color.WHITE, 0.35)
		var walls := MeshInstance3D.new()
		walls.name = "Walls"
		var box := ShapeLibrary.make_box(Vector3(Grid.SIZE - 0.1, MapRoof.BASE, Grid.SIZE - 0.1))
		walls.mesh = box
		walls.position = Vector3(0.0, MapRoof.BASE * 0.5, 0.0)
		walls.material_override = Palette.shade(null, tint * Color(0.82, 0.78, 0.72), 1.0, 0.0, Palette.DETAIL_ROCK)
		mass.add_child(walls)
		var eaves: Array = []
		var own: Array[Vector3i] = [cell]
		for side: int in range(4):
			eaves.append(buildings.eave_reaches(cell + Grid.OFFSETS[side], own, space) if buildings != null else true)
		var roof := MapRoof.new()
		roof.map_catalogue = catalogue
		roof.map_overlay = overlay
		mass.add_child(roof)
		roof.build({"rooms": [], "cells": [cell], "anchor": "hole:%d:%d:%d" % [cell.x, cell.y, cell.z], "ridge_x": true,
			"place": MapRoof.flank_place(catalogue, overlay, flanking), "capped": [false], "eaves": [eaves]}, {"tint": colours[0], "saturation": float(colours[1]),
			"roof": Color(0.63, 0.47, 0.33) * tint, "gable": Color(0.58, 0.53, 0.45) * tint})
		masses.append(mass)

## A miniature's room's labels: off, but for a DEATHTRAP marker, drawn the size it is anywhere, the exit
## labels, which the window shows in the room the body is in, and the arrow over a way up or down (its meta
## `way_arrow`, MapRoomView.build_vertical_exit()), which is often all that shows the way (FIX.217: open water, the
## Shallow Gulf's way down).
static func quiet_labels(view: MapRoomView, scale: float) -> void:
	for node: Node in view.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label in view.exit_labels or label.has_meta(&"way_arrow"):
			continue
		if label.text == "DEATHTRAP":
			var stretched: Vector3 = view.transform.basis.get_scale()
			label.scale = Vector3(1.0 / maxf(stretched.x, 0.01), 1.0, 1.0 / maxf(stretched.z, 0.01))
		else:
			label.visible = false

## A miniature's model (its hand `model`, the res:// path of a .glb: OverlaySchema.valid_model()): the place as it
## looks from outside, standing over its own rooms where they are, in place of their lids (add_lid_for()) and of the
## rock over a cave (build_cap()). It comes off while the body is in one of the place's rooms, which are then seen as
## they are, and is see-through while it stands between the camera and the body (update_lids()). The user,
## 2026-10-08, of the Prancing Pony: "place the render, but hide it when people enter it, as a miniature? Do we even
## have such a mode?" Fitted to the place's footprint, its front (+Z in the file) to the room the place is entered
## from, as a portal's model is (PortalIcon.place_model()). No shell, and the lids as ever, where the file does not load.
var shell: PortalIcon = null

func build_shell() -> void:
	var path: String = str(record.get("model", ""))
	if path.is_empty() or path == EntranceModels.BUILT:
		return
	var layout: MapLayout = catalogue.layout
	var size: Vector2 = LayoutPlacement.fit_units(record, Vector2.ONE * Grid.SIZE)
	var quarter: bool = posmod(roundi(LayoutPlacement.fit_facing(record) / 90.0), 2) == 1
	var made := PortalIcon.new()
	made.name = "Shell"
	made.space = space
	add_child(made)
	# This root stands at the rooms' frame (frame_transform()); the model on the footprint, as a portal's does.
	made.transform = layout.frame_transform(space).affine_inverse() * RectIndex.footprint_transform(layout, space)
	var deep: float = size.x if quarter else size.y
	# A hand's `model_height` caps it: Bree's gate tower, twice as tall as wide, stood 65 high on its 32 wide footprint.
	var tallest: float = float(record.get("model_height", INF))
	# A hand's `model_scale` draws it that much larger than its footprint, its front still on the footprint's front (the
	# shift below): the Decaying Tower by the camp on the Road to Fornost, "a bit bigger than usual" (MAPEDIT.28).
	var grown: float = float(record.get("model_scale", 1.0))
	if not made.place_model(path, (size.y if quarter else size.x) * grown, deep * grown, tallest, 0.0, false, "Shell"):
		remove_child(made)
		made.free()
		return
	HillDoor.bank_shell(made, path, (size.y if quarter else size.x) * grown, deep * grown, catalogue, overlay, outside_room(), float(look()["saturation"]))
	# A model less deep than the footprint stands with its front on the footprint's front, towards the room the place
	# is entered from (place_model() turned the file's front, +Z, to -Z): the inn on the street, its yard behind it.
	var shift := Vector3(0.0, 0.0, -deep * 0.5 - made.extent.position.z)
	made.position += made.transform.basis * shift
	# A hand's `model_shift`, in the place's own frame (this root's): Bree's gate tower towards the wall's corner.
	var moved: Vector2 = record.get("model_shift", Vector2.ZERO)
	made.position += Vector3(moved.x, 0.0, moved.y)
	# The ground it stands on: the footprint in the ground of the room the place is entered from, since the rooms
	# under the model, their floors with them, are not drawn while it stands (update_lids()). Without it the rooms'
	# place showed as a dark hole before and behind the model.
	var plate := MeshInstance3D.new()
	plate.name = "ShellGround"
	var plane := ShapeLibrary.make_plane(Vector2(size.y if quarter else size.x, deep))
	plate.mesh = plane
	plate.position = Vector3(0.0, 0.03, 0.0) - shift
	var ground: Color = GroundEdges.ground_colour(catalogue, overlay, outside_room()) if catalogue.rooms.has(outside_room()) \
		else Color(str(GroundModel.COLOURS["CITY"]))
	plate.material_override = Palette.shade(null, ground, float(look()["saturation"]), 0.0, Palette.DETAIL_NONE)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.add_child(plate)
	made.set_meta("shell", true)
	shell = made

## The shell standing or off, and the rooms under it not drawn or drawn, by where the body is alone: no camera in
## it, so that a window stands the same whether or not its lids were ever looked at (update_lids()). The rooms under a
## standing shell are not drawn: their walls stood out before and behind a model that is not the rooms' own shape
## (the Prancing Pony's, 18 deep on rooms 32 deep). MapWindow asks hides() wherever it shows a room, and calls this
## when it builds or wakes the root and when the body moves; the window made afresh beside a kept one
## (tests/instance_cache_smoke.gd) showed the five rooms the game's window hid, while the hiding lived in the lids' pass.
func apply_shell(current: String) -> void:
	if shell == null:
		return
	var inside: bool = under_shell(current)
	shell.visible = not inside
	if window == null:
		return
	for id: String in wanted:
		var view: MapRoomView = window.views.get(id)
		if view != null and view.is_inside_tree():
			view.visible = inside and window.details_shown

## Whether the room `id` is one this root's standing shell hides while the body is in `current` (apply_shell()).
func hides(id: String, current: String) -> bool:
	return shell != null and id in wanted and not under_shell(current)

## Whether the body stands in a room this root draws under its shell: the place's own, or a place's nested in it.
func under_shell(current: String) -> bool:
	if shell == null or current.is_empty() or not catalogue.rooms.has(current):
		return false
	return SpaceNesting.within(catalogue.layout, catalogue.layout.space_of(current), space)

## The lid over the building a miniature room belongs to, once, built from the map as the window
## builds its lids, and measured against whichever of its rooms are built.
func add_lid_for(id: String) -> void:
	var key: String = buildings.key_of(id) if buildings != null else ""
	# Under the place's own model (build_shell()) no building of it has a lid: the model is its roofs. Nor has a
	# natural place (NaturalSpace): its rock is.
	if key.is_empty() or shell != null or natural:
		return
	if not roofs.has(key):
		# Over the highest storey the miniature draws, as the window roofs the storey it draws.
		var cluster: Dictionary = MapBuildings.on_level(buildings.building(key), levels.y, levels.y, catalogue.layout)
		if cluster.is_empty():
			return
		var roof := MapRoof.new()
		roof.framed = true
		roof.map_catalogue = catalogue
		roof.map_overlay = overlay
		add_child(roof)
		# In the miniature's own frame, where its buildings are grouped (MapBuildings, MapLayout.space_of()).
		roof.position = RectIndex.units(RectIndex.authored_cell(catalogue.layout, str(cluster["anchor"])))
		var colours: Array = Palette.for_room(overlay.resolve(catalogue, str(cluster["anchor"])))
		var wash: Color = (colours[0] as Color).lerp(Color.WHITE, 0.5)
		roof.build(cluster, {"tint": colours[0], "saturation": float(colours[1]),
			"roof": Color(0.63, 0.47, 0.33) * wash, "gable": Color(0.58, 0.53, 0.45) * wash})
		fit_lid(roof, cluster)
		roofs[key] = roof
		if window != null:
			WindowRoofs.follow_turf_walls(window, roof, window.current in roof.rooms)
	# Measured against the walls of its rooms, which the window builds.
	if window != null:
		roofs[key].fit(window.views, catalogue)

## A lid over rooms the window draws in its own frame (a realised miniature's, MapLayout.realised()) is laid as the
## window lays its own lids (LidPlacement.lid_transform(), MAPEDIT.14 and FIX.75): at its rooms' drawn scale in height and
## fitted to their drawn rectangles, not at a whole cell's size from the cluster anchor's authored cell. FIX.179: Elsurion's
## Chamber (110069), drawn at half a cell in the keep of the Bees' Garden (keep:105226), had a lid of a whole cell, 9.3
## past its east and south walls and 2.35 over them. A miniature whose rooms stand in its own frame keeps its lid.
func fit_lid(roof: MapRoof, cluster: Dictionary) -> void:
	var anchor: String = str(cluster["anchor"])
	if window == null or not catalogue.layout.realised(anchor) or catalogue.layout.frame_of(anchor) != window.active_frame:
		return
	var placed: Transform3D = LidPlacement.lid_transform(catalogue.layout, cluster, window.active_frame, window.origin)
	# On the cluster anchor's floor as the window draws it: the cluster's cells are the miniature's authored ones, whose storeys
	# the realised rooms do not keep (lid_transform() fits them across, not up).
	placed.origin.y = RectIndex.room_transform(catalogue.layout, anchor, window.active_frame, window.origin).origin.y
	roof.transform = transform.affine_inverse() * placed

## The ground of the footprint where it has cells of its own, in the parent's units: one floor a
## cell in its room outside's terrain, with a road across it towards each side where a road leads over
## into the space. None inside the room outside, nor in a frame with a FrameLand: that is its ground, as the world's land (MAPEDIT.766).
## Whether the footprint of the space `record` lays its own flat ground at its way in (build_ground()). Never a cave's: its mouth stands
## in the world's land the bake laid or left (CaveMouth.build_cave(): the laid frame, or the closed rock on the land as it is), and a flat
## plate there lay as a dark rectangle with straight edges on the grass before the rock (FIX.548, 106051 W, re-picture 2026-12-02).
## A miniature's ground (its rooms drawn in place) is not its way in: it keeps it.
static func lays_footprint_ground(record: Dictionary, shown_as: String = "portal") -> bool:
	return shown_as == "miniature" or str(record.get("icon", "")) != "cave"

func build_ground() -> void:
	if not lays_footprint_ground(record, display) or bool(record.get("inside", true)) or outside_room().is_empty() or not catalogue.discovery.space_drawn(catalogue, space) \
			or (StringName(record["parent"]) != MapLayout.WORLD and FrameLandFile.has(StringName(record["parent"]))):
		return
	var layout: MapLayout = catalogue.layout
	var outside: String = outside_room()
	# A miniature drawn in the world stands on the world's land, which runs on over the part of its footprint no
	# room of it covers and meets its rooms along a wandering line (WorldTerrain.build_mask_base()), as it meets
	# any room: this ground was a flat rectangle with straight edges there (TODO FIX.18), and hid nothing of a room
	# not yet entered with Discovery mode on, where the land was cut away (FIX.12). In an instance, which has no
	# land of the world, the footprint keeps its ground, and so does a miniature with a cellar (stands_on_land()).
	if display == "miniature" and GroundEdges.stands_on_land(layout, space):
		return
	# A model that is its own ground where the land is cut away under it (GroundEdges.cuts_land(): Rivendell's valley) lays none,
	# and nor does one laid on the land (`footing` draped: Fornost's Old Castle on its hill), which a flat plate covered like a cloth.
	if GroundEdges.cuts_land(layout, space) or str(record.get("footing", "")) == "draped":
		return
	var parent: StringName = record["parent"]
	# In the parent's own frame, which a miniature the space is nested in keeps for authoring.
	var outside_cell: Vector3i = RectIndex.authored_cell(layout, outside)
	var fit: Dictionary = record["front_fit"]
	var centre: Vector2 = fit["at"]
	var half: Vector2 = (fit["size"] as Vector2) * 0.5
	ground = Node3D.new()
	ground.name = "Ground"
	add_child(ground)
	# In the parent's units whatever this node is scaled and turned by.
	var placed: Transform3D = layout.frame_transform(space) if display == "miniature" else RectIndex.footprint_transform(layout, space)
	ground.transform = placed.affine_inverse()
	var terrain: String = GroundEdges.ground_terrain(catalogue, record, outside)
	var tint := Color(str(MapRoomView.COLORS.get(terrain, "73796c"))) if GroundEdges.stated_ground(record) \
		else Color(str(overlay.resolve(catalogue, outside).get("ground_color", MapRoomView.COLORS.get(terrain, "73796c"))))
	# The ground leaves open the squares the miniature's own rooms stand on, level with it or sunk under
	# it -- a pit of an open space -- stretched as they are drawn: their floors lay a hundredth of a unit
	# over it, too close for the depth buffer of a real card, and the two fought in stripes across every
	# room of a cave or a patch drawn in place. A room raised over it keeps the ground under it.
	var holes: Array[Rect2] = []
	if display == "miniature":
		for id: String in wanted:
			if layout.ground.entrance_lift(id) > MapElevation.SAME:
				continue
			# Over its rectangle in the miniature's own frame (RectIndex.authored_rect()).
			var size: Vector2 = RectIndex.authored_rect(layout, id).size
			var middle: Vector3 = room_placement(id).origin - Vector3.UP * layout.ground.entrance_lift(id)
			var reach := Vector3(size.x * Grid.SIZE * 0.5 - GROUND_TUCK, 0.0, size.y * Grid.SIZE * 0.5 - GROUND_TUCK)
			var low := Vector2(INF, INF)
			var high := Vector2(-INF, -INF)
			for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
				var at: Vector3 = placed * (middle + corner * reach)
				low = low.min(Vector2(at.x, at.z))
				high = high.max(Vector2(at.x, at.z))
			holes.append(Rect2(low, high - low))
	# A portal's footprint in the world meets the land round it along the land's own wandering line, not along
	# its cells' straight sides (blends_with_land()): each cell's ground gives way towards a side the land lies
	# across as a room's does (GroundEdges.land_sides()), round its corners too, and its rim comes down or up to
	# the land's height there, so the land and the footprint's own ground meet at one height and one line.
	var blend: bool = display != "miniature" and GroundEdges.blends_with_land(layout, space)
	var claimed: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD) if blend else {}
	var cells: Array[Vector3i] = []
	if record.has("cells"):
		# Standing in its own rooms' cells (MapLayout.place_in_own_cells()), it lays its ground in those
		# alone: the rest of the rectangle round them is the parent's rooms.
		cells.assign(record["cells"])
	else:
		for y: int in range(floori(centre.y - half.y + 0.5), ceili(centre.y + half.y - 0.5) + 1):
			for x: int in range(floori(centre.x - half.x + 0.5), ceili(centre.x + half.x - 0.5) + 1):
				cells.append(Vector3i(x, y, outside_cell.z))
	# A miniature with a ground of its own (a cellar) lays it only in the cells its rooms take, on any storey (FIX.662,
	# LayoutLand.ground_cells(), the one rule the land's cut and the bake read): the rest of its box is the world's land, not a
	# slab with no walls (A Musty Old Room's south-west corner, FIX.653).
	cells = LayoutLand.ground_cells(layout, space, cells)
	# The roads across its cells as the land paints them (GroundEdges.foot_roads(), GroundRaster.Base.add_foot()): one
	# source for both, so the land's road and the footprint's meet. Their styles from the rooms they come from.
	var roads: Dictionary = {} if display == "miniature" \
		else GroundEdges.foot_roads(layout, cells, GroundEdges.data_roads(catalogue, overlay.data), parent)
	var level: float = float(record.get("land", 0.0)) + GROUND_DROP
	# Seated on the land (FIX.36 (3), the user, 2026-10-03: "Seat it on the land", as miniatures are, FIX.18; one rule
	# for every entrance, tools/world_bake.py's): a footprint whose level stands more than a storey off the land drawn
	# over its cells lies on that land, its model on it, rather than level at its space's height over it.
	var memo: Dictionary = {}
	var seated: bool = blend and seated_space(layout, space, memo)
	for cell: Vector3i in cells:
		# The land draws the ground of a cell it owns (one ground, 2026-10-17 part D): no square of the footprint's own over it, which
		# stood as "a pale square patch" round the hut west of 8344 (review 2026-10-18 point 11).
		if parent == MapLayout.WORLD and display != "miniature" and layout.ground.owns(Vector2i(cell.x, cell.y)):
			continue
		var widths := Vector4.ZERO
		var styles := Vector4.ZERO
		var painted: Color = roads.get(cell, Color(0, 0, 0, 0))
		for side: int in range(4):
			if painted[side] <= 0.0:
				continue
			widths[side] = painted[side]
			for room: String in layout.rooms_at(parent, cell + Grid.OFFSETS[side]):
				var road: Dictionary = MapPresentation.road(catalogue, overlay, room, Grid.SIDES[(side + 2) % 4], true)
				if not road.is_empty():
					styles[side] = float(MapTerrain.STYLE_IDS[road["style"]])
		var middle: Vector3 = RectIndex.units(cell)
		var parts: Array[Rect2] = [Rect2(middle.x - Grid.SIZE * 0.5, middle.z - Grid.SIZE * 0.5, Grid.SIZE, Grid.SIZE)]
		for hole: Rect2 in holes:
			var left: Array[Rect2] = []
			for part: Rect2 in parts:
				left.append_array(less(part, hole))
			parts = left
		var sides := Vector4.ZERO
		var rim := PackedFloat32Array()
		var grounds := PackedColorArray()
		if blend:
			sides = GroundEdges.land_sides_of(layout, cell, claimed)
			# Towards a room or another footprint it meets as one ground (GroundEdges.join() GROUND, landing L2): the
			# rooms' colour warp runs on across the side (cell_grounds) and its rim eases to their height there.
			# Towards a room or another footprint across a straight side whose ground lies under this one's there, it comes
			# down to that ground (`lower`, across_level()): a room's soil skirt hangs only from a floor over what is across,
			# and a footprint has none, so the step down from a footprint's ground was left open -- 2547805's cave mouth
			# stood 25 over patch:mume:15758418 beside it, the "jagged mass ending in spikes" of FIX.36 (3).
			var targets: Array[PackedFloat32Array] = []
			var lower: Array[PackedFloat32Array] = []
			var joined: bool = false
			for side: int in range(4):
				targets.append(PackedFloat32Array())
				lower.append(PackedFloat32Array())
				if sides[side] > 0.5:
					continue
				var across: Array = GroundEdges.owner(catalogue, cell + Grid.OFFSETS[side], memo)
				if int(across[0]) == GroundEdges.FOOT and StringName(str(across[1])) == space:
					continue
				if GroundEdges.join(catalogue, overlay, cell, side, memo) != GroundEdges.GROUND:
					if int(across[0]) in [GroundEdges.ROOM, GroundEdges.FOOT]:
						for k: int in range(RIM_STEPS + 1):
							lower[side].append(across_level(catalogue, across, cell, side, -8.0 + 16.0 * k / RIM_STEPS, memo) - level)
						joined = true
					continue
				for k: int in range(RIM_STEPS + 1):
					targets[side].append(GroundEdges.join_level(catalogue, overlay, cell, side, -8.0 + 16.0 * k / RIM_STEPS, memo) - level)
				joined = true
			grounds = GroundEdges.foot_cell_grounds(catalogue, overlay, space, cell, memo)
			if sides != Vector4.ZERO or joined or seated:
				rim = edge_heights(layout, cell, sides, targets, level, lower, seated)
		for part: Rect2 in parts:
			if part.size.x < 0.02 or part.size.y < 0.02:
				continue
			var piece: MeshInstance3D = ground_piece(cell, tint, GroundEdges.TYPES.get(terrain, 0), widths, styles,
				Rect2(part.position - Vector2(middle.x, middle.z), part.size) if not holes.is_empty() else Rect2(), sides, rim, grounds)
			# On the land where the space stands in the world (MapLayout.place()).
			piece.position.y += float(record.get("land", 0.0))
			ground.add_child(piece)
	# A seated footprint's model stands on its ground at its middle, GROUND_DROP over it as it stood on the level ground.
	# One a hand stood on its front room's floor (its front Portal's `stands`: "room", SpaceSchema) stays there, on a foot of rock
	# down to that ground (build_foot()).
	# A model of the land is seated by ModelFooting (Placement: LEVEL, or at its front room's floor with one foot of rock), not here.
	if seated and icon != null and not ModelFooting.applies(self):
		if str(record.get("stands", "")) == "room":
			build_foot(layout, placed)
		else:
			icon.position.y += seat_of(layout, placed, level)

## How far the foot of rock under a model stood on its front room's floor (build_foot()) reaches out past the model
## at its top, how far it leans out for every unit it falls and the most it does, and how far under the land it ends.
const FOOT_OUTSET: float = 0.3
const FOOT_BATTER: float = 0.1
const FOOT_REACH: float = 1.2
const FOOT_SINK: float = 0.8
## The model of the foot (NatureKit; the Meshy kit night-generated's crag), and where its flat top shelf lies in its
## box seen from above, as shares of the box from its low corner (measured off the model: the shelf is 0.62 of its
## width and 0.69 of its depth, off its middle).
const FOOT_PIECE: String = "night_crag_foot"
const FOOT_SHELF := Rect2(0.265, 0.13, 0.621, 0.687)

## The foot of rock under the model of a footprint a hand stood on its front room's floor (its front Portal's `stands`: "room") while
## the land of its own cells lies more than a storey under that floor (seated_space()): from the model's foot, and from
## the footprint's front, where the room it is entered from ends, down to the lowest land under it, leaning out as it
## falls, in the rock of the caves' caps (RockMass.ROCK_TONE). The user, 2026-10-08, of the Dwarven Guard Tower east of
## End of the Worn Trail, seated on the river's bank 9 under the trail: "which somehow dropped down quite a bit", "I
## would Raise the level of the room with the tower" (TODO MAPEDIT.18). Without it the model stood in the air, which is
## what seating was made against (FIX.36 (3)); the footprint's ground stays on the land round the foot. A piece of the
## model's (it fades and hides with it), not of what the model occupies (`extent`).
func build_foot(layout: MapLayout, placed: Transform3D) -> void:
	var footprint: Vector2 = LayoutPlacement.fit_units(record, Vector2.ZERO)
	var box: AABB = icon.transform * icon.extent
	var low := Vector2(maxf(box.position.x - FOOT_OUTSET, -footprint.x * 0.5), -footprint.y * 0.5)
	var high := Vector2(minf(box.end.x + FOOT_OUTSET, footprint.x * 0.5), minf(box.end.z + FOOT_OUTSET, footprint.y * 0.5))
	# The lowest land under it, off the space's level, where the foot ends at its full lean.
	var lowest: float = 0.0
	for j: int in range(5):
		for i: int in range(5):
			var local := Vector3(lerpf(low.x - FOOT_REACH, high.x + FOOT_REACH, i / 4.0), 0.0, lerpf(low.y, high.y + FOOT_REACH, j / 4.0))
			var at: Vector3 = placed * local
			lowest = minf(lowest, TerrainFacts.land_between(layout, Vector2(at.x / Grid.SIZE, -at.z / Grid.SIZE)) - LAND_UNDER - float(record.get("land", 0.0)))
	var depth: float = -lowest + FOOT_SINK
	var lean: float = minf(depth * FOOT_BATTER, FOOT_REACH)
	var top: float = box.position.y + GROUND_DROP
	# The front stands upright against the room it is entered from; the other three sides lean out.
	var upper: Array[Vector3] = [Vector3(low.x, top, low.y), Vector3(high.x, top, low.y), Vector3(high.x, top, high.y), Vector3(low.x, top, high.y)]
	var under: Array[Vector3] = [Vector3(low.x - lean, top - depth, low.y), Vector3(high.x + lean, top - depth, low.y),
		Vector3(high.x + lean, top - depth, high.y + lean), Vector3(low.x - lean, top - depth, high.y + lean)]
	# A crag of rock with a flat top where the model is installed (FOOT_PIECE, the models night, 2026-10-09: the foot
	# was "a plain grey block"): its top shelf laid under the model, from the footprint's front back, its skirt of
	# ledges and fallen boulders spreading out past it, stretched down to the land. The block below without it.
	var crag: Mesh = NatureKit.mesh(FOOT_PIECE)
	if crag != null:
		var shape: AABB = crag.get_aabb()
		var across: float = (high.x - low.x) / (FOOT_SHELF.size.x * shape.size.x)
		var along: float = (high.y - low.y) / (FOOT_SHELF.size.y * shape.size.z)
		var down: float = depth / shape.size.y
		var seat := Vector3(low.x - (shape.position.x + FOOT_SHELF.position.x * shape.size.x) * across, top - shape.end.y * down,
			low.y - (shape.position.z + FOOT_SHELF.position.y * shape.size.z) * along)
		var rock: ShaderMaterial = Palette.shade(crag.surface_get_material(0) as StandardMaterial3D, look()["tint"] as Color, float(look()["saturation"]))
		icon.add_piece(crag, icon.transform.affine_inverse() * Transform3D(Basis.from_scale(Vector3(across, down, along)), seat), rock, Placement.FOOT)
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for corner: Vector3 in [upper[0], upper[1], upper[2], upper[0], upper[2], upper[3]]:
		tool.add_vertex(corner)
	for side: int in range(4):
		var next: int = (side + 1) % 4
		for corner: Vector3 in [upper[side], under[side], under[next], upper[side], under[next], upper[next]]:
			tool.add_vertex(corner)
	tool.generate_normals()
	icon.add_piece(tool.commit(), Transform3D(icon.transform.affine_inverse()), PortalIcon.plain_material((look()["tint"] as Color) * RockMass.ROCK_TONE), Placement.FOOT)

## How far a footprint's level may stand off the land drawn over its cells before its ground is seated on that land
## (build_ground()): a storey, as tools/world_bake.py's SEAT_LIMIT, which lays the land under a footprint at its level
## or seats that level on the land the rooms shape without it by the same rule.
const SEAT_LIMIT: float = Grid.LEVEL_HEIGHT

## Whether the footprint of `space` in the world is seated on the land (build_ground()): its ground blends with the land
## (blends_with_land()) and the land drawn over its cells (land_between(), what the ground's rim meets, less
## LAND_UNDER), on a grid a quarter of a cell apart over each, stands more than SEAT_LIMIT off its level somewhere. The
## bake lays a footprint's texels at its level, but the land runs between the texels' middles, so over a cell beside
## much lower ground it falls away from the level within the cell (2547805's cave mouth: 73.8 at the cell's middle,
## 61 at its side towards patch:mume:15758418). Kept in `memo` by the space, for its neighbours to ask (across_level()).
static func seated_space(layout: MapLayout, space: StringName, memo: Dictionary = {}) -> bool:
	var key: String = "seated|" + str(space)
	if memo.has(key):
		return bool(memo[key])
	var record: Dictionary = layout.space(space)
	var seated: bool = false
	if GroundEdges.blends_with_land(layout, space):
		var level: float = float(record.get("land", 0.0)) + GROUND_DROP
		var claimed: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
		for cell: Variant in claimed:
			if seated or StringName(str(claimed[cell])) != space:
				continue
			for j: int in range(5):
				for i: int in range(5):
					var land: float = TerrainFacts.land_between(layout, Vector2((cell as Vector3i).x - 0.5 + i * 0.25, (cell as Vector3i).y - 0.5 + j * 0.25))
					seated = seated or absf(land - LAND_UNDER - level) > SEAT_LIMIT
	memo[key] = seated
	return seated

## How high the ground across the side `side` of a footprint's cell `cell` lies, `along` room units from the side's
## middle as GroundEdges.join_level() has it, where `across` (GroundEdges.owner()) is a room -- its ground there
## (GroundEdges.room_side_level()) -- or another footprint: the land there where that one is seated (seated_space()),
## else its level.
static func across_level(catalogue: MapCatalogue, across: Array, cell: Vector3i, side: int, along: float, memo: Dictionary) -> float:
	var layout: MapLayout = catalogue.layout
	if int(across[0]) == GroundEdges.ROOM:
		return GroundEdges.room_side_level(catalogue, str(across[1]), cell, side, along, memo)
	var other := StringName(str(across[1]))
	if seated_space(layout, other, memo):
		var normal := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
		var point: Vector2 = Vector2(cell.x, cell.y) + normal * 0.5 \
			+ (Vector2(along / Grid.SIZE, 0.0) if side % 2 == 1 else Vector2(0.0, -along / Grid.SIZE))
		return TerrainFacts.land_between(layout, point) - LAND_UNDER
	return float(layout.space(other).get("land", 0.0)) + GROUND_DROP

## How far a seated footprint's model is moved to stand on its ground (build_ground()) rather than at the ground's level
## `level`: the land drawn at the model's middle (`placed`, the footprint's placement in the parent's units) less
## LAND_UNDER, which is where the seated ground lies there, from that level.
static func seat_of(layout: MapLayout, placed: Transform3D, level: float) -> float:
	var middle := Vector2(placed.origin.x / Grid.SIZE, -placed.origin.z / Grid.SIZE)
	return TerrainFacts.land_between(layout, middle) - LAND_UNDER - level

## How far a footprint's ground lies under its space's floor (record["land"]): a little, where it meets the rooms'
## floors at their edges (ground_piece()).
const GROUND_DROP: float = -0.03
## How far the land lies under the rooms' floors where it is flat: world_terrain.gdshader's `base`.
const LAND_UNDER: float = TerrainFacts.LAND_UNDER
## The rim: level with the land for as far in as the footprint's line reaches (edge_wander.gdshaderinc's
## footprint_reach(), EDGE_WANDER and FOOTPRINT_SWEEP together), then easing to the footprint's own level over
## RIM_EASE room units. The land and the ground never draw the same point -- each gives way where the other is drawn,
## along the one line -- so the rim stands at the land's very height, with no margin for the depth buffer: a margin
## was a step, and seen from outside, a dark sliver along the line.
const RIM_REACH: float = 7.6
const RIM_EASE: float = 6.0
## How far in from a side it meets a room or another footprint along a footprint's ground eases from their height to
## its own (edge_heights()), in room units. The design's RIM_REACH + RIM_EASE (13.6) reached under the barrow's mound,
## whose toe stands 3.4 in from its footprint's south side and is sunk 0.6 (PortalIcon.MOUND_SINK): the ground 1.4 lower
## there would have left it standing on air. Over 5 units the drop under the toe is 0.3.
const GROUND_EASE: float = 5.0
## The rim's squares each way over a cell (rim_heights(), rim_mesh()): a room unit across.
const RIM_STEPS: int = 16

## The heights of a cell of a footprint's ground that blends, over the (RIM_STEPS + 1) squared points a room unit
## apart, row by row from the north-west (x east, then south), from the ground's own level `level`: nothing in its
## middle, and towards a side the land lies across, the land's height, for as far in as the footprint's line can
## reach, easing back to the level over RIM_EASE. The land has none of its own detail there
## (world_terrain.gdshader's footprint_calm()), so its height is the surface's between the cells' middles. So its rim meets the land at the land's height
## wherever the line runs, and the ground round the model stays level.
static func rim_heights(layout: MapLayout, cell: Vector3i, sides: Vector4, level: float) -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	heights.resize((RIM_STEPS + 1) * (RIM_STEPS + 1))
	for j: int in range(RIM_STEPS + 1):
		for i: int in range(RIM_STEPS + 1):
			var local := Vector2(-8.0 + 16.0 * i / RIM_STEPS, -8.0 + 16.0 * j / RIM_STEPS)
			var share: float = 1.0 - smoothstep(RIM_REACH, RIM_REACH + RIM_EASE, GroundEdges.from_land(sides, local))
			var land: float = TerrainFacts.land_between(layout, Vector2(cell.x + local.x / Grid.SIZE, cell.y - local.y / Grid.SIZE))
			heights[j * (RIM_STEPS + 1) + i] = share * (land - LAND_UNDER - level)
	return heights

## The heights of a cell of a footprint's ground that blends (rim_heights()'s points and level), towards the land's
## sides `sides` as rim_heights() has them, and towards a side it meets a room or another footprint as one ground
## (`targets[side]`, GroundEdges.join() GROUND: RIM_STEPS + 1 heights along the side over `level`, west to east or north
## to south, GroundEdges.join_level()) from that height at the side easing to its own level over GROUND_EASE.
## Where two sides reach one point the shares are weighed together. The barrow's ground stood 1.4 over the
## Strange-looking Hill at a straight step; it comes down to the Hill's floor at its edge. Towards a room across a
## straight side (`lower[side]`, GroundEdges.room_side_level() over `level`, as `targets`) the same, where that room's
## ground lies under the footprint's there; where it stands over it, nothing (its soil skirt hangs to the footprint's).
## `seated` (FIX.36 (3)): the land's share is whole everywhere, so the ground lies on the land over the whole cell.
static func edge_heights(layout: MapLayout, cell: Vector3i, sides: Vector4, targets: Array[PackedFloat32Array], level: float,
		lower: Array[PackedFloat32Array] = [], seated: bool = false) -> PackedFloat32Array:
	var heights := PackedFloat32Array()
	heights.resize((RIM_STEPS + 1) * (RIM_STEPS + 1))
	var reach: float = GROUND_EASE
	for j: int in range(RIM_STEPS + 1):
		for i: int in range(RIM_STEPS + 1):
			var local := Vector2(-8.0 + 16.0 * i / RIM_STEPS, -8.0 + 16.0 * j / RIM_STEPS)
			var height: float = 0.0
			if sides != Vector4.ZERO or seated:
				var share: float = 1.0 if seated else 1.0 - smoothstep(RIM_REACH, RIM_REACH + RIM_EASE, GroundEdges.from_land(sides, local))
				if share > 0.0:
					var land: float = TerrainFacts.land_between(layout, Vector2(cell.x + local.x / Grid.SIZE, cell.y - local.y / Grid.SIZE))
					height += share * (land - LAND_UNDER - level)
			# The ground here with no room's side pulling it: what a lower room's side comes down from.
			var own: float = height
			var pull: float = 0.0
			var pulled: float = 0.0
			var most: float = 0.0
			var from_side := Vector4(local.x + 8.0, local.y + 8.0, 8.0 - local.x, 8.0 - local.y)
			for side: int in range(4):
				var target: float = NAN
				if not targets[side].is_empty():
					target = targets[side][i if side % 2 == 1 else j]
				elif side < lower.size() and not lower[side].is_empty() and lower[side][i if side % 2 == 1 else j] < own:
					target = lower[side][i if side % 2 == 1 else j]
				if is_nan(target):
					continue
				var share: float = 1.0 - smoothstep(0.0, reach, from_side[side])
				if share <= 0.0:
					continue
				pull += share * target
				pulled += share
				most = maxf(most, share)
			# At a side it meets its room's ground whatever the land's share there, easing to its own over GROUND_EASE.
			heights[j * (RIM_STEPS + 1) + i] = own if pulled <= 0.0 else lerpf(own, pull / pulled, most)
	return heights

## A cell of ground whose rim follows the land (rim_heights()): RIM_STEPS squares each way, lit by its slope.
static func rim_mesh(heights: PackedFloat32Array) -> ArrayMesh:
	var plane := ShapeLibrary.make_plane(Vector2.ONE * Grid.SIZE, RIM_STEPS - 1)
	var arrays: Array = plane.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var step: float = Grid.SIZE / RIM_STEPS
	var height_at := func(i: int, j: int) -> float:
		return heights[clampi(j, 0, RIM_STEPS) * (RIM_STEPS + 1) + clampi(i, 0, RIM_STEPS)]
	for k: int in range(vertices.size()):
		var i: int = roundi((vertices[k].x + 8.0) / step)
		var j: int = roundi((vertices[k].z + 8.0) / step)
		vertices[k].y = height_at.call(i, j)
		var dx: float = (float(height_at.call(i + 1, j)) - float(height_at.call(i - 1, j))) / (2.0 * step)
		var dz: float = (float(height_at.call(i, j + 1)) - float(height_at.call(i, j - 1))) / (2.0 * step)
		normals[k] = Vector3(-dx, 1.0, -dz).normalized()
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	# The ground's shader reads no tangents.
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## How far in from a room's edge the ground under a miniature is left open (build_ground()): a little,
## so that no crack opens between the ground and the room's floor where the two meet.
const GROUND_TUCK: float = 0.05

## A rectangle less another: what is left of it round the other, as up to four rectangles.
static func less(whole: Rect2, hole: Rect2) -> Array[Rect2]:
	var cut: Rect2 = whole.intersection(hole)
	if cut.get_area() <= 0.0:
		return [whole]
	var left: Array[Rect2] = []
	if cut.position.x > whole.position.x:
		left.append(Rect2(whole.position.x, whole.position.y, cut.position.x - whole.position.x, whole.size.y))
	if cut.end.x < whole.end.x:
		left.append(Rect2(cut.end.x, whole.position.y, whole.end.x - cut.end.x, whole.size.y))
	if cut.position.y > whole.position.y:
		left.append(Rect2(cut.position.x, whole.position.y, cut.size.x, cut.position.y - whole.position.y))
	if cut.end.y < whole.end.y:
		left.append(Rect2(cut.position.x, cut.end.y, cut.size.x, whole.end.y - cut.end.y))
	return left

## One cell of footprint ground, drawn by the terrain's own shader: all of it, or the part of it
## `part` gives from the cell's middle, whose ground runs on unbroken from the rest of the cell.
## With `sides` (land_sides_of()), it gives way to the land towards those sides along the land's line and round the
## corners between them, and with `rim` (rim_heights()) is shaped to meet the land's height there.
static func ground_piece(cell: Vector3i, tint: Color, terrain_type: int, widths: Vector4, styles: Vector4,
		part: Rect2 = Rect2(), sides: Vector4 = Vector4.ZERO, rim: PackedFloat32Array = PackedFloat32Array(),
		grounds: PackedColorArray = PackedColorArray()) -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = MapTerrain.GROUND_SHADER
	material.set_shader_parameter("ground_color", tint)
	material.set_shader_parameter("map_origin", Vector2(cell.x, -cell.y) * Grid.SIZE)
	material.set_shader_parameter("terrain_type", terrain_type)
	material.set_shader_parameter("road_widths", widths)
	material.set_shader_parameter("edge_widths", widths)
	material.set_shader_parameter("road_styles", styles)
	var view := MeshInstance3D.new()
	if sides != Vector4.ZERO:
		material.set_shader_parameter("land_sides", sides)
		material.set_shader_parameter("land_round", GroundEdges.LAND_ROUND)
		# Shaded as level ground: the rim's height over the floor is no hill of its own (the shader's `relief`).
		material.set_shader_parameter("relief_in_uv2", true)
	# The grounds round it, where it meets a room's or another footprint's (GroundEdges.foot_cell_grounds()): the same
	# warp of the world's cells as the rooms draw, so the line between the two grounds is one wandering line.
	if not grounds.is_empty():
		material.set_shader_parameter("cell_blend", true)
		material.set_shader_parameter("cell_grounds", grounds)
	if not rim.is_empty() and not part.has_area():
		# Shaded as level ground: the rim's height over the floor is no hill of its own (the shader's `relief`).
		material.set_shader_parameter("relief_in_uv2", true)
		view.mesh = rim_mesh(rim)
	else:
		var plane := ShapeLibrary.make_plane(Vector2.ONE * Grid.SIZE)
		if part.has_area():
			# Measured from the cell's middle still, which is what the shader's map_origin is the corner of.
			plane.size = part.size
			plane.center_offset = Vector3(part.get_center().x, 0.0, part.get_center().y)
		view.mesh = plane
	view.name = "FootprintGround"
	SightLand.mark(view)
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A little under the rooms' floors, where it meets them at their edges.
	view.position = RectIndex.units(cell) + Vector3(0.0, GROUND_DROP, 0.0)
	return view

## Fades what stands between the camera and the focus: a lid the way the window fades its own,
## as if the camera were as close to the miniature as it is to rooms of its size, and a portal's
## model when it is in the line of sight. With the body in the miniature, a room of the frame round it, what is
## over the room it stands in -- its building's lid, or the rock over a cave -- comes off, as the
## window's own lid does over the room the body is in.
func update_lids(camera: Camera3D, focus: Vector3, see_through: bool, current: String = "") -> void:
	var eye: Vector3 = camera.get_camera_transform().origin
	for key: String in roofs:
		var roof: MapRoof = roofs[key]
		var inside: bool = current in roof.rooms
		roof.take_off(inside)
		WindowRoofs.follow_turf_walls(window, roof, inside)
		if inside:
			roof.set_faded(see_through and roof.front_blocks(eye, focus))   # what stays over the character (a smial's front) fades
		else:
			roof.set_faded(see_through and roof.blocks(eye, focus))
	if icon != null:
		icon.set_faded(see_through and not architecture_of(current) and icon.blocks(eye, focus))
	if shell != null:
		# Off while the body is in the place; see-through only where it stands in the look, never for standing near
		# it (the rock's near fade flickered: see below), so that from the street the inn is the inn.
		var inside: bool = under_shell(current)
		shell.visible = not inside
		shell.set_faded(not inside and see_through and shell.blocks(eye, focus))
		apply_shell(current)
	if cap != null:
		cap.visible = body_room.is_empty()
		# Only where it stands between the camera and the character: over the rooms, up to the rock's
		# crown, a little wider for the brow, and held a moment once clear. As a lid it also faded near
		# the focus at close framing, and the mound, whose flanks run out over the rooms beside it, was
		# then see-through nearly always there and flicked back and forth as the camera moved: "some
		# visual effects like strobbing". The rooms beside it are seen over its low flanks anyway.
		var box: AABB = cap.global_transform * (cap.get_meta("rooms_box", cap.mesh.get_aabb()) as AABB)
		var blocking: bool = see_through and (box.grow(CAP_MARGIN).has_point(eye)
			or box.grow(CAP_MARGIN).intersects_segment(eye, focus) != null)
		var now: int = Time.get_ticks_msec()
		if blocking:
			_cap_clear_at = now + CAP_HOLD_MS
		var fade: bool = blocking or (cap_faded and now < _cap_clear_at)
		if fade != cap_faded:
			cap_faded = fade
			# Each part in its own stuff: the rock, the turf on it and what stands on it.
			var parts: Array[Node] = [cap]
			parts.append_array(cap.get_children())
			for part: Node in parts:
				var piece := part as MeshInstance3D
				if piece == null or not piece.has_meta("opaque_material"):
					continue
				var material: Material = piece.get_meta("opaque_material") as Material
				piece.material_override = Chamber.translucent_copy(material) if fade else material

## How many lamps the root holds: none, but for the room the body stands in (welcome()).
func lamp_count() -> int:
	var count: int = 0
	for node: Node in find_children("*", "OmniLight3D", true, false):
		count += 1
	return count
