class_name BankMouth
extends RefCounted
const LapSpy_bank_mouth = preload("res://tools/lap_spy.gd")
# A cave entered by a way UP out of a river (FIX.636; the placement decided by Fable, 2026-11-25): its mouth stands on the river room's bank
# side, never at the way's anchor in the stream, where the head of a stair or the rim of a shaft (FIX.518) stood as a dark box in the water
# (12721 River Glanduin up 13237 Cave in the Cliff, 4745 Green River up 19029). The bake decides the side and the sill (bake/planes/instance_rules.py
# bank_of(), mouth_seats.json `banks`; a world without the row is refused, bank_of()); the game draws the row: the knob, a rock with its dark
# opening (CaveMouth.build_knob(), as FIX.635's mouth from water), at the bank's foot, in the water, raised by the sill on wet rock, with
# footholds up to it; the room's own way up draws nothing in the stream (WayBuilder). No stair, rope or ladder. Where the bank side stands a
# face over the sill (Fable's point 2, FIX.645) the land stage cuts the mouth's pocket into it at the sill (bake/planes/mouth_land.py up_bank_mouths(),
# the bake's word `pocket`): the inset opening there (CaveMouth.look_of(), ModelFooting.mouth_floor()), not this rock. Every way DOWN keeps FIX.518, and so does a way up from land or one a hand gave an icon. No word parsing here: the rules
# (SpaceRules) gave the space its "cave" icon only where neither room's words name a stair.

## The bank way's key and the icon's meta: units the opening's sill stands over the waterline.
const SILL: StringName = &"bank_sill"
## mouth_seats.json's table of the bake's bank sides, by "room:up" (bake/water/mouth_water.py up_banks()).
const BANKS: String = "banks"
## The meta of the knob's depth (build()): ModelFooting.bank_to_shore() keeps the bank out of all of it.
const DEEP: StringName = &"bank_deep"
## Footholds: none under this sill (Fable's point 3), else two, three from FOOTHOLDS_THREE up; each about FOOTHOLD_WIDE across, FOOTHOLD_OUT apart.
const FOOTHOLD_LEAST: float = 1.0
const FOOTHOLDS_THREE: float = 1.5
const FOOTHOLD_WIDE: float = 1.1
const FOOTHOLD_OUT: float = 0.55
## How far under the waterline the rock the raised mouth stands on goes, and the wet rock's darkening.
const UNDER: float = 0.6
const WET := Color(0.8, 0.8, 0.82)
const BOULDERS: Array[String] = ["boulder_round_a", "boulder_round_b", "boulder_round_c"]
## The ledge before the opening of every mouth build() draws (FIX.635): the least sill (the opening and its ground never at the waterline),
## how far the shelf reaches before the opening and tucks under the rock, its width (a share of the rock's, within LEDGE_WIDE) and its
## pieces' label (cave_mouths_smoke reads it).
const LEDGE_SILL: float = 0.55
const LEDGE_OUT: float = 2.0
const LEDGE_TUCK: float = 0.6
const LEDGE_SHARE: float = 0.6
const LEDGE_WIDE := Vector2(2.4, 4.2)
const LEDGE: String = "Ledge"

static func applies(map: MapCatalogue, record: Dictionary, entry: Dictionary) -> bool:
	LapSpy_bank_mouth.lap("bank_mouth:39")
	if map == null or str(entry.get("dir", "")) != "up" or str(record.get("icon", "")) != "cave" or str(record.get("icon_by", "")) == "hand":
		LapSpy_bank_mouth.lap("bank_mouth:40")
		return false
	LapSpy_bank_mouth.lap("bank_mouth:41")
	var room: String = str(entry.get("room", ""))
	LapSpy_bank_mouth.lap("bank_mouth:42")
	return map.room_table.has(room) and BakedRooms.water_terrain(map, room) in Vocab.terrain("water")

## {"side": Grid.OFFSETS' index, "sill": units} of the mouth of the way `entry` (applies()): the bake's row; {} where the bake gave none
## (every side has an exit: never a mouth on a side with one, the stairwell's drawing stays) or where the world has no `banks` table at all
## (refused with one error, nothing drawn in its place).
static func bank_of(map: MapCatalogue, entry: Dictionary) -> Dictionary:
	LapSpy_bank_mouth.lap("bank_mouth:48")
	var room: String = str(entry.get("room", ""))
	LapSpy_bank_mouth.lap("bank_mouth:49")
	var seats: Variant = KeptClear.mouth_seats(map)
	LapSpy_bank_mouth.lap("bank_mouth:50")
	if not (seats is Dictionary and (seats as Dictionary).get(BANKS) is Dictionary):
		LapSpy_bank_mouth.lap("bank_mouth:51")
		_refuse_old_world()
		LapSpy_bank_mouth.lap("bank_mouth:52")
		return {}
	LapSpy_bank_mouth.lap("bank_mouth:53")
	var baked: Variant = ((seats as Dictionary)[BANKS] as Dictionary).get(room + ":up")
	LapSpy_bank_mouth.lap("bank_mouth:54")
	if baked is Dictionary and CaveMouth.SIDES.has(str((baked as Dictionary).get("side", ""))):
		LapSpy_bank_mouth.lap("bank_mouth:55")
		return {"side": CaveMouth.SIDES.find(str(baked["side"])), "sill": float((baked as Dictionary).get("sill", 0.0))}
	LapSpy_bank_mouth.lap("bank_mouth:56")
	return {}

static func _refuse_old_world() -> void:
	LapSpy_bank_mouth.lap("bank_mouth:59")
	push_error("BankMouth: %s has no `%s` table (FIX.636 added it): rebake it; no bank mouth is drawn" % [CaveMouth.SEATS, BANKS])

## The way the mouth of the space `id` (`record`, entered by `entry`) stands at, as a Portal of a side door (MapLayout.side_portal()'s fields,
## LocalSpaceRoot.configure_portal() draws it) on its bank side, with its SILL; {} where it is no cave entered up out of a river.
static func way_of(map: MapCatalogue, id: StringName, record: Dictionary, entry: Dictionary) -> Dictionary:
	LapSpy_bank_mouth.lap("bank_mouth:64")
	if not applies(map, record, entry):
		LapSpy_bank_mouth.lap("bank_mouth:65")
		return {}
	LapSpy_bank_mouth.lap("bank_mouth:66")
	var bank: Dictionary = bank_of(map, entry)
	LapSpy_bank_mouth.lap("bank_mouth:67")
	if bank.is_empty():
		LapSpy_bank_mouth.lap("bank_mouth:68")
		return {}
	LapSpy_bank_mouth.lap("bank_mouth:69")
	var layout: MapLayout = map.layout
	LapSpy_bank_mouth.lap("bank_mouth:70")
	var room: String = str(entry.get("room", ""))
	LapSpy_bank_mouth.lap("bank_mouth:71")
	var side: int = bank["side"]
	LapSpy_bank_mouth.lap("bank_mouth:72")
	var rect: Rect2 = layout.rect_of(room)
	LapSpy_bank_mouth.lap("bank_mouth:73")
	var past: Vector2 = (rect.get_center() + Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y) * (rect.size * 0.5 + Vector2(0.5, 0.5))).round()
	LapSpy_bank_mouth.lap("bank_mouth:74")
	var cell := Vector3i(int(past.x), int(past.y), layout.cell_of(room).z)
	LapSpy_bank_mouth.lap("bank_mouth:75")
	var dir: String = CaveMouth.SIDES[side]
	LapSpy_bank_mouth.lap("bank_mouth:76")
	return {"key": "%s %s" % [room, dir], "space": str(id), "room": room, "dir": dir, "to": str(entry.get("to", "")), "front": false,
		"look": "model", "at": past, "size": Vector2.ONE, "storey": layout.storey_of(room), "facing": MapLayout.BEARINGS[(side + 2) % 4],
		"cell": cell, "inside": false, "icon": "", "model": "", "by": "bank", "evidence": "", SILL: float(bank["sill"])}

static func from_room(map: MapCatalogue, room: String) -> bool:
	LapSpy_bank_mouth.lap("bank_mouth:81")
	if map == null or not map.room_table.has(room) or not BakedRooms.water_terrain(map, room) in Vocab.terrain("water"):
		LapSpy_bank_mouth.lap("bank_mouth:82")
		return false
	LapSpy_bank_mouth.lap("bank_mouth:83")
	for target: String in map.layout.room_table.leads(room, "up"):
		LapSpy_bank_mouth.lap("bank_mouth:84")
		var space: StringName = map.layout.space_of(target)
		LapSpy_bank_mouth.lap("bank_mouth:85")
		while space != MapLayout.WORLD and not str(space).is_empty():
			LapSpy_bank_mouth.lap("bank_mouth:86")
			var front: Dictionary = map.layout.front_way(space)
			LapSpy_bank_mouth.lap("bank_mouth:87")
			if str(front.get("room", "")) == room and str(front.get("dir", "")) == "up":
				LapSpy_bank_mouth.lap("bank_mouth:88")
				return not way_of(map, space, map.layout.space(space), front).is_empty()
			LapSpy_bank_mouth.lap("bank_mouth:89")
			space = StringName(str(map.layout.space(space).get("parent", MapLayout.WORLD)))
	LapSpy_bank_mouth.lap("bank_mouth:90")
	return false

## Draws the mouth on `icon` (PortalIcon, kind "cave"): the free rock with its opening (CaveMouth.build_knob()) whose sill stands `sill`,
## and never less than LEDGE_SILL, over the waterline on rock out of the water, a LEDGE before its opening at the sill (its ground: the
## verifier 2026-11-27 at 16026 E, "no shore or landing in front of it", FIX.635), and from FOOTHOLD_LEAST up two or three wet footholds
## from the waterline up to the ledge. The one drawing of a cave's mouth from a room of water with no pocket: a bank way up out of a river
## (way_of(), the bake's sill) and the rock of a way with no pocket from water or a bank (CaveMouth.look_of() BANK; `whole`: the whole free rock, KNOB_FREE). No leaf: the way's leaf is WayObject's.
## ModelFooting.knob_on_land() stands its base at the water (CaveMouth.WATER).
static func build(icon: PortalIcon, look: Dictionary, sill: float, whole: bool = false) -> void:
	LapSpy_bank_mouth.lap("bank_mouth:99")
	CaveMouth.build_knob(icon, look, whole)
	LapSpy_bank_mouth.lap("bank_mouth:100")
	sill = maxf(sill, LEDGE_SILL)
	LapSpy_bank_mouth.lap("bank_mouth:101")
	icon.set_meta(CaveMouth.WATER, true)
	LapSpy_bank_mouth.lap("bank_mouth:102")
	icon.set_meta(SILL, sill)
	LapSpy_bank_mouth.lap("bank_mouth:103")
	var box := AABB()
	LapSpy_bank_mouth.lap("bank_mouth:104")
	for piece: MeshInstance3D in icon.pieces:
		LapSpy_bank_mouth.lap("bank_mouth:105")
		var part: AABB = piece.transform * piece.mesh.get_aabb()
		LapSpy_bank_mouth.lap("bank_mouth:106")
		box = part if box.size == Vector3.ZERO else box.merge(part)
	# Its opening's front, not the ledge and footholds before it, comes onto the bank line (ModelFooting.to_side(), bank_to_shore()).
	LapSpy_bank_mouth.lap("bank_mouth:108")
	icon.set_meta("mouth_front", box.position.z)
	LapSpy_bank_mouth.lap("bank_mouth:109")
	icon.set_meta(DEEP, box.size.z)
	LapSpy_bank_mouth.lap("bank_mouth:110")
	icon.set_meta(CaveMouth.MIDDLE, box.get_center().x)
	LapSpy_bank_mouth.lap("bank_mouth:111")
	for piece: MeshInstance3D in icon.pieces:
		LapSpy_bank_mouth.lap("bank_mouth:112")
		piece.position += Vector3(0.0, sill, 0.0)
	LapSpy_bank_mouth.lap("bank_mouth:113")
	var tone: Color = (look.get("tint", Palette.COUNTRY) as Color) * WET     # the country's rock, as the knob's own heap (build_knob()), wet
	LapSpy_bank_mouth.lap("bank_mouth:114")
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	LapSpy_bank_mouth.lap("bank_mouth:115")
	var seed: int = hash(icon.look_seed())
	# The rock the mouth stands on, its footprint and up to its sill: three boulders side by side, out of the water.
	LapSpy_bank_mouth.lap("bank_mouth:117")
	for k: int in range(3):
		LapSpy_bank_mouth.lap("bank_mouth:118")
		var across: float = box.position.x + box.size.x * (float(k) + 0.5) / 3.0
		LapSpy_bank_mouth.lap("bank_mouth:119")
		rock(icon, BOULDERS[(k + seed) % BOULDERS.size()], Vector3(across, -UNDER, box.get_center().z),
			Vector3(box.size.x * 0.45, sill + UNDER, box.size.z * 0.9), k * 1.7 + float(seed & 7), tone, saturation, "Sill")
	# The ledge: a shelf of the same wet rock before the opening, its top at the sill, LEDGE_OUT into the room and tucked under the rock:
	# two flattened boulders side by side, turned by the place, so that its outline is never a cut shape.
	LapSpy_bank_mouth.lap("bank_mouth:123")
	var wide: float = clampf(box.size.x * LEDGE_SHARE, LEDGE_WIDE.x, LEDGE_WIDE.y)
	LapSpy_bank_mouth.lap("bank_mouth:124")
	for k: int in range(2):
		LapSpy_bank_mouth.lap("bank_mouth:125")
		rock(icon, BOULDERS[(k + 2 + seed) % BOULDERS.size()], Vector3(box.get_center().x + wide * (0.22 if k == 0 else -0.22), -UNDER,
			box.position.z + (LEDGE_TUCK - LEDGE_OUT) * 0.5 - 0.25 * float(k)), Vector3(wide * 0.62, sill + UNDER, LEDGE_OUT + LEDGE_TUCK),
			k * 2.1 + float(seed & 5) * 0.4, tone, saturation, LEDGE)
	LapSpy_bank_mouth.lap("bank_mouth:128")
	box.position.z -= LEDGE_OUT
	LapSpy_bank_mouth.lap("bank_mouth:129")
	if sill < FOOTHOLD_LEAST:
		LapSpy_bank_mouth.lap("bank_mouth:130")
		return
	# The footholds: stepping up from the waterline to the sill before the opening, the highest against the rock under it.
	LapSpy_bank_mouth.lap("bank_mouth:132")
	var count: int = 3 if sill >= FOOTHOLDS_THREE else 2
	LapSpy_bank_mouth.lap("bank_mouth:133")
	for k: int in range(count):
		LapSpy_bank_mouth.lap("bank_mouth:134")
		var top: float = sill * float(k + 1) / float(count + 1)
		LapSpy_bank_mouth.lap("bank_mouth:135")
		var out: float = box.position.z - FOOTHOLD_OUT * float(count - k) + FOOTHOLD_WIDE * 0.3
		LapSpy_bank_mouth.lap("bank_mouth:136")
		var aside: float = box.get_center().x + (0.35 if k % 2 == 0 else -0.35)
		LapSpy_bank_mouth.lap("bank_mouth:137")
		rock(icon, BOULDERS[(k + 1 + seed) % BOULDERS.size()], Vector3(aside, -UNDER, out), Vector3(FOOTHOLD_WIDE, top + UNDER, FOOTHOLD_WIDE),
			k * 2.3 + float(seed & 3), tone, saturation, "Foothold")
	LapSpy_bank_mouth.lap("bank_mouth:139")
	icon.refresh_extent()

## One boulder `piece` of the kit stretched to `size` (across, high, deep), its foot's middle at `foot`, turned `turn` about the vertical.
static func rock(icon: PortalIcon, piece: String, foot: Vector3, size: Vector3, turn: float, tone: Color, saturation: float, label: String) -> void:
	LapSpy_bank_mouth.lap("bank_mouth:143")
	var mesh: Mesh = NatureMeshes.mesh(piece)
	LapSpy_bank_mouth.lap("bank_mouth:144")
	if mesh == null:
		LapSpy_bank_mouth.lap("bank_mouth:145")
		return
	LapSpy_bank_mouth.lap("bank_mouth:146")
	var bounds: AABB = mesh.get_aabb()
	LapSpy_bank_mouth.lap("bank_mouth:147")
	var scale := Vector3(size.x / maxf(bounds.size.x, 0.01), size.y / maxf(bounds.size.y, 0.01), size.z / maxf(bounds.size.z, 0.01))
	LapSpy_bank_mouth.lap("bank_mouth:148")
	var base := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	LapSpy_bank_mouth.lap("bank_mouth:149")
	icon.add_piece(mesh, Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(scale), foot) * Transform3D(Basis(), -base),
		Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, tone, saturation, 0.0, Palette.DETAIL_ROCK), label)
