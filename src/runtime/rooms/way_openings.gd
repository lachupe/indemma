class_name WayOpenings
extends RefCounted

# The opening a way up or down climbs through, where it goes over the side of its room to a raised room beside it
# and that side is a wall of the cave kit (RoomSides.build_side(), `through`; TODO FEAT.12).
#
# The user, 2026-10-07, walking the orc mine and the catacombs: "the opening, the stair and the arrows do not line up";
# "May be we need some round, cave natural openings?". The wall was opened 4 wide at the side's middle, full height,
# with nothing over it (CaveKit.segments()), while the way stood where its ledge runs: 5.9 along the side for stairs
# along a flank, anywhere along it for a path laid along the face.
#
# Now:
#   - the gap stands where the way crosses the side (through(): the pair's way on the side, LayoutLand.border_way(),
#     the same for both rooms, so that the two copies of the wall are one);
#   - a piece of the way kit stands in it (plan(), choose(): by what the wall is built of, by the rooms' words and by
#     the rise), built once, on the higher floor behind the side's line, or, the cleft, from the lower floor;
#   - a way Discovery hides (a secret door not found) opens no wall at all (TODO FIX.87).
#
# The pieces and what was measured of them: assets/props/meshy-ways/README.md.

## What each piece is, measured on its mesh (1 cm silhouettes, 2026-10-08):
## - `width`, `depth`: its box along the wall and through it (the wall box 4 x 1, the gate box 4.4 x 1.4);
## - `clear`: the widest way that passes its opening, up to head height where the way stands in it;
## - `shift`: how far the middle of its opening lies off the middle of its box, along its own +X;
## - `lower`: it stands on the lower floor (the cleft, two storeys high); every other on the higher;
## - `raised`: how far over the floor it is lifted (the lintel, over a bare gap);
## - `own`: it keeps its own colours (timber is not rock); the others are drawn as the rock of the wall they stand
##   in: the colour that wall comes out in, under their own texture's light and dark (stand(); until 2026-10-08 the
##   room's tint over their own grey textures, lifted by a `level`, which left them grey-blue in brown walls);
## - `backing`: boxes behind its see-through slits, each [middle, size] in its own frame.
const FACTS: Dictionary = {
	# 2.02 wide at the floor, 2.13 to 2.37 from 0.5 to 2.0 up, 2.76 high, rubble at the jambs' feet: for a tread up
	# to 1.6 (hewn steps, a flight's model), which leaves 0.2 either side; a path's tread of 1.8 takes the wide one.
	"way_mouth": {"width": 4.0, "depth": 1.0, "clear": 1.6},
	# 2.93 to 3.03 wide up to 1.5 and 2.62 at 2.0, but off its middle: from -1.32 to 1.65 at the floor, a bulge to
	# -1.12 at 2.0. About +0.2 it clears 2.5 to head height; the README's flaw (off-centre) is taken up by `shift`,
	# and its thin right jamb (0.35 at the floor) never stands free: a wall piece butts against it on both sides.
	"way_mouth_wide": {"width": 4.0, "depth": 1.0, "clear": 2.5, "shift": 0.2},
	# 2.36 to 2.67 wide up to 3.3, 1.83 at 4.6 (a storey up, where the way steps onto the higher floor), 1.71 at 4.9, 0.84 at 6.0
	# (shoulder height there), closed at 6.81: a figure squeezes through its top, and a box 0.6 wide and 2 high does
	# not pass (the adviser's objection, 2026-10-08; kept because the user's brief names it for a full storey).
	"way_cleft": {"width": 4.0, "depth": 1.0, "clear": 1.6, "lower": true},
	# One block, 1.2 high, its underside arched 0.42; over a bare gap, the walls' ends its jambs.
	"way_lintel": {"width": 4.0, "depth": 1.0, "clear": 3.6, "raised": 2.9},
	# 2.66 between the posts to 2.5 up, 1.79 at 3.0 (the braces), 3.3 high.
	"way_timber": {"width": 4.4, "depth": 1.4, "clear": 2.6, "own": true},
	# 2.41 wide to 2.0 up, 2.33 at 2.5, 3.35 high. The README's flaw: thin slits one sees through, where Meshy built
	# the ring's stones apart: between the ring and the wall over it and between the ring's own stones round the crown
	# (within 1.27 of the middle, from 3.1 to 3.87 up), and cracks 2 cm wide low in the piers (1.82 either side, to
	# 0.53 up). A backing of the same stone stands behind them inside the wall: a block over the crown (3.35), rows
	# stepped round the ring that begin 2 cm outside the opening at their height, and a strip in each pier
	# (tests/way_kit_smoke.gd cuts the mesh every 2 cm and finds the backing behind every slit, and none in the opening).
	"way_arch": {"width": 4.4, "depth": 1.4, "clear": 2.4, "backing": [
		[Vector3(0.0, 3.7, 0.0), Vector3(3.4, 0.6, 0.3)],
		[Vector3(-1.4325, 2.65, 0.0), Vector3(0.535, 0.1, 0.3)],
		[Vector3(1.4325, 2.65, 0.0), Vector3(0.535, 0.1, 0.3)],
		[Vector3(-1.4250, 2.75, 0.0), Vector3(0.550, 0.1, 0.3)],
		[Vector3(1.4250, 2.75, 0.0), Vector3(0.550, 0.1, 0.3)],
		[Vector3(-1.3850, 2.85, 0.0), Vector3(0.630, 0.1, 0.3)],
		[Vector3(1.3850, 2.85, 0.0), Vector3(0.630, 0.1, 0.3)],
		[Vector3(-1.3450, 2.95, 0.0), Vector3(0.710, 0.1, 0.3)],
		[Vector3(1.3450, 2.95, 0.0), Vector3(0.710, 0.1, 0.3)],
		[Vector3(-1.3150, 3.05, 0.0), Vector3(0.770, 0.1, 0.3)],
		[Vector3(1.3150, 3.05, 0.0), Vector3(0.770, 0.1, 0.3)],
		[Vector3(-1.2400, 3.15, 0.0), Vector3(0.920, 0.1, 0.3)],
		[Vector3(1.2400, 3.15, 0.0), Vector3(0.920, 0.1, 0.3)],
		[Vector3(-1.1650, 3.25, 0.0), Vector3(1.070, 0.1, 0.3)],
		[Vector3(1.1650, 3.25, 0.0), Vector3(1.070, 0.1, 0.3)],
		[Vector3(-0.9950, 3.35, 0.0), Vector3(1.410, 0.1, 0.3)],
		[Vector3(0.9950, 3.35, 0.0), Vector3(1.410, 0.1, 0.3)],
		[Vector3(-1.82, 0.3, 0.0), Vector3(0.1, 0.6, 0.3)],
		[Vector3(1.82, 0.3, 0.0), Vector3(0.1, 0.6, 0.3)],
		[Vector3(2.09, 0.58, 0.0), Vector3(0.06, 0.1, 0.3)]]},
}

## The family of the wall a piece stands in (choose()): the arch in dressed stone, the others in natural rock.
static func family_of(piece: String) -> String:
	return "worked" if piece == "way_arch" else "natural"

## How far off a full storey (Grid.LEVEL_HEIGHT) a rise may be for the cleft, whose opening is measured for a storey.
const STOREY_SLACK: float = 0.3
## How deep a piece is drawn at most: as deep as one face of the kit's wall beside it reaches from the side's line
## (measured at up to 1.19, CaveKit.WALL_DEPTH * FACE_DEPTH), so that the gate box's 1.4 does not stand proud of it.
const DEEPEST: float = CaveKit.WALL_DEPTH * CaveKit.FACE_DEPTH
## How wide the gap is where no piece stands in it: CaveKit.segments()'s.
const BARE_GAP: float = CaveKit.SEGMENT
## The node a piece is built as, in its side's wall group.
const NODE: String = "WayOpening"

## The way that climbs through a side of `view`'s room to or from the room across it (`step`, MapElevation.across()),
## as both rooms read it:
## - {} where the layout has no way on a side for the pair: the wall is opened as it was, at its middle;
## - {"hidden": true} where every way up or down joining the two is a secret door Discovery mode has not shown the
##   character (DiscoveryPolicy.secret_unknown()): the wall stays whole (TODO FIX.87);
## - else {"along", "width", "rise", "on_face", "ledge", "kind", "lower", "upper"}: where it crosses the side, along
##   the map (east or north positive) from the side's middle; how wide its tread is there; how high it climbs; whether
##   it is a ledge laid along the face, and comes to its head sideways; and the two rooms.
static func through(view: MapRoomView, step: Dictionary) -> Dictionary:
	return way_between(view._catalogue, view.id, step)

## through() for the room `id` of `catalogue`, whose view keeps its catalogue only while it is built.
static func way_between(catalogue: MapCatalogue, id: String, step: Dictionary) -> Dictionary:
	var other: String = str(step.get("room", ""))
	if catalogue == null or catalogue.layout == null or not catalogue.rooms.has(id) or not catalogue.rooms.has(other):
		return {}
	var joining: int = 0
	var hidden: int = 0
	for pair: Array in [[id, other], [other, id]]:
		for direction: String in ["up", "down"]:
			if str(pair[1]) in catalogue.targets(str(pair[0]), direction):
				joining += 1
				if catalogue.discovery != null and catalogue.discovery.secret_unknown(catalogue, str(pair[0]), direction):
					hidden += 1
	if joining > 0 and hidden == joining:
		return {"hidden": true}
	var rise: float = float(step.get("rise", 0.0))
	var lower: String = id if rise > 0.0 else other
	var upper: String = other if rise > 0.0 else id
	# The lower room's way up first: it is the one built whole (RoomWaysBuilder), and both rooms ask in this order.
	for candidate: Array in [[lower, "up", upper], [upper, "down", lower], [lower, "down", upper], [upper, "up", lower]]:
		var border: Dictionary = LayoutLand.border_way(catalogue.layout, str(candidate[0]), str(candidate[1]))
		if border.is_empty() or str(border.get("to", "")) != str(candidate[2]) or bool(border.get("eased", false)):
			continue
		var ledge: bool = bool(border.get("ledge", false))
		var kind: String = str(border.get("kind", "path")) if ledge \
			else str(RoomWays.derived_way(catalogue, str(candidate[0]), str(candidate[1])).get("kind", "stairs"))
		var width: float = (RoomWays.SIZES.get(kind, RoomWays.SIZES["stairs"]) as Vector2).x
		if kind == "stairs":
			# A flight's steps are that much narrower than its floor (RoomWaysBuilder.way_model(), Mesher.flight()).
			width -= 0.2
		if ledge:
			width = GroundWays.WIDTH
		# A door on the way's own exit (the rocks over the Collapsed Mineshaft, a trapdoor): the doorway takes the door
		# where the character knows the exit (a secret not found is left out by exits_of(), and way_between() above has
		# already answered {"hidden": true} for it).
		var exit: Dictionary = catalogue.exits_of(str(candidate[0])).get(str(candidate[1]), {})
		return {"along": float(border.get("along", 0.0)) if ledge else 0.0, "width": width,
			"rise": absf(float(border.get("rise", rise))), "ledge": ledge, "kind": kind,
			"on_face": ledge and str(border.get("lay", "flank")) == "face", "lower": lower, "upper": upper,
			"mine": mined_by(catalogue, str(candidate[0]), str(candidate[1])), "door": "door" if "DOOR" in exit.get("flags", []) else "", "door_room": str(candidate[0]), "door_dir": str(candidate[1]), "secret": MapPresentation.secret_door(exit)}
	return {}

## Whether the bake called the higher room of the way room `id` leaves by `direction` a mine's (the edge's `way.mine`): the timbered opening.
static func mined_by(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var owner: EdgeWays = catalogue.layout.edge_ways as EdgeWays
	var edge: EdgeWay = owner.record(id, direction) if owner != null else null
	return edge != null and bool(edge.way.get("mine", false))

## The doorway a way through a side that wears a wall kit of its own takes, in the same rock: KitFace.climb_doorway() on the side's edge record
## (the one chooser, doorway(): the kit's own doorway where it has one, else the family's rock with a hole in it, or the arch in worked stone),
## as CaveKit.way_source() makes it: {} where the side's answer is none, or for a side with no kit of its own, where the way kit's own piece
## (choose()) stands in the gap instead.
static func doorway_piece(view: MapRoomView, side: int) -> Dictionary:
	if side >= view.side_kits.size() or str(view.side_kits[side]).is_empty():
		return {}
	var doorway: Dictionary = KitFace.climb_doorway(view.side_record(side))
	var source: Dictionary = CaveKit.way_source(doorway)
	if not source.is_empty():
		source["file"] = str(doorway.get("file", ""))      # whose opening the door hung in it shuts (DoorArch, WayOpening)
	return source

## The piece for a way through a wall, or "" for the bare gap. Pure:
## - `family`: what the wall is built of (CaveKit.FAMILIES): dressed stone takes the arch; natural rock the rest;
## - `mined`: the bake called the higher room a mine's (way `mine`): the timbered opening;
## - `rise` a full storey, the way square to the side (not `on_face`): the cleft, from the lower floor;
## - else the narrow mouth; the wide one for a way too wide for it; the lintel over a bare gap for one wider still.
## A way wider than the piece's opening (`width`, FACTS' `clear`) never gets it.
static func choose(family: String, mined: bool, rise: float, on_face: bool, width: float) -> String:
	var order: Array[String] = []
	if family == "worked":
		order = ["way_arch"]
	elif family == "natural":
		if mined:
			order.append("way_timber")
		elif absf(absf(rise) - Grid.LEVEL_HEIGHT) <= STOREY_SLACK and not on_face:
			order.append("way_cleft")
		order.append_array(["way_mouth", "way_mouth_wide", "way_lintel"])
	for piece: String in order:
		if width <= float(FACTS[piece]["clear"]) + 0.001:
			return piece
	return ""

## The turn every piece on a west or east side, and every piece on a north or south one, is given: one for the
## axis, not the room's own (CaveKit.facing() of its side), so that the two rooms' copies of a piece stand as one
## although the wide mouth is not the same left and right.
static func yaw_of(view: MapRoomView, side: int) -> float:
	return CaveKit.facing(view.normals[side] if side == 1 or side == 2 else -view.normals[side])

## Where along `side` (its own tangent, from its middle) a point `along` the map stands.
static func along_side(view: MapRoomView, side: int, along: float) -> float:
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	return (Vector3(along, 0.0, 0.0) if side % 2 == 1 else Vector3(0.0, 0.0, -along)).dot(tangent)

## What stands where `way` (through()) climbs through `side`, a wall of `family`: {"piece", "gap", "at"}: the piece
## ("" for the bare gap); the gap in the wall, its middle along the side's tangent and its width
## (CaveKit.segments_about()); and where the middle of the opening stands along the tangent. The opening stands where
## the way crosses the side, moved only as far as keeps the piece within the side.
static func plan(view: MapRoomView, side: int, family: String, way: Dictionary) -> Dictionary:
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var half: float = Grid.SIZE * 0.5
	# A side dressed in a wall kit of its own takes a doorway in the same rock in the gap rather than the way kit's
	# plain rock, timber or stone (which would clash with the kit): the kit's own archway where it has one, else the
	# family's rock with a hole in it. The rock wall and the way's stairs are untouched; only the gap is finished
	# (the user, 2026-10-12: "the same rock wall, the same stairs, but just a door or a doorway").
	var doorway: Dictionary = doorway_piece(view, side)
	if not doorway.is_empty():
		var doorway_mesh: Mesh = CaveKit.mesh(str(doorway["piece"]), str(doorway["family"]), str(doorway["kit"]))
		var doorway_width: float = doorway_mesh.get_aabb().size.x if doorway_mesh != null else BARE_GAP
		var doorway_box: float = clampf(along_side(view, side, float(way.get("along", 0.0))),
			-half + doorway_width * 0.5, half - doorway_width * 0.5)
		return {"piece": str(doorway["piece"]), "gap": Vector2(doorway_box, doorway_width), "at": doorway_box,
			"doorway": true, "kit": str(doorway["kit"]), "family": str(doorway["family"]), "file": str(doorway["file"]), "door": str(way.get("door", "")),
			"secret": bool(way.get("secret", false))}
	var piece: String = choose(family, bool(way.get("mine", false)),
		float(way.get("rise", 0.0)), bool(way.get("on_face", false)), float(way.get("width", 0.0)))
	if not piece.is_empty() and CaveKit.way_mesh(piece) == null:
		piece = ""
	var facts: Dictionary = FACTS.get(piece, {})
	var width: float = float(facts.get("width", BARE_GAP))
	# The box's middle lies `shift` back along the piece's own +X from the opening's.
	var off: float = -float(facts.get("shift", 0.0)) * (Basis(Vector3.UP, yaw_of(view, side)) * Vector3.RIGHT).dot(tangent)
	var box: float = clampf(along_side(view, side, float(way.get("along", 0.0))) + off, -half + width * 0.5, half - width * 0.5)
	return {"piece": piece, "gap": Vector2(box, width), "at": box - off}

## Stands the planned piece (plan()) in `surface`, the side's wall group, after the walls of a face were stretched
## (RoomSides.build_side()): on the higher of the two floors and wholly behind the side's line, on the higher room's
## ground, so that nothing of it hangs over the lower room and its lower-room face is flush with the face the way
## climbs; the cleft from the lower floor, astride the line. `step` is MapElevation.across() of the side. Null where
## there is no piece.
static func stand(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, planned: Dictionary, step: Dictionary) -> MeshInstance3D:
	var piece: String = str(planned.get("piece", ""))
	var doorway: bool = bool(planned.get("doorway", false))
	var family: String = str(planned.get("family", ""))
	var kit: String = str(planned.get("kit", ""))
	var mesh: Mesh = CaveKit.mesh(piece, family, kit) if doorway else (CaveKit.way_mesh(piece) if not piece.is_empty() else null)
	if mesh == null:
		return null
	var facts: Dictionary = FACTS.get(piece, {})
	var rise: float = float(step.get("rise", 0.0))
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var lower: bool = bool(facts.get("lower", false))
	var box: AABB = mesh.get_aabb()
	var turn := Basis(Vector3.UP, yaw_of(view, side))
	var opening: Vector3 = plane + tangent * float(planned["at"])
	var middle: Vector3 = opening
	if lower:
		middle.y += minf(0.0, rise)
	else:
		middle.y += maxf(0.0, rise) + float(facts.get("raised", 0.0))
		middle += (normal if rise > 0.0 else -normal) * box.size.z * 0.5
	# Where the opening's foot stands, for anything hung in it (a door leaf): its middle along the side, on the floor.
	var standing: Vector3 = opening
	standing.y += minf(0.0, rise) if lower else maxf(0.0, rise) + float(facts.get("raised", 0.0))
	# The doorway of a kit side is drawn in the room's own rock as its walls are; the way kit's piece in the walls'
	# rock (or its own colours, the timber).
	var material: ShaderMaterial
	if doorway:
		material = view.kit_material(mesh)
	else:
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		material = Palette.shade(source, WallKitRule.OWN_COLOUR, 1.0) if bool(facts.get("own", false)) \
			else view.wall_rock_material(mesh, 0, family_of(piece))
	var deep: float = minf(1.0, DEEPEST / maxf(box.size.z, 0.01))
	var node := MeshInstance3D.new()
	node.name = NODE
	node.mesh = mesh
	node.basis = turn * Basis.from_scale(Vector3(1.0, 1.0, deep))
	if not lower:
		middle -= (normal if rise > 0.0 else -normal) * box.size.z * (1.0 - deep) * 0.5
	node.position = middle - node.basis * Vector3(float(facts.get("shift", 0.0)), box.position.y, box.get_center().z)
	node.material_override = material
	node.set_meta("opaque_material", material)
	node.set_meta("way_piece", piece)
	surface.add_child(node)
	# A door the way's own exit names (the rocks over the Collapsed Mineshaft) hangs in the doorway, as a side's door
	# hangs its own.
	if doorway and not str(planned.get("door", "")).is_empty():
		hang_way_door(view, surface, node, side, rise, standing, turn, str(planned.get("file", "")), kit,
			str(planned.get("door", "")), bool(planned.get("secret", false)), str(planned.get("door_room", "")), str(planned.get("door_dir", "")))
	# The backing: one mesh in the wall group itself, since only the group's own pieces fade with it (Chamber.wall_meshes()).
	var blocks: Array = facts.get("backing", [])
	if not blocks.is_empty():
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for entry: Array in blocks:
			var shape := ShapeLibrary.make_box(entry[1])
			tool.append_from(shape, 0, Transform3D(Basis.IDENTITY, entry[0]))
		var backing := MeshInstance3D.new()
		backing.name = "WayBacking"
		backing.mesh = tool.commit()
		backing.transform = node.transform
		backing.material_override = material
		backing.set_meta("opaque_material", material)
		surface.add_child(backing)
	return node

## The lid of the door room `room` leaves by `direction` (up or down), as its edge holds it with its baked leaf (EdgeWays.lid_on()); {} once the room is built.
static func lid_on(view: MapRoomView, room: String, direction: String) -> Dictionary:
	var build: RoomBuild = view.room_build
	return EdgeWays.lid_on(build.catalogue, build.overlay, room, direction) if build != null and build.catalogue != null and build.overlay != null else {}

## Hangs the door a way's own exit names in the doorway `stand()` built, `doorway`, as a side's door hangs its own in
## its arch: by the one choice both make (RoomDoors.hang_arch_leaf()), so a door called the same hangs the same leaf --
## a clump of the rock or growth its name says, none in a kit's doorway that carries its own doors, the kit's own leaf,
## else the dungeon kit's (in stone's grey for a stone door); a secret's greyed. The doorway carries what a side's arch
## does for it (a DoorArch).
##
## Each leaf built is named `WayDoor_<direction>_<side>`, so the way's own direction finds it (WayLid.door_leaves(),
## which door state swings it by) and no side's does: `Walker.walk_out_local()` reads a side's DoorLeaf to place where
## figures walk out by that side, which is not where this way goes. Hanging it in the wall group also means it fades
## with the wall (Chamber.wall_meshes()), as the doorway does.
static func hang_way_door(view: MapRoomView, surface: Node3D, doorway: MeshInstance3D, side: int, rise: float,
		foot: Vector3, turn: Basis, file: String, kit: String, name: String, secret: bool, door_room: String = "", door_dir: String = "") -> void:
	# The kit only where the doorway is the kit's own piece (CaveKit.kit_of()), as on a side's arch.
	var leaf_kit: String = kit if not CaveKit.kit_of(doorway.mesh).is_empty() else ""
	DoorArch.attach(doorway, leaf_kit, file)
	var named: String = "WayDoor_" + ("up" if rise > 0.0 else "down") + "_" + Grid.SIDES[side]
	var before: Array[Node] = surface.get_children()
	var lid: Dictionary = lid_on(view, door_room, door_dir)
	WayLid.hang_way_leaf(view, lid, surface, Transform3D(turn, foot), side, secret, doorway)
	var hung: int = 0
	for child: Node in surface.get_children():
		if before.has(child) or not (child is MeshInstance3D) or Door.of(child) == null:
			continue
		child.name = StringName(named if hung == 0 else named + "_%d" % hung)
		hung += 1
