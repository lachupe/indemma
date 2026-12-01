class_name BankMouth
extends RefCounted
# A cave entered by a way UP out of a river (FIX.636; the placement decided by Fable, 2026-11-25): its mouth stands on the river room's bank
# side, never at the way's anchor in the stream, where the head of a stair or the rim of a shaft (FIX.518) stood as a dark box in the water
# (12721 River Glanduin up 13237 Cave in the Cliff, 4745 Green River up 19029). The bake decides the side and the sill (bake/instance_rules.py
# bank_of(), mouth_seats.json `banks`; a world baked before: the same rule on the map); the game draws the row: the knob, a rock with its dark
# opening (CaveMouth.build_knob(), as FIX.635's mouth from water), at the bank's foot, in the water, raised by the sill on wet rock, with
# footholds up to it; the room's own way up draws nothing in the stream (WayBuilder). No stair, rope or ladder. A seat cut into the cliff's
# face (Fable's point 2 where the side draws a face) is the land stage's, not laid yet. Every way DOWN keeps FIX.518, and so does a way up from land or one a hand gave an icon. No word parsing here: the rules
# (SpaceRules) gave the space its "cave" icon only where neither room's words name a stair.

## The bank way's key and the icon's meta: units the opening's sill stands over the waterline.
const SILL: StringName = &"bank_sill"
## mouth_seats.json's table of the bake's bank sides, by "room:up" (bake/mouth_water.py up_banks()).
const BANKS: String = "banks"
## A world baked before the bake decided (no `banks` row): the same rule on the map alone (bake/instance_rules.py bank_of() (b), (c)): the land
## beside by how high it stands over the water (other land 1, water or nothing 0), and the bank's height by that rank (BANK_HEIGHT, the same).
const RANK := {"MOUNTAINS": 3, "HILLS": 2}
const BANK_HEIGHT: Array[float] = [1.0, 3.04, 4.6]
const SILL_MOST: float = 2.0
## The sides tried, in the bake's order (north, east, south, west: ties go to the first), as Grid.OFFSETS' indices.
const ORDER: Array[int] = [1, 2, 3, 0]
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

## Whether the space `record`, entered by its main way `entry` (MapLayout.front_way()), is a cave entered up out of a river: the way is up,
## the rules gave it the cave icon (no hand's), and the room it is entered from is water (WATER, SHALLOW, RAPIDS).
static func applies(map: MapCatalogue, record: Dictionary, entry: Dictionary) -> bool:
	if map == null or str(entry.get("dir", "")) != "up" or str(record.get("icon", "")) != "cave" or str(record.get("icon_by", "")) == "hand":
		return false
	var room: String = str(entry.get("room", ""))
	return map.rooms.has(room) and map.layout.terrain_of(room) in Vocab.terrain("water")

## {"side": Grid.OFFSETS' index, "sill": units} of the mouth of the way `entry` (applies()): the bake's row, else the map's rule; {} where every
## side has an exit (never a mouth on a side with one: the stairwell's drawing stays).
static func bank_of(map: MapCatalogue, entry: Dictionary) -> Dictionary:
	var room: String = str(entry.get("room", ""))
	var seats: Variant = JsonFile.cached(BakeFolder.named(CaveMouth.SEATS))
	var baked: Variant = ((seats as Dictionary).get(BANKS, {}) as Dictionary).get(room + ":up") if seats is Dictionary else null
	if baked is Dictionary and CaveMouth.SIDES.has(str((baked as Dictionary).get("side", ""))):
		return {"side": CaveMouth.SIDES.find(str(baked["side"])), "sill": float((baked as Dictionary).get("sill", 0.0))}
	var exits: Dictionary = map.exits_of(room)
	var best: int = -1
	var rank: int = -1
	for side: int in ORDER:
		if exits.has(CaveMouth.SIDES[side]):
			continue
		var here: int = 0
		for other: Variant in map.layout.beside(room, side):
			var terrain: String = map.layout.terrain_of(str(other))
			if not terrain in Vocab.terrain("water"):
				here = maxi(here, int(RANK.get(terrain, 1)))
		if here > rank:
			best = side
			rank = here
	if best < 0:
		return {}
	return {"side": best, "sill": snappedf(minf(SILL_MOST, BANK_HEIGHT[maxi(rank, 1) - 1] / 3.0), 0.01)}

## The way the mouth of the space `id` (`record`, entered by `entry`) stands at, as a Portal of a side door (MapLayout.side_portal()'s fields,
## LocalSpaceRoot.configure_portal() draws it) on its bank side, with its SILL; {} where it is no cave entered up out of a river.
static func way_of(map: MapCatalogue, id: StringName, record: Dictionary, entry: Dictionary) -> Dictionary:
	if not applies(map, record, entry):
		return {}
	var bank: Dictionary = bank_of(map, entry)
	if bank.is_empty():
		return {}
	var layout: MapLayout = map.layout
	var room: String = str(entry.get("room", ""))
	var side: int = bank["side"]
	var rect: Rect2 = layout.rect_of(room)
	var past: Vector2 = (rect.get_center() + Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y) * (rect.size * 0.5 + Vector2(0.5, 0.5))).round()
	var cell := Vector3i(int(past.x), int(past.y), layout.cell_of(room).z)
	var dir: String = CaveMouth.SIDES[side]
	return {"key": "%s %s" % [room, dir], "space": str(id), "room": room, "dir": dir, "to": str(entry.get("to", "")), "front": false,
		"look": "model", "at": past, "size": Vector2.ONE, "storey": layout.storey_of(room), "facing": MapLayout.BEARINGS[(side + 2) % 4],
		"cell": cell, "inside": false, "icon": "", "model": "", "by": "bank", "evidence": "", SILL: float(bank["sill"])}

## Whether the way up out of `room` is a cave's mouth on its bank (way_of() of the space it leads into, entered by that way): the room's
## own way up (WayBuilder) then draws nothing in the stream, no climb, stair or shaft foot (Fable's point 5).
static func from_room(map: MapCatalogue, room: String) -> bool:
	if map == null or not map.rooms.has(room) or not map.layout.terrain_of(room) in Vocab.terrain("water"):
		return false
	for target: String in map.layout.targets(room, "up"):
		var space: StringName = map.layout.space_of(target)
		while space != MapLayout.WORLD and not str(space).is_empty():
			var front: Dictionary = map.layout.front_way(space)
			if str(front.get("room", "")) == room and str(front.get("dir", "")) == "up":
				return not way_of(map, space, map.layout.space(space), front).is_empty()
			space = StringName(str(map.layout.space(space).get("parent", MapLayout.WORLD)))
	return false

## Draws the mouth on `icon` (PortalIcon, kind "cave"): the free rock with its opening (CaveMouth.build_knob()) whose sill stands `sill`,
## and never less than LEDGE_SILL, over the waterline on rock out of the water, a LEDGE before its opening at the sill (its ground: the
## verifier 2026-11-27 at 16026 E, "no shore or landing in front of it", FIX.635), and from FOOTHOLD_LEAST up two or three wet footholds
## from the waterline up to the ledge. The one drawing of a cave's mouth from a room of water with no pocket: a bank way up out of a river
## (way_of(), the bake's sill) and the free rock of CaveMouth.stands_in_water() (`whole`: the whole free rock, KNOB_FREE; `leaf`: its shut way's leaf).
## ModelFooting.knob_on_land() stands its base at the water (CaveMouth.WATER).
static func build(icon: PortalIcon, look: Dictionary, sill: float, whole: bool = false, leaf: String = "") -> void:
	# The knob of the world's land (CaveMouth.KNOB_MOST: a boulder with a little dark opening), the whole rock in a drawn place's room
	CaveMouth.build_knob(icon, look, leaf, whole or CaveMouth.stands_free(icon.catalogue_of(), icon.way_in()))
	sill = maxf(sill, LEDGE_SILL)
	icon.set_meta(CaveMouth.WATER, true)
	icon.set_meta(SILL, sill)
	var box := AABB()
	for piece: MeshInstance3D in icon.pieces:
		var part: AABB = piece.transform * piece.mesh.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	# Its opening's front, not the ledge and footholds before it, comes onto the bank line (ModelFooting.to_side(), bank_to_shore()).
	icon.set_meta("mouth_front", box.position.z)
	icon.set_meta(DEEP, box.size.z)
	icon.set_meta(CaveMouth.MIDDLE, box.get_center().x)
	for piece: MeshInstance3D in icon.pieces:
		piece.position += Vector3(0.0, sill, 0.0)
	var tone: Color = (look.get("tint", Palette.COUNTRY) as Color) * WET     # the country's rock, as the knob's own heap (build_knob()), wet
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	var seed: int = hash(icon.look_seed())
	# The rock the mouth stands on, its footprint and up to its sill: three boulders side by side, out of the water.
	for k: int in range(3):
		var across: float = box.position.x + box.size.x * (float(k) + 0.5) / 3.0
		rock(icon, BOULDERS[(k + seed) % BOULDERS.size()], Vector3(across, -UNDER, box.get_center().z),
			Vector3(box.size.x * 0.45, sill + UNDER, box.size.z * 0.9), k * 1.7 + float(seed & 7), tone, saturation, "Sill")
	# The ledge: a shelf of the same wet rock before the opening, its top at the sill, LEDGE_OUT into the room and tucked under the rock:
	# two flattened boulders side by side, turned by the place, so that its outline is never a cut shape.
	var wide: float = clampf(box.size.x * LEDGE_SHARE, LEDGE_WIDE.x, LEDGE_WIDE.y)
	for k: int in range(2):
		rock(icon, BOULDERS[(k + 2 + seed) % BOULDERS.size()], Vector3(box.get_center().x + wide * (0.22 if k == 0 else -0.22), -UNDER,
			box.position.z + (LEDGE_TUCK - LEDGE_OUT) * 0.5 - 0.25 * float(k)), Vector3(wide * 0.62, sill + UNDER, LEDGE_OUT + LEDGE_TUCK),
			k * 2.1 + float(seed & 5) * 0.4, tone, saturation, LEDGE)
	box.position.z -= LEDGE_OUT
	if sill < FOOTHOLD_LEAST:
		return
	# The footholds: stepping up from the waterline to the sill before the opening, the highest against the rock under it.
	var count: int = 3 if sill >= FOOTHOLDS_THREE else 2
	for k: int in range(count):
		var top: float = sill * float(k + 1) / float(count + 1)
		var out: float = box.position.z - FOOTHOLD_OUT * float(count - k) + FOOTHOLD_WIDE * 0.3
		var aside: float = box.get_center().x + (0.35 if k % 2 == 0 else -0.35)
		rock(icon, BOULDERS[(k + 1 + seed) % BOULDERS.size()], Vector3(aside, -UNDER, out), Vector3(FOOTHOLD_WIDE, top + UNDER, FOOTHOLD_WIDE),
			k * 2.3 + float(seed & 3), tone, saturation, "Foothold")
	icon.refresh_extent()

## One boulder `piece` of the kit stretched to `size` (across, high, deep), its foot's middle at `foot`, turned `turn` about the vertical.
static func rock(icon: PortalIcon, piece: String, foot: Vector3, size: Vector3, turn: float, tone: Color, saturation: float, label: String) -> void:
	var mesh: Mesh = NatureKit.mesh(piece)
	if mesh == null:
		return
	var bounds: AABB = mesh.get_aabb()
	var scale := Vector3(size.x / maxf(bounds.size.x, 0.01), size.y / maxf(bounds.size.y, 0.01), size.z / maxf(bounds.size.z, 0.01))
	var base := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	icon.add_piece(mesh, Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(scale), foot) * Transform3D(Basis(), -base),
		Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, tone, saturation, 0.0, Palette.DETAIL_ROCK), label)
