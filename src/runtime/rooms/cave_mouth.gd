class_name CaveMouth
extends RefCounted
const LapSpy_cave_mouth = preload("res://tools/lap_spy.gd")
# A cave's way in (FEAT.224; Fable E4, 2026-11-12: the opening is cut into the rock the bake raised, no rock model on top of it): the
# bake decides what the mouth sits in (the edge's portal `mouth`) and raises that land, with a level terrace before it and the opening's
# seat (bake/planes/mouth_land.py, mouth_seats.json); the game only places. Which mouth a way gets is ONE word of the bake's (fact wayin.drawn,
# bake/planes/mouth_choice.py; look_of() reads it, MAPEDIT.1314), and none draws a leaf (the way's leaf and a secret's cover are WayObject's). The inset opening
# (PortalIcon.build_inset(): the dark recess and its lip), which ModelFooting.inset() sets at the seat at its way's floor (INTO_FACE), never on a plinth;
# a rock value has the layered lintel, a knoll's (hump) the plain lip. A `bank` mouth is the same opening at the water's level, seated by the
# bake at the shore. A mouth that is a `hole` (a true way down or a hand's pick) is the funnel, build_hole(). The game reads no land height
# to choose any of it.

## The looks DressedMouth.dress() sets into rock (its ROCK, its dark, its leaf) and ModelFooting sets into a face where one stands:
## the Dwarven portal and the natural rock arch, never free-standing (the coordinator, 2026-11-07).
const DRESSED: Array[String] = ["dwarf_portal", "arch_natural"]
## The baked mouth values (the edge's portal `mouth`) the bake raised rock or a knoll for: the opening is set into what stands behind it.
const RAISING: Array[String] = ["outcrop", "rock_face", "hump", "fissure"]
## The baked mouth values the land stage seats (mouth_seats.json): the raising ones and the bank (a terrace at the water's level).
## The same list as the edge bake's (door_look.gd MOUTH_SEATED, bake/planes/mouth_land.py SEATED): the game reads the record, decides nothing.
const SEATED: Array[String] = ["outcrop", "rock_face", "hump", "fissure", "bank"]
## The meta of an icon whose mouth is drawn on the footprint's front: the funnel's (or the opening's) middle in the icon's frame, at the floor it is drawn from.
const CENTRE: StringName = &"mouth_centre"
## The meta of a dressed icon: the middle of its model's opening across the front (x in the icon's frame), where ModelFooting reads the face.
const MIDDLE: StringName = &"mouth_middle"
## The meta of an icon: the baked mouth value it was drawn for.
const MOUTH: StringName = &"mouth_value"
## The meta of an icon: the look look_of() gave its way (one of LOOKS), as build_cave() drew it.
const LOOK: StringName = &"mouth_look"
## How high a face must rise behind a dressed model (DRESSED) for ModelFooting.inset() to set it in: its own rock (ROCK)
## makes up the rest.
const HOLD: float = 3.0
const BANK_ARROW: float = 2.4
## The sides of a way, in Grid.OFFSETS' order.
const SIDES: Array[String] = ["west", "north", "east", "south"]

static func mouth_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}) -> String:
	LapSpy_cave_mouth.lap("cave_mouth:36")
	if catalogue == null:
		LapSpy_cave_mouth.lap("cave_mouth:37")
		return ""
	LapSpy_cave_mouth.lap("cave_mouth:38")
	way = EntranceModels.way_of(catalogue, record, way)
	LapSpy_cave_mouth.lap("cave_mouth:39")
	if way.has(BankMouth.SILL):
		LapSpy_cave_mouth.lap("cave_mouth:40")
		return BANK if not is_nan(seat_of(catalogue, record, way).x) else ""
	LapSpy_cave_mouth.lap("cave_mouth:41")
	var outside: String = str(way.get("room", ""))
	LapSpy_cave_mouth.lap("cave_mouth:42")
	if not catalogue.room_table.has(outside):
		LapSpy_cave_mouth.lap("cave_mouth:43")
		return ""
	LapSpy_cave_mouth.lap("cave_mouth:44")
	var mouth: String = str(BakedEdges.portal_on(catalogue, outside, str(way.get("dir", "")), str(record.get("id", ""))).get("mouth", ""))
	LapSpy_cave_mouth.lap("cave_mouth:45")
	return laid_value(mouth, KeptClear.mouth_seats(catalogue), "%s:%s" % [outside, str(way.get("dir", ""))])

## The mouth `mouth` of the way "room:side" `key` as the land stage laid it (the SEATS file `seats`): a raising one in its `hill` list
## (bake/planes/mouth_land.py lay_all(), MAPEDIT.574: a hillside cave on flat land laid into a small knoll) is a hump, its inset the knoll's
## earth with no rock lintel (build_inset()), never an outcrop's or a rock face's rock; else the edge's own.
static func laid_value(mouth: String, seats: Variant, key: String) -> String:
	LapSpy_cave_mouth.lap("cave_mouth:51")
	if mouth in RAISING and seats is Dictionary and key in ((seats as Dictionary).get("hill", []) as Array):
		LapSpy_cave_mouth.lap("cave_mouth:52")
		return "hump"
	LapSpy_cave_mouth.lap("cave_mouth:53")
	return mouth

## The bake's pieces of a way in that are an opening set into the land the bake raised (the door look record's cut and inset pieces):
## CaveMouth.build_cave()'s inset at the bake's seat, at the front way as at another (LocalSpaceRoot.configure_portal()).
const SET_IN_PIECES: Array[String] = ["cut", "inset"]

## What the front way of the place `record` shows: the record, or where the bake's piece there is set into the land (SET_IN_PIECES) the
## inset in the face it raised, in the icon's own shape, never the place's model or town standing before the face (MAPEDIT.162/330:
## the Dwarven Halls' hold model stood as a slab over the gate at Marble Staircase 86 W).
static func front_shown(map: MapCatalogue, record: Dictionary) -> Dictionary:
	LapSpy_cave_mouth.lap("cave_mouth:63")
	var front: Dictionary = map.layout.front_way(StringName(str(record.get("id", ""))))
	# a model the place's line names stands as itself, set in or not (never dropped: FIX.851, the Blue Mountains hold at 86 W)
	LapSpy_cave_mouth.lap("cave_mouth:65")
	if front.is_empty() or str(record.get("icon", "")) == "cave" or not PortalIcon.named_model(record).is_empty():
		LapSpy_cave_mouth.lap("cave_mouth:66")
		return record
	LapSpy_cave_mouth.lap("cave_mouth:67")
	var piece: String = str(BakedEdges.portal_on(map, str(front.get("room", "")), str(front.get("dir", "")), str(record.get("id", ""))).get("piece", ""))
	LapSpy_cave_mouth.lap("cave_mouth:68")
	if not piece in SET_IN_PIECES:
		LapSpy_cave_mouth.lap("cave_mouth:69")
		return record
	LapSpy_cave_mouth.lap("cave_mouth:70")
	var shown: Dictionary = record.duplicate()
	LapSpy_cave_mouth.lap("cave_mouth:71")
	shown["icon"] = "cave"
	LapSpy_cave_mouth.lap("cave_mouth:72")
	shown["model"] = EntranceModels.BUILT
	LapSpy_cave_mouth.lap("cave_mouth:73")
	return shown

## How far the face's foot may stand from the seat's out along the model's back, and the sink of the model's base under the floor.
const SEAT_FRONT: float = -0.2

const SEATS: String = BakeFolder.MOUTH_SEATS

## The baked seat of the mouth of the cave `record` (the bake folder's SEATS, by the room outside and its side): Vector2(out, along), units past
## the room's side and along it from its middle, where the opening's front stands, at the face's foot. NAN where the bake set none.
static func seat_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}, _overlay: MapOverlay = null) -> Vector2:
	LapSpy_cave_mouth.lap("cave_mouth:83")
	if catalogue == null:
		LapSpy_cave_mouth.lap("cave_mouth:84")
		return Vector2(NAN, NAN)
	LapSpy_cave_mouth.lap("cave_mouth:85")
	way = EntranceModels.way_of(catalogue, record, way)
	LapSpy_cave_mouth.lap("cave_mouth:86")
	var seats: Variant = KeptClear.mouth_seats(catalogue)
	LapSpy_cave_mouth.lap("cave_mouth:87")
	if not seats is Dictionary:
		LapSpy_cave_mouth.lap("cave_mouth:88")
		return Vector2(NAN, NAN)
	LapSpy_cave_mouth.lap("cave_mouth:89")
	var seat: Variant = ((seats as Dictionary).get("seats", {}) as Dictionary).get("%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))], [])
	LapSpy_cave_mouth.lap("cave_mouth:90")
	if seat is Array and (seat as Array).size() >= 2:
		LapSpy_cave_mouth.lap("cave_mouth:91")
		return Vector2(float((seat as Array)[0]), float((seat as Array)[1]))
	LapSpy_cave_mouth.lap("cave_mouth:92")
	return Vector2(NAN, NAN)

## The looks of a cave way's mouth (look_of()), each drawn from one word of the bake (mouth_seats.json `drawn`, fact wayin.drawn,
## bake/planes/mouth_choice.py drawn_table()): the inset opening in the pocket the bake laid (`pocket`), the funnel (`pocket` where the bake's
## mouth is a `hole`, build_hole()), the small rock with its hole on the land as it is (`knob`; `free_rock` the whole one, build_knob()), the
## same rock at the water (`water_rock`, BankMouth.build()), the dark opening cut into a bridge's abutment where the way's room of water lies
## under the deck (`abutment_opening`, build_abutment_opening(); the user, 2026-12-04, FIX.904), the dark opening behind the waterfall the way passes behind (`fall_opening`:
## Waterfalls.opening_mesh(), the user's standing rule: the falling water and its opening are the way in, never a rock or a door piece;
## 16444 W), or nothing (`none`, with the bake's reason: a hand's outside: none, a gem is its front). The game decides none of it.
const INSET: String = "inset"
const KNOB_LOOK: String = "knob"
const BANK: String = "bank"
const HOLE: String = "hole"
const FALLS: String = "falls"
const ABUTMENT: String = "abutment"
const NONE: String = "none"
const LOOKS: Array[String] = [INSET, KNOB_LOOK, BANK, HOLE, FALLS, ABUTMENT, NONE]
## The look of each word of the bake's (bake/planes/mouth_choice.py MOUTHS, and `none`).
const LOOK_OF_WORD := {"pocket": INSET, "knob": KNOB_LOOK, "free_rock": KNOB_LOOK, "water_rock": BANK, "abutment_opening": ABUTMENT,
	"fall_opening": FALLS, "none": NONE}
## The key of the words' table in SEATS (bake/planes/mouth_choice.py DRAWN_KEY).
const DRAWN: String = "drawn"
## The meta of a knob that stands in a room of water or at a bank (BANK): ModelFooting.knob_on_land() sets its sill at the water.
const WATER: StringName = &"knob_water"
## The meta of a mouth that stands clear of a town's roofs (look_of() `clear`): ModelFooting.to_side() keeps its back on the side line,
## its depth in the room, never past the line onto the town.
const CLEAR: StringName = &"mouth_clear"
## The icons of a whole settlement drawn in its own frame (a walled town, a village; as ModelFooting.SETTLED): town_across()'s.
const SETTLEMENTS: Array[String] = ["town", "village"]

## The bake's row of the way into the cave `record` at `way` (SEATS `drawn`, by the room outside and its side): {"drawn": word, "why"?:
## the reason of a `none`}; {} where the bake wrote none (a world baked before E3: rebake it).
static func drawn_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}) -> Dictionary:
	LapSpy_cave_mouth.lap("cave_mouth:125")
	way = EntranceModels.way_of(catalogue, record, way) if catalogue != null else way
	LapSpy_cave_mouth.lap("cave_mouth:126")
	var seats: Variant = KeptClear.mouth_seats(catalogue)
	LapSpy_cave_mouth.lap("cave_mouth:127")
	var rows: Variant = (seats as Dictionary).get(DRAWN) if seats is Dictionary else null
	LapSpy_cave_mouth.lap("cave_mouth:128")
	var row: Variant = (rows as Dictionary).get("%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))]) if rows is Dictionary else null
	LapSpy_cave_mouth.lap("cave_mouth:129")
	return row if row is Dictionary else {}

static func worded(catalogue: MapCatalogue, record: Dictionary) -> bool:
	LapSpy_cave_mouth.lap("cave_mouth:132")
	return str(record.get("icon", "")) == "cave" and str(LOOK_OF_WORD.get(str(drawn_of(catalogue, record).get("drawn", "")), NONE)) != NONE

## What the mouth of the way into the cave `record` at `way` is drawn as, and where: the READER of the bake's word (drawn_of(); MAPEDIT.1314:
## a chain of yes/no tests in the game whose unmatched end drew nothing left Tharbad's 11595 N, under its bridge and in its town, without
## a mouth). {"look": one of LOOKS, "why": a `none`'s reason, "sill": a bank way's sill over the river (BankMouth.SILL, else 0),
## "whole": the whole free rock (`free_rock`, KNOB_FREE), "clear": its back on the side line, clear of a town's footprint across the side
## (104383 S into the Grey Havens: town_across(), a placement input)}. A way the bake wrote no word for (a made-up map's; a world without
## the table is rebaked, the bake's check way_in_words holds every way of the world to its word) is said and drawn as the plain inset.
## The leaf or the cover of the way is never the mouth's: WayObject draws it (way.side_drawn).
static func look_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}) -> Dictionary:
	LapSpy_cave_mouth.lap("cave_mouth:142")
	way = EntranceModels.way_of(catalogue, record, way) if catalogue != null else way
	LapSpy_cave_mouth.lap("cave_mouth:143")
	var row: Dictionary = drawn_of(catalogue, record, way)
	LapSpy_cave_mouth.lap("cave_mouth:144")
	var word: String = str(row.get("drawn", ""))
	LapSpy_cave_mouth.lap("cave_mouth:145")
	var look: String = str(LOOK_OF_WORD.get(word, INSET))
	LapSpy_cave_mouth.lap("cave_mouth:146")
	if row.is_empty():
		LapSpy_cave_mouth.lap("cave_mouth:147")
		if catalogue != null:
			LapSpy_cave_mouth.lap("cave_mouth:148")
			push_warning("CaveMouth: %s has no `%s` word for %s:%s (fact wayin.drawn; a made-up map's way, or the world lacks the table: rebake)"
				% [SEATS, DRAWN, way.get("room"), way.get("dir")])
	elif not LOOK_OF_WORD.has(word):
		LapSpy_cave_mouth.lap("cave_mouth:151")
		push_error("CaveMouth: %s:%s has the word %s, no cave mouth's (bake/planes/mouth_choice.py MOUTHS): drawn as the inset"
			% [way.get("room"), way.get("dir"), word])
	LapSpy_cave_mouth.lap("cave_mouth:153")
	if look == INSET and mouth_of(catalogue, record, way) == "hole":
		LapSpy_cave_mouth.lap("cave_mouth:154")
		look = HOLE
	LapSpy_cave_mouth.lap("cave_mouth:155")
	var found: Dictionary = {"look": look, "why": str(row.get("why", "")), "sill": float(way.get(BankMouth.SILL, 0.0)),
		"whole": word == "free_rock", "clear": false}
	LapSpy_cave_mouth.lap("cave_mouth:157")
	if look in [BANK, KNOB_LOOK] and catalogue != null:
		LapSpy_cave_mouth.lap("cave_mouth:158")
		found["clear"] = town_across(catalogue, way)
	LapSpy_cave_mouth.lap("cave_mouth:159")
	return found

static func town_across(catalogue: MapCatalogue, way: Dictionary) -> bool:
	LapSpy_cave_mouth.lap("cave_mouth:162")
	var room: String = str(way.get("room", ""))
	LapSpy_cave_mouth.lap("cave_mouth:163")
	var side: int = SIDES.find(str(way.get("dir", "")))
	LapSpy_cave_mouth.lap("cave_mouth:164")
	if not catalogue.room_table.has(room) or side < 0:
		LapSpy_cave_mouth.lap("cave_mouth:165")
		return false
	LapSpy_cave_mouth.lap("cave_mouth:166")
	var layout: MapLayout = catalogue.layout
	LapSpy_cave_mouth.lap("cave_mouth:167")
	var rect: Rect2 = layout.rect_of(room)
	LapSpy_cave_mouth.lap("cave_mouth:168")
	var past: Vector2 = (rect.get_center() + Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y) * (rect.size * 0.5 + Vector2(0.5, 0.5))).round()
	LapSpy_cave_mouth.lap("cave_mouth:169")
	var across: Variant = SpaceRead.footprints(layout, layout.frame_of(room)).get(Vector3i(int(past.x), int(past.y), layout.cell_of(room).z))
	LapSpy_cave_mouth.lap("cave_mouth:170")
	return across != null and str(layout.space(StringName(str(across))).get("icon", "")) in SETTLEMENTS

## How wide and tall the rock behind a knob's opening stands, and how far behind the opening its middle lies.
const KNOB_ROCK := Vector2(6.65, 5.25)
const KNOB_BACK: float = 0.8
## The meta a knob's icon carries (ModelFooting.knob_on_land()).
const KNOB: StringName = &"knob"

## The frame models that are a whole rock with a hole through it, which may stand free as a knob (data/props/mouth_frames.json ids).
const KNOB_FRAMES: Array[String] = ["urgent_cave_mouth_overhang_rock", "opening_rockface_cleft_mouth", "p1_natural_rock_arch", "next_cave_mouth_rock_shoulder"]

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

## The frame ({"model", "scale"}, as the bake's: MouthFrame.build()) of a knob, by `seed`: the closed rock (FREE_FRAMES) where installed,
## scaled alike every way to stand within knob_most() (on the world's land: the user's small boulder with a very little black entrance) or
## KNOB_FREE (`free`: a room of a drawn place); else one of KNOB_FRAMES whose row and file are there, scaled alike across and up and
## squeezed to the depth; {} where none is installed.
## `hand`: the mouth model a hand gave the place (HAND_MOUTH; MAPEDIT.1049, the user of 106051 W's dark rock entrance: "nice. could be a
## bit smaller"): that model whatever the seed, in its own colours, at its own size at most and within KNOB_FREE (smaller than the
## footprint it stood raw over), turned and seated as any knob: facing the room, its closed back behind its opening.
static func knob_frame(seed: int, free: bool = false, hand: String = "") -> Dictionary:
	LapSpy_cave_mouth.lap("cave_mouth:204")
	var own: Dictionary = MouthFrame.row_of(hand) if not hand.is_empty() else {}
	LapSpy_cave_mouth.lap("cave_mouth:205")
	if not own.is_empty() and ResourceLoader.exists(str(own.get("path", ""))):
		LapSpy_cave_mouth.lap("cave_mouth:206")
		var box: Dictionary = own.get("bounds", {})
		LapSpy_cave_mouth.lap("cave_mouth:207")
		var dims := Vector3.ONE
		LapSpy_cave_mouth.lap("cave_mouth:208")
		for axis: int in range(3):
			LapSpy_cave_mouth.lap("cave_mouth:209")
			var reach: Array = box.get(["x", "y", "z"][axis], [0.0, 1.0])
			LapSpy_cave_mouth.lap("cave_mouth:210")
			dims[axis] = maxf(float(reach[1]) - float(reach[0]), 0.01)
		LapSpy_cave_mouth.lap("cave_mouth:211")
		var s: float = minf(minf(KNOB_FREE.x / dims.x, KNOB_FREE.y / dims.y), 1.0)
		LapSpy_cave_mouth.lap("cave_mouth:212")
		var shut: bool = hand in FREE_FRAMES or not bool((own.get("opening", {}) as Dictionary).get("through", true))
		LapSpy_cave_mouth.lap("cave_mouth:213")
		var mine: Dictionary = {"model": hand, "scale": [s, s, s if shut else minf(s, KNOB_FREE.z / dims.z)], MouthFrame.OWN_COLOUR: true}
		LapSpy_cave_mouth.lap("cave_mouth:214")
		return mine
	LapSpy_cave_mouth.lap("cave_mouth:215")
	var pool: Array[String] = []
	LapSpy_cave_mouth.lap("cave_mouth:216")
	for ids: Array[String] in [FREE_FRAMES, KNOB_FRAMES] as Array[Array]:
		LapSpy_cave_mouth.lap("cave_mouth:217")
		for id: String in ids:
			LapSpy_cave_mouth.lap("cave_mouth:218")
			var row: Dictionary = MouthFrame.row_of(id)
			LapSpy_cave_mouth.lap("cave_mouth:219")
			if not row.is_empty() and ResourceLoader.exists(str(row.get("path", ""))):
				LapSpy_cave_mouth.lap("cave_mouth:220")
				pool.append(id)
		LapSpy_cave_mouth.lap("cave_mouth:221")
		if not pool.is_empty():
			LapSpy_cave_mouth.lap("cave_mouth:222")
			break
	LapSpy_cave_mouth.lap("cave_mouth:223")
	if pool.is_empty():
		LapSpy_cave_mouth.lap("cave_mouth:224")
		return {}
	LapSpy_cave_mouth.lap("cave_mouth:225")
	var picked: String = pool[posmod(seed, pool.size())]
	LapSpy_cave_mouth.lap("cave_mouth:226")
	var bounds: Dictionary = MouthFrame.row_of(picked).get("bounds", {})
	LapSpy_cave_mouth.lap("cave_mouth:227")
	var size := Vector3.ONE
	LapSpy_cave_mouth.lap("cave_mouth:228")
	for axis: int in range(3):
		LapSpy_cave_mouth.lap("cave_mouth:229")
		var span: Array = bounds.get(["x", "y", "z"][axis], [0.0, 1.0])
		LapSpy_cave_mouth.lap("cave_mouth:230")
		size[axis] = maxf(float(span[1]) - float(span[0]), 0.01)
	LapSpy_cave_mouth.lap("cave_mouth:231")
	var most: Vector3 = KNOB_FREE if free else MouthFrame.knob_most()
	LapSpy_cave_mouth.lap("cave_mouth:232")
	var fit: float = minf(most.x / size.x, most.y / size.y)
	LapSpy_cave_mouth.lap("cave_mouth:233")
	if free:
		LapSpy_cave_mouth.lap("cave_mouth:234")
		fit = minf(fit, KNOB_FREE_GROW)
	LapSpy_cave_mouth.lap("cave_mouth:235")
	var closed: bool = picked in FREE_FRAMES
	LapSpy_cave_mouth.lap("cave_mouth:236")
	var frame: Dictionary = {"model": picked, "scale": [fit, fit, fit if closed else minf(fit, most.z / size.z)]}
	LapSpy_cave_mouth.lap("cave_mouth:237")
	return frame

const KNOB_MOUTHS: StringName = &"knob_mouths"
const KNOB_LEAF_IN: float = 1.1
const KNOB_LEAF_SUNK: float = 0.14
const KNOB_BACKING: StringName = &"knob_backing"
const KNOB_BACKING_GAP: float = 0.01
const KNOB_PROUD_MOST: float = 1.0

static func knob_stood(icon: PortalIcon) -> void:
	LapSpy_cave_mouth.lap("cave_mouth:247")
	if icon == null or not icon.has_meta(KNOB) or not icon.has_meta(MouthFrame.FRAME_OPENING) or not icon.is_inside_tree():
		LapSpy_cave_mouth.lap("cave_mouth:248")
		return
	LapSpy_cave_mouth.lap("cave_mouth:249")
	icon.add_to_group(KNOB_MOUTHS)
	LapSpy_cave_mouth.lap("cave_mouth:250")
	for node: Node in icon.get_tree().get_nodes_in_group(WayObject.GROUP):
		LapSpy_cave_mouth.lap("cave_mouth:251")
		var way := node as WayObject
		LapSpy_cave_mouth.lap("cave_mouth:252")
		if way != null:
			LapSpy_cave_mouth.lap("cave_mouth:253")
			way.meet_knob.call_deferred()

static func knob_of(way: Node, face: Dictionary) -> PortalIcon:
	LapSpy_cave_mouth.lap("cave_mouth:256")
	if not way.is_inside_tree():
		LapSpy_cave_mouth.lap("cave_mouth:257")
		return null
	LapSpy_cave_mouth.lap("cave_mouth:258")
	for node: Node in way.get_tree().get_nodes_in_group(KNOB_MOUTHS):
		LapSpy_cave_mouth.lap("cave_mouth:259")
		var icon := node as PortalIcon
		LapSpy_cave_mouth.lap("cave_mouth:260")
		if icon != null and not icon.is_queued_for_deletion() and TypedRead.text(icon.way_in(), "room") == TypedRead.text(face, "room") \
				and TypedRead.text(icon.way_in(), "dir") == TypedRead.text(face, "dir"):
			LapSpy_cave_mouth.lap("cave_mouth:262")
			return icon
	LapSpy_cave_mouth.lap("cave_mouth:263")
	return null

static func knob_leaf_place(icon: PortalIcon) -> Transform3D:
	LapSpy_cave_mouth.lap("cave_mouth:266")
	var stood: Transform3D = icon.global_transform
	LapSpy_cave_mouth.lap("cave_mouth:267")
	return Transform3D(stood.basis.orthonormalized(), stood * Vector3(0.0, TypedRead.num_of(icon.get_meta(BankMouth.SILL, 0.0)), MouthFrame.FRAME_FRONT + KNOB_LEAF_IN))

static func knob_leaf_size(icon: PortalIcon) -> Vector2:
	LapSpy_cave_mouth.lap("cave_mouth:270")
	var opening: Vector2 = icon.get_meta(MouthFrame.FRAME_OPENING)
	LapSpy_cave_mouth.lap("cave_mouth:271")
	var scale: Vector3 = icon.global_transform.basis.get_scale()
	LapSpy_cave_mouth.lap("cave_mouth:272")
	return Vector2(opening.x * scale.x, opening.y * scale.y)

static func knob_seat_leaves(node: Node3D, icon: PortalIcon, mouth: Vector2, view: Node3D) -> void:
	LapSpy_cave_mouth.lap("cave_mouth:275")
	var leaves: Array[MeshInstance3D] = WayObject.hung_leaves(node)
	LapSpy_cave_mouth.lap("cave_mouth:276")
	if leaves.is_empty():
		LapSpy_cave_mouth.lap("cave_mouth:277")
		return
	LapSpy_cave_mouth.lap("cave_mouth:278")
	var shut := AABB()
	LapSpy_cave_mouth.lap("cave_mouth:279")
	for leaf: MeshInstance3D in leaves:
		LapSpy_cave_mouth.lap("cave_mouth:280")
		var here: AABB = Door.of(leaf).transform_at(0.0) * leaf.mesh.get_aabb()
		LapSpy_cave_mouth.lap("cave_mouth:281")
		shut = here if shut.size == Vector3.ZERO else shut.merge(here)
	LapSpy_cave_mouth.lap("cave_mouth:282")
	var foot: float = clampf(shut.position.y, -mouth.y * KNOB_LEAF_SUNK, 0.0)
	LapSpy_cave_mouth.lap("cave_mouth:283")
	var growth: bool = view != null and str(node.get_meta(WayObject.LEAF_KIND, "")) in WayObject.GROWTH_LEAVES
	LapSpy_cave_mouth.lap("cave_mouth:284")
	var top: float = mouth.y if growth else maxf(shut.end.y, mouth.y)
	LapSpy_cave_mouth.lap("cave_mouth:285")
	var grow: float = (top - foot) / maxf(shut.size.y, 0.01)
	LapSpy_cave_mouth.lap("cave_mouth:286")
	var narrow: float = minf(mouth.x / maxf(shut.size.x, 0.01), 1.0) if growth else 1.0
	LapSpy_cave_mouth.lap("cave_mouth:287")
	var aside: float = -shut.get_center().x * narrow if growth else 0.0
	LapSpy_cave_mouth.lap("cave_mouth:288")
	var seat := Transform3D(Basis.from_scale(Vector3(narrow, grow, 1.0)), Vector3(aside, foot - shut.position.y * grow, 0.0))
	LapSpy_cave_mouth.lap("cave_mouth:289")
	var behind: float = KNOB_LEAF_IN
	LapSpy_cave_mouth.lap("cave_mouth:290")
	var backing: float = INF
	LapSpy_cave_mouth.lap("cave_mouth:291")
	if icon.has_meta(KNOB_BACKING):
		LapSpy_cave_mouth.lap("cave_mouth:292")
		var free: float = TypedRead.num_of(icon.get_meta(KNOB_BACKING)) - KNOB_BACKING_GAP
		LapSpy_cave_mouth.lap("cave_mouth:293")
		var out: float = minf(free - MouthFrame.FRAME_FRONT - KNOB_LEAF_IN - minf(shut.end.z, shut.position.z + KNOB_PROUD_MOST), 0.0)
		LapSpy_cave_mouth.lap("cave_mouth:294")
		node.global_transform = node.global_transform.translated_local(Vector3(0.0, 0.0, out))
		LapSpy_cave_mouth.lap("cave_mouth:295")
		behind += out
		LapSpy_cave_mouth.lap("cave_mouth:296")
		backing = free - MouthFrame.FRAME_FRONT - behind
	LapSpy_cave_mouth.lap("cave_mouth:297")
	for leaf: MeshInstance3D in leaves:
		LapSpy_cave_mouth.lap("cave_mouth:298")
		var door: Door = Door.of(leaf)
		LapSpy_cave_mouth.lap("cave_mouth:299")
		door.frame = seat * door.frame
	LapSpy_cave_mouth.lap("cave_mouth:300")
	if growth:
		LapSpy_cave_mouth.lap("cave_mouth:301")
		lay_growth(node, leaves, mouth.x * 0.5, behind, view)
	LapSpy_cave_mouth.lap("cave_mouth:302")
	for leaf: MeshInstance3D in leaves:
		LapSpy_cave_mouth.lap("cave_mouth:303")
		var door: Door = Door.of(leaf)
		LapSpy_cave_mouth.lap("cave_mouth:304")
		if door.laid == null:
			LapSpy_cave_mouth.lap("cave_mouth:305")
			door.aside = knob_aside(WayLid.leaf_bounds(leaf, door.transform_at(door.open_angle)), mouth.x * 0.5, behind, backing)
		LapSpy_cave_mouth.lap("cave_mouth:306")
		leaf.transform = door.transform_at(door.angle)

static func lay_growth(node: Node3D, leaves: Array[MeshInstance3D], half: float, behind: float, view: Node3D) -> void:
	LapSpy_cave_mouth.lap("cave_mouth:309")
	var ground: Callable = Placement.view_ground(view)
	LapSpy_cave_mouth.lap("cave_mouth:310")
	var order: Array[MeshInstance3D] = leaves.duplicate()
	LapSpy_cave_mouth.lap("cave_mouth:311")
	order.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool: return shut_box(a).get_center().x < shut_box(b).get_center().x)
	LapSpy_cave_mouth.lap("cave_mouth:312")
	var fall := Transform3D(Basis.from_scale(Vector3(1.0, LAID_FLAT, 1.0)) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	LapSpy_cave_mouth.lap("cave_mouth:313")
	for index: int in order.size():
		LapSpy_cave_mouth.lap("cave_mouth:314")
		var leaf: MeshInstance3D = order[index]
		LapSpy_cave_mouth.lap("cave_mouth:315")
		var door: Door = Door.of(leaf)
		LapSpy_cave_mouth.lap("cave_mouth:316")
		var down: Transform3D = fall * door.transform_at(0.0)
		LapSpy_cave_mouth.lap("cave_mouth:317")
		var box: AABB = down * leaf.mesh.get_aabb()
		LapSpy_cave_mouth.lap("cave_mouth:318")
		var shift := Vector3(-half - box.end.x if index * 2 < order.size() else half - box.position.x, 0.0, -behind - box.end.z)
		LapSpy_cave_mouth.lap("cave_mouth:319")
		var middle: Vector3 = view.global_transform.affine_inverse() * (node.global_transform * (box.get_center() + shift))
		LapSpy_cave_mouth.lap("cave_mouth:320")
		var land := Vector3(middle.x, float(ground.call(middle)), middle.z)
		LapSpy_cave_mouth.lap("cave_mouth:321")
		shift.y = (node.global_transform.affine_inverse() * (view.global_transform * land)).y - LAID_SUNK - box.position.y
		LapSpy_cave_mouth.lap("cave_mouth:322")
		var laid := MeshInstance3D.new()
		LapSpy_cave_mouth.lap("cave_mouth:323")
		laid.name = "%sLaid" % leaf.name
		LapSpy_cave_mouth.lap("cave_mouth:324")
		laid.mesh = leaf.mesh
		LapSpy_cave_mouth.lap("cave_mouth:325")
		laid.material_override = leaf.material_override
		LapSpy_cave_mouth.lap("cave_mouth:326")
		laid.set_meta("made", "growth")
		LapSpy_cave_mouth.lap("cave_mouth:327")
		laid.transform = Transform3D(Basis(), shift) * down
		LapSpy_cave_mouth.lap("cave_mouth:328")
		laid.visible = not is_zero_approx(door.angle)
		LapSpy_cave_mouth.lap("cave_mouth:329")
		node.add_child(laid)
		LapSpy_cave_mouth.lap("cave_mouth:330")
		door.laid = laid
		LapSpy_cave_mouth.lap("cave_mouth:331")
		leaf.visible = not is_equal_approx(door.angle, door.open_angle)
		LapSpy_cave_mouth.lap("cave_mouth:332")
		InsideOnly.look_again(leaf)

static func shut_box(leaf: MeshInstance3D) -> AABB:
	LapSpy_cave_mouth.lap("cave_mouth:335")
	return Door.of(leaf).transform_at(0.0) * leaf.mesh.get_aabb()

static func knob_aside(open: AABB, half: float, behind: float, backing: float) -> Vector3:
	LapSpy_cave_mouth.lap("cave_mouth:338")
	var push := Vector3.ZERO
	LapSpy_cave_mouth.lap("cave_mouth:339")
	if open.position.x < half and open.end.x > -half:
		LapSpy_cave_mouth.lap("cave_mouth:340")
		push.x = half - open.position.x if open.get_center().x >= 0.0 else -half - open.end.x
	LapSpy_cave_mouth.lap("cave_mouth:341")
	if open.get_center().z > -behind:
		LapSpy_cave_mouth.lap("cave_mouth:342")
		push.z = -behind - open.get_center().z
	LapSpy_cave_mouth.lap("cave_mouth:343")
	push.z = minf(push.z, backing - minf(open.end.z, open.position.z + KNOB_PROUD_MOST))
	LapSpy_cave_mouth.lap("cave_mouth:344")
	return push

static func knob_opening(word: String) -> Vector2:
	LapSpy_cave_mouth.lap("cave_mouth:347")
	if not str(LOOK_OF_WORD.get(word, NONE)) in [KNOB_LOOK, BANK]:
		LapSpy_cave_mouth.lap("cave_mouth:348")
		return Vector2.ZERO
	LapSpy_cave_mouth.lap("cave_mouth:349")
	var frame: Dictionary = knob_frame(0, word == "free_rock")
	LapSpy_cave_mouth.lap("cave_mouth:350")
	if not TypedRead.text(frame, "model") in FREE_FRAMES:
		LapSpy_cave_mouth.lap("cave_mouth:351")
		return Vector2.ZERO
	LapSpy_cave_mouth.lap("cave_mouth:352")
	var opening: Dictionary = MouthFrame.opening_of(frame)
	LapSpy_cave_mouth.lap("cave_mouth:353")
	return Vector2(TypedRead.num(opening, "clear"), TypedRead.num(opening, "height"))

## The mouth of a cave the bake laid no pocket for (look_of() KNOB, or BankMouth's rock), on `icon`: the crawl opening between its two rough rocks under its
## slabs (PortalIcon.build_inset(crawl)), in a knob of the country's rock heaped behind and beside it, so that it reads as a rock with a
## hole in it and never as a doorway standing on open grass (5717 N, re-check 2026-11-12). Small (KNOB_ROCK): it needs no land of its
## own and stands at the side line on the land as it is (ModelFooting.to_side(), seat()); earthen, so nothing sets it into a face.
static func build_knob(icon: PortalIcon, look: Dictionary, free: bool = false) -> void:
	# One of the rock models with a hole through it (KNOB_FRAMES), picked by the place (the user, 2026-11-15: "we have like 6 different
	# types of entrances or cave mouths, but i think like one or two are used ... make sure there is more variation"), small enough to
	# stand at the side line; the plain opening between two rocks under its slabs, in a heap of boulders, where none is installed.
	# In the country's own rock, as the boulders along the rooms' sides are (the first knob stood dark charcoal in pale country, 12836 S).
	LapSpy_cave_mouth.lap("cave_mouth:364")
	var frame: Dictionary = knob_frame(hash(icon.look_seed()), free, str(icon.get_meta(HAND_MOUTH, "")))
	# in the place's rock (the region's, MouthFrame.tone_of()), as a laid frame is: never the country's green or a fixed grey
	LapSpy_cave_mouth.lap("cave_mouth:366")
	var tone: Color = MouthFrame.tone_of({"room": str(icon.way_in().get("room", ""))}, true, icon.catalogue_of(), icon.overlay_of())
	LapSpy_cave_mouth.lap("cave_mouth:367")
	if not frame.is_empty() and MouthFrame.build(icon, frame, tone):
		LapSpy_cave_mouth.lap("cave_mouth:368")
		icon.earthen = true
		LapSpy_cave_mouth.lap("cave_mouth:369")
		icon.set_meta(KNOB, true)
		LapSpy_cave_mouth.lap("cave_mouth:370")
		icon.refresh_extent()
		LapSpy_cave_mouth.lap("cave_mouth:371")
		return
	LapSpy_cave_mouth.lap("cave_mouth:372")
	icon.build_inset(look, true, true, {})
	LapSpy_cave_mouth.lap("cave_mouth:373")
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(1.0, 0.99, 0.97)
	LapSpy_cave_mouth.lap("cave_mouth:374")
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	LapSpy_cave_mouth.lap("cave_mouth:375")
	var seed: int = hash(icon.look_seed())
	# [piece, across (share of the rock's half width), behind the opening (share of KNOB_BACK), height (share), width (share)]
	LapSpy_cave_mouth.lap("cave_mouth:377")
	var heap: Array[Array] = [["boulder_round_b", 0.0, 1.0, 1.0, 0.5], ["boulder_round_a", -0.8, 0.6, 0.8, 0.42], ["boulder_round_c", 0.8, 0.7, 0.72, 0.42]]
	LapSpy_cave_mouth.lap("cave_mouth:378")
	for i: int in range(heap.size()):
		LapSpy_cave_mouth.lap("cave_mouth:379")
		var entry: Array = heap[i]
		LapSpy_cave_mouth.lap("cave_mouth:380")
		var mesh: Mesh = NatureMeshes.mesh(str(entry[0]))
		LapSpy_cave_mouth.lap("cave_mouth:381")
		if mesh == null:
			LapSpy_cave_mouth.lap("cave_mouth:382")
			continue
		LapSpy_cave_mouth.lap("cave_mouth:383")
		var wide: float = KNOB_ROCK.x * float(entry[4])
		LapSpy_cave_mouth.lap("cave_mouth:384")
		var sx: float = wide / NatureKit.width_of(str(entry[0]))
		LapSpy_cave_mouth.lap("cave_mouth:385")
		var sy: float = KNOB_ROCK.y * float(entry[3]) / NatureKit.height_of(str(entry[0]))
		LapSpy_cave_mouth.lap("cave_mouth:386")
		var turn := Basis(Vector3.UP, float((seed >> (i * 3)) & 7) * 0.8 + i * 1.9)
		LapSpy_cave_mouth.lap("cave_mouth:387")
		icon.add_piece(mesh, Transform3D(turn * Basis.from_scale(Vector3(sx, sy, sx)), Vector3(float(entry[1]) * KNOB_ROCK.x * 0.5, -0.25, 0.6 + float(entry[2]) * KNOB_BACK)),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK), "Knob")
	LapSpy_cave_mouth.lap("cave_mouth:389")
	icon.earthen = true
	LapSpy_cave_mouth.lap("cave_mouth:390")
	icon.set_meta(KNOB, true)
	LapSpy_cave_mouth.lap("cave_mouth:391")
	icon.refresh_extent()

## A crawl opening's width and height (PortalIcon.build_inset(crawl)): a culvert's or a burrow's (the site's entrance kind; bake/planes/mouth_land.py
## CRAWL_KINDS, CRAWL_HEIGHT; the user, 2026-11-12: Under the Dike), its pocket's walls only this and rock over it high.
const CRAWL_SIZE := Vector2(1.8, 1.8)

## Whether the baked mouth of the cave `record` is a crawl opening (the bake folder's SEATS `crawl`: a seated culvert or burrow,
## bake/planes/mouth_land.py CRAWL_KINDS): PortalIcon.build_inset() draws the low one.
static func crawl_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}) -> bool:
	LapSpy_cave_mouth.lap("cave_mouth:400")
	if catalogue == null:
		LapSpy_cave_mouth.lap("cave_mouth:401")
		return false
	LapSpy_cave_mouth.lap("cave_mouth:402")
	way = EntranceModels.way_of(catalogue, record, way)
	LapSpy_cave_mouth.lap("cave_mouth:403")
	var seats: Variant = KeptClear.mouth_seats(catalogue)
	LapSpy_cave_mouth.lap("cave_mouth:404")
	if not seats is Dictionary:
		LapSpy_cave_mouth.lap("cave_mouth:405")
		return false
	LapSpy_cave_mouth.lap("cave_mouth:406")
	return "%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))] in ((seats as Dictionary).get("crawl", []) as Array)

## The frame model the bake picked for the mouth of the cave `record` at `way` (the SEATS file's `frames`, by the room outside and its
## side; bake/planes/mouth_land.py frames_of(), bake/planes/mouth_frames.py): {"model": id, "scale": [x, y, z], "room", "family": the face family of the
## room's side, heights.json}, {} where it gave none (no model fits:
## PortalIcon.build_inset() draws the plain frame). The bake decides the frame; the game draws what it was given.
static func frame_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}) -> Dictionary:
	LapSpy_cave_mouth.lap("cave_mouth:413")
	if catalogue == null:
		LapSpy_cave_mouth.lap("cave_mouth:414")
		return {}
	LapSpy_cave_mouth.lap("cave_mouth:415")
	way = EntranceModels.way_of(catalogue, record, way)
	LapSpy_cave_mouth.lap("cave_mouth:416")
	var seats: Variant = KeptClear.mouth_seats(catalogue)
	LapSpy_cave_mouth.lap("cave_mouth:417")
	if not seats is Dictionary:
		LapSpy_cave_mouth.lap("cave_mouth:418")
		return {}
	LapSpy_cave_mouth.lap("cave_mouth:419")
	var room: String = str(way.get("room", ""))
	LapSpy_cave_mouth.lap("cave_mouth:420")
	var found: Variant = ((seats as Dictionary).get("frames", {}) as Dictionary).get("%s:%s" % [room, str(way.get("dir", ""))], {})
	LapSpy_cave_mouth.lap("cave_mouth:421")
	if not found is Dictionary or (found as Dictionary).is_empty():
		LapSpy_cave_mouth.lap("cave_mouth:422")
		return {}
	# the face the pocket is cut into: the family the bake gave the room's side (heights.json `faces`; MouthFrame.tone_of() colours by it)
	LapSpy_cave_mouth.lap("cave_mouth:424")
	var frame: Dictionary = (found as Dictionary).duplicate()
	LapSpy_cave_mouth.lap("cave_mouth:425")
	frame["room"] = room
	LapSpy_cave_mouth.lap("cave_mouth:426")
	var side: int = HeightStory.VIEW_LETTERS.find(str(way.get("dir", "")).left(1))
	LapSpy_cave_mouth.lap("cave_mouth:427")
	var heights: Variant = BakeFolder.heights_of()
	LapSpy_cave_mouth.lap("cave_mouth:428")
	if side >= 0 and heights is Dictionary:
		LapSpy_cave_mouth.lap("cave_mouth:429")
		var entry: Variant = ((heights as Dictionary).get("rooms", {}) as Dictionary).get(room)
		LapSpy_cave_mouth.lap("cave_mouth:430")
		if entry is Dictionary:
			LapSpy_cave_mouth.lap("cave_mouth:431")
			frame["family"] = str(HeightStory.side_in(entry, side)["family"])
	LapSpy_cave_mouth.lap("cave_mouth:432")
	return frame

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

## Draws the hole in `icon` on a footprint `across` by `deep`, its middle `aside` along the front; `ramp` slopes a short ramp down into it (the bake's `ramp`).
static func build_hole(icon: PortalIcon, across: float, deep: float, look: Dictionary, aside: float, ramp: bool = false) -> void:
	LapSpy_cave_mouth.lap("cave_mouth:457")
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(0.86, 0.85, 0.84)
	LapSpy_cave_mouth.lap("cave_mouth:458")
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	LapSpy_cave_mouth.lap("cave_mouth:459")
	var radius: float = clampf(across * HOLE_RADIUS_SHARE, HOLE_RADIUS.x, HOLE_RADIUS.y)
	LapSpy_cave_mouth.lap("cave_mouth:460")
	var front: float = -deep * 0.5 + PortalIcon.MOUTH_INSET
	LapSpy_cave_mouth.lap("cave_mouth:461")
	var centre: Vector3 = centre_of(across, deep, aside)
	LapSpy_cave_mouth.lap("cave_mouth:462")
	icon.set_meta(CENTRE, centre)
	# Dark all through and seen from both sides: from over the rim its inside, from the side where the land falls away its wall.
	LapSpy_cave_mouth.lap("cave_mouth:464")
	var pit: CylinderMesh = ShapeLibrary.make_cylinder(radius * 0.4, radius * 0.95, HOLE_DEPTH, 20, 1)
	LapSpy_cave_mouth.lap("cave_mouth:465")
	icon.add_piece(pit, Transform3D(Basis(), centre + Vector3(0.0, HOLE_RIM_HEIGHT - HOLE_DEPTH * 0.5, 0.0)),
		OpeningDark.volume(pit, Vector3.UP, rock), "Pit")
	LapSpy_cave_mouth.lap("cave_mouth:467")
	var seed: int = hash(icon.look_seed())
	LapSpy_cave_mouth.lap("cave_mouth:468")
	for ring: int in range(2):
		LapSpy_cave_mouth.lap("cave_mouth:469")
		var count: int = HOLE_RING if ring == 0 else HOLE_OUTER
		LapSpy_cave_mouth.lap("cave_mouth:470")
		for k: int in range(count):
			LapSpy_cave_mouth.lap("cave_mouth:471")
			var angle: float = TAU * (k + 0.5 * ring) / count + float(seed & 3) * 0.1
			LapSpy_cave_mouth.lap("cave_mouth:472")
			if ramp and absf(wrapf(angle + PI * 0.5, -PI, PI)) < HOLE_RAMP_GAP:
				LapSpy_cave_mouth.lap("cave_mouth:473")
				continue   # the ring is open where the ramp comes in (the front is -Z, angle -PI/2)
			LapSpy_cave_mouth.lap("cave_mouth:474")
			var name: String = HOLE_BOULDERS[(k + ring + (seed >> 3)) % HOLE_BOULDERS.size()]
			LapSpy_cave_mouth.lap("cave_mouth:475")
			var mesh: Mesh = NatureMeshes.mesh(name)
			LapSpy_cave_mouth.lap("cave_mouth:476")
			if mesh == null:
				LapSpy_cave_mouth.lap("cave_mouth:477")
				continue
			LapSpy_cave_mouth.lap("cave_mouth:478")
			var far: float = radius + (0.35 if ring == 0 else 1.5)
			LapSpy_cave_mouth.lap("cave_mouth:479")
			var wide: float = (1.7 if ring == 0 else 1.1) * (0.85 + 0.3 * PortalIcon.face_hash01(k * 7 + ring * 3 + seed))
			LapSpy_cave_mouth.lap("cave_mouth:480")
			var sx: float = wide / NatureKit.width_of(name)
			LapSpy_cave_mouth.lap("cave_mouth:481")
			var sy: float = sx * (0.9 if ring == 0 else 0.7)
			LapSpy_cave_mouth.lap("cave_mouth:482")
			var at := Vector3(centre.x + cos(angle) * far, -0.55 if ring == 0 else -0.2, centre.z + sin(angle) * far)
			LapSpy_cave_mouth.lap("cave_mouth:483")
			icon.add_piece(mesh, Transform3D(Basis(Vector3.UP, k * 1.9) * Basis.from_scale(Vector3(sx, sy, sx)), at),
				Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK), "Rim")
	LapSpy_cave_mouth.lap("cave_mouth:485")
	if ramp:
		LapSpy_cave_mouth.lap("cave_mouth:486")
		build_hole_ramp(icon, centre, radius, rock)
	LapSpy_cave_mouth.lap("cave_mouth:487")
	var flat: Mesh = NatureMeshes.mesh("rock_small_flat")
	LapSpy_cave_mouth.lap("cave_mouth:488")
	if flat == null:
		LapSpy_cave_mouth.lap("cave_mouth:489")
		return
	LapSpy_cave_mouth.lap("cave_mouth:490")
	var material: ShaderMaterial = Palette.shade(flat.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK)
	# The track: flat stones laid from the footprint's front to the rim.
	LapSpy_cave_mouth.lap("cave_mouth:492")
	var reach: float = centre.z - radius - 0.4 - front
	LapSpy_cave_mouth.lap("cave_mouth:493")
	for step: int in range(HOLE_TRACK_STONES):
		LapSpy_cave_mouth.lap("cave_mouth:494")
		var w: float = 1.1 / NatureKit.width_of("rock_small_flat")
		LapSpy_cave_mouth.lap("cave_mouth:495")
		icon.add_piece(flat, Transform3D(Basis(Vector3.UP, step * 1.3) * Basis.from_scale(Vector3(w, 1.0, w)),
			Vector3(aside + 0.2 * (step % 2) - 0.1, 0.02, front + reach * (float(step) + 0.5) / HOLE_TRACK_STONES)), material, "Way")

## Draws the cave `record`'s way in on `icon` as the one decision says (look_of()): the inset opening cut into the land the bake raised
## (no rock model on top, Fable E4; ModelFooting.inset() sets it at the bake's seat), the small rock with its hole on the land, the same
## rock at the water (BankMouth) or the funnel in its ring of stones (the bake's `ramp` slopes into it). Never a leaf: the way's leaf and
## a secret's cover are WayObject's, in the side's window.
static func build_cave(icon: PortalIcon, record: Dictionary, across: float, deep: float, look: Dictionary, aside: float) -> void:
	LapSpy_cave_mouth.lap("cave_mouth:503")
	var catalogue: MapCatalogue = icon.catalogue_of()
	LapSpy_cave_mouth.lap("cave_mouth:504")
	var way: Dictionary = icon.way_in()
	LapSpy_cave_mouth.lap("cave_mouth:505")
	var mouth: Dictionary = look_of(catalogue, record, way)
	LapSpy_cave_mouth.lap("cave_mouth:506")
	icon.set_meta(MOUTH, mouth_of(catalogue, record, way))
	LapSpy_cave_mouth.lap("cave_mouth:507")
	icon.set_meta(LOOK, str(mouth["look"]))
	LapSpy_cave_mouth.lap("cave_mouth:508")
	if bool(mouth["clear"]):
		LapSpy_cave_mouth.lap("cave_mouth:509")
		icon.set_meta(CLEAR, true)
	LapSpy_cave_mouth.lap("cave_mouth:510")
	match str(mouth["look"]):
		BANK:
			LapSpy_cave_mouth.lap("cave_mouth:512")
			BankMouth.build(icon, look, float(mouth["sill"]), bool(mouth["whole"]))
		KNOB_LOOK:
			LapSpy_cave_mouth.lap("cave_mouth:514")
			build_knob(icon, look, bool(mouth["whole"]))
		ABUTMENT:
			LapSpy_cave_mouth.lap("cave_mouth:516")
			var front: Dictionary = EntranceModels.way_of(catalogue, record, way)
			LapSpy_cave_mouth.lap("cave_mouth:517")
			var opening: Vector2 = abutment_size(catalogue, str(front.get("room", "")), str(front.get("dir", "")))
			LapSpy_cave_mouth.lap("cave_mouth:518")
			build_abutment_opening(icon, BridgeFace.over(catalogue, str(front.get("room", "")), opening), opening)
		FALLS, NONE:
			LapSpy_cave_mouth.lap("cave_mouth:520")
			pass    # the waterfall draws the way in (the falling water and its dark opening, Waterfalls); `none`: the bake's reason
		HOLE:
			LapSpy_cave_mouth.lap("cave_mouth:522")
			var portal: Dictionary = BakedEdges.portal_on(catalogue, str(way.get("room", "")), str(way.get("dir", "")), str(record.get("id", ""))) if catalogue != null else {}
			LapSpy_cave_mouth.lap("cave_mouth:523")
			build_hole(icon, across, deep, look, aside, bool(portal.get("ramp", false)))
			LapSpy_cave_mouth.lap("cave_mouth:524")
			icon.earthen = true
		_:
			LapSpy_cave_mouth.lap("cave_mouth:526")
			icon.build_inset(look, str(icon.get_meta(MOUTH)) != "hump", crawl_of(catalogue, record, way), hand_frame(icon, frame_of(catalogue, record, way)))
	LapSpy_cave_mouth.lap("cave_mouth:527")
	if catalogue != null and EntranceModels.way_of(catalogue, record, way).has(BankMouth.SILL):
		LapSpy_cave_mouth.lap("cave_mouth:528")
		var arrow: Label3D = MapRoomView.way_arrow("up")
		LapSpy_cave_mouth.lap("cave_mouth:529")
		arrow.position = Vector3(0.0, float(mouth["sill"]) + BANK_ARROW, 0.0)
		LapSpy_cave_mouth.lap("cave_mouth:530")
		icon.add_child(arrow)
	LapSpy_cave_mouth.lap("cave_mouth:531")
	if not str(icon.get_meta(HAND_MOUTH, "")).is_empty() and not icon.has_meta("model"):
		LapSpy_cave_mouth.lap("cave_mouth:532")
		push_warning("CaveMouth: the mouth model %s a hand gave space %s is not drawn in its look %s" % [icon.get_meta(HAND_MOUTH), icon.space, mouth["look"]])


static func at_water(icon: Node) -> bool:
	LapSpy_cave_mouth.lap("cave_mouth:536")
	return str(icon.get_meta(MOUTH, "")) == "bank" or str(icon.get_meta(LOOK, "")) in [BANK, ABUTMENT]


static func abutment_size(catalogue: MapCatalogue, room: String, direction: String) -> Vector2:
	LapSpy_cave_mouth.lap("cave_mouth:540")
	var row: Dictionary = WayRecords.side_row(catalogue, room, direction) if catalogue != null else {}
	LapSpy_cave_mouth.lap("cave_mouth:541")
	var cut: Dictionary = TypedRead.dict(row, "opening")
	LapSpy_cave_mouth.lap("cave_mouth:542")
	if str(cut.get("shape", "")) != "open" or WayRecords.shuts(row):
		LapSpy_cave_mouth.lap("cave_mouth:543")
		return ABUT_OPENING
	LapSpy_cave_mouth.lap("cave_mouth:544")
	return Vector2(float(cut.get("width", 0.0)), float(cut.get("height", 0.0))).max(ABUT_OPENING)


static func build_abutment_opening(icon: PortalIcon, depth: float, opening: Vector2 = ABUT_OPENING) -> void:
	LapSpy_cave_mouth.lap("cave_mouth:548")
	var fan: ArrayMesh = OpeningDark.arch_fan(Vector3(0.0, -ABUT_SILL_UNDER, ABUT_RECESS - ABUT_OFF), Vector3.FORWARD, opening.x * 0.5,
		opening.y + ABUT_SILL_UNDER)
	LapSpy_cave_mouth.lap("cave_mouth:550")
	var gate := Vector4(opening.x * 0.5 * (1.0 + OpeningDark.WANDER * 0.5), opening.y * (1.0 + OpeningDark.WANDER * 0.5) + ABUT_SILL_UNDER,
		-ABUT_SILL_UNDER, ABUT_OFF - ABUT_RECESS)
	LapSpy_cave_mouth.lap("cave_mouth:552")
	var dark: MeshInstance3D = icon.add_piece(fan, Transform3D(), OpeningDark.passage(Vector3.BACK, gate, OpeningDark.ROCK, OpeningDark.ROCK), "Opening")
	LapSpy_cave_mouth.lap("cave_mouth:553")
	DrawReach.none(dark)
	LapSpy_cave_mouth.lap("cave_mouth:554")
	icon.set_meta(WATER, true)
	LapSpy_cave_mouth.lap("cave_mouth:555")
	icon.set_meta(KNOB, true)
	LapSpy_cave_mouth.lap("cave_mouth:556")
	icon.set_meta(MouthFrame.FRAME_OPENING, opening)
	LapSpy_cave_mouth.lap("cave_mouth:557")
	icon.set_meta(KNOB_BACKING, ABUT_RECESS - ABUT_OFF)
	LapSpy_cave_mouth.lap("cave_mouth:558")
	icon.set_meta(MIDDLE, 0.0)
	LapSpy_cave_mouth.lap("cave_mouth:559")
	icon.set_meta("mouth_front", depth)
	LapSpy_cave_mouth.lap("cave_mouth:560")
	icon.earthen = true
	LapSpy_cave_mouth.lap("cave_mouth:561")
	icon.refresh_extent()

const ABUT_OPENING := Vector2(1.6, 1.9)
const ABUT_SILL_UNDER: float = 0.15
const ABUT_RECESS: float = 0.02
const ABUT_OFF: float = 0.06
const LAID_FLAT: float = 0.5
const LAID_SUNK: float = 0.1

## The frame a mouth is drawn with: the mouth model a hand gave the place (HAND_MOUTH, as knob_frame() sizes it) over the bake's
## `baked` frame, which stands only where no hand named one (FIX.851: a hand's model is never dropped, the user, 2026-12-02).
static func hand_frame(icon: PortalIcon, baked: Dictionary) -> Dictionary:
	LapSpy_cave_mouth.lap("cave_mouth:573")
	var hand: String = str(icon.get_meta(HAND_MOUTH, ""))
	LapSpy_cave_mouth.lap("cave_mouth:574")
	if hand.is_empty():
		LapSpy_cave_mouth.lap("cave_mouth:575")
		return baked
	LapSpy_cave_mouth.lap("cave_mouth:576")
	var own: Dictionary = knob_frame(hash(icon.look_seed()), true, hand)
	LapSpy_cave_mouth.lap("cave_mouth:577")
	return own if not own.is_empty() else baked

## The middle of a mouth drawn on a footprint `across` by `deep`, `aside` along the front, in the icon's frame (the funnel's).
static func centre_of(across: float, deep: float, aside: float) -> Vector3:
	LapSpy_cave_mouth.lap("cave_mouth:581")
	var radius: float = clampf(across * HOLE_RADIUS_SHARE, HOLE_RADIUS.x, HOLE_RADIUS.y)
	LapSpy_cave_mouth.lap("cave_mouth:582")
	return Vector3(aside, 0.0, -deep * 0.5 + PortalIcon.MOUTH_INSET + radius + 1.4)

## The ramp: one packed-earth slope from the ground at the front of the rim down to the funnel's dark, HOLE_RAMP_FALL lower where it meets
## the hole, between the open stretch of the ring (a short slope: it never reaches a storey, and the land round it is not cut).
static func build_hole_ramp(icon: PortalIcon, centre: Vector3, radius: float, rock: Color) -> void:
	LapSpy_cave_mouth.lap("cave_mouth:587")
	var slope: float = atan2(HOLE_RAMP_FALL, HOLE_RAMP_LENGTH)
	LapSpy_cave_mouth.lap("cave_mouth:588")
	var length: float = sqrt(HOLE_RAMP_LENGTH * HOLE_RAMP_LENGTH + HOLE_RAMP_FALL * HOLE_RAMP_FALL)
	LapSpy_cave_mouth.lap("cave_mouth:589")
	var thick: float = 0.2
	LapSpy_cave_mouth.lap("cave_mouth:590")
	var wide: float = radius * HOLE_RAMP_WIDE
	LapSpy_cave_mouth.lap("cave_mouth:591")
	var top: Vector3 = Vector3(centre.x, -0.03, centre.z - radius * 0.9 - HOLE_RAMP_LENGTH)   # on the ground, its high end
	LapSpy_cave_mouth.lap("cave_mouth:592")
	var lip: Vector3 = top + Vector3(0.0, -HOLE_RAMP_FALL, HOLE_RAMP_LENGTH)   # where the slope meets the hole's edge, its low end
	LapSpy_cave_mouth.lap("cave_mouth:593")
	var middle: Vector3 = (lip + top) * 0.5
	LapSpy_cave_mouth.lap("cave_mouth:594")
	var down := Basis(Vector3.RIGHT, slope)   # the box's +Z end turns down towards the hole
	LapSpy_cave_mouth.lap("cave_mouth:595")
	icon.add_piece(ShapeLibrary.make_box(Vector3(wide, thick, length)), Transform3D(down, middle - down.y * thick * 0.5),
		MaterialLibrary.standard(rock * Color(0.78, 0.72, 0.62), 1.0), "Ramp")
