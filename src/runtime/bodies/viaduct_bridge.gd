class_name ViaductBridge
extends RefCounted
## The viaduct stand-in (ObjectBridges.PLACEHOLDERS "viaduct", "viaduct_ruined"): a stone deck on columns of dark marble, and its ruin.
## Moved out of ObjectBridges with the ruined build (FIX.600), as TwoLogBridge was.

## A span of the dwarves' viaduct (the Great Causeway, the roads of Roin's Scar): the paved road with a low square parapet,
## an arch under it, and at each end a pair of tall square columns of dark marble with heavy capitals, down past what it
## crosses (VIADUCT_DEPTH). In ruins (`ruined`, the Ruined Bridge on the Causeway 12138): build_ruined().
static func build(view: RoomObjectView, ruined: bool) -> void:
	var marble: Material = Palette.shade(null, Color(0.2, 0.2, 0.21), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)
	if ruined:
		build_ruined(view, marble)
		return
	ObjectBridges.build_stone_deck(view, false, ObjectBridges.DECK_LENGTH, ObjectBridges.DECK_WIDTH, true)
	ObjectBridges.build_arch_under(view, ObjectBridges.deck_stone(false), 3.0)
	for x: float in [-ObjectBridges.DECK_LENGTH / 2 + 0.8, ObjectBridges.DECK_LENGTH / 2 - 0.8]:
		for z: float in [-ObjectBridges.DECK_WIDTH / 2 + 0.8, ObjectBridges.DECK_WIDTH / 2 - 0.8]:
			view.box(Vector3(x, -0.4 - VIADUCT_DEPTH / 2, z), Vector3(1.3, VIADUCT_DEPTH, 1.3), marble)
			view.box(Vector3(x, -0.6, z), Vector3(1.7, 0.4, 1.7), marble)

## How far a viaduct's columns go down under its walk: the Great Causeway stands "sixty feet above the mud flats", its span model's
## columns about 10 units, so the stand-in's reach the flats (ObjectBridges.SUPPORT_DEPTH's 9 stopped over them, FIX.600).
const VIADUCT_DEPTH: float = 11.0
## The tilts of a ruined viaduct's great slabs about the way (build_ruined()), one a slab, in radians: "tilted dangerously at
## crazy angles", each dipping from its high edge, so no slab stands over the walk.
const SLAB_TILTS: Array[float] = [0.07, -0.09, 0.05, -0.085]
## How steeply each slab falls along the way from its high end (radians), and the crack between two slabs (units).
const SLAB_PITCH: float = 0.08
const CRACK: float = 0.45

## The Ruined Bridge on the Causeway (12138; FEAT.120's prop:dwarven-causeway-ruined-span not made yet): "the stone columns have largely
## collapsed on the north side of the pavement; although the great slabs upholding the pavement have not collapsed, they are tilted
## dangerously at crazy angles. A great mound of heavy debris - willow trunks, great roots, and mud - has been piled against and under
## the span". The pavement in four great slabs, each tilted about the way from its high edge (SLAB_TILTS), a crack between them; the
## columns whole on the south (+z) side, on the north broken off to stumps with their drums fallen round them; the parapet gone in
## stretches; willow trunks, roots and mud heaped against the north face at the ends, where the columns stand (the middle stays clear
## under the walk: ObjectBridges.MIDDLE_HALF, ObjectBridges.MIDDLE_DEPTH). Was the intact span model drawn whole (FIX.600's verifier: "an intact flat slab").
static func build_ruined(view: RoomObjectView, marble: Material) -> void:
	var paving: Material = ObjectBridges.deck_stone(false, true)
	var stone: Material = ObjectBridges.deck_stone(false)
	var slabs: int = SLAB_TILTS.size()
	var along: float = ObjectBridges.DECK_LENGTH / slabs
	for k: int in range(slabs):
		var tilt: float = SLAB_TILTS[k]
		# Each slab turns about its high corner, its top at the walk there: across the way it falls from its high edge (roll), and along it
		# from its high end (SLAB_PITCH), each slab high at its west end, so a broken step down at each crack.
		var pivot: float = ObjectBridges.DECK_WIDTH / 2.0 * (1.0 if tilt < 0.0 else -1.0)
		var high_end: float = -along / 2.0
		var slab := Node3D.new()
		slab.position = Vector3(-ObjectBridges.DECK_LENGTH / 2 + along * (k + 0.5) + high_end, 0.0, pivot)
		slab.rotation.x = tilt
		slab.rotation.z = SLAB_PITCH * signf(high_end)
		view.add_child(slab)
		var piece: MeshInstance3D = view.box(Vector3(-high_end, -0.25, -pivot), Vector3(along - CRACK, 0.5, ObjectBridges.DECK_WIDTH), paving)
		piece.reparent(slab, false)
	# No arch under them: the slabs lie on the columns' heads, the arch's top stood up through the sunken slabs.
	for x: float in [-ObjectBridges.DECK_LENGTH / 2 + 0.8, ObjectBridges.DECK_LENGTH / 2 - 0.8]:
		for z: float in [-ObjectBridges.DECK_WIDTH / 2 + 0.8, ObjectBridges.DECK_WIDTH / 2 - 0.8]:
			if z > 0.0:
				view.box(Vector3(x, -0.4 - VIADUCT_DEPTH / 2, z), Vector3(1.3, VIADUCT_DEPTH, 1.3), marble)
				view.box(Vector3(x, -0.6, z), Vector3(1.7, 0.4, 1.7), marble)
				continue
			# A north column broken off a third of the way up, its drums lying round its foot.
			var stump: float = VIADUCT_DEPTH * 0.35
			view.box(Vector3(x, -0.4 - VIADUCT_DEPTH + stump / 2, z), Vector3(1.3, stump, 1.3), marble)
			for d: int in range(3):
				var drum: MeshInstance3D = view.cylinder(Vector3(x + (1.6 + 0.9 * d) * signf(x) * 0.6, -0.4 - VIADUCT_DEPTH + 0.6,
					z - 1.2 - 0.8 * d), 0.62, 1.2, marble)
				drum.rotation.z = PI / 2
				drum.rotation.y = 0.5 + 0.7 * d
	# What is left of the parapet: stretches on the south (+z), one stone left on the north.
	for z: float in [-ObjectBridges.DECK_WIDTH / 2 + 0.15, ObjectBridges.DECK_WIDTH / 2 - 0.15]:
		for k: int in range(5):
			if ObjectBridges.ruin_pick(k + (0 if z < 0.0 else 50), 3) == 0 or (z < 0.0 and k != 2):
				continue
			view.box(Vector3(-6.4 + 3.2 * k, 0.25, z), Vector3(2.4 if z > 0.0 else 1.1, 0.5, 0.3), stone)
	# The flood's debris heaped against the north face at the ends: willow trunks leaning on it, roots, a bank of mud.
	var wood: Material = view.material(Color(0.33, 0.28, 0.21))
	var mud: Material = view.material(Color(0.29, 0.25, 0.19))
	for end: float in [-1.0, 1.0]:
		var x: float = end * (ObjectBridges.DECK_LENGTH / 2 - 0.6)
		view.box(Vector3(x, -0.4 - VIADUCT_DEPTH + 1.1, -ObjectBridges.DECK_WIDTH / 2 - 0.4), Vector3(3.4, 2.2, 3.0), mud)
		for t: int in range(3):
			var trunk: MeshInstance3D = view.cylinder(Vector3(end * (6.9 + 0.6 * t), -0.4 - VIADUCT_DEPTH * 0.55, -ObjectBridges.DECK_WIDTH / 2 - 0.9 - 0.3 * t),
				0.32 - 0.05 * t, VIADUCT_DEPTH * 0.75, wood)
			trunk.rotation.x = -0.35 - 0.1 * t
			trunk.rotation.z = end * (0.12 + 0.08 * t)
