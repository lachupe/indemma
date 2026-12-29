class_name CaveMouth
extends RefCounted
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
	if catalogue == null:
		return ""
	way = EntranceModels.way_of(catalogue, record, way)
	if way.has(BankMouth.SILL):
		return BANK if not is_nan(seat_of(catalogue, record, way).x) else ""
	var outside: String = str(way.get("room", ""))
	if not catalogue.room_table.has(outside):
		return ""
	var mouth: String = str(BakedEdges.portal_on(catalogue, outside, str(way.get("dir", "")), str(record.get("id", ""))).get("mouth", ""))
	return laid_value(mouth, KeptClear.mouth_seats(catalogue), "%s:%s" % [outside, str(way.get("dir", ""))])

## The mouth `mouth` of the way "room:side" `key` as the land stage laid it (the SEATS file `seats`): a raising one in its `hill` list
## (bake/planes/mouth_land.py lay_all(), MAPEDIT.574: a hillside cave on flat land laid into a small knoll) is a hump, its inset the knoll's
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
static func front_shown(map: MapCatalogue, record: Dictionary) -> Dictionary:
	var front: Dictionary = map.layout.front_way(StringName(str(record.get("id", ""))))
	# a model the place's line names stands as itself, set in or not (never dropped: FIX.851, the Blue Mountains hold at 86 W)
	if front.is_empty() or str(record.get("icon", "")) == "cave" or not PortalIcon.named_model(record).is_empty():
		return record
	var piece: String = str(BakedEdges.portal_on(map, str(front.get("room", "")), str(front.get("dir", "")), str(record.get("id", ""))).get("piece", ""))
	if not piece in SET_IN_PIECES:
		return record
	var shown: Dictionary = record.duplicate()
	shown["icon"] = "cave"
	shown["model"] = EntranceModels.BUILT
	return shown

## How far the face's foot may stand from the seat's out along the model's back, and the sink of the model's base under the floor.
const SEAT_FRONT: float = -0.2

const SEATS: String = BakeFolder.MOUTH_SEATS

## The baked seat of the mouth of the cave `record` (the bake folder's SEATS, by the room outside and its side): Vector2(out, along), units past
## the room's side and along it from its middle, where the opening's front stands, at the face's foot. NAN where the bake set none.
static func seat_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}, _overlay: MapOverlay = null) -> Vector2:
	if catalogue == null:
		return Vector2(NAN, NAN)
	way = EntranceModels.way_of(catalogue, record, way)
	var seats: Variant = KeptClear.mouth_seats(catalogue)
	if not seats is Dictionary:
		return Vector2(NAN, NAN)
	var seat: Variant = ((seats as Dictionary).get("seats", {}) as Dictionary).get("%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))], [])
	if seat is Array and (seat as Array).size() >= 2:
		return Vector2(float((seat as Array)[0]), float((seat as Array)[1]))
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
	way = EntranceModels.way_of(catalogue, record, way) if catalogue != null else way
	var seats: Variant = KeptClear.mouth_seats(catalogue)
	var rows: Variant = (seats as Dictionary).get(DRAWN) if seats is Dictionary else null
	var row: Variant = (rows as Dictionary).get("%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))]) if rows is Dictionary else null
	return row if row is Dictionary else {}

static func worded(catalogue: MapCatalogue, record: Dictionary) -> bool:
	return str(record.get("icon", "")) == "cave" and str(LOOK_OF_WORD.get(str(drawn_of(catalogue, record).get("drawn", "")), NONE)) != NONE

## What the mouth of the way into the cave `record` at `way` is drawn as, and where: the READER of the bake's word (drawn_of(); MAPEDIT.1314:
## a chain of yes/no tests in the game whose unmatched end drew nothing left Tharbad's 11595 N, under its bridge and in its town, without
## a mouth). {"look": one of LOOKS, "why": a `none`'s reason, "sill": a bank way's sill over the river (BankMouth.SILL, else 0),
## "whole": the whole free rock (`free_rock`, KNOB_FREE), "clear": its back on the side line, clear of a town's footprint across the side
## (104383 S into the Grey Havens: town_across(), a placement input)}. A way the bake wrote no word for (a made-up map's; a world without
## the table is rebaked, the bake's check way_in_words holds every way of the world to its word) is said and drawn as the plain inset.
## The leaf or the cover of the way is never the mouth's: WayObject draws it (way.side_drawn).
static func look_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}) -> Dictionary:
	way = EntranceModels.way_of(catalogue, record, way) if catalogue != null else way
	var row: Dictionary = drawn_of(catalogue, record, way)
	var word: String = str(row.get("drawn", ""))
	var look: String = str(LOOK_OF_WORD.get(word, INSET))
	if row.is_empty():
		if catalogue != null:
			push_warning("CaveMouth: %s has no `%s` word for %s:%s (fact wayin.drawn; a made-up map's way, or the world lacks the table: rebake)"
				% [SEATS, DRAWN, way.get("room"), way.get("dir")])
	elif not LOOK_OF_WORD.has(word):
		push_error("CaveMouth: %s:%s has the word %s, no cave mouth's (bake/planes/mouth_choice.py MOUTHS): drawn as the inset"
			% [way.get("room"), way.get("dir"), word])
	if look == INSET and mouth_of(catalogue, record, way) == "hole":
		look = HOLE
	var found: Dictionary = {"look": look, "why": str(row.get("why", "")), "sill": float(way.get(BankMouth.SILL, 0.0)),
		"whole": word == "free_rock", "clear": false}
	if look in [BANK, KNOB_LOOK] and catalogue != null:
		found["clear"] = town_across(catalogue, way)
	return found

static func town_across(catalogue: MapCatalogue, way: Dictionary) -> bool:
	var room: String = str(way.get("room", ""))
	var side: int = SIDES.find(str(way.get("dir", "")))
	if not catalogue.room_table.has(room) or side < 0:
		return false
	var layout: MapLayout = catalogue.layout
	var rect: Rect2 = layout.rect_of(room)
	var past: Vector2 = (rect.get_center() + Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y) * (rect.size * 0.5 + Vector2(0.5, 0.5))).round()
	var across: Variant = SpaceRead.footprints(layout, layout.frame_of(room)).get(Vector3i(int(past.x), int(past.y), layout.cell_of(room).z))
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
	var most: Vector3 = KNOB_FREE if free else MouthFrame.knob_most()
	var fit: float = minf(most.x / size.x, most.y / size.y)
	if free:
		fit = minf(fit, KNOB_FREE_GROW)
	var closed: bool = picked in FREE_FRAMES
	var frame: Dictionary = {"model": picked, "scale": [fit, fit, fit if closed else minf(fit, most.z / size.z)]}
	return frame

const KNOB_MOUTHS: StringName = &"knob_mouths"
const KNOB_LEAF_IN: float = 1.1
const KNOB_LEAF_SUNK: float = 0.14
const KNOB_BACKING: StringName = &"knob_backing"
const KNOB_BACKING_GAP: float = 0.01
const KNOB_PROUD_MOST: float = 1.0

static func knob_stood(icon: PortalIcon) -> void:
	if icon == null or not icon.has_meta(KNOB) or not icon.has_meta(MouthFrame.FRAME_OPENING) or not icon.is_inside_tree():
		return
	icon.add_to_group(KNOB_MOUTHS)
	for node: Node in icon.get_tree().get_nodes_in_group(WayObject.GROUP):
		var way := node as WayObject
		if way != null:
			way.meet_knob.call_deferred()

static func knob_of(way: Node, face: Dictionary) -> PortalIcon:
	if not way.is_inside_tree():
		return null
	for node: Node in way.get_tree().get_nodes_in_group(KNOB_MOUTHS):
		var icon := node as PortalIcon
		if icon != null and not icon.is_queued_for_deletion() and TypedRead.text(icon.way_in(), "room") == TypedRead.text(face, "room") \
				and TypedRead.text(icon.way_in(), "dir") == TypedRead.text(face, "dir"):
			return icon
	return null

static func knob_leaf_place(icon: PortalIcon) -> Transform3D:
	var stood: Transform3D = icon.global_transform
	return Transform3D(stood.basis.orthonormalized(), stood * Vector3(0.0, TypedRead.num_of(icon.get_meta(BankMouth.SILL, 0.0)), MouthFrame.FRAME_FRONT + KNOB_LEAF_IN))

static func knob_leaf_size(icon: PortalIcon) -> Vector2:
	var opening: Vector2 = icon.get_meta(MouthFrame.FRAME_OPENING)
	var scale: Vector3 = icon.global_transform.basis.get_scale()
	return Vector2(opening.x * scale.x, opening.y * scale.y)

static func knob_seat_leaves(node: Node3D, icon: PortalIcon, mouth: Vector2, view: Node3D) -> void:
	var leaves: Array[MeshInstance3D] = WayObject.hung_leaves(node)
	if leaves.is_empty():
		return
	var shut := AABB()
	for leaf: MeshInstance3D in leaves:
		var here: AABB = Door.of(leaf).transform_at(0.0) * leaf.mesh.get_aabb()
		shut = here if shut.size == Vector3.ZERO else shut.merge(here)
	var foot: float = clampf(shut.position.y, -mouth.y * KNOB_LEAF_SUNK, 0.0)
	var growth: bool = view != null and str(node.get_meta(WayObject.LEAF_KIND, "")) in WayObject.GROWTH_LEAVES
	var top: float = mouth.y if growth else maxf(shut.end.y, mouth.y)
	var grow: float = (top - foot) / maxf(shut.size.y, 0.01)
	var narrow: float = minf(mouth.x / maxf(shut.size.x, 0.01), 1.0) if growth else 1.0
	var aside: float = -shut.get_center().x * narrow if growth else 0.0
	var seat := Transform3D(Basis.from_scale(Vector3(narrow, grow, 1.0)), Vector3(aside, foot - shut.position.y * grow, 0.0))
	var behind: float = KNOB_LEAF_IN
	var backing: float = INF
	if icon.has_meta(KNOB_BACKING):
		var free: float = TypedRead.num_of(icon.get_meta(KNOB_BACKING)) - KNOB_BACKING_GAP
		var out: float = minf(free - MouthFrame.FRAME_FRONT - KNOB_LEAF_IN - minf(shut.end.z, shut.position.z + KNOB_PROUD_MOST), 0.0)
		node.global_transform = node.global_transform.translated_local(Vector3(0.0, 0.0, out))
		behind += out
		backing = free - MouthFrame.FRAME_FRONT - behind
	for leaf: MeshInstance3D in leaves:
		var door: Door = Door.of(leaf)
		door.frame = seat * door.frame
	if growth:
		lay_growth(node, leaves, mouth.x * 0.5, behind, view)
	for leaf: MeshInstance3D in leaves:
		var door: Door = Door.of(leaf)
		if door.laid == null:
			door.aside = knob_aside(WayLid.leaf_bounds(leaf, door.transform_at(door.open_angle)), mouth.x * 0.5, behind, backing)
		leaf.transform = door.transform_at(door.angle)

static func lay_growth(node: Node3D, leaves: Array[MeshInstance3D], half: float, behind: float, view: Node3D) -> void:
	var ground: Callable = Placement.view_ground(view)
	var order: Array[MeshInstance3D] = leaves.duplicate()
	order.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool: return shut_box(a).get_center().x < shut_box(b).get_center().x)
	var fall := Transform3D(Basis.from_scale(Vector3(1.0, LAID_FLAT, 1.0)) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	for index: int in order.size():
		var leaf: MeshInstance3D = order[index]
		var door: Door = Door.of(leaf)
		var down: Transform3D = fall * door.transform_at(0.0)
		var box: AABB = down * leaf.mesh.get_aabb()
		var shift := Vector3(-half - box.end.x if index * 2 < order.size() else half - box.position.x, 0.0, -behind - box.end.z)
		var middle: Vector3 = view.global_transform.affine_inverse() * (node.global_transform * (box.get_center() + shift))
		var land := Vector3(middle.x, float(ground.call(middle)), middle.z)
		shift.y = (node.global_transform.affine_inverse() * (view.global_transform * land)).y - LAID_SUNK - box.position.y
		var laid := MeshInstance3D.new()
		laid.name = "%sLaid" % leaf.name
		laid.mesh = leaf.mesh
		laid.material_override = leaf.material_override
		laid.set_meta("made", "growth")
		laid.transform = Transform3D(Basis(), shift) * down
		laid.visible = not is_zero_approx(door.angle)
		node.add_child(laid)
		door.laid = laid
		leaf.visible = not is_equal_approx(door.angle, door.open_angle)

static func shut_box(leaf: MeshInstance3D) -> AABB:
	return Door.of(leaf).transform_at(0.0) * leaf.mesh.get_aabb()

static func knob_aside(open: AABB, half: float, behind: float, backing: float) -> Vector3:
	var push := Vector3.ZERO
	if open.position.x < half and open.end.x > -half:
		push.x = half - open.position.x if open.get_center().x >= 0.0 else -half - open.end.x
	if open.get_center().z > -behind:
		push.z = -behind - open.get_center().z
	push.z = minf(push.z, backing - minf(open.end.z, open.position.z + KNOB_PROUD_MOST))
	return push

static func knob_opening(word: String) -> Vector2:
	if not str(LOOK_OF_WORD.get(word, NONE)) in [KNOB_LOOK, BANK]:
		return Vector2.ZERO
	var frame: Dictionary = knob_frame(0, word == "free_rock")
	if not TypedRead.text(frame, "model") in FREE_FRAMES:
		return Vector2.ZERO
	var opening: Dictionary = MouthFrame.opening_of(frame)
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
	var frame: Dictionary = knob_frame(hash(icon.look_seed()), free, str(icon.get_meta(HAND_MOUTH, "")))
	# in the place's rock (the region's, MouthFrame.tone_of()), as a laid frame is: never the country's green or a fixed grey
	var tone: Color = MouthFrame.tone_of({"room": str(icon.way_in().get("room", ""))}, true, icon.catalogue_of(), icon.overlay_of())
	if not frame.is_empty() and MouthFrame.build(icon, frame, tone):
		icon.earthen = true
		icon.set_meta(KNOB, true)
		icon.refresh_extent()
		return
	icon.build_inset(look, true, true, {})
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(1.0, 0.99, 0.97)
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	var seed: int = hash(icon.look_seed())
	# [piece, across (share of the rock's half width), behind the opening (share of KNOB_BACK), height (share), width (share)]
	var heap: Array[Array] = [["boulder_round_b", 0.0, 1.0, 1.0, 0.5], ["boulder_round_a", -0.8, 0.6, 0.8, 0.42], ["boulder_round_c", 0.8, 0.7, 0.72, 0.42]]
	for i: int in range(heap.size()):
		var entry: Array = heap[i]
		var mesh: Mesh = NatureMeshes.mesh(str(entry[0]))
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

## A crawl opening's width and height (PortalIcon.build_inset(crawl)): a culvert's or a burrow's (the site's entrance kind; bake/planes/mouth_land.py
## CRAWL_KINDS, CRAWL_HEIGHT; the user, 2026-11-12: Under the Dike), its pocket's walls only this and rock over it high.
const CRAWL_SIZE := Vector2(1.8, 1.8)

## Whether the baked mouth of the cave `record` is a crawl opening (the bake folder's SEATS `crawl`: a seated culvert or burrow,
## bake/planes/mouth_land.py CRAWL_KINDS): PortalIcon.build_inset() draws the low one.
static func crawl_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}) -> bool:
	if catalogue == null:
		return false
	way = EntranceModels.way_of(catalogue, record, way)
	var seats: Variant = KeptClear.mouth_seats(catalogue)
	if not seats is Dictionary:
		return false
	return "%s:%s" % [str(way.get("room", "")), str(way.get("dir", ""))] in ((seats as Dictionary).get("crawl", []) as Array)

## The frame model the bake picked for the mouth of the cave `record` at `way` (the SEATS file's `frames`, by the room outside and its
## side; bake/planes/mouth_land.py frames_of(), bake/planes/mouth_frames.py): {"model": id, "scale": [x, y, z], "room", "family": the face family of the
## room's side, heights.json}, {} where it gave none (no model fits:
## PortalIcon.build_inset() draws the plain frame). The bake decides the frame; the game draws what it was given.
static func frame_of(catalogue: MapCatalogue, record: Dictionary, way: Dictionary = {}) -> Dictionary:
	if catalogue == null:
		return {}
	way = EntranceModels.way_of(catalogue, record, way)
	var seats: Variant = KeptClear.mouth_seats(catalogue)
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
			var mesh: Mesh = NatureMeshes.mesh(name)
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
	var flat: Mesh = NatureMeshes.mesh("rock_small_flat")
	if flat == null:
		return
	var material: ShaderMaterial = Palette.shade(flat.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK)
	# The track: flat stones laid from the footprint's front to the rim.
	var reach: float = centre.z - radius - 0.4 - front
	for step: int in range(HOLE_TRACK_STONES):
		var w: float = 1.1 / NatureKit.width_of("rock_small_flat")
		icon.add_piece(flat, Transform3D(Basis(Vector3.UP, step * 1.3) * Basis.from_scale(Vector3(w, 1.0, w)),
			Vector3(aside + 0.2 * (step % 2) - 0.1, 0.02, front + reach * (float(step) + 0.5) / HOLE_TRACK_STONES)), material, "Way")

## Draws the cave `record`'s way in on `icon` as the one decision says (look_of()): the inset opening cut into the land the bake raised
## (no rock model on top, Fable E4; ModelFooting.inset() sets it at the bake's seat), the small rock with its hole on the land, the same
## rock at the water (BankMouth) or the funnel in its ring of stones (the bake's `ramp` slopes into it). Never a leaf: the way's leaf and
## a secret's cover are WayObject's, in the side's window.
static func build_cave(icon: PortalIcon, record: Dictionary, across: float, deep: float, look: Dictionary, aside: float) -> void:
	var catalogue: MapCatalogue = icon.catalogue_of()
	var way: Dictionary = icon.way_in()
	var mouth: Dictionary = look_of(catalogue, record, way)
	icon.set_meta(MOUTH, mouth_of(catalogue, record, way))
	icon.set_meta(LOOK, str(mouth["look"]))
	if bool(mouth["clear"]):
		icon.set_meta(CLEAR, true)
	match str(mouth["look"]):
		BANK:
			BankMouth.build(icon, look, float(mouth["sill"]), bool(mouth["whole"]))
		KNOB_LOOK:
			build_knob(icon, look, bool(mouth["whole"]))
		ABUTMENT:
			var room: String = str(EntranceModels.way_of(catalogue, record, way).get("room", ""))
			build_abutment_opening(icon, BridgeFace.over(catalogue, room, ABUT_OPENING), LandRock.of_room(catalogue, room))
		FALLS, NONE:
			pass    # the waterfall draws the way in (the falling water and its dark opening, Waterfalls); `none`: the bake's reason
		HOLE:
			var portal: Dictionary = BakedEdges.portal_on(catalogue, str(way.get("room", "")), str(way.get("dir", "")), str(record.get("id", ""))) if catalogue != null else {}
			build_hole(icon, across, deep, look, aside, bool(portal.get("ramp", false)))
			icon.earthen = true
		_:
			icon.build_inset(look, str(icon.get_meta(MOUTH)) != "hump", crawl_of(catalogue, record, way), hand_frame(icon, frame_of(catalogue, record, way)))
	if catalogue != null and EntranceModels.way_of(catalogue, record, way).has(BankMouth.SILL):
		var arrow: Label3D = MapRoomView.way_arrow("up")
		arrow.position = Vector3(0.0, float(mouth["sill"]) + BANK_ARROW, 0.0)
		icon.add_child(arrow)
	if not str(icon.get_meta(HAND_MOUTH, "")).is_empty() and not icon.has_meta("model"):
		push_warning("CaveMouth: the mouth model %s a hand gave space %s is not drawn in its look %s" % [icon.get_meta(HAND_MOUTH), icon.space, mouth["look"]])


static func at_water(icon: Node) -> bool:
	return str(icon.get_meta(MOUTH, "")) == "bank" or str(icon.get_meta(LOOK, "")) in [BANK, ABUTMENT]


static func lengthen_abutment(icon: PortalIcon, back: float) -> void:
	for piece: MeshInstance3D in icon.pieces:
		if back > 0.0 and str(piece.name).begins_with("Abutment"):
			piece.mesh = abutment_rock(piece.mesh.get_aabb().end.z + back)
			icon.refresh_extent()

static func build_abutment_opening(icon: PortalIcon, depth: float, rock: Color = Color.TRANSPARENT) -> void:
	var stone: Color = BridgeAbutment.colour_for("stone")
	icon.add_piece(abutment_rock(depth), Transform3D(), LandRock.skin_of(rock), "Abutment")
	var fan: ArrayMesh = OpeningDark.arch_fan(Vector3(0.0, -ABUT_SILL_UNDER, ABUT_RECESS - ABUT_OFF), Vector3.FORWARD, ABUT_OPENING.x * 0.5,
		ABUT_OPENING.y + ABUT_SILL_UNDER)
	var dark: MeshInstance3D = icon.add_piece(fan, Transform3D(), OpeningDark.fan(stone), "Opening")
	DrawReach.none(dark)
	icon.set_meta(WATER, true)
	icon.set_meta(KNOB, true)
	icon.set_meta(MouthFrame.FRAME_OPENING, ABUT_OPENING)
	icon.set_meta(KNOB_BACKING, ABUT_RECESS - ABUT_OFF)
	icon.set_meta(MIDDLE, 0.0)
	icon.set_meta("mouth_front", depth)
	icon.earthen = true
	icon.refresh_extent()

const ABUT_OPENING := Vector2(1.6, 1.9)
const ABUT_SILL_UNDER: float = 0.15
const ABUT_RECESS: float = 0.02
const ABUT_OFF: float = 0.06
const ABUT_ARCH: int = 10
const ABUT_LOOPS: Array[Vector4] = [Vector4(1.05, 2.25, 0.2, 0.14), Vector4(1.5, 2.75, 0.6, 0.3), Vector4(2.0, 3.3, 0.0, 0.34)]

static func abutment_rock(depth: float) -> ArrayMesh:
	var loops: Array[PackedVector3Array] = []
	for index: int in ABUT_LOOPS.size():
		var shape: Vector4 = ABUT_LOOPS[index]
		loops.append(abutment_loop(index, shape, depth if index == ABUT_LOOPS.size() - 1 else minf(shape.z, depth * 0.7)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var middle := Vector3(0.0, ABUT_OPENING.y * 0.5, ABUT_RECESS)
	var count: int = loops[0].size()
	for k: int in range(count):
		var next: int = (k + 1) % count
		BridgeAbutment.rough_triangle(tool, middle, loops[0][k], loops[0][next], Vector3.FORWARD)
		for index: int in range(loops.size() - 1):
			var inner: PackedVector3Array = loops[index]
			var outer: PackedVector3Array = loops[index + 1]
			var away: Vector3 = (outer[k] + outer[next]) * 0.5 - middle
			var facing: Vector3 = Vector3(away.x, away.y, 0.0).normalized() + Vector3.FORWARD
			BridgeAbutment.rough_triangle(tool, inner[k], outer[k], outer[next], facing)
			BridgeAbutment.rough_triangle(tool, inner[k], outer[next], inner[next], facing)
	return GpuReadback.made(tool)

static func abutment_loop(index: int, shape: Vector4, z: float) -> PackedVector3Array:
	var shoulder: float = shape.y * 0.55
	var points := PackedVector3Array([Vector3(shape.x, -BridgeAbutment.FOOT, z), Vector3(shape.x, shoulder * 0.45, z)])
	for k: int in range(ABUT_ARCH + 1):
		var angle: float = PI * k / ABUT_ARCH
		points.append(Vector3(cos(angle) * shape.x, shoulder + sin(angle) * (shape.y - shoulder), z))
	points.append(Vector3(-shape.x, shoulder * 0.45, z))
	points.append(Vector3(-shape.x, -BridgeAbutment.FOOT, z))
	var last: bool = index == ABUT_LOOPS.size() - 1
	for k: int in range(points.size()):
		var at: Vector3 = points[k]
		var wander: float = 1.0 + (ObjectBridges.rock_noise(k * 1.7 + index * 11.0, 4.2) - 0.5) * 2.0 * shape.w
		at.x *= wander
		if at.y > 0.0:
			at.y *= 1.0 + (ObjectBridges.rock_noise(k * 2.3 + index * 17.0, 9.1) - 0.5) * 2.0 * shape.w * 0.7
		if not last:
			at.z = maxf(at.z + (ObjectBridges.rock_noise(k * 1.3 + index * 23.0, 1.7) - 0.5) * at.z, ABUT_RECESS)
		points[k] = at
	return points

const LAID_FLAT: float = 0.5
const LAID_SUNK: float = 0.1

## The frame a mouth is drawn with: the mouth model a hand gave the place (HAND_MOUTH, as knob_frame() sizes it) over the bake's
## `baked` frame, which stands only where no hand named one (FIX.851: a hand's model is never dropped, the user, 2026-12-02).
static func hand_frame(icon: PortalIcon, baked: Dictionary) -> Dictionary:
	var hand: String = str(icon.get_meta(HAND_MOUTH, ""))
	if hand.is_empty():
		return baked
	var own: Dictionary = knob_frame(hash(icon.look_seed()), true, hand)
	return own if not own.is_empty() else baked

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
