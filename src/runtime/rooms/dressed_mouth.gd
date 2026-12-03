class_name DressedMouth
extends RefCounted

# A cave's way in drawn by an entrance model set into rock (CaveMouth.DRESSED: the Dwarven portal, the natural rock arch; PortalIcon.
# build_entrance()): the model set back and down, its rock round it, its dark, and the leaf that shuts it. The way's row names that model
# as its drawer ("model:<space>", WaySides.drawer_of(): the portal's entrance model draws leaf, cover and frame), so this leaf is the
# model's own, as WayLid's and GemRingGate's are (facts row way.side_drawn allows this file). Every other cave mouth (CaveMouth.look_of())
# draws no leaf: WayObject does, in the side's window. Moved out of CaveMouth (MAPEDIT.1314), unchanged.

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
	icon.set_meta(CaveMouth.MIDDLE, middle)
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
		inset_leaf(icon, leaf, size.x, maxf(size.y - size.x * 0.5, 0.5), rock)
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

## The leaf in an inset's opening: a curtain of long roots hanging from the lintel (a growth door: "longroots"), a shut leaf of
## stone (CaveKit's), a rough timber leaf of planks, or nothing (the dark).
static func inset_leaf(icon: PortalIcon, leaf: String, wide: float, spring: float, rock: Color) -> void:
	match leaf:
		"roots":
			var bark: Material = PortalIcon.plain_material(PortalIcon.ROOT_BARK)
			# a curtain that shuts the opening: roots side by side across all of it, each hanging to the floor (the user, 2026-11-29:
			# "door leafs smaller than the opening they hide")
			var count: int = maxi(13, ceili(wide / 0.11))
			for i: int in range(count):
				var x: float = (float(i) / float(count - 1) - 0.5) * (wide - 0.1)
				var top: float = spring + sqrt(maxf(wide * wide * 0.25 - x * x, 0.0)) - 0.05
				var hang: float = top + 0.1
				var thick: float = lerpf(0.10, 0.16, PortalIcon.face_hash01(i * 13 + 1))
				var root := ShapeLibrary.make_cylinder(thick * 0.5, thick, hang, 5)
				var lean := Basis(Vector3.BACK, (PortalIcon.face_hash01(i * 5 + 2) - 0.5) * 0.18) * Basis(Vector3.RIGHT, (PortalIcon.face_hash01(i * 11) - 0.5) * 0.12)
				icon.add_piece(root, Transform3D(lean, Vector3(x, top - hang * 0.5, 0.3 + 0.15 * PortalIcon.face_hash01(i * 3))), bark, "DoorLeaf")
		"stone":
			var door: Mesh = CaveKit.door_leaf()
			if door != null:
				var stone: ShaderMaterial = Palette.shade(door.surface_get_material(0) as StandardMaterial3D, rock * Color(1.2, 1.2, 1.16), 0.0, 0.08)
				icon.add_piece(door, Transform3D(Basis(), Vector3(0.0, 0.0, PortalIcon.INSET_DARK - 0.15)) * CaveKit.leaf_fit(door, Vector2(wide, spring + wide * 0.5), 0.32),
					stone, "DoorLeaf")
		"timber":
			var wood: Material = PortalIcon.plain_material(PortalIcon.TIMBER_LEAF)
			var planks: int = 4
			for i: int in range(planks):
				var x: float = (float(i) + 0.5) / float(planks) * wide - wide * 0.5
				var top: float = spring + sqrt(maxf(wide * wide * 0.25 - x * x, 0.0)) - 0.15
				icon.add_piece(ShapeLibrary.make_box(Vector3(wide / planks - 0.04, top, 0.14)), Transform3D(Basis(), Vector3(x, top * 0.5, PortalIcon.INSET_DARK - 0.1)), wood, "DoorLeaf")
			for y: float in [0.8, spring * 0.9]:
				icon.add_piece(ShapeLibrary.make_box(Vector3(wide - 0.2, 0.16, 0.08)), Transform3D(Basis(), Vector3(0.0, y, PortalIcon.INSET_DARK - 0.22)), wood, "DoorLeaf")
