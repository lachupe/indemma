class_name RoomSides
extends RefCounted
## What stands on a room's sides, moved out of MapRoomView (the architecture plan's phase 3): build_side(), a room's whole
## side or one cell's piece of a long side (the door's frame and label, the wall, hedge or rock, a free door's stretch),
## and build_segments(), a side built a piece at a time. Each function takes the room it builds in as `view` and reads
## and fills what MapRoomView holds while its sides are built (`segment`, `_piece`, the per-side lists); the wall kinds
## themselves (build_face(), build_cave_boundary(), build_doorway() and the rest) stay in MapRoomView.

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const CeilingScript = preload("res://src/runtime/rooms/room_ceiling.gd")

## A side built a piece at a time (plan_side()): each piece is the side of a room of one cell standing
## where the piece does, against whoever stands across it, drawn as long as the piece and at the room's
## scale (`segment`), in a shell and a wall group of its own, as a wall shared with the room across it.
## long_sides holds per piece [its shell, its wall group, the cell across its middle, what the side is there
## (MapPresentation.boundary()), its stretch of the side]; by the cell the window shows the one copy the
## room with the lower key built (MapWindow.update_owners()). "The borders of this extended rooms are
## broken".
static func build_segments(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, index: MapBuildings, side: int, pieces: Array[Dictionary]) -> void:
	var layout: MapLayout = catalogue.layout
	var rect: Rect2 = layout.rect_of(view.id)
	var scale: float = RoomFacts.room_scale(layout, view.id)
	# The part of that scale a mild miniature's relief gives (ReliefScale): its ground keeps the land's (land_segment).
	var relief: float = maxf(ReliefScale.of(layout, view.id), 0.01)
	var storey: int = layout.storey_of(view.id)
	var span: Vector2 = RoomFacts.side_span(rect, side)
	var shell := Node3D.new()
	view.add_child(shell)
	view.wall_shells.append(shell)
	var surface := Node3D.new()
	shell.add_child(surface)
	view.wall_groups.append(surface)
	surface.set_meta("plane_center", view.normals[side] * Grid.SIZE / 2)
	view.boundary_styles.append("none")
	view.cave_sides.append("")
	view.side_kits.append("")
	view.open_sides.append(false)
	view.mouth_sides.append(false)
	view.building_sides.append(false)
	view.wide_sides.append(false)
	view.door_entries.append({})
	view.door_faces.append(3)
	view.doors_away.append(false)
	# The room is drawn stretched over its rectangle (MapLayout.size_basis()); each piece is turned back to a
	# room of one cell, then drawn as long as it is and at the room's scale.
	var back := Basis.from_scale(Vector3(1.0 / rect.size.x, 1.0, 1.0 / rect.size.y))
	var centre: Vector2 = rect.get_center()
	var reach: float = (rect.size.x if side % 2 == 0 else rect.size.y) * 0.5 * Grid.SIZE
	# Across the side, half a cell out: where the window asks who stands across a piece.
	var beyond: float = ((rect.position.x - 0.5) if side == 0 else (rect.end.x + 0.5)) if side % 2 == 0 \
		else ((rect.end.y + 0.5) if side == 1 else (rect.position.y - 0.5))
	var middle_of_side: float = (span.x + span.y) * 0.5
	var summary: Dictionary = {}
	var summary_rank: int = -1
	var opened: bool = false
	var with_door: bool = false
	# Where a way leaves by this side as open ground (a road on into the next room, a path into a field), the rest
	# of the side with nobody across is open ground too, meeting the land along its wandering line: a hedge stood
	# along it, in line with the way and against the room the way leads to ("a hedge runs across the small room's
	# west side"), the room of a whole cell whose road bends to a room half a cell deep on half its side.
	var open_way: bool = false
	for piece: Dictionary in pieces:
		if bool(piece["way"]) or bool(piece["open"]):
			var leaving: Dictionary = MapPresentation.boundary(catalogue, overlay, view.id, side, piece["rooms"], bool(piece["way"]))
			RoomDoors.close_to_frame(view, catalogue, overlay, side, piece["rooms"], leaving)
			open_way = open_way or (str(leaving["kind"]) == "none" and not bool(leaving["door"]))
	for piece: Dictionary in pieces:
		var neighbours: Array = piece["rooms"]
		var own_way: bool = bool(piece["way"])
		var boundary: Dictionary = MapPresentation.boundary(catalogue, overlay, view.id, side, neighbours, own_way)
		RoomDoors.close_to_frame(view, catalogue, overlay, side, neighbours, boundary)
		open_to_unclaimed(view, catalogue, overlay, side, piece, boundary)
		if open_way and neighbours.is_empty() and not own_way and not bool(piece["open"]) and not bool(piece["closed"]):
			boundary["kind"] = "none"
			boundary["opening"] = false
			boundary["door"] = false
		# A stretch of a joined room's side away from the opening is wall, or open floor where the two rooms
		# share it with no wall at all (a passage, two fields).
		if bool(piece["closed"]):
			boundary["opening"] = false
			boundary["door"] = false
			boundary["mouth"] = false
		if view.bridge and not boundary["door"]:
			boundary["kind"] = "none"
		if neighbours.is_empty():
			var mid: float = (float(piece["from"]) + float(piece["to"])) * 0.5
			RoomDoors.open_to_footprint(view, catalogue, overlay, side, RectIndex.cell_at(Vector2(beyond, mid) if side % 2 == 0 else Vector2(mid, beyond), storey), boundary)
		# A side of a vast place's room toward a drawn room of the place, or onto its apron (TODO FEAT.29).
		view.open_to_envelope(catalogue, overlay, neighbours, boundary)
		var here: bool = own_way or bool(piece["open"])
		view.boundary_styles[side] = boundary["kind"]
		view.cave_sides[side] = MapPresentation.cave_masonry(catalogue, overlay, view.id, side, neighbours)
		view.side_kits[side] = RoomMaterials.side_kit(view, catalogue, overlay, neighbours)
		view.open_sides[side] = bool(boundary["opening"])
		view.mouth_sides[side] = bool(boundary.get("mouth", false))
		view.building_sides[side] = view.neighbouring_building(catalogue, index, side, neighbours)
		view.wide_sides[side] = view.open_wide(catalogue, overlay, boundary, neighbours)
		view.door_entries[side] = MapPresentation.door_entry(catalogue, view.id, side, overlay) if here else {}
		view.door_faces[side] = int(EdgeWays.door_on(catalogue, overlay, view.id, side).get("faces", 3))
		var joined: bool = false
		for other: Variant in neighbours:
			joined = joined or MapElevation.joined_across(catalogue, view.id, side, str(other))
		view.doors_away[side] = bool(boundary["door"]) and not joined
		var from: float = piece["from"]
		var to: float = piece["to"]
		var middle_along: float = (from + to) * 0.5
		# The piece's middle, from the room's middle, in units of a room not stretched: along the side at the
		# piece's middle, and in from the side by half a room of one cell at the room's scale.
		var along: float = (middle_along - (centre.y if side % 2 == 0 else centre.x)) * Grid.SIZE
		var middle: Vector3 = view.normals[side] * (reach - Grid.SIZE * 0.5 * scale) \
			+ (Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0))
		var length: float = to - from
		var drawn := Basis.from_scale(Vector3(scale, scale, length) if side % 2 == 0 else Vector3(length, scale, scale))
		view.segment = Transform3D(back * drawn, back * middle)
		# And where the ground draws the piece (R.3 P2): in the room's Ground, at the land's scale -- for a mild
		# miniature (ReliefScale) a room of one cell at full size, so that its faces stand on the cell's line from floor
		# to floor; for any other room the piece's own place, at the room's scale, as before.
		var land: float = scale / relief
		var land_middle: Vector3 = view.normals[side] * (reach - Grid.SIZE * 0.5 * land) \
			+ (Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0))
		view.land_segment = Transform3D(back * Basis.from_scale(Vector3(land, land, length) if side % 2 == 0 else Vector3(length, land, land)),
			back * land_middle)
		var piece_shell := Node3D.new()
		piece_shell.transform = view.segment
		shell.add_child(piece_shell)
		var piece_surface := Node3D.new()
		piece_surface.transform = view.segment
		# Faded with the side it is part of (Chamber.wall_meshes()).
		piece_surface.set_meta("piece", true)
		surface.add_child(piece_surface)
		var across_cell: Vector3i = RectIndex.cell_at(
			Vector2(beyond, middle_along) if side % 2 == 0 else Vector2(middle_along, beyond), storey)
		# A piece a whole cell long at full size, over the cell's own edge, is that edge's band (build_band()), seeded and
		# laid as the room of one cell there would lay it.
		if is_equal_approx(scale, 1.0) and is_equal_approx(length, 1.0) and absf(middle_along - roundf(middle_along)) < 0.001 \
				and not view.miniature:
			view._piece = {"cell": across_cell - Grid.OFFSETS[side], "rooms": neighbours}
		RoomSides.build_side(view, side, bool(boundary["opening"]), bool(boundary["door"]), piece_shell, piece_surface)
		view._piece = {}
		(view.long_sides[side] as Array).append([piece_shell, piece_surface, across_cell, boundary, Vector2(from, to)])
		opened = opened or bool(boundary["opening"])
		with_door = with_door or bool(boundary["door"])
		# What the rest of the room reads of the side as a whole: the piece its own way is built in, else the
		# opening of a room joined to it, else the piece at the side's middle.
		var rank: int = 3 if own_way else 2 if bool(piece["open"]) \
			else 1 if from <= middle_of_side + RoomFacts.ALONG_EPSILON and middle_of_side <= to + RoomFacts.ALONG_EPSILON else 0
		if rank > summary_rank:
			summary_rank = rank
			summary = {"kind": view.boundary_styles[side], "cave": view.cave_sides[side], "mouth": view.mouth_sides[side],
				"building": view.building_sides[side], "entry": view.door_entries[side],
				"away": view.doors_away[side], "wide": view.wide_sides[side]}
	view.segment = Transform3D.IDENTITY
	view.land_segment = Transform3D.IDENTITY
	view.boundary_styles[side] = str(summary.get("kind", "none"))
	view.cave_sides[side] = str(summary.get("cave", ""))
	view.open_sides[side] = opened
	view.mouth_sides[side] = bool(summary.get("mouth", false))
	view.building_sides[side] = bool(summary.get("building", false))
	view.door_entries[side] = summary.get("entry", {})
	view.doors_away[side] = bool(summary.get("away", false))
	view.wide_sides[side] = bool(summary.get("wide", false))
	if with_door:
		view.doors.append(Grid.SIDES[side])

## Open an unoccupied partial-cell stretch to its frame's ground (FIX.66b).
static func open_to_unclaimed(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, side: int,
		piece: Dictionary, boundary: Dictionary) -> void:
	# FIX.66b: the unused part of a partially occupied town cell belongs to the
	# frame's ground. A building, an authored boundary or a doorway still closes it.
	if not bool(piece.get("unclaimed", false)) or view.indoor or bool(boundary["opening"]) or bool(boundary["door"]):
		return
	if MapPresentation.stated_boundary(catalogue, overlay, view.id, side) or bool(boundary.get("town_edge", false)):
		return
	if (overlay.resolve(catalogue, view.id).get("side_kinds", {}) as Dictionary).has(Grid.SIDES[side]):
		return
	boundary["kind"] = "none"
	boundary["mouth"] = false

## What stands on one side, in `shell` (the door's frame and label) and `surface` (the wall, hedge or rock,
## which fades): a room's whole side, or one cell's piece of a long side (build_segments()).
static func build_side(view: MapRoomView, side: int, opening: bool, door: bool, shell: Node3D, surface: Node3D) -> void:
	var plane: Vector3 = view.normals[side] * Grid.SIZE / 2
	var clock: int = BuildClock.now()
	# In a space that shows what lies below, the rock of the shaft under this side's face (ShaftLiner).
	ShaftLiner.build(view, surface, side)
	clock = BuildClock.lap(&"side.shaft", clock)
	# Beside a room raised or sunk off its level (MapElevation): a side the ground runs on across is
	# lifted to where the two floors meet there, halfway, so both rooms build it where it stands; a side
	# with no way along the ground is a face from the lower floor to the higher, below.
	var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
	# (The wall between a building and the land beside it is the building's: the window shows the building's copy, MapWindow.update_owners(), shows_over().)
	# Over land more than CLIFF below, the built room stands on a plinth (build_plinth()), not over a face.
	var face: bool = bool(step.get("face", false)) and not bool(step.get("plinth", false))
	var lift: float = float(step.get("rise", 0.0)) * 0.5 if not step.is_empty() and not face else 0.0
	if lift != 0.0:
		shell.position.y = lift
		# A piece of a long side keeps its wall apart from its shell (build_segments()): lifted with it.
		if surface.get_parent() != shell:
			surface.position.y = lift
		surface.set_meta("plane_center", plane + Vector3.UP * lift)
	var kind: String = view.boundary_styles[side]
	var baked: bool = view.room_build != null and view.room_build.drawn_by_bake(view.id, side) # SideDraw draws it: no old builder, aloft too; an opening's course and frame too, the leaf alone here (P2.2 S2)
	# A cliff top's open side onto the sea (the user, 2026-10-04): a face of rock down to the sea (SeaCliffs); never a side the bake draws.
	if not baked and SeaCliffs.applies(view, side, door):
		SeaCliffs.build(view, surface, side)
	clock = BuildClock.lap(&"side.seacliff", clock)
	if not baked and view.room_build != null and SidePieces.missing(view.room_build.catalogue, view.room_build.overlay, view.id, side): push_error("Bake miss: room %s side %s is a way the bake has no record for; nothing is drawn there; a bake error, the ratchet smoke holds 0, nothing guessed." % [view.id, Grid.SIDES[side]]); return
	var stood_down: bool = baked   # every closed side the bake draws too: kit walls of caves and buildings, dressed stone, field walls (S3.3 B1, B2)
	var framed: Vector2 = Vector2(NAN, 0.0) if door and view.room_build != null and (view.room_build.under_tower(view.id, side) or PalisadeRing.holds_door(view.room_build.catalogue, view.id, Grid.SIDES[side])) else view.room_build.entrance_of(view.id, side) if baked and (opening or door) else Vector2(NAN, NAN)   # 0: a ring gate tower's arch or a gem's gate (PalisadeRing.holds_door()), no leaf (FIX.540)
	# Whether the room's own builders below may draw this side: only a city's own walls, gates and entrances, read from the baked table
	# (SidePieces.city_draws()); every other side is the bake's or bare. What runs here may hang a leaf, stand faces and climbs, never decide a side.
	var builds: bool = not baked and view.room_build != null \
		and SidePieces.city_draws(view.room_build.catalogue, view.room_build.overlay, view.id, side)
	# "none" means the two rooms share open floor -- a passage continuing, not a wall with a hole in it -- so nothing is built there.
	# Stone is built from rock pieces above ground as well as below (a box two tenths thick read as a screen on the grass).
	# An edge that touches a cave is rock whatever else it resolved to: the kind a closed underground side works out to is "rock",
	# and a neighbour's can be "hedge", so keying on "stone" alone left caves walled with boulders and hedgerows planted against them.
	var family: String = view.cave_sides[side]
	# A door on open ground -- the side of a field, a pool at the foot of a fall -- leading elsewhere than
	# into the room across, where no building stands beside it, is a doorway in a short piece of wall at
	# a slot along the side, not in a wall across the whole side: nothing else walls it there. A door
	# between two fields stays a gate in a wall. The slot is the side's middle, or off to one
	# side where a way up or down takes the middle (door_slot()).
	var free_door: bool = builds and lone_door(view, side, opening, door, kind, face)
	var slot: float = framed.x if not is_nan(framed.x) else RoomDoors.door_slot(view, side) if free_door else 0.0   # in the bake's gap where it framed one
	# Such a door whose name says nothing of what it is made of stands in what bounds the land it is on, not in a
	# block of wall: a short bank of boulders either side of its frame in hill and mountain country, a thicket
	# in fields and woods (build_natural_boundary()), in the rock's and the plants' own materials, lit as the
	# land round them is. It stood as a plain grey box in open mountains, bright at night: Emyn-nu-Fuin's door
	# out (111647 north), TODO FIX.21. A door between two fields stays a gate in a wall; a street keeps stone.
	# A legend's home's door (LayoutPlacement.door_only()) is a house's door or a garden's gate whatever the land: the house's
	# door stays in its piece of wall, and the garden's gate stands in its short hedge (RoomHedges.build_gate()).
	var home: String = home_door(view, side)
	if free_door and kind == "stone" and str(RoomDoors.door_of(view, side).get("family", "")).is_empty() and NatureKit.available() \
			and home.is_empty():
		var open_kind: String = open_door_kind(view.terrain)
		if not open_kind.is_empty():
			kind = open_kind
	# What the readings say the side is, finer than its kind (TODO Y.10, `side_kinds`, MapPresentation.side_style()), read
	# first: its band draws it (RoomBands, SideKindBands). A ruined wall in open country is a band of broken low stone, not
	# a wall; a door its words call a gate in a fence or hedge side stands in that band as a wooden gate
	# (RoomHedges.build_gate()), not in an arch.
	var style: Dictionary = RoomBands.side_style(view, side, kind) if kind in ["stone", "hedge"] else {}
	var gate: bool = (baked or builds) and door and opening and kind == "hedge" and RoomBands.open_country(view, side) and (home == "garden" or (str(RoomDoors.door_of(view, side).get("leaf", "")) in ["field_gate", "palisade_gate"] if baked else bool(style.get("gate", false))))   # a baked side: the bake's leaf, not the words
	if str(style.get("kind", "")) == "ruin_wall" and kind == "stone" and not door and not face and RoomBands.open_country(view, side):
		kind = "rock"
	# A wall top's parapet (FIX.71) and a town's low garden wall (FIX.57's rest): a row of low pieces from corner to corner
	# (LowWallRun), not the room-high wall. Nothing else stands on the side; it stays stone for every other rule.
	if builds and LowWallRun.applies(str(style.get("kind", ""))) and kind == "stone" and not opening and not door and not face \
			and not view.aloft and LowWallRun.build(view, surface, side, plane, LowWallRun.piece_of(style), lift,
			float(style["height"]) if OverlaySchema.finite_number(style.get("height")) else NAN):
		RoomCliffs.build_corner_lips(view, side)
		return
	# Whether this edge is stone the pack can build, regardless of who builds it.
	var kit: bool = builds and not family.is_empty() and kind != "none" and CaveRule.available(family)
	# Above ground a "stone" edge is something built -- a house front, a town wall -- so it is dressed stone, not cave rock (`masonry` defaults by terrain); so is a closed "rock" side under a roof no cave kit claims (FIX.333).
	if not kit and builds and (kind == "stone" or kind == "rock" and view.indoor and not face and not opening and not door) \
			and CaveRule.available(view.masonry) and not free_door:
		family = view.masonry
		kit = true
	# A door that is a piece of the wall, a bookcase or a tapestry stands in a plain gap in rock or dressed stone,
	# with no arch round it (build_doorway()): the wall reads unbroken while it is shut. Not in a cave's mouth,
	# which is the hole in the rock whatever hangs in it.
	var wall_kind: String = family if kit else ""
	var plain: bool = door and opening and str(RoomDoors.door_of(view, side).get("leaf", "")) in ["slab", "furniture", "cloth"] \
		and not (side < view.mouth_sides.size() and view.mouth_sides[side])
	# Both rooms sharing an edge build the same back-to-back pair, and the window hides one
	# of the two copies. Declining to build here instead looked safe and was not: whether a
	# room builds and whether its wall is shown were then two rules that could disagree, and
	# where they did the edge had a door frame standing in open air with no wall around it.
	# A way up or down climbing a face between this room and a raised one beside it goes through the
	# wall there: a wall of rock or dressed stone is opened in the middle, over the face the way climbs.
	var through: bool = face and bool(step.get("climb", false))
	# Where the way stands along the side, and what stands in the gap there (WayOpenings, TODO FEAT.12: the gap was
	# at the side's middle whatever the way). A way Discovery hides opens no wall, and its face is a plain one, with
	# no notch where a ledge's head would come over it (TODO FIX.87).
	var way: Dictionary = WayOpenings.through(view, step) if through else {}
	if bool(way.get("hidden", false)):
		through = false
		step = step.duplicate()
		step["climb"] = false
		step["ledge"] = false
	# Not a side cut into pieces (build_segments(): the gap stays at the piece's middle), nor one a level exit opens too, nor under a tree room.
	var placed: bool = through and way.has("along") and not opening and not door and view.segment == Transform3D.IDENTITY \
		and str(step.get("kind", "")) != "tree"
	var planned: Dictionary = {}
	clock = BuildClock.lap(&"side.choose", clock)
	# (Up a tree the leaves are the bake's canopy, RoomFacts.canopy_of(): the room's own leafy side went in FEAT.67 S4c D1, as no leftover's
	# side is up a tree.)
	if kit:
		# Rock replaces the boxes and blobs, and a door in it is the kit's own arch; only its
		# leaf and label are added below, in build_doorway().
		# A side dressed in a wall kit of its own (dwarven, elven) takes a doorway in the same rock where a way
		# climbs through it, instead of the way kit's plain rock or timber (WayOpenings.doorway_piece()).
		if placed:
			planned = WayOpenings.plan(view, side, family, way)
		view.build_cave_boundary(surface, side, plane, opening or through, door and not plain, family,
			side < view.mouth_sides.size() and view.mouth_sides[side], side < view.wide_sides.size() and view.wide_sides[side] and not through and not plain,
			lift, planned.get("gap", Vector2.ZERO))
	clock = BuildClock.lap(&"side.kit_walls", clock)
	var natural: bool = builds and not kit and kind in ["rock", "hedge"] and NatureKit.available()
	if natural:
		# A free door made of growth or rock (a hedge, bushes, a boulder) stands in a piece of that round its
		# slot, as a built one stands in a piece of wall: a short bank either side of its frame, the stones by
		# the posts narrow and the next ones out full (FIX.21: two narrow stones alone left a door standing by
		# itself in open ground).
		# Marks the side's frame for tools/frame_cost_probe.gd (its `borders` class, the borders_off row) and the walk probe's
		# count of built and shown barrier sides; the long-frame log names the time "room.side.border" (FEAT.91 package 1).
		surface.add_to_group(RoomBorders.BARRIER)
		FrameBudget.begin(&"room.side.border")
		RoomBorders.build_natural_boundary(view, surface, side, plane, kind, lift,
			[SidePlan.stretch(slot if free_door else 0.0, DOOR_PIECE + 1.0 if free_door else INF, opening, door)])
		FrameBudget.end(&"room.side.border")
	clock = BuildClock.lap(&"side.natural", clock)
	# A rock or hedge side with no nature pack builds nothing here: the sphere blobs that stood in for the pack went in FEAT.67 D1 (no side of
	# a game with its packs reached them; the packs come with the store), and a plain stone side's boxes with no kit in S4c D1 (only sides now
	# the bake's reached them).
	clock = BuildClock.lap(&"side.plain", clock)
	if face:
		var rise: float = float(step["rise"])
		var tree: bool = str(step.get("kind", "")) == "tree"
		if (kit or kind == "stone") and tree:
			# A room up in a tree keeps its walls on its own floor, up there, with the tree's leaves
			# under it; the lower room's copy of them is carried up to where they stand.
			for piece: Node in surface.get_children():
				if piece is Node3D:
					(piece as Node3D).position.y += maxf(0.0, rise)
			RoomFaces.build_face(view, surface, side, plane, step)
		elif kit or kind == "stone" or stood_down and not opening and not door:
			# Built walls and walls of rock stand from the lower floor, as tall again as the drop,
			# each piece stretched where it stands. The face stands in them from floor to floor: under
			# an opening a way climbs through it is what the way climbs, and wherever the wall fades it
			# keeps the space under the raised floor from showing through.
			var top: float = CeilingScript.tallest_under(surface, view)
			var tiers: bool = top > 0.1 and (absf(rise) + top) / top > FACE_STRETCH_MOST
			var in_wall: Dictionary = step.duplicate()
			if tiers:
				# Past FACE_STRETCH_MOST the wall is not stretched (FIX.103): it stands at its own height on each floor
				# that is a built room's, the face between and behind (stand_in_tiers()).
				in_wall["walled"] = stand_in_tiers(view, surface, step, rise, top, opening and door)
			else:
				if top > 0.1:
					var stretch: float = (absf(rise) + top) / top
					for piece: Node in surface.get_children():
						if piece is Node3D:
							var node := piece as Node3D
							node.position.y = node.position.y * stretch + minf(0.0, rise)
							node.scale.y *= stretch
				# `walled`: the slab between the wall's pieces, never a cliff standing out through them (face_look()).
				in_wall["walled"] = true
			RoomFaces.build_face(view, surface, side, plane, in_wall)
			# After the stretch: the piece in the gap stands at its own size on the floor it belongs to.
			WayOpenings.stand(view, surface, side, plane, planned, step)
		elif kind != "none" or not opening or str(step.get("kind", "")) != "tree":
			# An exit on the side that leads elsewhere, not across, leaves the ground there to drop all the
			# same: the face stands, or the raised floor's edge hangs over a gap.
			RoomFaces.build_face(view, surface, side, plane, step)
	clock = BuildClock.lap(&"side.face", clock)
	# And round a corner the land meets on the diagonal (MapRoomView.build_corner_lips()), with the west and east sides.
	RoomCliffs.build_corner_lips(view, side)
	clock = BuildClock.lap(&"side.corner_lips", clock)
	if bool(step.get("lip", false)) and not view.aloft and not view.bridge:
		# The floor gives way to the land along this side and the two stand apart there (MapRoomView.steps_across()):
		# a lip of rock along the floor's edge.
		RoomFaces.build_face(view, surface, side, plane, step)
	clock = BuildClock.lap(&"side.face", clock)
	if opening and not door and side < view.climb_sides.size() and view.climb_sides[side] and not view.aloft and not view.bridge:
		RoomExits.build_scramble(view, surface, side, plane, lift)
	var at: Vector3 = plane + (Vector3(0, 0, slot) if side % 2 == 0 else Vector3(slot, 0, 0))
	if opening and door and gate:
		RoomHedges.build_gate(view, shell, side, at, baked, framed.y)
	elif opening and door and not stated_open(view, side) and framed.y != 0.0 and not CaveSecretFaces.hidden_in_shell(view, side):   # (0: a way-in model's side, its own leaf)
		var walled: String = DoorArch.hold(view, surface, side, at) if baked else ""   # a kit wall the bake draws: its doorway held for the leaf (S3.3 C)
		var arched: bool = (kit or not walled.is_empty()) and surface.has_node("DoorArch")
		if (natural or baked) and not arched:   # a door in a bank of rock or a hedge stands on the ground drawn at its place (door_seat(), TODO FIX.82)
			at.y += door_seat(view, side, at, lift)
		RoomDoors.build_doorway(view, shell, surface, side, at, arched, free_door and natural, walled if not walled.is_empty() else wall_kind, baked, framed.y); InsideOnly.tag_leaves(view, side)
	FaceCover.model_cover(view, shell, side, plane); RoomArches.stand(view, view.room_build.catalogue if view.room_build != null else null, surface, side, plane, lift, opening, door); PlaceFronts.stand(view, view.room_build.catalogue if view.room_build != null else null, surface, side, plane, lift)   # an arch the words name on an open way (FEAT.144 T10); what a place with no model shows at its way in (T14)
	BuildClock.lap(&"side.doorway", clock)

## Whether a hand states a hidden door's side open (`boundaries`: "none" on it, for this room): no leaf hangs there and no
## frame stands; the way is walked through. Branch to River Bruinen (7430) and Below a Waterfall (7457): a HIDDEN door
## with no name, read as rock, hung a boulder where the way passes behind the waterfall (2026-10-10). Whether every
## hidden door with no name should hang no leaf is an open question (TODO), not this.
static func stated_open(view: MapRoomView, side: int) -> bool:
	if view._catalogue == null or view._overlay == null or side >= view.door_entries.size():
		return false
	if not MapPresentation.secret_door(view.door_entries[side]):
		return false
	return str((view._overlay.resolve(view._catalogue, view.id).get("boundaries", {}) as Dictionary).get(MapPresentation.SIDES[side], "")) == "none"

## How high side `side`'s walls stand over the room's floor, in the room's own space, for the window's passes after the room is built
## (ARCH.15): `roof` false, the top of every mesh of its wall group, what the ceiling's skirts meet (RoomCeiling.tallest_under(), 0 where
## there is none); `roof` true, of every mesh of its shell but the higher floor's over a face, what a lid clears (MapRoof.tallest_in(),
## -INF where there is none). The one place those passes read a side's height, so that they need not reach into a copy of a shared
## side the window does not show (EdgeLayer.owns_side()).
static func side_top(view: MapRoomView, side: int, roof: bool) -> float:
	if view.freed_sides.has(side):
		return float(view.freed_sides[side]["roof" if roof else "top"])
	# A wall the bake draws (SideDraw) is the side's height, whatever of the room's own stands there (a door's leaf: FEAT.67 S3.4 D1).
	var baked: float = RoomBuild.wall_top(view, side)
	if roof:
		var own: float = MapRoof.tallest_in(view.wall_shells[side], view, true, -INF) if side < view.wall_shells.size() else -INF
		return maxf(own, baked) if baked > 0.0 else own
	return maxf(CeilingScript.tallest_under(view.wall_groups[side], view) if side < view.wall_groups.size() else 0.0, baked)

## Frees what a whole side `side` built -- its shell's and wall group's pieces, and what it put on the ground (its twin in Ground,
## RoomGroundFrame.ground_side()) -- where the window shows the copy the room across built (EdgeLayer.owns_side(), ARCH.15): 10-17 % of a
## window's room nodes were such copies, built and hidden. The shell and the wall group stay, empty, so that the side keeps its place in
## the per-side lists; what the window's passes read of the side afterwards is kept first (`freed_sides`: side_top(),
## RoomDoors.door_middle()). Every pass of the room's own build has read it by then (build_corner_masses() the hips, SoilSkirt the
## faces, RoomMaterials, raise_walls(), PropWallArt): it is freed from the window, after the build. Not a long side's pieces (each is
## shown against the room across it), nor a side whose bands are still to be laid (RoomPlans). Whether it was freed now.
static func free_side(view: MapRoomView, side: int) -> bool:
	if view.freed_sides.has(side) or view.plan_pending or side >= view.wall_shells.size() or side >= view.wall_groups.size() \
			or not (view.long_sides[side] as Array).is_empty():
		return false
	var group: Node3D = view.wall_groups[side]
	view.freed_sides[side] = {"top": side_top(view, side, false), "roof": side_top(view, side, true), "door": RoomDoors.door_middle(view, side)}
	var holders: Array[Node3D] = [view.wall_shells[side], group]
	var twin: Node3D = view.ground_twins.get(group.get_instance_id())
	if twin != null and is_instance_valid(twin):
		holders.append(twin)
	for holder: Node3D in holders:
		for child: Node in holder.get_children():
			if child == group:
				continue
			holder.remove_child(child)
			child.queue_free()
	return true

## How far a wall standing in a face is stretched at the most (build_side()): half as tall again. A wall's pieces were
## stretched from the lower floor to as tall again as the drop whatever the drop: the dressed wall at the head of the
## climb to the chasm's floor (60219 south, 13.8 down) stood six pieces 4.1 wide and 16.8 tall, its courses drawn out
## fourfold (the mountains worker, 2026-10-08), and a house under a terrace had one wall 10 tall through its roof.
const FACE_STRETCH_MOST: float = 1.5
## Set on the pieces of a wall that stand on the higher floor over a face, in the lower room's copy (stand_in_tiers()):
## they are the room's above, and the lower room's lid does not go by them (MapRoof.tallest_in()).
const OVER_FACE: StringName = &"over_face"
## How far under the higher floor's line the foot of the wall standing on it goes (stand_in_tiers()), as a wall's foot
## goes under the ground it stands on (the room view's WALL_SINK).
const TIER_SINK: float = 0.35

## A wall in a face too high to stretch it over (build_side(), FACE_STRETCH_MOST), `top` its height and `rise` the other
## floor's over this one: the wall at its own height on the floor of each of the two rooms that is a built room (a
## town's, a building's, one under a roof or rock: MapPresentation.built_room()), on the higher floor where neither is,
## so that a house under a terrace keeps its wall and the terrace over it its own, and a trail on a cliff's edge its
## wall with the cliff under it. Where both stand, the lower one is drawn down to the drop where the drop is less than
## its height, so the two never stand in each other. Both rooms work out the same two walls, as they build the same wall on a level
## side. A side with a door keeps this room's own wall only: the door is on its floor. Returns whether a wall stands
## at the face's foot (the face is then the slab between the pieces, else the cliff it would be with no wall).
static func stand_in_tiers(view: MapRoomView, surface: Node3D, step: Dictionary, rise: float, top: float, doored: bool) -> bool:
	var pieces: Array[Node3D] = []
	for piece: Node in surface.get_children():
		if piece is Node3D:
			pieces.append(piece as Node3D)
	var lower_here: bool = rise > 0.0
	if doored:
		return lower_here
	var other: String = str(step.get("room", ""))
	var here_built: bool = view._catalogue == null or MapPresentation.built_room(view._catalogue, view._overlay, view.id)
	var there_built: bool = view._catalogue != null and not other.is_empty() and view._catalogue.rooms.has(other) \
		and MapPresentation.built_room(view._catalogue, view._overlay, other)
	var want_lower: bool = here_built if lower_here else there_built
	var want_upper: bool = (there_built if lower_here else here_built) or not want_lower
	# The lower wall's share of its height: all of it under a drop taller than it is.
	var low: float = minf(1.0, absf(rise) / top) if want_lower and want_upper else 1.0
	var foot: float = minf(0.0, rise)
	var head: float = maxf(0.0, rise)
	var copies: Array[Node3D] = []
	if want_lower and want_upper:
		for piece: Node3D in pieces:
			var copy: Node3D = piece.duplicate() as Node3D
			surface.add_child(copy)
			copies.append(copy)
	# This room's own pieces stand on its own floor where a wall is wanted there, else on the other's.
	var own_low: bool = lower_here if (want_lower and want_upper) else want_lower
	for piece: Node3D in (pieces if own_low else copies):
		# The foot stays on the ground the cave boundary seated it on -- lowest_ground(), a pitch either way, which
		# sinks it where the floor falls away -- and the tier only shortens the wall from its top. Scaling the
		# foot's height with the wall's lifted a wall seated on sloping ground clear of the floor under its
		# middle (0.18 over it, FIX.151: A Guard Station, 119969, west, at a face 2.75 down to End of the Hidden
		# Tunnel, where the floor runs 2.25 down the slope).
		piece.position.y += foot
		piece.scale.y *= low
	for piece: Node3D in (copies if own_low else pieces):
		piece.position.y += head
		# Its foot a little under the higher floor's line, its top where it is, as a wall's foot goes under the ground
		# it stands on (TIER_SINK): set on the line, a dark slit showed between it and the face's top.
		RoomGroundFrame.reach_down(piece, TIER_SINK)
		if lower_here:
			piece.set_meta(OVER_FACE, true)
	return want_lower

## Set on the courses that carry a wall up to a risen ceiling (raise_walls()): they stand on the wall, not on the floor.
const RISEN: StringName = &"risen_course"
## Set on the courses of a lintel wall, which stand over an opening the walls leave (raise_walls()).
const LINTEL: StringName = &"lintel_course"
## Whether a room's ceiling is the dark of a vast place (its `envelope`, TODO FEAT.29): out of sight, and drawn as the
## place's one canopy (PlaceEnvelope), not as a sheet at the walls' top. Its walls are not raised to that unseen top, nor
## those of the room across to it: raised, a wall the place keeps (a door, a way out) stood 8.45 high and lit to a
## straight top under the black, where the room's veil had darkened it (the user's second look, 2026-10-16).
static func under_place_dark(catalogue: MapCatalogue, overlay: MapOverlay, id: String, outline: Dictionary) -> bool:
	return bool(outline.get("unseen", false)) and overlay.resolve(catalogue, id).get("envelope") is Dictionary

## How far under a risen wall's top the ceiling's edge hangs (RoomCeiling.TUCK, said again).
const RISE_TUCK: float = 0.12

## The walls of a room go up to meet a ceiling that hangs higher than they stand (TODO FEAT.18, step 2: a room whose
## `ceiling_rise` lifts its ceiling's edge, RoomCeiling.outline_of()): on each walled side, to the higher of this room's
## ceiling there and that of the room across -- both rooms build the side, and the window shows one copy -- every wall
## piece and corner post takes courses of itself on its top (MapRoomView.stack_courses(), the stacking of a wall's foot
## on lower ground), drawn with its kit's plain wall where its own carries a frieze, a window or rubble, and a doorway's
## arch a pair of plain walls over it; a cave's mouth is left to the ceiling. Called once the walls are dressed
## (RoomMaterials.dress()), so a course is its piece's kit and look. Not a side in a face between two rooms.
## `index` (the window's buildings): the walls of a house go up to its highest room's ceiling in every room of it on
## the storey, since one lid lies over them all and stood two units over the walls of the low room beside a high one
## (Bree's Weapon Shop beside its forge).
static func raise_walls(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, index: MapBuildings = null) -> int:
	const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
	if catalogue == null or overlay == null or view.miniature or view.aloft or not catalogue.rooms.has(view.id) \
			or view.wall_groups.size() < 4 or view.boundary_styles.size() < 4:
		return 0
	var layout: MapLayout = catalogue.layout
	var scale: float = RoomFacts.room_scale(layout, view.id)
	var own: Dictionary = RoomCeiling.outline_of(catalogue, overlay, view.id)
	var usual: float = RoomCeiling.standard_edge() * scale
	var relief: PackedFloat32Array = view.ground_facts.relief
	var raised: int = 0
	var house: float = 0.0
	var key: String = index.key_of(view.id) if index != null else ""
	if not key.is_empty():
		for room: Variant in index.building(key).get("rooms", []):
			if str(room) == view.id or layout.storey_of(str(room)) != layout.storey_of(view.id) \
					or not is_equal_approx(RoomFacts.room_scale(layout, str(room)), scale):
				continue
			var roofed: Dictionary = RoomCeiling.outline_of(catalogue, overlay, str(room))
			if not str(roofed["kind"]).is_empty() and float(roofed.get("lift", 0.0)) > 0.0:
				house = maxf(house, float(roofed["edge"]) * scale)
	for side: int in range(4):
		if view.boundary_styles[side] == "none":
			continue
		var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
		# Not a side in a face between two rooms (its wall stands in tiers, stand_in_tiers()), nor on a plinth. A face with
		# nobody across is the edge of a room raised or sunk off its storey (steps_across()): its wall stands on the
		# room's own floor as any other, and left out it stood 2.1 to 2.4 under the risen ceiling of every such room
		# (the readings' ways sank and raised 261 rooms of Moria, 2026-10-09).
		if (bool(step.get("face", false)) and not str(step.get("room", "")).is_empty()) or bool(step.get("plinth", false)) \
				or str(step.get("kind", "")) == "tree":
			continue
		var mine: float = float(own["tops"][side]) * scale if not str(own["kind"]).is_empty() and not under_place_dark(catalogue, overlay, view.id, own) else 0.0
		var theirs: float = 0.0
		var other: String = RoomCeiling.beside_one(catalogue, view.id, side)
		if not other.is_empty() and catalogue.rooms.has(other):
			var across: Dictionary = RoomCeiling.outline_of(catalogue, overlay, other)
			if not str(across["kind"]).is_empty() and not under_place_dark(catalogue, overlay, other, across):
				# A room of another scale across: its ceiling is not this wall's to meet, but this room's own still is
				# (the whole side was left out, and under a sloping ceiling its wall stood 0.84 short: A Low Rocky Cavern
				# 102738 beside the Traversing Passage, once Moria's grouped fixes set them 6.7 apart).
				if is_equal_approx(RoomFacts.room_scale(layout, other), scale):
					theirs = float(across["tops"][(side + 2) % 4]) * scale
		mine = maxf(mine, house)
		var target: float = maxf(mine, theirs)
		# Along a side the floor slopes by (a room on a slope run), the ceiling's edge slopes with it (RoomCeiling.lifted())
		# and each piece of the wall stands on the ground at its own place: each goes up to the ceiling over its higher
		# end, risen or not. On a level side only under a risen ceiling.
		var sloped: bool = relief.size() >= TerrainFacts.LIFT_AT + 9
		if target < usual + 0.2 and not sloped:
			continue
		var normal: Vector3 = view.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var edge_at: Vector3 = normal * Grid.SIZE * 0.5
		var along_side: Vector3 = tangent.abs()
		# How far the ceiling's edge stands off the room's level over the stretch of the side from `a` to `b`, at the most.
		var lift_over: Callable = func(a: float, b: float) -> float:
			var most: float = -INF
			for at: float in [a, (a + b) * 0.5, b]:
				var point: Vector3 = edge_at + along_side * clampf(at, -Grid.SIZE * 0.5, Grid.SIZE * 0.5)
				most = maxf(most, GroundHeight.room_lift_at(relief, Vector2(point.x, point.z)))
			return most
		if sloped and target < usual + 0.2:
			# Not risen: only a side the floor does slope along.
			var lowest: float = INF
			var highest: float = -INF
			for k: int in range(5):
				var point: Vector3 = edge_at + along_side * (k - 2) * Grid.SIZE * 0.25
				var lifted: float = GroundHeight.room_lift_at(relief, Vector2(point.x, point.z))
				lowest = minf(lowest, lifted)
				highest = maxf(highest, lifted)
			if highest - lowest < 0.1:
				continue
		target += RISE_TUCK
		var group: Node3D = view.wall_groups[side]
		var pieces: Array[MeshInstance3D] = []
		# What stands in an opening of the wall: a doorway's arch, an archway, a cave's mouth.
		var arches: Array[MeshInstance3D] = []
		var template: MeshInstance3D = null
		for child: Node in group.get_children():
			var piece := child as MeshInstance3D
			if piece == null or piece.mesh == null or piece.has_meta(RISEN) or piece.has_meta(OVER_FACE) \
					or str(piece.name).begins_with("Course"):
				continue
			var kind: String = piece_kind(piece)
			if DoorArch.of(piece) != null:
				arches.append(piece)
			# The walls and the posts at their ends: not a door's leaf, nor what stands in a doorway.
			elif kind in ["wall", "wall_half", "wall_detail", "corner"]:
				pieces.append(piece)
				if template == null and kind in ["wall", "wall_detail"]:
					template = piece
		var made: Array[MeshInstance3D] = []
		# Where along the side walls stand (in the room's own units), and how high.
		var stood: Array[Vector2] = []
		var wall_top: float = 0.0
		var per: float = 1.0
		for piece: MeshInstance3D in pieces:
			var box: AABB = piece.mesh.get_aabb()
			var tall: float = box.size.y * absf(piece.transform.basis.y.y)
			var stands: AABB = RoomCeiling.box_in(piece, view)
			if tall <= 0.01 or stands.size.y <= 0.01:
				continue
			if piece_kind(piece) != "corner":
				stood.append(Vector2(stands.position.dot(tangent.abs()), stands.end.dot(tangent.abs())))
				wall_top = maxf(wall_top, stands.end.y)
			# The piece's own units in the room's (its holders may be scaled: a long side's piece).
			per = stands.size.y / tall
			var gap: float = (target + float(lift_over.call(stands.position.dot(along_side), stands.end.dot(along_side))) - stands.end.y) / per
			if gap < 0.15:
				continue
			# Rock nobody built (the cave kit's own, no culture's kit) is drawn through: the piece itself goes up to the
			# ceiling, its boulders and pillars once and tall. Stacked, a cave wall stood in two rows of the same bottle
			# shapes with a straight seam between (Goblin-town's Great Hall, FEAT.18 step 3).
			if drawn_through(piece):
				var basis: Basis = piece.transform.basis
				var foot: float = piece.position.y + box.position.y * basis.y.y
				basis.y *= (tall + gap) / tall
				piece.transform.basis = basis
				piece.position.y = foot - box.position.y * basis.y.y
				made.append(piece)
				continue
			var plain: Mesh = course_of(piece)
			var over: float = (plain if plain != null else piece.mesh).get_aabb().size.y * absf(piece.transform.basis.y.y)
			var kind_here: String = piece_kind(piece)
			for course: MeshInstance3D in RoomGroundFrame.stack_courses(piece, gap, maxi(1, ceili(gap / over - 0.33)), true, plain):
				# What it is, which a course's own mesh (a slice, a plain wall) no longer says (piece_kind()).
				WallPieceFacts.set_kind(course, "wall" if kind_here == "wall_detail" else kind_here)
				made.append(course)
		# Over the openings the walls leave -- a doorway's arch, an archway, a way with nothing standing in it -- a pair of
		# plain walls back to back from the arch's top, or from the walls' tops, as wide as the opening: a lintel wall.
		if template != null and not stood.is_empty():
			stood.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
			var half: float = Grid.SIZE * 0.5
			var open: Array[Vector2] = []
			var reached: float = -half
			for span: Vector2 in stood:
				if span.x > reached + 0.3:
					open.append(Vector2(reached, span.x))
				reached = maxf(reached, span.y)
			if reached < half - 0.3:
				open.append(Vector2(reached, half))
			var plain: Mesh = course_of(template)
			var shape: AABB = (plain if plain != null else template.mesh).get_aabb()
			var holds: AABB = RoomCeiling.box_in(template, view)
			var along: float = holds.get_center().dot(tangent.abs())
			# The room's units along the side in the wall group's own.
			var into: Basis = Basis.IDENTITY
			var walk: Node = group
			while walk != null and walk != view:
				if walk is Node3D:
					into = (walk as Node3D).transform.basis * into
				walk = walk.get_parent()
			var wide: float = (into * tangent.abs()).length()
			for span: Vector2 in open:
				var level: float = wall_top
				var arched: float = -1.0
				for arch: MeshInstance3D in arches:
					var box: AABB = RoomCeiling.box_in(arch, view)
					if minf(box.end.dot(tangent.abs()), span.y) - maxf(box.position.dot(tangent.abs()), span.x) > 0.1:
						arched = maxf(arched, box.end.y)
				if arched > 0.0:
					level = arched
				var gap: float = (target + float(lift_over.call(span.x, span.y)) - level) / per
				if gap < 0.15:
					continue
				for turn: float in [0.0, PI]:
					var base: MeshInstance3D = template.duplicate() as MeshInstance3D
					group.add_child(base)
					base.position = template.position + into.inverse() * (tangent.abs() * ((span.x + span.y) * 0.5 - along))
					base.rotation = Vector3(0.0, template.rotation.y + turn, 0.0)
					var stands: float = absf(template.transform.basis.y.y)
					base.scale = Vector3((span.y - span.x) / maxf(shape.size.x * wide, 0.01), stands, CaveKit.FACE_DEPTH)
					var over: float = shape.size.y * stands
					for course: MeshInstance3D in RoomGroundFrame.stack_courses(base, gap, maxi(1, ceili(gap / over - 0.33)), true, plain,
							template.position.y + (level - holds.position.y) / per + template.mesh.get_aabb().position.y * stands):
						WallPieceFacts.set_kind(course, "wall")
						course.set_meta(LINTEL, true)
						made.append(course)
					group.remove_child(base)
					base.free()
		for course: MeshInstance3D in made:
			course.set_meta(RISEN, true)
			# The room across's ceiling, not this one's: this room's lid does not go by it (MapRoof.tallest_in()).
			if mine + 0.2 < maxf(mine, theirs):
				course.set_meta(OVER_FACE, true)
		raised += made.size()
	return raised

## The share of a kit's plain wall, from its foot, that is plain enough to repeat up a risen wall (course_of()): between
## its plinth or its band and its cornice. Stacked whole, the mannish wall's band of dressed stone at mid-height and
## under its top came again in every course and a high stable read as three storeys (Bree's Towering Stable); the
## dwarven wall's plinth and cornice came again as seams. A kit with a file of its own for the upper courses
## (WallKitRule piece COURSE_PIECE, should the models' kits get one) uses that instead.
const PLAIN_SPAN: Dictionary = {"mannish": Vector2(0.58, 0.88), "dwarven": Vector2(0.12, 0.84)}
const COURSE_PIECE: String = "wall_course"

## Whether a wall's piece is drawn through to a risen ceiling, stretched, and not stacked (raise_walls()): natural rock
## of the cave kit that no culture's kit and no reading's look dresses.
static func drawn_through(piece: MeshInstance3D) -> bool:
	if not piece_kind(piece) in ["wall", "wall_half", "wall_detail"] or not WallPieceFacts.look_of(piece) in ["", "kit", "tint"]:
		return false
	return CaveKit.family_of(piece.mesh) == "natural" and CaveKit.kit_of(piece.mesh).is_empty()

## The mesh a course over a wall's piece is drawn with (raise_walls()): the kit's own piece for upper courses where it
## has one (COURSE_PIECE); else the plain wall of the piece's kit or look (plain_of()), or the piece's own mesh, cut to
## its plain part where its kit says which that is (PLAIN_SPAN, plain_slice()). Null where the piece's own mesh serves
## whole.
static func course_of(piece: MeshInstance3D) -> Mesh:
	var plain: Mesh = plain_of(piece)
	var kind: String = piece_kind(piece)
	if not kind in ["wall", "wall_half", "wall_detail"] or not WallPieceFacts.look_of(piece) in ["", "kit", "tint"]:
		return plain
	var source: Mesh = plain if plain != null else piece.mesh
	var kit: String = CaveKit.kit_of(source)
	if kit.is_empty():
		return plain
	if kind != "wall_half" and WallKitRule.has_piece(kit, COURSE_PIECE):
		var upper: Mesh = CaveKit.mesh(COURSE_PIECE, CaveKit.family_of(source), kit)
		if upper != null and CaveKit.kit_of(upper) == kit:
			return upper
	if not PLAIN_SPAN.has(kit):
		return plain
	var span: Vector2 = PLAIN_SPAN[kit]
	return MaterialLibrary.shapes().built("wall_course|%d|%s" % [source.get_instance_id(), span],
		func() -> Mesh: return plain_slice(source, span))

## A mesh's part between two shares of its height (`span`, from its foot), its foot set on the mesh's own foot: every
## triangle cut at the two levels, its normals and texture coordinates carried to the cuts, each surface with its
## material. The whole mesh where nothing of it lies between.
static func plain_slice(mesh: Mesh, span: Vector2) -> Mesh:
	var box: AABB = mesh.get_aabb()
	var low: float = box.position.y + box.size.y * span.x
	var high: float = box.position.y + box.size.y * span.y
	var made := ArrayMesh.new()
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var kept: int = 0
		for t: int in range(0, order.size() - 2, 3):
			# The triangle as a polygon of [point, normal, uv, colour], cut at the lower level and at the upper.
			var polygon: Array = []
			for k: int in range(3):
				var i: int = order[t + k]
				polygon.append([points[i], normals[i] if not normals.is_empty() else Vector3.UP, uvs[i] if not uvs.is_empty() else Vector2.ZERO,
					colours[i] if not colours.is_empty() else Color.WHITE])
			for cut: Array in [[low, 1.0], [high, -1.0]]:
				var next: Array = []
				for k: int in range(polygon.size()):
					var a: Array = polygon[k]
					var b: Array = polygon[(k + 1) % polygon.size()]
					var a_in: bool = ((a[0] as Vector3).y - float(cut[0])) * float(cut[1]) >= 0.0
					var b_in: bool = ((b[0] as Vector3).y - float(cut[0])) * float(cut[1]) >= 0.0
					if a_in:
						next.append(a)
					if a_in != b_in:
						var share: float = (float(cut[0]) - (a[0] as Vector3).y) / ((b[0] as Vector3).y - (a[0] as Vector3).y)
						next.append([(a[0] as Vector3).lerp(b[0], share), ((a[1] as Vector3).lerp(b[1], share)).normalized(),
							(a[2] as Vector2).lerp(b[2], share), (a[3] as Color).lerp(b[3], share)])
				polygon = next
				if polygon.size() < 3:
					break
			for k: int in range(1, polygon.size() - 1):
				for corner: Array in [polygon[0], polygon[k], polygon[k + 1]]:
					tool.set_normal(corner[1])
					if not uvs.is_empty():
						tool.set_uv(corner[2])
					if not colours.is_empty():
						tool.set_color(corner[3])
					tool.add_vertex((corner[0] as Vector3) - Vector3(0.0, low - box.position.y, 0.0))
				kept += 1
		if kept == 0:
			continue
		if not uvs.is_empty():
			tool.generate_tangents()
		tool.commit(made)
		made.surface_set_material(made.get_surface_count() - 1, mesh.surface_get_material(surface))
	return made if made.get_surface_count() > 0 else mesh

## Which piece of the kit a wall's piece is: as it was dressed (RoomMaterials.dress_piece()), else as its mesh says.
static func piece_kind(piece: MeshInstance3D) -> String:
	var kind: String = WallPieceFacts.kind_of(piece)
	return kind if not kind.is_empty() else CaveKit.piece_of(piece.mesh)

## The mesh a course over a wall's piece is drawn with (raise_walls()): its kit's or its look's plain wall where the
## piece is a wall with something on it (a frieze, a half-column, a window: "wall_detail" and a kit's variants), null
## where its own stands: natural rock, whose pieces are all rough, a corner's post, a piece of no kit.
static func plain_of(piece: MeshInstance3D) -> Mesh:
	var kind: String = piece_kind(piece)
	if not kind in ["wall", "wall_half", "wall_detail"]:
		return null
	var want: String = "wall_half" if kind == "wall_half" else WallKitRule.PLAIN
	var look: String = WallPieceFacts.look_of(piece)
	if not look in ["", "kit", "tint"]:
		# The look's plain upper course where it has one (a timber wall without its rails), else its plain wall.
		var upper: Mesh = WallPieces.course(want, look)
		if upper != null:
			return upper
		var dressed: Mesh = WallPieces.mesh(want, look)
		return dressed if dressed != null and dressed != piece.mesh else null
	var family: String = CaveKit.family_of(piece.mesh)
	var kit: String = CaveKit.kit_of(piece.mesh)
	if family == "natural" and kit.is_empty():
		return null
	# The kit's plain upper course where it has one (no footing, no cornice), whatever the piece under it is.
	var upper: Mesh = CaveKit.course(kit, want)
	if upper != null:
		return upper
	var plain: Mesh = CaveKit.mesh(want, family, kit)
	if plain == null or plain == piece.mesh or CaveKit.kit_of(plain) != kit:
		return null
	return plain

## How far off the room's floor a door in a natural side -- a bank of boulders, a hedge: no wall, no arch -- stands
## (build_side()), `at` its place on the side and `lift` its shell's: on the lowest ground drawn under the whole footprint of its
## leaf (RoomDoors.BOULDER_WIDTH along the side, BOULDER_DEPTH across it, corners and all), this room's and past the side's line
## the room's across or the land (RoomGroundFrame.foot_ground(): the land as drawn, GroundHeight.at(), the function ring 0 of the
## land is laid on and LandHeight.drawn_at() reads; R.3 P3's lower-ground rule), as the stones of its bank do. Its frame, its
## leaf and its label hang from that (RoomDoors.build_doorway() lays them out from `at`; a boulder stands no higher). It hung at
## the floor's own height, as a door in a wall on a level floor does: the boulder closing the way north of the Redhorn Pass
## (15257, "looserocks") stood 1.5 over the ground there, which falls 1.5 from the room's middle to that side -- "boulders
## floating in the air" (the user, 2026-10-05, MAPEDIT.10). Read 1.3 along and 0.65 across, less than the leaf's 3.0 by 2.2, with
## the boulder then stood on the ground under its middle again, it hung 0.35 over the low corner where the ground falls steeply
## past the line (FIX.255). 0 on a level floor. Both rooms of the
## side read the same ground under the same place, so their two copies stand alike.
static func door_seat(view: MapRoomView, side: int, at: Vector3, lift: float) -> float:
	if not RoomGroundFrame.shaped_ground(view):
		return 0.0
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var middle := Vector3(at.x, 0.0, at.z)
	var lowest: float = INF
	var reach := Vector2(RoomDoors.BOULDER_WIDTH, RoomDoors.BOULDER_DEPTH) * 0.5
	for along: float in [-1.0, 0.0, 1.0]:
		for across: float in [-1.0, 0.0, 1.0]:
			lowest = minf(lowest, RoomGroundFrame.foot_ground(view, middle + tangent * along * reach.x + normal * across * reach.y))
	var ground: float = lowest - lift
	return ground if absf(ground) > 0.02 else 0.0

## Whether a side's door is a free door (build_side()): on open ground, leading elsewhere than into the room across,
## with no building beside it, built as a doorway in a short piece of wall or bank at a slot along the side.
##
## Never in a town's or a building's room (CITY or INDOORS): there a side with a door is a wall, the side's own kind,
## from corner to corner with the door's gap in it (TODO FIX.65, the user, 2026-10-04). The short piece left the town's
## edge open either side of the door: Fornost's Gate in the Palisade (3902) west, the doors of Westhill Way's houses in
## Bree. A free door in the open country keeps its short bank (FIX.21): nothing natural runs as a straight line.
static func lone_door(view: MapRoomView, side: int, opening: bool, door: bool, kind: String, face: bool) -> bool:
	if view.terrain in ["CITY", "INDOORS"]:
		return false
	return door and opening and view.sky == RoomSky.OPEN and not view.indoor and kind in ["stone", "hedge", "rock"] \
		and (side >= view.cave_sides.size() or view.cave_sides[side].is_empty()) and not face \
		and not (side < view.building_sides.size() and view.building_sides[side]) \
		and side < view.doors_away.size() and view.doors_away[side]

## What the door of a legend's home on `side` of the room is (LayoutPlacement.door_only(): its `door_look`, "garden" or
## "house"), or "" where the side is no such door.
static func home_door(view: MapRoomView, side: int) -> String:
	var catalogue: MapCatalogue = view._catalogue
	if catalogue == null or catalogue.layout == null:
		return ""
	var home: StringName = catalogue.layout.door_only(view.id, side)
	return "" if home.is_empty() else str(catalogue.layout.space(home).get("door_look", "house"))

## Whether a wall stands along a side as build_side() builds it: a cave's rock or a wall kit's pieces, dressed stone or
## the plain stone wall, corner to corner and room high. Not a band (boulders, a hedge, a fence, a ruined wall in open
## country: low, and wandering off the side's line), nor a free door's short piece of wall or bank, nor an open side.
## What is mounted on a wall asks it (MapProps.build(), TODO MAPEDIT.18: the carved reliefs and the torch of the
## Marble Staircase, 86, hung in the air over a band of boulders 1.4 to 1.8 off the ground). Up a tree the side is the
## tree's own (the bake's canopy), as it was. A side the bake draws (SideDraw) is walled where the bake's record on the edge is a wall (a kit's, a
## plank door's: RoomBuild.walled_by_bake()), never where it laid a course (FEAT.67 S3.4 D1: the map's facts and the bake's pieces agree).
static func walled(view: MapRoomView, side: int, opening: bool, door: bool) -> bool:
	if side < 0 or side >= view.boundary_styles.size() or view.aloft:
		return true
	if bool(RoomBuild.side(view, side).get("drawn", false)):
		return bool(RoomBuild.side(view, side)["walled"])
	var kind: String = view.boundary_styles[side]
	if kind == "none":
		return false
	var family: String = view.cave_sides[side] if side < view.cave_sides.size() else ""
	if not family.is_empty() and CaveRule.available(family):
		return true
	if kind != "stone":
		return false
	var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
	var face: bool = bool(step.get("face", false)) and not bool(step.get("plinth", false))
	if lone_door(view, side, opening, door, kind, face):
		return false
	var style: String = str(RoomBands.side_style(view, side, kind).get("kind", ""))
	# A parapet, a low garden wall or an earth wall's crest (LowWallRun) is waist high.
	if LowWallRun.applies(style) and not opening and not door and not face:
		return false
	return not (style == "ruin_wall" and not door and not face and RoomBands.open_country(view, side))

## What a door on open ground whose name says nothing of what it is made of stands in (build_side()), by the
## land it is on, as MapPresentation.stated_kind() builds a stated closure on that land: a bank of boulders in hill and mountain
## country, a thicket in fields, brush and woods; "" for a street or a building's ground, which keep a wall.
static func open_door_kind(land: String) -> String:
	if land in Vocab.terrain("closed_to_open_door"):
		return ""
	return "rock" if land in ["HILLS", "MOUNTAINS", "TUNNEL", "CAVERN"] else "hedge"

## How far a free door's piece of wall reaches from its slot either way, in room units.
const DOOR_PIECE: float = 3.4
