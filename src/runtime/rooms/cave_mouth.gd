class_name CaveMouth
extends RefCounted
# A cave's way in (FEAT.224; Fable E4, 2026-11-12: the opening is cut into the rock the bake raised, no rock model on top of it): the
# bake decides what the mouth sits in (the edge's portal `mouth`) and raises that land, with a level terrace before it and the opening's
# seat (bake/mouth_land.py, mouth_seats.json); the game only places. Every mouth but a `hole` is the inset opening (PortalIcon.build_inset():
# the dark recess, its lip, the bake's leaf), which ModelFooting.inset() sets at the seat at its way's floor (INTO_FACE), never on a plinth;
# a rock value has the layered lintel, a knoll's (hump) the plain lip. A `bank` mouth is the same opening at the water's level, seated by the
# bake at the shore. A mouth that is a `hole` (a true way down or a hand's pick) is the funnel, build_hole(). The game reads no land height
# to choose any of it.

## The looks dress() sets into rock (ROCK, its dark, a hidden door's leaf) and ModelFooting sets into a face where one stands:
## the Dwarven portal and the natural rock arch, never free-standing (the coordinator, 2026-11-07).
const DRESSED: Array[String] = ["dwarf_portal", "arch_natural"]
## The baked mouth values (the edge's portal `mouth`) the bake raised rock or a knoll for: the opening is set into what stands behind it.
const RAISING: Array[String] = ["outcrop", "rock_face", "hump", "fissure"]
## The baked mouth values the land stage seats (mouth_seats.json): the raising ones and the bank (a terrace at the water's level).
## The same list as the edge bake's (door_look.gd MOUTH_SEATED, bake/mouth_land.py SEATED): the game reads the record, decides nothing.
const SEATED: Array[String] = ["outcrop", "rock_face", "hump", "fissure", "bank"]
## The meta of an icon whose mouth is drawn on the footprint's front: the funnel's (or the opening's) middle in the icon's frame, at the floor it is drawn from.
const CENTRE: StringName = &"mouth_centre"
## The meta of a dressed icon: the middle of its model's opening across the front (x in the icon's frame), where ModelFooting reads the face.
const MIDDLE: StringName = &"mouth_middle"
## The meta of an icon: the baked mouth value it was drawn for.
const MOUTH: StringName = &"mouth_value"
## How high a face must rise behind a dressed model (DRESSED) for ModelFooting.inset() to set it in: its own rock (ROCK)
## makes up the rest.
const HOLD: float = 3.0
## The sides of a way, in Grid.OFFSETS' order.
const SIDES: Array[String] = ["west", "north", "east", "south"]

## The baked `mouth` of the way into the cave `record` (the edge's portal, FEAT.224): "" where the bake set none or the edge is unbaked;
## a raising mouth the land stage laid as a small hill is a hump (laid_value()).
static func mouth_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}, overlay: MapOverlay = null) -> String:
	if catalogue == null:
		return ""
	way = EntranceModels.way_of(catalogue, record, way)
	var outside: String = str(way.get("room", ""))
	if not catalogue.rooms.has(outside):
		return ""
	var mouth: String = str(EdgeWays.portal_on(catalogue, overlay, outside, str(way.get("dir", "")), null, str(record.get("id", ""))).get("mouth", ""))
	return laid_value(mouth, JsonFile.cached(BakeFolder.named(SEATS)), "%s:%s" % [outside, str(way.get("dir", ""))])

## The mouth `mouth` of the way "room:side" `key` as the land stage laid it (the SEATS file `seats`): a raising one in its `hill` list
## (bake/mouth_land.py lay_all(), MAPEDIT.574: a hillside cave on flat land laid into a small knoll) is a hump, its inset the knoll's
## earth with no rock lintel (build_inset()), never an outcrop's or a rock face's rock; else the edge's own.
static func laid_value(mouth: String, seats: Variant, key: String) -> String:
	if mouth in RAISING and seats is Dictionary and key in ((seats as Dictionary).get("hill", []) as Array):
		return "hump"
	return mouth

## The bake's pieces of a way in that are an opening set into the land the bake raised (the door look record's cut and inset pieces):
## CaveMouth.build_cave()'s inset at the bake's seat, at the front way as at another (LocalSpaceRoot.configure_portal()).
const SET_IN_PIECES: Array[String] = ["cut", "inset"]

## What the front way of the place `record` shows: the record, or where the bake's piece there is set into the land (SET_IN_PIECES) the
## inset in the face it raised, in the icon's own shape, never the place's model or town standing before the face (MAPEDIT.162/330:
## the Dwarven Halls' hold model stood as a slab over the gate at Marble Staircase 86 W).
static func front_shown(map: MapCatalogue, visuals: MapOverlay, record: Dictionary) -> Dictionary:
	var front: Dictionary = map.layout.front_way(StringName(str(record.get("id", ""))))
	if front.is_empty() or str(record.get("icon", "")) == "cave":
		return record
	var piece: String = str(EdgeWays.portal_on(map, visuals, str(front.get("room", "")), str(front.get("dir", "")), null, str(record.get("id", ""))).get("piece", ""))
	if not piece in SET_IN_PIECES:
		return record
	var shown: Dictionary = record.duplicate()
	shown["icon"] = "cave"
	shown["model"] = EntranceModels.BUILT
	return shown

## Whether the way into the cave `record` is a stone door a hand set: the bake's `slab` on the way's portal. Its mouth then holds a shut
## stone leaf rather than the dark of an open hole. An unbaked edge: no.
static func slab(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}, overlay: MapOverlay = null) -> bool:
	if catalogue == null:
		return false
	way = EntranceModels.way_of(catalogue, record, way)
	return bool(EdgeWays.portal_on(catalogue, overlay, str(way.get("room", "")), str(way.get("dir", "")), null, str(record.get("id", ""))).get("slab", false))

## How far the model stands back from where PortalIcon.place_model() put its front, away from the room: the way's signs
## stand a unit into the room from its point (RoomExits.SIGN_INSET) and stood inside the mouth (9668's no-riding sign).
const BACK: float = 2.0
## How far its flat base slab goes under the floor, so that its front edge shows no ledge (110468).
const BASE_SINK: float = 0.3
## The dark that closes the mouth: this far in from the opening, the opening's shape (straight sides, a round top) and
## PLUG_OVER its size, so that no daylit land shows through it (the coordinator's review of 112045 and 9668, 2026-11-06); a
## box of a share of the model stood out square over the shoulder's arched hole, which goes through (round 11, 110468, 9020).
const PLUG_IN: float = 1.5
const PLUG_OVER: float = 1.08
## The opening of the overhang model as shares of its width and height (its piece's `tallest` 7.1 makes it about 3.1 high),
## where its piece's `entrance.opening` names none, and how far in from its front a shut leaf stands in it.
const OPENING := Vector2(0.67, 0.46)
## A leaf at 0.9 stood in front of the shoulder's face, whose hole lies deeper than its foot: 9020's root curtain hung on the rock
## over the hole (round 14). It stands just in front of the dark (PLUG_IN), which fits the hole.
const LEAF_IN: float = PLUG_IN - 0.2
## How deep a shut leaf of stone or iron stands in the opening (CaveKit.leaf_fit()).
const LEAF_DEEP: float = 0.4
## The rock the model is set into, so that it is never a free arch (the user, 2026-11-06): [piece, across (share of the
## model's width from its middle), behind its front (share of its depth), height (share of its height), width (share of its
## width), lift (share of its height its foot stands over the floor)]. Natural rock only: the Nature Kit's tall rocks
## stretched to the model's height read as cut grey obelisks and its large ones over the top as flat blocks (the user,
## 2026-11-07, round 8). The flanks are the Meshy rounded outcrop (three fused boulders), set on the model's sides as made
## (FLANK); low MegaKit stones at their toes; MegaKit round stones over and behind it climb into the hill and close the back
## of a model whose mouth goes through (the shoulder's, the coordinator's review of 2026-11-07). A MegaKit stone stays a
## stone: at most TALLEST times as tall as its width's scale makes it.
const ROCK: Array[Array] = [
	["next_rock_outcrop_rounded_flank", -0.62, 0.2, 0.5, 0.42, 0.0], ["next_rock_outcrop_rounded_flank", 0.62, 0.28, 0.46, 0.4, 0.0],
	["boulder_round_b", -0.8, 0.05, 0.18, 0.2, 0.0], ["boulder_round_a", 0.79, 0.1, 0.16, 0.18, 0.0],
	["boulder_round_b", 0.0, 0.8, 0.5, 0.95, 0.55], ["boulder_round_a", -0.42, 0.95, 0.65, 0.7, 0.3],
	["boulder_round_c", 0.45, 1.0, 0.65, 0.7, 0.3], ["boulder_round_b", 0.05, 1.35, 0.7, 1.05, 0.7]]
const TALLEST: float = 1.4
## How the flank outcrops turn from facing the room, either side alike, so that they lean in on the mouth.
const FLANK: float = 0.45
## The leaves a hidden door's leaf_of() names that are Meshy models of a shut door in a rough frame (Cave_Door_Rockslab,
## Cave_Door_Iron, 2026-11-07); a model missing, the cave kit's door leaf stands in in the rock's stone or dark iron.
const LEAF_PIECES := {"stone": "next_cave_door_rockslab", "iron": "next_cave_door_iron"}

## How far the face's foot may stand from the seat's out along the model's back, and the sink of the model's base under the floor.
const SEAT_FRONT: float = -0.2

## The land stage's file of the mouths' seats (bake/mouth_land.py SEATS): its own output, never the edge table (one writer a file).
const SEATS: String = "mouth_seats.json"

## Why the bake's building front `front` (a SEATS `buildings` row) has no ground for its model, "" where it has (bake/building_fronts.py
## ground_of(), the row's `no_ground`: its box on water, or nothing levelled under it and it would hang in the air; FIX.659: Shelter 1152 off
## the lake at 1151 E): the one reader of that rule, for BuildingFront.stand_front(), RoomExits.inside_fronts() and rules_build_smoke alike.
## It lives here, with the owner of the SEATS file in the rooms layer, so the rooms layer reads it without naming the world layer.
static func front_no_ground(front: Dictionary) -> String:
	return str(front.get("no_ground", ""))

## The baked seat of the mouth of the cave `record` (the bake folder's SEATS, by the room outside and its side): Vector2(out, along), units past
## the room's side and along it from its middle, where the opening's front stands, at the face's foot. NAN where the bake set none.
static func seat_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}, _overlay: MapOverlay = null) -> Vector2:
	if catalogue == null:
		return Vector2(NAN, NAN)
	way = EntranceModels.way_of(catalogue, record, way)
	var seats: Variant = JsonFile.cached(BakeFolder.named(SEATS))
	if not seats is Dictionary:
		return Vector2(NAN, NAN)
	var seat: Variant = ((seats as Dictionary).get("seats", {}) as Dictionary).get("%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))], [])
	if seat is Array and (seat as Array).size() >= 2:
		return Vector2(float((seat as Array)[0]), float((seat as Array)[1]))
	return Vector2(NAN, NAN)

## Whether the bake laid no land for the mouth of the cave `record` at `way` (the SEATS file's `unlaid`, by the room outside and its side,
## with the reason: a walk across, two stand areas meeting at the line, water before the side, another mouth's ground): its way is a
## plain way of its side, the side bake's own doorway or gap there, never the inset nor a model standing free on the land (7349 S on a
## plinth over water, 5717 N a doorway on open grass: re-check 2026-11-12). LocalSpaceRoot.stand_model() draws nothing for it.
static func unlaid_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}) -> bool:
	if catalogue == null:
		return false
	way = EntranceModels.way_of(catalogue, record, way)
	var seats: Variant = JsonFile.cached(BakeFolder.named(SEATS))
	if not seats is Dictionary:
		return false
	var key: String = "%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))]
	# `alone`: a raise the bake would stand as a lone mound on flat land (FIX.548; the coordinator, 2026-11-17): the small closed rock instead
	return ((seats as Dictionary).get("unlaid", {}) as Dictionary).has(key) or key in ((seats as Dictionary).get("alone", []) as Array)

## Whether the way into the cave `record` at `way` has a mouth the bake seats (SEATED) but no laid pocket (no seat: `unlaid`, or nothing laid):
## the game draws nothing there, no inset, slab or recess (FEAT.224 E21 rule 4: 7349 S's black slab, the crawl box by the cairn at 4960):
## a plain way of its side. The one rule of the game's mouth path: it draws only inside a laid pocket.
static func no_pocket(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}, overlay: MapOverlay = null) -> bool:
	if catalogue == null:
		return false
	if unlaid_of(catalogue, record, way):
		return true
	return mouth_of(catalogue, record, way, overlay) in SEATED and is_nan(seat_of(catalogue, record, way, overlay).x)

## The reasons (bake/mouth_land.py UNLAID) a mouth with no pocket stays undrawn: water lies before its side (and stands_unlaid() leaves
## out every room of water). A room with no plate on the land is not one: 18 of those are rooms of a drawn place on the land (a ledge, a
## mountain room of a miniature), whose mouths were drawn as nothing. Every other mouth with no pocket (the land there is another's: a walk across, it would tear the land, another mouth's
## ground) is the small rock with its hole at the side line (build_knob()).
const UNLAID_UNDRAWN: Array[String] = ["water before the side"]

## Whether the mouth of the cave `record` at `way`, which has no laid pocket (no_pocket()), still stands as the small rock with its hole
## on the land as it is (build_knob(); the user of ways with nothing drawn, MAPEDIT.574: "there should be an entrance to the south! Some
## cave, little at least", MAPEDIT.606: "proper entrnce is missing", MAPEDIT.620: "Still no entrance ... Very small"): every such mouth
## but one under water or under the land (UNLAID_UNDRAWN). Never nothing at a way into a cave from the open land.
static func stands_unlaid(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}, overlay: MapOverlay = null) -> bool:
	if not no_pocket(catalogue, record, way, overlay):
		return false
	way = EntranceModels.way_of(catalogue, record, way)
	var seats: Variant = JsonFile.cached(BakeFolder.named(SEATS))
	var unlaid: Dictionary = (seats as Dictionary).get("unlaid", {}) if seats is Dictionary else {}
	var key: String = "%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))]
	# Every mouth with no pocket, refused by the bake or not in its file at all (never nothing on the land for want of a row), but one
	# under the water or the land; and never from a room of water: its threshold is the water, and a rock at the side line stood over
	# it (7349 S under the bridge).
	if str(unlaid.get(key, "")) in UNLAID_UNDRAWN:
		return false
	return not catalogue.layout.terrain_of(str(way.get("room", ""))) in RoomWays.WATER_TERRAINS

## The meta of a knob that stands in a room of water (stands_in_water()): ModelFooting.knob_on_land() sets its sill at the water.
const WATER: StringName = &"knob_water"
## The icons of a whole settlement drawn in its own frame (a walled town, a village; as ModelFooting.SETTLED): no free rock in its water.
const SETTLEMENTS: Array[String] = ["town", "village"]

## Whether the mouth of the cave `record` at `way`, which has no laid pocket (no_pocket()), is entered from a room of open water (a river,
## a lake, the sea's surface: SpaceEntries.WATER_GROUNDS) and stands as the free rock rising out of it, its opening at the waterline: a
## boat-height hole in a rock at the room's side toward the cave (the user, 2026-11-16). Never under the water (UNDERWATER), under a
## bridge (the room under its deck: 7349 S), nor in a town drawn in its own frame (Tharbad's 11595 N: the towns' own work) or before a
## town's footprint across the side (104383 S into the Grey Havens: the rock stood on the town's roofs), nor behind a waterfall
## (behind_falls(): the falling water and what its entry draws behind it are its way in, never a rock or a door piece; 16444 W).
static func stands_in_water(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}, overlay: MapOverlay = null) -> bool:
	if catalogue == null or not no_pocket(catalogue, record, way, overlay):
		return false
	way = EntranceModels.way_of(catalogue, record, way)
	var room: String = str(way.get("room", ""))
	var layout: MapLayout = catalogue.layout
	if not catalogue.rooms.has(room) or not layout.terrain_of(room) in SpaceEntries.WATER_GROUNDS or layout.under_bridges().has(room) \
			or behind_falls(overlay, room, str(way.get("dir", ""))):
		return false
	var frame: StringName = layout.frame_of(room)
	if frame != MapLayout.WORLD and str(layout.space(frame).get("icon", "")) in SETTLEMENTS:
		return false
	var side: int = SIDES.find(str(way.get("dir", "")))
	if side < 0:
		return true
	var rect: Rect2 = layout.rect_of(room)
	var past: Vector2 = (rect.get_center() + Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y) * (rect.size * 0.5 + Vector2(0.5, 0.5))).round()
	var across: Variant = SpaceNesting.footprints(layout, frame).get(Vector3i(int(past.x), int(past.y), layout.cell_of(room).z))
	return across == null or not str(layout.space(StringName(str(across))).get("icon", "")) in SETTLEMENTS

## Whether the way `dir` out of `room` passes behind a waterfall: the room's `waterfall` entry (the overlay's, Waterfalls.entries_of())
## comes down on that side (its `side`). A place hidden there shows the real falling water outside, and a dark opening behind it where
## the entry says `behind`: "opening" (Waterfalls.opening_mesh()); never a rock or a door piece (the user's standing rule).
static func behind_falls(overlay: MapOverlay, room: String, dir: String) -> bool:
	if overlay == null or dir.is_empty():
		return false
	var entry: Variant = overlay.rooms().get(room)
	var fall: Variant = (entry as Dictionary).get("waterfall") if entry is Dictionary else null
	return fall is Dictionary and str((fall as Dictionary).get("side", "")) == dir

## Whether nothing is drawn at the way into the cave `record` at `way` (LocalSpaceRoot.stand_model()): no pocket and no knob.
static func undrawn(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}, overlay: MapOverlay = null) -> bool:
	return no_pocket(catalogue, record, way, overlay) and not stands_unlaid(catalogue, record, way, overlay) \
		and not stands_in_water(catalogue, record, way, overlay)

## The terrains whose sides are walls (a room indoors, a tunnel, a cavern): a way with no setting value there is a doorway in the wall; a
## city street is open ground (9559 S into Faine's lair, the coordinator 2026-11-16: the land and city ones take the closed rock).
const WALLED_TERRAINS: Array[String] = ["INDOORS", "TUNNEL", "CAVERN"]

## Whether the room outside of `way` is open land (not WALLED_TERRAINS, not water): a cave's way there with no setting value stands free.
static func stands_outdoors(catalogue: MapCatalogue, way: Dictionary) -> bool:
	var room: String = str(way.get("room", ""))
	if catalogue == null or not catalogue.rooms.has(room):
		return false
	var terrain: String = catalogue.layout.terrain_of(room)
	return not terrain in WALLED_TERRAINS and not terrain in RoomWays.WATER_TERRAINS

## How wide and tall the rock behind a knob's opening stands, and how far behind the opening its middle lies.
const KNOB_ROCK := Vector2(3.8, 3.0)
const KNOB_BACK: float = 0.45
## The meta a knob's icon carries (ModelFooting.knob_on_land()).
const KNOB: StringName = &"knob"

## The frame models that are a whole rock with a hole through it, which may stand free as a knob (data/props/mouth_frames.json ids).
const KNOB_FRAMES: Array[String] = ["urgent_cave_mouth_overhang_rock", "opening_rockface_cleft_mouth", "p1_natural_rock_arch", "next_cave_mouth_rock_shoulder"]
## The most a knob's model stands wide, tall and deep (units).
## Small (the user, 2026-11-15: "a sort of small boulder/rock like thing with very little black entrance would work. Just a bit tinier
## one. Better looking one"): a boulder a man's height and a half, its hole about a stride wide.
const KNOB_MOST := Vector3(3.0, 2.4, 2.0)
## The knob's rock against the country's tint: the grey of the boulders along the rooms' sides (PortalIcon.build_cave_mouth()).
const KNOB_TONE := Color(0.86, 0.85, 0.84)
## The most a knob stands in a room of a drawn place (an instance's ledge, a town's quay: no land of the world round it to tear, and
## nothing to set it into): a proper rock with an entrance a man walks into and its own door leaf (the user, 2026-11-16, with a picture
## of a free-standing rock and its dark opening: "a proper rock and entrance and may be separate door leaf"), never grown past its model.
const KNOB_FREE := Vector3(7.5, 5.5, 7.5)
const KNOB_FREE_GROW: float = 1.35
## The rocks made to stand free (MouthFrame.FREE_MOUTHS ids: closed, their back and sides made to be seen), every knob's: KNOB_FRAMES
## (frames made to be SET INTO rock, `through`: open from behind) only where none is installed. A knob on the world's land stood a through
## frame free at the side line, its hole and its black seen from behind (the user, 2026-11-16, 12836 from the south: "has a hole from
## the back"; MAPEDIT.574: "current entrance is not supposed to be used without something behind it. Its full transparent").
const FREE_FRAMES: Array[String] = ["rock_entrance_free"]
## The icon's meta: the mouth model a hand gave the place (PortalIcon.build(), MouthFrame.mouth_model_id()), drawn as its knob (knob_frame()).
const HAND_MOUTH: StringName = &"hand_mouth"

## Whether the room outside of `way` is drawn in a place's own frame (no land of the world under it): its knob is the whole rock (KNOB_FREE).
static func stands_free(catalogue: MapCatalogue, way: Dictionary) -> bool:
	var room: String = str(way.get("room", ""))
	return catalogue != null and catalogue.rooms.has(room) and catalogue.layout.frame_of(room) != MapLayout.WORLD

## The frame ({"model", "scale"}, as the bake's: MouthFrame.build()) of a knob, by `seed`: the closed rock (FREE_FRAMES) where installed,
## scaled alike every way to stand within KNOB_MOST (on the world's land: the user's small boulder with a very little black entrance) or
## KNOB_FREE (`free`: a room of a drawn place); else one of KNOB_FRAMES whose row and file are there, scaled alike across and up and
## squeezed to the depth; {} where none is installed.
## `hand`: the mouth model a hand gave the place (HAND_MOUTH; MAPEDIT.1049, the user of 106051 W's dark rock entrance: "nice. could be a
## bit smaller"): that model whatever the seed, in its own colours, at its own size at most and within KNOB_FREE (smaller than the
## footprint it stood raw over), turned and seated as any knob: facing the room, its closed back behind its opening.
static func knob_frame(seed: int, free: bool = false, hand: String = "") -> Dictionary:
	var own: Dictionary = MouthFrame.row_of(hand) if not hand.is_empty() else {}
	if not own.is_empty() and ResourceLoader.exists(str(own.get("path", ""))):
		var box: Dictionary = own.get("bounds", {})
		var dims := Vector3.ONE
		for axis: int in range(3):
			var reach: Array = box.get(["x", "y", "z"][axis], [0.0, 1.0])
			dims[axis] = maxf(float(reach[1]) - float(reach[0]), 0.01)
		var s: float = minf(minf(KNOB_FREE.x / dims.x, KNOB_FREE.y / dims.y), 1.0)
		var shut: bool = hand in FREE_FRAMES or not bool((own.get("opening", {}) as Dictionary).get("through", true))
		var mine: Dictionary = {"model": hand, "scale": [s, s, s if shut else minf(s, KNOB_FREE.z / dims.z)], MouthFrame.OWN_COLOUR: true}
		if shut:
			mine["leaf"] = MouthFrame.LEAF_SLAB
		return mine
	var pool: Array[String] = []
	for ids: Array[String] in [FREE_FRAMES, KNOB_FRAMES] as Array[Array]:
		for id: String in ids:
			var row: Dictionary = MouthFrame.row_of(id)
			if not row.is_empty() and ResourceLoader.exists(str(row.get("path", ""))):
				pool.append(id)
		if not pool.is_empty():
			break
	if pool.is_empty():
		return {}
	var picked: String = pool[posmod(seed, pool.size())]
	var bounds: Dictionary = MouthFrame.row_of(picked).get("bounds", {})
	var size := Vector3.ONE
	for axis: int in range(3):
		var span: Array = bounds.get(["x", "y", "z"][axis], [0.0, 1.0])
		size[axis] = maxf(float(span[1]) - float(span[0]), 0.01)
	var most: Vector3 = KNOB_FREE if free else KNOB_MOST
	var fit: float = minf(most.x / size.x, most.y / size.y)
	if free:
		fit = minf(fit, KNOB_FREE_GROW)
	var closed: bool = picked in FREE_FRAMES
	var frame: Dictionary = {"model": picked, "scale": [fit, fit, fit if closed else minf(fit, most.z / size.z)]}
	if closed:
		frame["leaf"] = MouthFrame.LEAF_SLAB      # a shut stone way: the rough slab of rock, the opening's size (a timber way: the plank leaf)
	return frame

## The mouth of a cave the bake laid no pocket for (stands_unlaid()), on `icon`: the crawl opening between its two rough rocks under its
## slabs (PortalIcon.build_inset(crawl)), in a knob of the country's rock heaped behind and beside it, so that it reads as a rock with a
## hole in it and never as a doorway standing on open grass (5717 N, re-check 2026-11-12). Small (KNOB_ROCK): it needs no land of its
## own and stands at the side line on the land as it is (ModelFooting.to_side(), seat()); earthen, so nothing sets it into a face.
static func build_knob(icon: PortalIcon, look: Dictionary, leaf: String, free: bool = false) -> void:
	# One of the rock models with a hole through it (KNOB_FRAMES), picked by the place (the user, 2026-11-15: "we have like 6 different
	# types of entrances or cave mouths, but i think like one or two are used ... make sure there is more variation"), small enough to
	# stand at the side line; the plain opening between two rocks under its slabs, in a heap of boulders, where none is installed.
	# In the country's own rock, as the boulders along the rooms' sides are (the first knob stood dark charcoal in pale country, 12836 S).
	var frame: Dictionary = knob_frame(hash(icon.look_seed()), free, str(icon.get_meta(HAND_MOUTH, "")))
	# in the place's rock (the region's, MouthFrame.tone_of()), as a laid frame is: never the country's green or a fixed grey
	var tone: Color = MouthFrame.tone_of({"room": str(icon.way_in().get("room", ""))}, true, icon.catalogue_of(), icon.overlay_of())
	if not frame.is_empty() and MouthFrame.build(icon, frame, tone, leaf):
		icon.earthen = true
		icon.set_meta(KNOB, true)
		icon.refresh_extent()
		return
	icon.build_inset(look, leaf, true, true, {})
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(1.0, 0.99, 0.97)
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	var seed: int = hash(icon.look_seed())
	# [piece, across (share of the rock's half width), behind the opening (share of KNOB_BACK), height (share), width (share)]
	var heap: Array[Array] = [["boulder_round_b", 0.0, 1.0, 1.0, 0.5], ["boulder_round_a", -0.8, 0.6, 0.8, 0.42], ["boulder_round_c", 0.8, 0.7, 0.72, 0.42]]
	for i: int in range(heap.size()):
		var entry: Array = heap[i]
		var mesh: Mesh = NatureKit.mesh(str(entry[0]))
		if mesh == null:
			continue
		var wide: float = KNOB_ROCK.x * float(entry[4])
		var sx: float = wide / NatureKit.width_of(str(entry[0]))
		var sy: float = KNOB_ROCK.y * float(entry[3]) / NatureKit.height_of(str(entry[0]))
		var turn := Basis(Vector3.UP, float((seed >> (i * 3)) & 7) * 0.8 + i * 1.9)
		icon.add_piece(mesh, Transform3D(turn * Basis.from_scale(Vector3(sx, sy, sx)), Vector3(float(entry[1]) * KNOB_ROCK.x * 0.5, -0.25, 0.6 + float(entry[2]) * KNOB_BACK)),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK), "Knob")
	icon.earthen = true
	icon.set_meta(KNOB, true)
	icon.refresh_extent()

## A crawl opening's width and height (PortalIcon.build_inset(crawl)): a culvert's or a burrow's (the site's entrance kind; bake/mouth_land.py
## CRAWL_KINDS, CRAWL_HEIGHT; the user, 2026-11-12: Under the Dike), its pocket's walls only this and rock over it high.
const CRAWL_SIZE := Vector2(1.8, 1.8)

## Whether the baked mouth of the cave `record` is a crawl opening (the bake folder's SEATS `crawl`: a seated culvert or burrow,
## bake/mouth_land.py CRAWL_KINDS): PortalIcon.build_inset() draws the low one.
static func crawl_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}) -> bool:
	if catalogue == null:
		return false
	way = EntranceModels.way_of(catalogue, record, way)
	var seats: Variant = JsonFile.cached(BakeFolder.named(SEATS))
	if not seats is Dictionary:
		return false
	return "%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))] in ((seats as Dictionary).get("crawl", []) as Array)

## The frame model the bake picked for the mouth of the cave `record` at `way` (the SEATS file's `frames`, by the room outside and its
## side; bake/mouth_land.py frames_of(), bake/mouth_frames.py): {"model": id, "scale": [x, y, z], "room", "family": the face family of the
## room's side, heights.json}, {} where it gave none (no model fits:
## PortalIcon.build_inset() draws the plain frame). The bake decides the frame; the game draws what it was given.
static func frame_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}) -> Dictionary:
	if catalogue == null:
		return {}
	way = EntranceModels.way_of(catalogue, record, way)
	var seats: Variant = JsonFile.cached(BakeFolder.named(SEATS))
	if not seats is Dictionary:
		return {}
	var room: String = str(way.get("room", ""))
	var found: Variant = ((seats as Dictionary).get("frames", {}) as Dictionary).get("%s:%s" % [room, str(way.get("dir", ""))], {})
	if not found is Dictionary or (found as Dictionary).is_empty():
		return {}
	# the face the pocket is cut into: the family the bake gave the room's side (heights.json `faces`; MouthFrame.tone_of() colours by it)
	var frame: Dictionary = (found as Dictionary).duplicate()
	frame["room"] = room
	var side: int = HeightStory.VIEW_LETTERS.find(str(way.get("dir", "")).left(1))
	var heights: Variant = BakeFolder.heights_of()
	if side >= 0 and heights is Dictionary:
		var entry: Variant = ((heights as Dictionary).get("rooms", {}) as Dictionary).get(room)
		if entry is Dictionary:
			frame["family"] = str(HeightStory.side_in(entry, side)["family"])
	return frame

## Sets the dressed model `icon` drew (DRESSED) back and down (BACK, BASE_SINK), sets it into rock (ROCK), closes its mouth with a
## dark, unlit block (the built mouth's dark, PortalIcon.build_cave_mouth()) and, where its way has a door (a hidden one:
## a door that shows is the bake's cave_door look), shuts it with the door's leaf (leaf_of()) in the opening of `piece`
## (its `entrance.opening`, else OPENING). False: rock, not earthen.
static func dress(icon: PortalIcon, record: Dictionary, piece_name: String = "") -> bool:
	var box := AABB()
	for piece: MeshInstance3D in icon.pieces:
		var each: AABB = piece.transform * piece.mesh.get_aabb()
		box = each if box.size == Vector3.ZERO else box.merge(each)
	for piece: MeshInstance3D in icon.pieces:
		piece.position += Vector3(0.0, -BASE_SINK, BACK)
	var front: float = box.position.z + BACK
	icon.set_meta("mouth_front", front)
	var middle: float = box.get_center().x
	icon.set_meta(MIDDLE, middle)
	var said: Array = (NatureKit.entry_of(piece_name).get("entrance", {}) as Dictionary).get("opening", [OPENING.x, OPENING.y])
	var opening := Vector2(box.size.x * float(said[0]), box.size.y * float(said[1]))
	var plug: float = opening.x * PLUG_OVER
	# A round top only where its whole disc stays over the floor, the opening as tall as it is wide: on a wide, low one (the overhang's)
	# it reached under the floor, a black half disc in front of the model (14265, round 13), and as the icon's lowest point it lifted the
	# model 3.3 off its floor onto a foot of rock (5533, 5800: the opening 6.3 by 3.3 passed the old test, half the width); there the rock
	# over it hides a plain block's corners.
	var arched: bool = opening.y * PLUG_OVER >= plug
	var straight: float = opening.y * PLUG_OVER - (plug * 0.5 if arched else 0.0)
	var tone: Color = (icon.model_look.get("tint", Palette.COUNTRY) as Color) * Color(0.86, 0.85, 0.84)
	var plain: BoxMesh = ShapeLibrary.make_box(Vector3(plug, straight, 0.3))
	icon.add_piece(plain, Transform3D(Basis(), Vector3(middle, straight * 0.5 - BASE_SINK, front + PLUG_IN)),
		OpeningDark.volume(plain, Vector3.BACK, tone), "Mouth")
	if arched:
		var crown: CylinderMesh = ShapeLibrary.make_cylinder(plug * 0.5, plug * 0.5, 0.3, 20)
		icon.add_piece(crown, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(middle, straight - BASE_SINK, front + PLUG_IN)),
			OpeningDark.volume(crown, Vector3.UP, tone), "Mouth")
	var look: Dictionary = icon.model_look
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(0.86, 0.85, 0.84)
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	for i: int in range(ROCK.size()):
		var entry: Array = ROCK[i]
		var name: String = str(entry[0])
		var mesh: Mesh = NatureKit.mesh(name)
		if mesh == null:
			continue
		var bounds: AABB = mesh.get_aabb()
		var wide: float = box.size.x * float(entry[4]) / maxf(bounds.size.x, 0.01)
		var made: bool = NatureKit.imported_pieces().has(name)
		var scale := Vector3(wide, clampf(box.size.y * float(entry[3]) / maxf(bounds.size.y, 0.01), wide * 0.6, wide * TALLEST), wide)
		# A Meshy model as made (its front, +Z, to the room), the flanks leaning in on the mouth.
		var turn: float = (PI - FLANK * signf(float(entry[1]))) if made else i * 1.9
		if made:
			scale = Vector3.ONE * minf(wide, box.size.y * float(entry[3]) / maxf(bounds.size.y, 0.01))
		var foot := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
		var at := Vector3(middle + float(entry[1]) * box.size.x, float(entry[5]) * box.size.y - BASE_SINK - 0.3, front + float(entry[2]) * box.size.z)
		var material: Material = icon.model_material(mesh.surface_get_material(0)) if made \
			else Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK)
		icon.add_piece(mesh, Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(scale), at) * Transform3D(Basis(), -foot), material, "Rock")
	var leaf: String = leaf_of(icon.catalogue_of(), record, icon.way_in(), icon.overlay_of())
	if not leaf.is_empty():
		shut(icon, leaf, Vector3(middle, -BASE_SINK, front + LEAF_IN), opening, rock)
	return false

## The leaf that shuts the mouth of the cave `record`: the bake's, on the way's portal (the bake's door look: "" where the way has no
## door, "iron" of a metal, "timber" of wood, "roots" of growth, "stone" of a slab, a rock, a wall or no name: a hidden door in rock reads as rock).
static func leaf_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}, overlay: MapOverlay = null) -> String:
	if catalogue == null:
		return ""
	way = EntranceModels.way_of(catalogue, record, way)
	return str(EdgeWays.portal_on(catalogue, overlay, str(way.get("room", "")), str(way.get("dir", "")), null, str(record.get("id", ""))).get("leaf", ""))

## The leaf the inset opening of the cave `record` holds (PortalIcon.INSET_LEAVES) by its way: a stone door a hand said is seen, a shut stone
## leaf; else the bake's leaf on the way's portal (the bake's door look): none, the dark; growth a curtain of roots, a slab, rock or wall a stone
## leaf, anything else a rough timber leaf. The one reading for build_cave() and ModelFooting's inset.
static func inset_leaf_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}, overlay: MapOverlay = null) -> String:
	if catalogue == null:
		return ""
	way = EntranceModels.way_of(catalogue, record, way)
	if not catalogue.rooms.has(str(way.get("room", ""))):
		return ""
	if slab(catalogue, record, way, overlay):
		return "stone"
	match leaf_of(catalogue, record, way, overlay):
		"":
			return ""
		"roots":
			return "roots"
		"stone":
			return "stone"
	return "timber"

## Stands the leaf `leaf` (leaf_of()) in the opening of `icon`'s model, `size` across and high, its foot's middle `foot`: a
## Meshy shut door in its rough frame (LEAF_PIECES) as wide as the opening, at most as high, else the cave kit's door leaf in
## the rock's stone or in dark iron, a fringe of roots (roots()), or PortalIcon.inset_leaf()'s timber.
static func shut(icon: PortalIcon, leaf: String, foot: Vector3, size: Vector2, rock: Color) -> void:
	var before: int = icon.pieces.size()
	var made: Mesh = NatureKit.mesh(str(LEAF_PIECES.get(leaf, "")))
	if made != null:
		var bounds: AABB = made.get_aabb()
		var across: float = size.x / maxf(bounds.size.x, 0.01)
		var stretch := Vector3(across, minf(across, size.y / maxf(bounds.size.y, 0.01)), across)
		var at := Vector3(bounds.get_center().x, bounds.position.y, bounds.end.z)
		icon.add_piece(made, Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(stretch), Vector3.ZERO) * Transform3D(Basis(), -at),
			icon.model_material(made.surface_get_material(0)), "DoorLeaf")
	elif leaf == "stone" or leaf == "iron":
		var door: Mesh = CaveKit.door_leaf()
		if door == null:
			return
		var tint: Color = rock * Color(1.2, 1.2, 1.16) if leaf == "stone" else Color(0.2, 0.2, 0.22)
		icon.add_piece(door, CaveKit.leaf_fit(door, size, LEAF_DEEP), Palette.shade(door.surface_get_material(0) as StandardMaterial3D, tint, 0.0, 0.08), "DoorLeaf")
	elif leaf == "roots":
		roots(icon, size)
	else:
		icon.inset_leaf(leaf, size.x, maxf(size.y - size.x * 0.5, 0.5), rock)
		for i: int in range(before, icon.pieces.size()):
			icon.pieces[i].position.z -= PortalIcon.INSET_DARK
	for i: int in range(before, icon.pieces.size()):
		icon.pieces[i].position += foot

## How many roots hang in a hole ROOTS_EVERY across, and how far down they reach as shares of the hole's height there.
const ROOTS_EVERY: float = 0.16
const ROOTS_HANG := Vector2(0.3, 0.8)

## A fringe of hanging roots in the opening, `size` across and high, its foot's middle at the origin: many thin, tapering
## roots from the opening's rounded top, most reaching a third to most of the way down, a few to the floor, each leaning a
## little. The inset's curtain (13 roots of 0.05 to 0.11 all down to the floor) read as long sticks in the shoulder's tall
## hole (9020, round 16).
static func roots(icon: PortalIcon, size: Vector2) -> void:
	var bark: Material = PortalIcon.plain_material(PortalIcon.ROOT_BARK)
	var count: int = maxi(int(size.x / ROOTS_EVERY), 8)
	var spring: float = maxf(size.y - size.x * 0.5, 0.5)
	for i: int in range(count):
		var x: float = (float(i) / float(count - 1) - 0.5) * (size.x - 0.2)
		var top: float = spring + sqrt(maxf(size.x * size.x * 0.25 - x * x, 0.0)) - 0.1
		var reach: float = 1.0 if PortalIcon.face_hash01(i * 17 + 5) > 0.85 else lerpf(ROOTS_HANG.x, ROOTS_HANG.y, PortalIcon.face_hash01(i * 7 + 3))
		var hang: float = maxf(top * reach, 0.3)
		var thick: float = lerpf(0.025, 0.06, PortalIcon.face_hash01(i * 13 + 1))
		var lean := Basis(Vector3.BACK, (PortalIcon.face_hash01(i * 5 + 2) - 0.5) * 0.25) * Basis(Vector3.RIGHT, (PortalIcon.face_hash01(i * 11) - 0.5) * 0.2)
		icon.add_piece(ShapeLibrary.make_cylinder(thick * 0.3, thick, hang, 4), Transform3D(lean,
			Vector3(x, top - hang * 0.5, 0.1 * PortalIcon.face_hash01(i * 3))), bark, "DoorLeaf")

# --- The funnel (a true way down or a hand's pick; FEAT.144 T13) ---

## The ring's boulders by the piece, and how many, and how far out the second row of small stones stands.
const HOLE_BOULDERS: Array[String] = ["boulder_round_a", "boulder_round_b", "boulder_round_c"]
const HOLE_RING: int = 10
const HOLE_OUTER: int = 6
## The hole's radius at its rim, as a share of the footprint across, its least and most, in units.
const HOLE_RADIUS_SHARE: float = 0.12
const HOLE_RADIUS := Vector2(1.5, 2.2)
## How far the rim stands over the floor, and how deep the funnel goes (under the land, so only its rim shows).
const HOLE_RIM_HEIGHT: float = 0.15
const HOLE_DEPTH: float = 0.9
const HOLE_TRACK_STONES: int = 4

## The ramp: how far it reaches back from the rim, how far down it goes at the rim's lip, how wide it is as a share of the hole's radius.
const HOLE_RAMP_LENGTH: float = 2.6
const HOLE_RAMP_FALL: float = 0.75
const HOLE_RAMP_WIDE: float = 1.5
## How near the way's front (as an angle round the ring) a boulder is left out of the ring where the ramp comes in.
const HOLE_RAMP_GAP: float = 0.62

## Draws the hole in `icon` on a footprint `across` by `deep`, its middle `aside` along the front; `leaf` lays a flat slab of rock
## half over it, pushed aside (a hand's stone door, CaveMouth.slab()); `ramp` slopes a short ramp down into it (the bake's `ramp`).
static func build_hole(icon: PortalIcon, across: float, deep: float, look: Dictionary, aside: float, leaf: bool, ramp: bool = false) -> void:
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(0.86, 0.85, 0.84)
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	var radius: float = clampf(across * HOLE_RADIUS_SHARE, HOLE_RADIUS.x, HOLE_RADIUS.y)
	var front: float = -deep * 0.5 + PortalIcon.MOUTH_INSET
	var centre: Vector3 = centre_of(across, deep, aside)
	icon.set_meta(CENTRE, centre)
	# Dark all through and seen from both sides: from over the rim its inside, from the side where the land falls away its wall.
	var pit: CylinderMesh = ShapeLibrary.make_cylinder(radius * 0.4, radius * 0.95, HOLE_DEPTH, 20, 1)
	icon.add_piece(pit, Transform3D(Basis(), centre + Vector3(0.0, HOLE_RIM_HEIGHT - HOLE_DEPTH * 0.5, 0.0)),
		OpeningDark.volume(pit, Vector3.UP, rock), "Pit")
	var seed: int = hash(icon.look_seed())
	for ring: int in range(2):
		var count: int = HOLE_RING if ring == 0 else HOLE_OUTER
		for k: int in range(count):
			var angle: float = TAU * (k + 0.5 * ring) / count + float(seed & 3) * 0.1
			if ramp and absf(wrapf(angle + PI * 0.5, -PI, PI)) < HOLE_RAMP_GAP:
				continue   # the ring is open where the ramp comes in (the front is -Z, angle -PI/2)
			var name: String = HOLE_BOULDERS[(k + ring + (seed >> 3)) % HOLE_BOULDERS.size()]
			var mesh: Mesh = NatureKit.mesh(name)
			if mesh == null:
				continue
			var far: float = radius + (0.35 if ring == 0 else 1.5)
			var wide: float = (1.7 if ring == 0 else 1.1) * (0.85 + 0.3 * PortalIcon.face_hash01(k * 7 + ring * 3 + seed))
			var sx: float = wide / NatureKit.width_of(name)
			var sy: float = sx * (0.9 if ring == 0 else 0.7)
			var at := Vector3(centre.x + cos(angle) * far, -0.55 if ring == 0 else -0.2, centre.z + sin(angle) * far)
			icon.add_piece(mesh, Transform3D(Basis(Vector3.UP, k * 1.9) * Basis.from_scale(Vector3(sx, sy, sx)), at),
				Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK), "Rim")
	if ramp:
		build_hole_ramp(icon, centre, radius, rock)
	var flat: Mesh = NatureKit.mesh("rock_small_flat")
	if flat == null:
		return
	var material: ShaderMaterial = Palette.shade(flat.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK)
	if leaf:
		var slab: float = radius * 1.6 / NatureKit.width_of("rock_small_flat")
		icon.add_piece(flat, Transform3D(Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3(slab, 1.0, slab)), centre + Vector3(radius * 0.9, HOLE_RIM_HEIGHT - 0.1, radius * 0.3)), material, "DoorLeaf")
	# The track: flat stones laid from the footprint's front to the rim.
	var reach: float = centre.z - radius - 0.4 - front
	for step: int in range(HOLE_TRACK_STONES):
		var w: float = 1.1 / NatureKit.width_of("rock_small_flat")
		icon.add_piece(flat, Transform3D(Basis(Vector3.UP, step * 1.3) * Basis.from_scale(Vector3(w, 1.0, w)),
			Vector3(aside + 0.2 * (step % 2) - 0.1, 0.02, front + reach * (float(step) + 0.5) / HOLE_TRACK_STONES)), material, "Way")

## Draws the cave `record`'s way in on `icon` by the bake's `mouth` (FEAT.224): a `hole` (a true way down or a hand's pick) is the funnel in its ring
## of stones (the bake's `ramp` slopes into it); every other cave is the inset opening cut into the land the bake raised (no rock model on top,
## Fable E4), which ModelFooting.inset() sets at the bake's seat (a `bank` mouth's at the shore, at the water's level).
static func build_cave(icon: PortalIcon, record: Dictionary, across: float, deep: float, look: Dictionary, aside: float) -> void:
	var catalogue: MapCatalogue = icon.catalogue_of()
	var way: Dictionary = icon.way_in()
	if way.has(BankMouth.SILL):      # a cave entered up out of a river: its mouth at the bank line, raised by the bake's sill (FIX.636)
		BankMouth.build(icon, look, float(way[BankMouth.SILL]))
		return
	var mouth: String = mouth_of(catalogue, record, way, icon.overlay_of())
	icon.set_meta(MOUTH, mouth)
	if mouth != "hole":
		if mouth.is_empty() and stands_outdoors(catalogue, way):
			# A cave's way with no setting value from the open land (the edge's `cut` piece, mouth ""): the plain inset stood free at the side
			# line, nothing behind it (17501 S into the Catacombs); the closed rock as a knob. A doorway in a wall (indoors, a
			# tunnel or cavern, a room of water) keeps the inset; a city street takes the rock (9559 S).
			build_knob(icon, look, inset_leaf_of(catalogue, record, way, icon.overlay_of()), stands_free(catalogue, way))
			return
		if no_pocket(catalogue, record, way, icon.overlay_of()):
			# E21 rule 4: no pocket laid, no inset in the land. Never nothing on the open land: the small rock with its hole (build_knob()),
			# but under water or under the land (stands_unlaid()); from a room of open water the free rock (stands_in_water()).
			if stands_unlaid(catalogue, record, way, icon.overlay_of()):
				build_knob(icon, look, inset_leaf_of(catalogue, record, way, icon.overlay_of()), stands_free(catalogue, way))
			elif stands_in_water(catalogue, record, way, icon.overlay_of()):
				# From a room of water: the whole free rock on its wet rock, a ledge before its opening (BankMouth.build(), FIX.635)
				BankMouth.build(icon, look, 0.0, true, inset_leaf_of(catalogue, record, way, icon.overlay_of()))
			return
		# Its leaf from the first (the bake's): a hidden way's mouth is shut by it whether or not a seat is found (FaceCover stands no wall
		# of dressed stone before a cave's mouth).
		icon.build_inset(look, inset_leaf_of(catalogue, record, way, icon.overlay_of()), mouth != "hump", crawl_of(catalogue, record, way),
			frame_of(catalogue, record, way))
		return
	var portal: Dictionary = EdgeWays.portal_on(catalogue, icon.overlay_of(), str(way.get("room", "")), str(way.get("dir", "")), null, str(record.get("id", ""))) if catalogue != null else {}
	build_hole(icon, across, deep, look, aside, slab(catalogue, record, way, icon.overlay_of()), bool(portal.get("ramp", false)))
	icon.earthen = true

## The middle of a mouth drawn on a footprint `across` by `deep`, `aside` along the front, in the icon's frame (the funnel's).
static func centre_of(across: float, deep: float, aside: float) -> Vector3:
	var radius: float = clampf(across * HOLE_RADIUS_SHARE, HOLE_RADIUS.x, HOLE_RADIUS.y)
	return Vector3(aside, 0.0, -deep * 0.5 + PortalIcon.MOUTH_INSET + radius + 1.4)

## The ramp: one packed-earth slope from the ground at the front of the rim down to the funnel's dark, HOLE_RAMP_FALL lower where it meets
## the hole, between the open stretch of the ring (a short slope: it never reaches a storey, and the land round it is not cut).
static func build_hole_ramp(icon: PortalIcon, centre: Vector3, radius: float, rock: Color) -> void:
	var slope: float = atan2(HOLE_RAMP_FALL, HOLE_RAMP_LENGTH)
	var length: float = sqrt(HOLE_RAMP_LENGTH * HOLE_RAMP_LENGTH + HOLE_RAMP_FALL * HOLE_RAMP_FALL)
	var thick: float = 0.2
	var wide: float = radius * HOLE_RAMP_WIDE
	var top: Vector3 = Vector3(centre.x, -0.03, centre.z - radius * 0.9 - HOLE_RAMP_LENGTH)   # on the ground, its high end
	var lip: Vector3 = top + Vector3(0.0, -HOLE_RAMP_FALL, HOLE_RAMP_LENGTH)   # where the slope meets the hole's edge, its low end
	var middle: Vector3 = (lip + top) * 0.5
	var down := Basis(Vector3.RIGHT, slope)   # the box's +Z end turns down towards the hole
	icon.add_piece(ShapeLibrary.make_box(Vector3(wide, thick, length)), Transform3D(down, middle - down.y * thick * 0.5),
		MaterialLibrary.standard(rock * Color(0.78, 0.72, 0.62), 1.0), "Ramp")
