extends RefCounted

# What is overhead, seen from inside a room.
#
# The map's camera looks down into open-topped rooms, and there a ceiling would be all it
# saw, so none is ever shown to it. From the character's own eyes the top of a room is the
# other half of what the room is, and it was a flat plane in one colour: a cellar and a
# goblin warren had the same lid, a painted board at the height of the walls. What is over a
# room depends on what the room is.
#
# Five kinds:
#
# - Rock, over a cave: uneven, faceted, humped towards the middle, with rock hanging from it,
#   in the rock colour its walls are drawn in -- and higher in a cavern.
# - Hewn stone, over a hall cut into the rock by someone who meant it -- Moria, a dwarves'
#   delving: a barrel vault of dressed blocks with ribs across it, high in a great hall.
# - Cut rock (CUT), over a hand-cut passage -- a mine, a tunnel, a barrow: the place's own rock in a low
#   even arch, no ribs, nothing hanging.
# - Vaulted stone, over a building of stone: the same vault, lower.
# - Timber, over any other house: boards laid on beams.
#
# What decides it is what the room is made of and what it says about itself: the sky (under
# rock or under a roof), the family of stone its walls are cut from, and what the readings' tool
# made of its words (`materials.roof`, ARCH.26), since "smoke-blackened beams run along the low
# ceiling" and "a vaulted ceiling arches over the hall" are the map saying which.
#
# A ceiling is one room's share of a roof that runs on over its open sides, so it is shaped by
# what is round it as well. Every ceiling meets its sides at the same height, whatever walls
# the room itself happens to have, so two rooms joined by an opening meet along the edge they
# share. Rock comes down into the walls but not over an opening onto a room with a ceiling of
# its own. A vault runs along the way the room is open, so a passage of vaulted rooms is one
# vault, and its end is closed only where the room beyond is roofed some other way. Where
# nothing with a ceiling lies beyond an opening -- the open sky, or no room at all -- the roof
# comes down to the opening and is faced there, instead of hanging on into the air.
#
# A way up is a shaft: the opening in the ceiling over the stairs is lined in the same stone
# and capped, so looking up the stairs shows where they go and not the void where the rooms
# above are not drawn. An opening near a side is carried out to that side, so a way up at the
# edge of a room is a passage rising out of it rather than a hole with a sliver of ceiling
# beside it.
#
# One mesh a room, generated the first time it is wanted and kept: rooms asking for the same
# kind, height, variant and sides share it, so a tunnel of forty rooms is a handful of meshes.
# Each is turned a quarter at a time by its room, so the variants do not line up along a
# corridor; a vault is turned to run along its room.

const ROCK: String = "rock"
const HEWN: String = "hewn"
## Rock cut by hand: a mine, a tunnel, a barrow's passage (a room's `masonry: hewn`). The place's own rock in a low
## even arch with the pick's marks in it: no ribs, no coffers, nothing hanging, no droop at the walls. HEWN above is
## the older name of the ribbed vault of a hall of worked stone.
const CUT: String = "cut"
const VAULT: String = "vault"
const TIMBER: String = "timber"

## What lies along each side of a room, for its ceiling: a wall it rests on, an opening onto
## a room with a ceiling of its own that it runs on into, or an opening onto nothing that has
## one -- the open sky, or no room -- where it comes down and is faced.
const WALL: String = "wall"
const OPEN: String = "open"
const MOUTH: String = "mouth"

## How many shapes each kind comes in. Rock is where the shapes show -- where the rock hangs,
## how it humps -- and dressed stone and boards differ only in the shading of a block or a
## board, so those come in fewer and more rooms share each.
const VARIANTS: int = 5
const BUILT_VARIANTS: int = 2

# What a roofed room's ceiling is built of is the tool's (ARCH.26): tools/readings_materials.py writes `materials.roof`
# (timber or stone) and `how.roof` for every room something speaks for -- its own words about its roof, its reading's,
# its words about the building or walls of wood, its building's rooms, its area's lean -- with the word lists this file
# read at run time until then (data/vocab/roof_words.json now). ceiling_kind() reads it (roof_of()) and no word.
## The bases of `how.roof` that speak of the roof itself (its own words, its reading's quote): they win over a stone
## masonry, as the roof words did; the others (the building, the walls, the area) speak only where nothing else does.
const ROOF_SAID: Array[String] = ["desc", "stated"]
# Words for a room bigger than the cell it is drawn in, whose top should stand higher.
# (the list: data/vocab/room_words.json, "room_ceiling.LARGE_WORDS")

## How far under the tops of the walls a ceiling's edge sits, so that from inside there is
## no slit of sky between the two.
const TUCK: float = 0.12
## How far a rock ceiling comes down again at its edges, into the walls. The walls' rock is
## uneven along its top, and a ceiling that only met the highest points of it left the low
## ones open.
const DROOP: float = 0.45
## How far rock comes down over an opening with nothing roofed beyond it, the way a cave's
## mouth is lower than the cave.
const MOUTH_DROOP: float = 0.8
## How far into the room the rock takes to come down at a side, as a share of half the room.
const DROOP_REACH: float = 0.3
## How far under the floor of a room one storey up any ceiling must stay.
const STOREY_GAP: float = 0.12
## How far a ceiling rises over the middle of the room, by kind, before a large room adds to
## it and a room overhead takes it away.
const RISE: Dictionary = {ROCK: 1.1, CUT: 0.45, HEWN: 1.3, VAULT: 1.0, TIMBER: 0.0}
## A cavern, or a hall that calls itself great.
const LARGE_RISE: Dictionary = {ROCK: 2.9, CUT: 1.0, HEWN: 3.0, VAULT: 1.6, TIMBER: 0.0}
## The deepest a ceiling is carried down to meet a low wall; past this it is not a ceiling.
const MAX_SKIRT: float = 1.3
## The lowest a hanging rock may reach, above the floor: well over the head of anyone
## standing, whose eyes are at FirstPersonView.EYE.
const LOWEST_TIP: float = 2.75
## How far the face over an opening with nothing roofed beyond it stands above the highest
## point of the ceiling behind it.
const FACE_OVER: float = 0.35
## The margin the opening for a way up keeps round the stairs' own floor.
const HOLE_MARGIN: float = 0.3
## An opening for a way up that comes this close to a side of the room is carried out to it.
const SIDE_SNAP: float = 2.0
## How far a shaft over a way up rises above the ceiling it opens in, to its cap.
const SHAFT_RISE: float = 1.3

## Timber, muted: boards a little lighter than the beams they rest on, and the dark between.
const BOARD := Color(0.37, 0.30, 0.23)
const BEAM := Color(0.25, 0.19, 0.14)
const GAP := Color(0.10, 0.08, 0.06)
## Without the cave kit's colour map, rock and dressed stone in plain colours.
const PLAIN_ROCK := Color(0.30, 0.30, 0.31)
const PLAIN_STONE := Color(0.44, 0.43, 0.40)

## The sides in the order MapRoomView keeps them, as directions in a room's (or a mesh's) own
## frame: west, north, east, south.
const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

static var _meshes: Dictionary[String, ArrayMesh] = {}
static var _swatches: Dictionary[String, Vector2] = {}
## Outlines worked out from the map during one frame, which is when a window asks for its
## rooms' ceilings; kept no longer, so an edit to the map is seen on the next build.
static var _outlines: Dictionary[String, Dictionary] = {}
static var _outline_frame: int = -1
static var _outline_source: String = ""
## The ceiling a room gets, built or taken from those already built. `catalogue` and
## `overlay` are the map the room was built from; without them only the sky and the stone
## of the walls decide, the room's words are not read, and every opening is taken to run on
## under the same roof.
##
## A room drawn smaller than a cell of its frame -- a miniature's room, or one a hand scaled
## (MapLayout.scale_of()) -- has its walls at its scale, and its ceiling is the same ceiling at
## that scale: the mesh is worked out for a room of one cell and drawn at the room's scale in
## height, the room's own stretch over its rectangle (MapLayout.size_basis()) giving it the
## rectangle's width and depth. "The walls reach the ceiling, the ceiling is at the room's height
## and no larger than the room" (docs/current/testing-and-tools.md, "Visual checks", I5).
static func build(view: MapRoomView, catalogue: MapCatalogue = null, overlay: MapOverlay = null) -> MeshInstance3D:
	var plan: Dictionary = plan_for(view, catalogue, overlay)
	var scale: float = float(plan["scale"])
	var node := MeshInstance3D.new()
	node.name = "Ceiling"
	node.mesh = lifted(mesh_for(plan), view.ground_facts.relief, int(plan["turn"]), scale)
	node.material_override = material_for(view, plan)
	# A ceiling the words paint or inlay (TODO FEAT.17, data/props/murals.json): its picture over it from below.
	var art: Material = ceiling_art(view, catalogue, plan)
	if art != null and bool(plan.get("painted", false)) and node.mesh != null and node.mesh.get_surface_count() > 1:
		# The picture on the vault's panels, the stone of its ribs, ends and skirts as any vault's.
		node.set_surface_override_material(0, art)
		node.set_surface_override_material(1, node.material_override)
		node.material_override = null
	elif art != null:
		node.material_override = art
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.rotation.y = float(plan["turn"]) * PI / 2.0
	node.scale = Vector3(1.0, scale, 1.0)
	node.set_meta("ceiling_kind", plan["kind"])
	node.set_meta("ceiling_plan", plan)
	# A room of a vast place whose ceiling is out of sight (its `envelope`, TODO FEAT.29): the place's one dark stands over
	# it (PlaceEnvelope's canopy), so neither its own flat sheet and ribs nor its veil, whose straight edges between the
	# rooms and at the open sides showed as bands overhead.
	if bool(plan.get("unseen", false)) and overlay != null and catalogue != null \
			and overlay.resolve(catalogue, view.id).get("envelope") is Dictionary:
		node.mesh = null
		node.set_meta("envelope_dark", true)
		return node
	var veil: ArrayMesh = dark_veil(plan)
	if veil != null:
		var hung := MeshInstance3D.new()
		hung.name = VEIL
		hung.mesh = lifted(veil, view.ground_facts.relief, int(plan["turn"]), scale)
		hung.material_override = MaterialLibrary.standard(UNSEEN_DARK, 1.0,
			MaterialLibrary.UNSHADED | MaterialLibrary.CULL_OFF | MaterialLibrary.ALPHA | MaterialLibrary.VERTEX_COLOURS)
		hung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Drawn after every other see-through thing in view (a prop or a wall faded for the camera is see-through too,
		# and drawn after the layers it stood lit against the dark).
		hung.sorting_offset = VEIL_AFTER
		node.add_child(hung)
	return node

## How high the ceiling stands over a point of the room's floor, in the room's own frame, off the room's level: what
## build() draws there (the rock's dome, a vault's course, the beams' underside), read off the plan and not off a mesh,
## so that what stands to the ceiling can be built before the ceiling is (a column: MapProps, TerrainDressing; TODO
## FIX.119, "pillars keep their height" under a risen hall).
static func height_over(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, point: Vector3) -> float:
	var plan: Dictionary = plan_for(view, catalogue, overlay)
	# The mesh's own frame, which the room turns by `turn` quarters (build()).
	var own: Vector3 = Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0) * point
	var height: float = float(plan["edge"])
	if not bool(plan.get("unseen", false)):
		match str(plan["kind"]):
			ROCK:
				height = rock_height(plan, own.x, own.z)
			HEWN, VAULT:
				height = course_height(plan, own.z)
	return height * float(plan["scale"])

## What goes over this room: its kind, the height of its edge, how far it rises in the middle,
## which variant, which quarter turn, which family of stone, what lies along each side, and
## the shaft a way up opens in it.
##
## `sides`, `through` and `hole` are in the mesh's own frame, which the room turns by `turn`
## quarters; `room_sides` and `room_hole` are the same in the room's frame. `skirts` stay in
## the room's frame and are turned back when they are built.
static func plan_for(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var mapped: bool = catalogue != null and overlay != null and catalogue.rooms.has(view.id)
	var scale: float = scale_of_view(view, catalogue)
	var outline: Dictionary = outline_of(catalogue, overlay, view.id, view.boundary_styles) if mapped \
		else outline_of_view(view)
	var kind: String = outline["kind"]
	var edge: float = outline["edge"]
	var rise: float = outline["rise"]
	var room_sides: Array = outline["sides"]
	var seed: int = absi(view.id.hash())
	var vaulted: bool = kind == HEWN or kind == VAULT
	# Per side, whether a vault runs on through an open end into the same vault next door, so
	# that neither closes it there.
	# So do the beams of a timber ceiling, run on across an opening into the timber ceiling next door.
	var room_through: Array[bool] = [false, false, false, false]
	var beams: int = int(outline.get("beams", -1))
	var hall_id: String = str(outline.get("hall_id", ""))
	# Per side, the edge of the ceiling next door where it hangs lower than this one meets the side (-1 else): this one
	# is carried down to it (the skirts).
	var lower: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	if mapped:
		for side: int in range(4):
			if room_sides[side] != OPEN:
				continue
			var beyond: String = str(outline["across"][side])
			if beyond.is_empty():
				continue
			var theirs: Dictionary = outline_of(catalogue, overlay, beyond)
			# One hall's rooms are one ceiling whichever way the side lies: nothing closes it there, nothing springs from it.
			if not hall_id.is_empty() and str(theirs.get("hall_id", "")) == hall_id and str(theirs["kind"]) != TIMBER \
					and (str(theirs["kind"]) in [ROCK, CUT]) == (kind in [ROCK, CUT]):
				room_through[side] = true
			elif float(theirs["tops"][(side + 2) % 4]) * RoomFacts.room_scale(catalogue.layout, beyond) < float(outline["tops"][side]) * scale - 0.06:
				lower[side] = float(theirs["tops"][(side + 2) % 4]) * RoomFacts.room_scale(catalogue.layout, beyond) / scale
	if (vaulted or beams >= 0) and mapped:
		for side: int in range(4):
			if room_through[side] or room_sides[side] != OPEN or side % 2 != (int(outline["axis"]) if vaulted else beams):
				continue
			var beyond: String = str(outline["across"][side])
			if beyond.is_empty():
				continue
			# From the room next door as it was built, when it has been: that is what its own
			# ceiling was worked out from, and reading it back is cheaper than the map.
			var built: MapRoomView = view.drawn_view_of.call(beyond) if view.drawn_view_of.is_valid() else null
			var theirs: Dictionary = outline_of(catalogue, overlay, beyond,
				built.boundary_styles if built != null else [])
			if vaulted:
				room_through[side] = str(theirs["kind"]) in [HEWN, VAULT] and int(theirs["axis"]) == int(outline["axis"]) \
					and is_equal_approx(float(theirs["rise"]), rise) and is_equal_approx(float(theirs["edge"]), edge) \
					and str(theirs.get("hall_id", "")) == hall_id
			else:
				# The beams stand at the same places in both only where the two rooms are drawn alike along
				# the side they share: of one size and one scale, side by side end to end.
				room_through[side] = str(theirs["kind"]) == TIMBER and int(theirs.get("beams", -1)) == beams \
					and is_equal_approx(float(theirs["edge"]), edge) and is_equal_approx(scale_of_view(view, catalogue),
						RoomFacts.room_scale(catalogue.layout, beyond)) \
					and catalogue.layout.rect_of(view.id).size.is_equal_approx(catalogue.layout.rect_of(beyond).size) \
					and aligned(catalogue.layout.rect_of(view.id), catalogue.layout.rect_of(beyond), side)
	# A cave's rock is the natural family and anything cut or built is the worked one,
	# whatever else the walls around it are, so the ceiling matches its kind.
	var family: String = "natural" if kind == ROCK or kind == CUT else "worked"
	var room_hole := Rect2()
	# A way up on a side, to a raised room beside this one (MapElevation), opens the ceiling only where
	# it climbs past it: a ramp half a storey up a cave stays under the rock.
	if "up" in view.vertical_exits and view.anchors.has("exit:up") \
			and RoomWays.reach_of(view.anchors["exit:up"], "up") > edge - 0.4:
		room_hole = opening_for(RoomLayout.stairwell_rect("up", view.anchors["exit:up"]))
	# Per side, how far down the ceiling has to be carried to meet a wall lower than its edge,
	# or -1 where it meets the wall already or there is no wall to meet. See add_skirts().
	var skirts: Array[float] = []
	var relief: PackedFloat32Array = view.ground_facts.relief
	for side: int in range(4):
		var top: float = RoomSides.side_top(view, side, false)
		# Measured from the floor where the side stands: a raised room's ceiling follows its floor
		# (lifted()), and so does the wall of a side lifted to meet the floor beside it.
		if top > 0.0:
			top -= GroundHeight.room_lift_at(relief, Vector2(NORMALS[side].x, NORMALS[side].z) * Grid.SIZE * 0.5)
			# In the terms of a room of one cell, which the mesh is worked out in (build()).
			top /= scale
		var meets: float = float(outline["tops"][side])
		if lower[side] >= 0.0:
			skirts.append(snappedf(lower[side] - 0.05, 0.05))
		else:
			# A risen ceiling comes down to whatever its wall is, however far (a side whose wall could not be carried up).
			var most: float = INF if float(outline.get("lift", 0.0)) > 0.0 else MAX_SKIRT
			skirts.append(snappedf(maxf(top - 0.05, meets - most), 0.05) if top > 0.0 and top < meets - 0.1 else -1.0)
	var dark_aprons: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	if bool(outline.get("unseen", false)):
		for side: int in range(4):
			if room_sides[side] == OPEN and lower[side] >= 0.0:
				dark_aprons[side] = snappedf(lower[side] - 0.3, 0.05)
	# The quarter turn: a vault's is set by the way it runs, anything else's is free. Of the
	# turns allowed, the ones that bring the room's sides round to the same arrangement as
	# every other room laid out like it are kept, so rooms open the same way share one mesh
	# whichever way they face; the room's own number picks among what is left.
	var turns: Array[int] = [0, 1, 2, 3]
	if vaulted:
		turns.assign([int(outline["axis"]), int(outline["axis"]) + 2])
	elif beams >= 0:
		# The beams run along the mesh's own z, which a turn of one or three brings round to x.
		turns.assign([beams + 1, posmod(beams + 3, 4)])
	var best: String = ""
	var even: Array[int] = []
	for candidate: int in turns:
		var arranged: String = ""
		for m: int in range(4):
			arranged += "%s%d," % [room_sides[posmod(m - candidate, 4)], int(room_through[posmod(m - candidate, 4)])]
		if even.is_empty() or arranged < best:
			best = arranged
			even.clear()
		if arranged == best:
			even.append(candidate)
	var turn: int = even[(seed / VARIANTS) % even.size()]
	var sides: Array[String] = []
	var through: Array[bool] = []
	for m: int in range(4):
		sides.append(str(room_sides[posmod(m - turn, 4)]))
		through.append(room_through[posmod(m - turn, 4)])
	return {"skirts": skirts, "scale": scale,
		"kind": kind, "edge": snappedf(edge, 0.01), "rise": snappedf(rise, 0.05),
		"variant": seed % (VARIANTS if kind == ROCK or kind == CUT else BUILT_VARIANTS), "turn": turn,
		"family": family, "hole": turn_rect(room_hole, -turn), "room_hole": room_hole,
		"large": outline["large"], "cap": outline["cap"],
		"sides": sides, "through": through, "room_sides": room_sides.duplicate(),
		"axis": outline["axis"], "lift": outline.get("lift", 0.0), "tops": outline["tops"],
		"unseen": outline.get("unseen", false),
		# Per side of the room, how high the dark's apron hangs in under the lit ceiling of the room across an open side
		# (dark_veil()), in the room's own heights; -1 for none.
		"dark_aprons": dark_aprons,
		"hall": turn_rect(outline["hall"], -turn), "hall_id": hall_id,
		# A vault that carries a picture: smooth, the picture on its panels alone (ceiling_art()).
		"painted": vaulted and mapped and not ceiling_picture(view, catalogue, bool(outline.get("unseen", false))).is_empty(),
	}

## Whether `other`, beside `rect` across `side`, shares the whole of that side with it (MapLayout.overlap_along()).
static func aligned(rect: Rect2, other: Rect2, side: int) -> bool:
	var along: Vector2 = RectIndex.overlap_along(rect, other, side)
	return along.y - along.x >= (rect.size.y if side % 2 == 0 else rect.size.x) - 0.01

## A ceiling carried up or down with the floor under it, where the room is raised or stands beside a
## raised room (MapElevation): every point is moved as far as the floor under it rises off the room's
## own floor, so that it stands as high over the floor as anywhere else and meets the ceiling of the
## room beside it where the two floors meet. `turn` is the quarter turns the room gives the mesh. The
## mesh itself where the floor is level; a copy of it for this room otherwise.
##
## `scale` is the height the ceiling is drawn at (build()), which the lift is not: a floor rises
## as far whatever the scale of the room on it.
static func lifted(mesh: ArrayMesh, relief: PackedFloat32Array, turn: int, scale: float = 1.0) -> ArrayMesh:
	if relief.size() < TerrainFacts.LIFT_AT + 9 or mesh == null:
		return mesh
	# Only where the floor does rise somewhere: a room beside a raised one may have a relief of noughts.
	var rises: bool = false
	for k: int in range(9):
		rises = rises or absf(relief[TerrainFacts.LIFT_AT + k]) > 0.005
	if not rises:
		return mesh
	var basis := Basis(Vector3.UP, float(turn) * PI / 2.0)
	var result := ArrayMesh.new()
	for surface: int in range(mesh.get_surface_count()):
		# Cut fine enough to follow the floor (finer()): a vault is laid in courses a room long, and lifted at their
		# ends alone it ran straight between them where the floor under it bends -- 0.6 to 0.85 off the rock ceiling
		# of the room beside it along the side they share (Hwain's Way, 37877 and 37878; 2026-10-09).
		var arrays: Array = finer(GpuReadback.arrays(mesh, surface), LIFT_SPAN)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(points.size()):
			var at: Vector3 = basis * points[i]
			points[i].y += GroundHeight.room_lift_at(relief, Vector2(at.x, at.z)) / scale
		arrays[Mesh.ARRAY_VERTEX] = points
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result

## The longest a ceiling's triangle may be on the floor's plan where the ceiling is lifted with a sloping floor (lifted()).
const LIFT_SPAN: float = 4.0

## A surface's arrays (triangles) with every edge longer than `span` on the plan (x, z) halved, again and again until
## none is: an edge is halved by its own length alone, so the two triangles that share it agree and no crack opens.
## Points, normals, tangents, colours and the first texture coordinates are carried to the new points; indices are
## written out.
static func finer(arrays: Array, span: float) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
	# Four numbers a point (SurfaceTool writes them where a surface has texture coordinates).
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array else PackedFloat32Array()
	# Anything else a surface might carry (bones, a second set of coordinates) is not a ceiling's: left as it is.
	for kind: int in [Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1]:
		if arrays[kind] != null:
			return arrays
	var limit: float = span * span
	for pass_number: int in range(6):
		var next := PackedInt32Array()
		var cut: bool = false
		for t: int in range(0, order.size() - 2, 3):
			var corner: Array[int] = [order[t], order[t + 1], order[t + 2]]
			# The middle of each edge that is too long, as a new point (-1 for an edge left whole).
			var middle: Array[int] = [-1, -1, -1]
			var cuts: int = 0
			for e: int in range(3):
				var a: Vector3 = points[corner[e]]
				var b: Vector3 = points[corner[(e + 1) % 3]]
				if (a.x - b.x) * (a.x - b.x) + (a.z - b.z) * (a.z - b.z) <= limit:
					continue
				middle[e] = points.size()
				points.append((a + b) * 0.5)
				if not normals.is_empty():
					normals.append(((normals[corner[e]] + normals[corner[(e + 1) % 3]]) * 0.5).normalized())
				if not colours.is_empty():
					colours.append(colours[corner[e]].lerp(colours[corner[(e + 1) % 3]], 0.5))
				if not uvs.is_empty():
					uvs.append((uvs[corner[e]] + uvs[corner[(e + 1) % 3]]) * 0.5)
				if not tangents.is_empty():
					for k: int in range(4):
						tangents.append((tangents[corner[e] * 4 + k] + tangents[corner[(e + 1) % 3] * 4 + k]) * 0.5)
				cuts += 1
			if cuts == 0:
				next.append_array(PackedInt32Array(corner))
				continue
			cut = true
			if cuts == 3:
				next.append_array(PackedInt32Array([corner[0], middle[0], middle[2], middle[0], corner[1], middle[1],
					middle[2], middle[1], corner[2], middle[0], middle[1], middle[2]]))
			elif cuts == 1:
				var e: int = middle.find(middle.max())
				next.append_array(PackedInt32Array([corner[e], middle[e], corner[(e + 2) % 3], middle[e], corner[(e + 1) % 3], corner[(e + 2) % 3]]))
			else:
				# Two edges cut: the corner between them, and the strip left, in two.
				var whole: int = middle.find(-1)
				var a: int = corner[whole]
				var b: int = corner[(whole + 1) % 3]
				var c: int = corner[(whole + 2) % 3]
				var bc: int = middle[(whole + 1) % 3]
				var ca: int = middle[(whole + 2) % 3]
				next.append_array(PackedInt32Array([c, ca, bc, a, b, bc, a, bc, ca]))
		order = next
		if not cut:
			break
	var made: Array = arrays.duplicate()
	made[Mesh.ARRAY_VERTEX] = points
	if not normals.is_empty():
		made[Mesh.ARRAY_NORMAL] = normals
	if not colours.is_empty():
		made[Mesh.ARRAY_COLOR] = colours
	if not uvs.is_empty():
		made[Mesh.ARRAY_TEX_UV] = uvs
	if not tangents.is_empty():
		made[Mesh.ARRAY_TANGENT] = tangents
	made[Mesh.ARRAY_INDEX] = order
	return made

## What a room's ceiling is, from the map alone: its kind, the height of its edge, how far it
## rises, which way a vault runs along it, and what lies along each side (WALL, OPEN, MOUTH).
##
## A room and each of its neighbours work this out the same way, which is how the two agree
## about the edge they share. `styles` are the room's own boundaries as it was built, when it
## has been; a neighbour's are read from the map, which is where the room got them.
static func outline_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, styles: Array = []) -> Dictionary:
	freshen(catalogue, overlay)
	if styles.is_empty() and _outlines.has(id):
		return _outlines[id]
	var words: String = RoomWords.joined(catalogue, id)
	var kind: String = ceiling_kind(catalogue, overlay, id)
	var terrain: String = catalogue.field(id, "terrain", "")
	# Over and beside it in its own frame: a tower storey's ceiling looks for the storey above it
	# in its space, not for whatever MMapper drew in the next cell (MapLayout).
	var above: bool = not RectIndex.above(catalogue.layout, id).is_empty()
	# One of a hall's rooms (hall_of()) is under what its whole hall is under (hall_over()), not under the room that
	# happens to stand over itself: the hall is one ceiling, and a storey laid over two of its nine rooms kept those two at the
	# walls' height under a vault twice as high (the Blackened Hall's 42130 and 42129, under the Ceremonial Hall and the
	# Dark Road a storey up; the user, 2026-10-09). The storey above is not drawn with this one, so nothing is cut.
	var hall: Dictionary = hall_of(catalogue, overlay, id) if overlay != null else {}
	var large: bool = terrain == "CAVERN" or matches(WordLists.rx("room_ceiling.LARGE_WORDS"), words)
	if not hall.is_empty():
		above = int(hall["over"]) == 1
		# One hall, one ceiling (FEAT.285; the user, 2026-11-30, of the great cavern: "it has to be one and the same floor and
		# one and the same ceiling"): its rooms take the hall's kind and size (hall_kind()), not each its own -- Trader's Way
		# drew a hewn vault in three rooms and a building's lower vault in two, at two heights, a step between them.
		kind = hall_kind(hall, kind)
		large = large or bool(hall.get("large", false))
	var sides: Array[String] = []
	# Per side, the room across it that the ceiling runs on into, and whose timber ceiling it is.
	var across: Array[String] = []
	var timber: Array[bool] = []
	# A room of a vast place (its `envelope`, TODO FEAT.29): an open side with nothing beyond it opens onto the place's
	# apron and the dark (MapRoomView.open_to_envelope()), not a cave's mouth: no droop, no face of rock over it.
	var vast: bool = overlay != null and overlay.resolve(catalogue, id).get("envelope") is Dictionary
	for side: int in range(4):
		var style: String = str(styles[side]) if side < styles.size() \
			else str(MapPresentation.boundary(catalogue, overlay, id, side)["kind"])
		var beyond: String = "" if style != "none" else beside_one(catalogue, id, side)
		var theirs: String = "" if beyond.is_empty() else ceiling_kind(catalogue, overlay, beyond)
		sides.append(WALL if style != "none" else OPEN if vast or not theirs.is_empty() else MOUTH)
		across.append(beyond if not theirs.is_empty() else "")
		timber.append(theirs == TIMBER)
	var outline: Dictionary = shape(kind, large, above, sides)
	# A hand's rise for the room (OverlaySchema `ceiling_rise`: the hall of a colossal statue), under a room overhead
	# still (the cap).
	# Since FEAT.18's step 2 the walls rise with it: of what is said the ceiling's own form takes a share (VAULT_SHARE,
	# never less than its kind's own rise nor more than VAULT_MOST; none of it under boards) and the edge the rest, the
	# walls going up to meet it (MapRoomView.raise_walls()).
	var said: Variant = overlay.resolve(catalogue, id).get("ceiling_rise") if overlay != null else null
	outline["lift"] = 0.0
	# A ceiling out of sight (OverlaySchema `ceiling_unseen`): the walls go up as far as they may and over them is the
	# dark (material_for()), with no form of its own. Said with a rise, the dark hangs that high (FEAT.285: Gabil Felak,
	# "the ceiling is lost in darkness" over carved mountains some thirty metres tall).
	var unseen: bool = overlay != null and overlay.resolve(catalogue, id).get("ceiling_unseen") == true
	# A room joined to a hall (join_open_rooms(), FIX.691) says nothing of its own: it is under its hall's dark or its hall's rise.
	if not (said is float or said is int) and not unseen and not hall.is_empty():
		unseen = bool(hall.get("unseen", false))
	if not (said is float or said is int) and not hall.is_empty() and float(hall.get("rise", 0.0)) > 0.0:
		said = float(hall["rise"])
	outline["unseen"] = unseen
	if unseen and not (said is float or said is int):
		said = LIFT_MOST_UNDER
	if said is float or said is int:
		# One rise a hall, the highest its rooms say: they are one ceiling.
		var total: float = float(said) if unseen else maxf(float(said), float(hall.get("rise", 0.0)))
		# A room some storeys over it caps it as the one right over it does (shape()): a rise of fourteen passes three storeys.
		if outline["cap"] == INF and catalogue.layout != null:
			if not hall.is_empty():
				# A hall's rooms under what the whole hall is under (above).
				if int(hall["over"]) > 1:
					outline["cap"] = Grid.LEVEL_HEIGHT * int(hall["over"]) - STOREY_GAP
			else:
				for up: int in range(2, int(ceilf((float(outline["edge"]) + total) / Grid.LEVEL_HEIGHT)) + 1):
					if room_over(catalogue.layout, id, up):
						outline["cap"] = Grid.LEVEL_HEIGHT * up - STOREY_GAP
						break
		if outline["cap"] != INF:
			total = clampf(total, 0.0, float(outline["cap"]) - float(outline["edge"]))
		# A cut roof takes its share of a risen room as the rock beside it does, so the two meet at one height across an open side.
		var rocky: bool = kind == ROCK or kind == CUT
		var share: float = ROCK_SHARE if rocky else VAULT_SHARE
		var form: float = 0.0 if kind == TIMBER else minf(total, clampf(total * share, float(RISE.get(ROCK if rocky else kind, 0.0)), ROCK_MOST if rocky else VAULT_MOST))
		# The walls go up no further than what stands over the room lets them (LIFT_MOST); a vault or the rock takes the
		# rest, boards have none to take.
		var most: float = LIFT_MOST_UNDER if kind == ROCK or kind == HEWN or kind == CUT else LIFT_MOST_ROOFED
		# A dark said high, in a place drawn apart from the world (an instance: no hill over it for a wall to come out
		# through), stands as high as it is said; a room over it still caps it (above).
		var apart: bool = unseen and catalogue.layout != null and catalogue.layout.frame_of(id) != MapLayout.WORLD
		if unseen:
			form = 0.0
			if not apart:
				total = minf(total, most)
		if not apart and total - form > most:
			form = 0.0 if kind == TIMBER else total - most
			total = most + form
		outline["lift"] = snappedf(total - form, 0.05)
		outline["edge"] = snappedf(float(outline["edge"]) + float(outline["lift"]), 0.01)
		outline["rise"] = snappedf(form, 0.05)
	# The hall it is one ceiling with (hall_of()): the hall's rectangle in the room's own frame, and the way its vault runs.
	outline["hall"] = Rect2()
	outline["hall_id"] = ""
	if not hall.is_empty() and not kind.is_empty() and kind != TIMBER:
		var own: Rect2 = catalogue.layout.rect_of(id)
		var box: Rect2 = hall["box"]
		var middle: Vector2 = own.get_center()
		var from := Vector2((box.position.x - middle.x) / own.size.x, -(box.end.y - middle.y) / own.size.y) * Grid.SIZE
		var to := Vector2((box.end.x - middle.x) / own.size.x, -(box.position.y - middle.y) / own.size.y) * Grid.SIZE
		outline["hall"] = Rect2(from, to - from)
		outline["hall_id"] = str(hall["id"])
		# The vault runs the hall's long way, unless the room is open more ways along its own: a hall that bends (Trader's Way,
		# an avenue running north and turning east, FEAT.285) runs its vault along each of its arms, not across one of them.
		var along_x: int = int(sides[0] == OPEN) + int(sides[2] == OPEN)
		var along_z: int = int(sides[1] == OPEN) + int(sides[3] == OPEN)
		var mine: int = int(hall["axis"])
		if (along_z if mine == 0 else along_x) > (along_x if mine == 0 else along_z):
			mine = 1 - mine
		outline["axis"] = mine
	# Per side, how high the ceiling stands where it meets the side: its edge, but a hall's vault over a side that lies
	# inside the hall's rectangle (a hall that is no rectangle) stands higher there, and the wall goes up to it.
	var tops: Array[float] = []
	for side: int in range(4):
		var top: float = float(outline["edge"])
		if (outline["hall"] as Rect2).has_area() and kind != ROCK and side % 2 != int(outline["axis"]):
			var at: Vector3 = NORMALS[side] * Grid.SIZE * 0.5
			top = profile(float(outline["edge"]), float(outline["rise"]), outline["hall"], int(outline["axis"]), at.x, at.z)
		tops.append(snappedf(top, 0.01))
	outline["tops"] = tops
	outline["across"] = across
	# Which way a timber ceiling's beams run: across its openings onto other timber ceilings, so that
	# the beams of a hall of timber rooms run on from room to room (plan_for()); -1 where it has none.
	# Along x where it opens so west or east more than north or south, as a vault runs.
	var beams: int = -1
	if kind == TIMBER:
		var along_x: int = int(timber[0]) + int(timber[2])
		var along_z: int = int(timber[1]) + int(timber[3])
		if along_x + along_z > 0:
			beams = 1 if along_z > along_x else 0
	outline["beams"] = beams
	if styles.is_empty():
		_outlines[id] = outline
	return outline

## The share of a said rise (`ceiling_rise`) the ceiling's own form takes, and the most it takes: the rest lifts the
## ceiling's edge, and the walls with it (FEAT.18, step 2: with all of it in the form a hall a hundred feet high was an
## ordinary room with a steep tent on it).
const VAULT_SHARE: float = 0.3
const VAULT_MOST: float = 4.0
## The same over a cave: more of it is the rock's own dome, since a high sheer wall of rock reads as built.
const ROCK_SHARE: float = 0.45
const ROCK_MOST: float = 6.0
## The most the walls go up by: under a roof's lid, which stands no higher than MapRoof.MAX_BASE over the floor, and
## under the rock, whose crown stands eight to ten over it (RockMass): a wall taller than that came out through its hill.
const LIFT_MOST_ROOFED: float = 2.4
const LIFT_MOST_UNDER: float = 4.4

## What stands over the walls of a room whose ceiling is out of sight (`ceiling_unseen`): the dark, drawn unlit in one
## tone over the room and down to the lower ceilings beside it, so that nothing of a ceiling is seen and nothing behind it.
const UNSEEN_DARK := Color(0.03, 0.028, 0.026)
## The lightest anything of the dark is drawn (the ribs of rock under it, which are seen through the dark's layers and
## come out a shade off the black); the sheet itself is UNSEEN_SHEET of it in its vertices' colour: UNSEEN_DARK.
const UNSEEN_FAINT := Color(0.5, 0.46, 0.42)
const UNSEEN_SHEET := Color(0.06, 0.061, 0.062)
## The dark's layers (dark_veil()): from how far under the usual ceiling's edge things begin to go dark, how far under
## the sheet the last layer hangs (the ribs stand between), how many layers, and how much of what is behind it the
## lowest and the highest take away.
const VEIL_UNDER: float = 1.5
const VEIL_SHORT: float = 1.1
const VEIL_LAYERS: int = 12
const VEIL_TAKES := Vector2(0.07, 0.3)
## How far the dark's shadow reaches in under a lit ceiling beside it (the apron), and how much it takes at the side.
const APRON_REACH: float = 3.2
const APRON_TAKES: float = 0.9
const VEIL: String = "DarkVeil"
const VEIL_AFTER: float = 4000.0

## A quad whose first two points are of one colour and whose last two of another (a rib's flank, a skirt going dark).
static func toned_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, low: Color, high: Color, uv: Vector2) -> void:
	var normal: Vector3 = (b - a).cross(d - a).normalized()
	for corner: Array in [[a, low], [b, low], [c, high], [a, low], [c, high], [d, high]]:
		surface.set_normal(normal)
		surface.set_color(corner[1])
		surface.set_uv(uv)
		surface.add_vertex(corner[0])

## The dark of a room whose ceiling is out of sight, as something everything in the room rises into: VEIL_LAYERS
## level see-through sheets of black across the whole room, from VEIL_UNDER under the usual ceiling's edge up to
## VEIL_SHORT under the sheet overhead, each taking a little more than the one under it. Whatever stands in the room is
## seen through as many of them as lie between the eye and it: the walls, a column, a statue, a tower built later all
## go dark with height by the one law and are gone before the top, and nothing of theirs needs a material of its own
## (the user and the coordinator, 2026-10-09: the Chimney's tower "would stand lit against the new black unless the
## veil also fades props"). And, per open side onto a lit room with a lower ceiling, an apron: a strip just under that
## ceiling's edge reaching APRON_REACH in under it, black at the side and clear at its ragged inner edge, so the lit
## ceiling ends in shadow, not at a straight line. In the ceiling's own frame (its child); null for any other ceiling.
static func dark_veil(plan: Dictionary) -> ArrayMesh:
	if not bool(plan.get("unseen", false)):
		return null
	var half: float = Grid.SIZE / 2.0
	var top: float = float(plan["edge"]) - VEIL_SHORT
	var foot: float = standard_edge() - VEIL_UNDER
	if top - foot < 0.5:
		return null
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: int in range(VEIL_LAYERS):
		var share: float = float(layer) / (VEIL_LAYERS - 1)
		var level: float = lerpf(foot, top, share)
		var takes := Color(1.0, 1.0, 1.0, lerpf(VEIL_TAKES.x, VEIL_TAKES.y, share))
		toned_quad(surface, Vector3(-half, level, -half), Vector3(half, level, -half), Vector3(half, level, half),
			Vector3(-half, level, half), takes, takes, Vector2.ZERO)
	var back := Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0)
	var aprons: Array = plan.get("dark_aprons", [])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan["variant"]) * 4099 + 59
	for side: int in range(mini(4, aprons.size())):
		var level: float = float(aprons[side])
		if level < 0.0:
			continue
		var normal: Vector3 = (back * NORMALS[side]).round()
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var steps: int = 8
		var inner: Array[Vector3] = []
		for k: int in range(steps + 1):
			# Its inner edge ragged, never a second straight line.
			inner.append(normal * (half + APRON_REACH * rng.randf_range(0.55, 1.0)) + tangent * (-half + Grid.SIZE * k / steps) + Vector3.UP * level)
		for k: int in range(steps):
			var a: Vector3 = normal * half + tangent * (-half + Grid.SIZE * k / steps) + Vector3.UP * level
			var b: Vector3 = normal * half + tangent * (-half + Grid.SIZE * (k + 1) / steps) + Vector3.UP * level
			toned_quad(surface, a, b, inner[k + 1], inner[k], Color(1.0, 1.0, 1.0, APRON_TAKES), Color(1.0, 1.0, 1.0, 0.0), Vector2.ZERO)
	return surface.commit()

## Whether a room of its frame stands `up` storeys over a room (RectIndex.above() for the storey next to it).
static func room_over(layout: MapLayout, id: String, up: int) -> bool:
	if layout.frames.frame_of.is_empty() and layout.places.local.is_empty():
		var p: Array = layout.rooms[id]["map_position_enu"]
		return not (layout.cells.get(Vector3i(p[0], p[1], p[2] + up), []) as Array).is_empty()
	if layout.rects.realised.has(id):
		return not RectIndex.stacked_on(layout, id, up).is_empty()
	return not layout.rooms_at(layout.frame_of(id), layout.cell_of(id) + Vector3i(0, 0, up)).is_empty()

## The hall a room's ceiling is one with: {"id", "box": the rectangle round the hall's read rooms (not those joined to it) in the room's frame, in
## cells, "axis": the way its vault runs, along its longer side} -- the rooms of its frame and storey that name the same
## `ceiling_hall` (OverlaySchema), two at least, "rise": the highest `ceiling_rise` among them, and "over": how many
## storeys up the rooms stand that cap the hall (hall_over()); {} for a room of no hall. One ceiling over them all: a vault's ridge
## runs through down the hall's middle and a cave's roof is one dome, where each room had a ridge or a dome of its own.
static func hall_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	if catalogue == null or overlay == null or catalogue.layout == null:
		return {}
	# Kept on the overlay, for the map it was read against and as many room entries as it had then.
	var source: String = "%d:%d" % [catalogue.get_instance_id(), (overlay.rooms() as Dictionary).size()]
	var kept: Dictionary = overlay.get_meta(&"ceiling_halls", {})
	if str(kept.get("source", "")) != source:
		var halls: Dictionary = {}
		var of_room: Dictionary = {}
		var rooms: Dictionary = overlay.rooms()
		for key: Variant in rooms:
			var entry: Variant = rooms[key]
			if not entry is Dictionary or not (entry as Dictionary).get("ceiling_hall") is String or not catalogue.rooms.has(str(key)):
				continue
			# The frame by its stored number (SpaceSchema.seed_of(), FEAT.106).
			var name: String = "%s|%s|%d" % [(entry as Dictionary)["ceiling_hall"], SpaceSchema.seed_of(catalogue.layout, str(catalogue.layout.frame_of(str(key)))), catalogue.layout.storey_of(str(key))]
			var rise: Variant = (entry as Dictionary).get("ceiling_rise")
			# The rooms of a hall whose ceiling is out of sight are a hall apart from those that have one: the dark has
			# no form to share with a vault.
			if (entry as Dictionary).get("ceiling_unseen") == true and not (rise is float or rise is int):
				name += "|unseen"
			var rect: Rect2 = catalogue.layout.rect_of(str(key))
			var one: Dictionary = halls.get(name, {})
			if one.is_empty():
				one = {"id": name, "box": rect, "rooms": 0, "rise": 0.0, "under": []}
				halls[name] = one
			if rise is float or rise is int:
				one["rise"] = maxf(float(one["rise"]), float(rise))
			one["box"] = (one["box"] as Rect2).merge(rect)
			one["rooms"] = int(one["rooms"]) + 1
			# How many storeys up the nearest room over it stands (0 for none within HALL_OVER_MOST).
			var nearest: int = 0
			for up: int in range(1, HALL_OVER_MOST + 1):
				if room_over(catalogue.layout, str(key), up):
					nearest = up
					break
			(one["under"] as Array).append(nearest)
			of_room[str(key)] = name
		join_open_rooms(catalogue, overlay, halls, of_room)
		# What the hall's rooms are roofed with, by kind, and whether any is a great one (hall_kind()).
		for key: String in of_room:
			var one: Dictionary = halls[of_room[key]]
			var kinds: Dictionary = one.get_or_add("kinds", {})
			var own: String = ceiling_kind(catalogue, overlay, key)
			kinds[own] = int(kinds.get(own, 0)) + 1
			one["large"] = bool(one.get("large", false)) or catalogue.field(key, "terrain", "") == "CAVERN" \
				or matches(WordLists.rx("room_ceiling.LARGE_WORDS"), RoomWords.joined(catalogue, key))
		for name: String in halls:
			var box: Rect2 = halls[name]["box"]
			halls[name]["unseen"] = name.ends_with("|unseen")
			halls[name]["axis"] = 1 if box.size.y > box.size.x + 0.01 else 0
			halls[name]["over"] = hall_over(halls[name]["under"])
		kept = {"source": source, "halls": halls, "of_room": of_room}
		overlay.set_meta(&"ceiling_halls", kept)
	var hall: Dictionary = (kept["halls"] as Dictionary).get((kept["of_room"] as Dictionary).get(id, ""), {})
	return hall if int(hall.get("rooms", 0)) > 1 else {}

## The kind of ceiling one of `hall`'s rooms is drawn with, its own being `own`: the kind most of the hall's rooms have
## among those of the same make (the vaults, hewn or built, or the rock, natural or cut; a tie goes to the first by name),
## so the hall is one ceiling at one height. Boards and the open sky keep their own: they are never one roof with stone.
static func hall_kind(hall: Dictionary, own: String) -> String:
	var make: Array = []
	for family: Array in [[HEWN, VAULT], [ROCK, CUT]]:
		if own in family:
			make = family
	if make.is_empty():
		return own
	var kinds: Dictionary = hall.get("kinds", {})
	var best: String = own
	for kind: String in make:
		if int(kinds.get(kind, 0)) > int(kinds.get(best, 0)) or (int(kinds.get(kind, 0)) == int(kinds.get(best, 0)) and kind < best):
			best = kind
	return best

## FIX.691 (the user, 2026-11-28, in Gabil Felak:"Some rooms had higher, some rooms had lower ceiling. In the same cavern"): a room
## that a room of a hall (two rooms at least) opens onto with no wall between (the side drawn open, MapPresentation.boundary() "none"),
## in the same frame and storey, whose own entry says
## no height (no `ceiling_rise`, no `ceiling_unseen`) and whose walls are of the same masonry as that room's (MapOverlay.resolve()),
## and whose floor is the same terrain, and which is no place of its own (a shop, an inn, a guild by the map's flags, or a room under the
## open sky: the same ceiling kind, ceiling_kind()), is one ceiling with the hall: the pool of the great cavern under its dark, a passage under its grand hall's vault. A room of other
## walls (a shop, a guild inside its carved mountain, a worked doorway into a natural cavern) keeps its own ceiling. Each room joins
## once, the first hall by room id that reaches it; a joined room does not reach further. A joined room takes the hall's height and kind
## but not its span: the hall's "box" (its vault's or dome's width) stays the read rooms', and the joined room's ceiling runs on from the
## hall's edge (FIX.764). Writes into `halls` and `of_room`.
static func join_open_rooms(catalogue: MapCatalogue, overlay: MapOverlay, halls: Dictionary, of_room: Dictionary) -> void:
	var rooms: Dictionary = overlay.rooms()
	var members: Array = of_room.keys().filter(func(key: Variant) -> bool: return int((halls[of_room[key]] as Dictionary)["rooms"]) > 1)
	members.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a).naturalnocasecmp_to(str(b)) < 0)
	var joined: Dictionary = {}
	for key: Variant in members:
		var id: String = str(key)
		var name: String = of_room[id]
		var frame: String = str(catalogue.layout.frame_of(id))
		var storey: int = catalogue.layout.storey_of(id)
		var masonry: String = str(overlay.resolve(catalogue, id).get("masonry", ""))
		var terrain: String = PlaceFloor.terrain_of(catalogue, id)
		var kind: String = ceiling_kind(catalogue, overlay, id)
		for side: int in range(4):
			# No wall between: the side drawn open (its boundary "none"), as the ceiling's own sides are (outline_of()).
			if str(MapPresentation.boundary(catalogue, overlay, id, side)["kind"]) != "none":
				continue
			var other: String = beside_one(catalogue, id, side)
			if other.is_empty() or not catalogue.rooms.has(other) or joined.has(other) or (of_room.has(other) and int((halls[of_room[other]] as Dictionary)["rooms"]) > 1):
				continue
			var own: Variant = rooms.get(other, {})
			if own is Dictionary and ((own as Dictionary).has("ceiling_rise") or (own as Dictionary).has("ceiling_unseen")):
				continue
			if str(catalogue.layout.frame_of(other)) != frame or catalogue.layout.storey_of(other) != storey:
				continue
			if str(overlay.resolve(catalogue, other).get("masonry", "")) != masonry or PlaceFloor.terrain_of(catalogue, other) != terrain:
				continue
			# The same kind of ceiling (rock, a vault, boards; none under the open sky), and no place of its own: a shop, an inn, a guild
			# (the map's mob flags).
			if ceiling_kind(catalogue, overlay, other) != kind or own_place(catalogue, other):
				continue
			joined[other] = name
			var hall: Dictionary = halls[name]
			# Its height and kind, not its span: the hall's box stays its read rooms' (FIX.764). A road or a stair joined at a hall's side
			# had widened the vault over the whole cross (the Hall of Lore's 3 by 3 under a vault 5 by 5), its crown flat over every room.
			hall["rooms"] = int(hall["rooms"]) + 1
			var nearest: int = 0
			for up: int in range(1, HALL_OVER_MOST + 1):
				if room_over(catalogue.layout, other, up):
					nearest = up
					break
			(hall["under"] as Array).append(nearest)
	for other: String in joined:
		of_room[other] = joined[other]

## The map's mob flags of a place with a ceiling of its own beside a hall: a shop, an inn, a guild (join_open_rooms()).
const OWN_PLACE_FLAGS: Array[String] = ["SHOP", "FOOD_SHOP", "PET_SHOP", "WEAPON_SHOP", "ARMOUR_SHOP", "RENT", "GUILD",
	"SCOUT_GUILD", "MAGE_GUILD", "CLERIC_GUILD", "WARRIOR_GUILD", "RANGER_GUILD", "POSTMAN", "MAIL", "BANK"]

## Whether room `id` is a place of its own by the map's mob flags (OWN_PLACE_FLAGS).
static func own_place(catalogue: MapCatalogue, id: String) -> bool:
	for flag: Variant in (catalogue.rooms[id].get("fields", {}) as Dictionary).get("mobflag", []):
		if str(flag) in OWN_PLACE_FLAGS:
			return true
	return false

## How many storeys up a hall's rooms are looked over for a room (hall_of()): as far as the highest rise reaches.
const HALL_OVER_MOST: int = 5

## How many storeys over a hall the rooms stand that cap it (0 for none): the furthest any of its rooms has a room over
## it, and none where one of its rooms has none. `under` is, a room, how many storeys up the nearest room over it stands
## (0 for none within HALL_OVER_MOST). The hall is one ceiling at the height of its freest room: a room or two under a
## storey the rest of the hall is clear of are not held down by it, and no room is lowered for its hall's sake.
static func hall_over(under: Array) -> int:
	var furthest: int = 0
	for nearest: Variant in under:
		if int(nearest) <= 0:
			return 0
		furthest = maxi(furthest, int(nearest))
	return furthest

## How high a vault stands over (x, z) of a room, in the room's own frame or in its mesh's (`hall` and `axis` in the
## same): `edge` at its springing and `rise` more at its crown, across the room, or across the whole hall where it is
## one of a hall's (hall_of()).
static func profile(edge: float, rise: float, hall: Rect2, axis: int, x: float, z: float) -> float:
	var half: float = Grid.SIZE / 2.0
	var t: float = absf(x if axis == 1 else z) / half
	if hall.has_area():
		var middle: Vector2 = hall.get_center()
		t = absf(x - middle.x) / (hall.size.x / 2.0) if axis == 1 else absf(z - middle.y) / (hall.size.y / 2.0)
	return edge + rise * pow(cos(clampf(t, 0.0, 1.0) * PI / 2.0), 0.55)

## The same for a room built without its map, from what the room knows of itself: no words,
## nothing above, and every opening taken to run on under the same roof.
static func outline_of_view(view: MapRoomView) -> Dictionary:
	var sides: Array[String] = []
	for side: int in range(4):
		sides.append(WALL if side < view.boundary_styles.size() and view.boundary_styles[side] != "none" else OPEN)
	var outline: Dictionary = shape(cut_of(kind_of(view.sky, view.masonry, ""), view.hewn), view.terrain == "CAVERN", false, sides)
	outline["across"] = ["", "", "", ""]
	outline["beams"] = -1
	outline["lift"] = 0.0
	outline["unseen"] = false
	outline["hall"] = Rect2()
	outline["hall_id"] = ""
	outline["tops"] = [outline["edge"], outline["edge"], outline["edge"], outline["edge"]]
	return outline

## The room across a side of a room that the ceiling meets there, "" for none: the room the way out on
## that side leads to where it stands there (MapLayout.across()), else of the rooms beside it that one
## sharing most of the side (MapLayout.overlap()). With several rooms in one cell beside it, the first
## of them was taken, which could be a room under the open sky while the way led into a roofed one.
static func beside_one(catalogue: MapCatalogue, id: String, side: int) -> String:
	var beyond: Array = catalogue.layout.beside(id, side)
	if beyond.size() <= 1:
		return "" if beyond.is_empty() else str(beyond[0])
	var led: String = RectIndex.across(catalogue.layout, id, side)
	if not led.is_empty():
		return led
	# A way one way only, from the room beside into this one.
	for other: Variant in beyond:
		if id in catalogue.targets(str(other), MapPresentation.SIDES[(side + 2) % 4]):
			return str(other)
	var best: String = str(beyond[0])
	var most: float = -INF
	for other: Variant in beyond:
		var along: Vector2 = RectIndex.overlap(catalogue.layout, id, str(other), side)
		if along.y - along.x > most + 0.0001:
			most = along.y - along.x
			best = str(other)
	return best

## Kind, edge, rise, cap and the way a vault runs, from what outline_of() found.
##
## The edge is the same for every room: just under the tops of the kit's walls, the lower of
## its two families. It used to be measured from the walls each room was built with, and a
## room open on every side has none, so its ceiling hung at the old default -- 0.7 under the
## ceilings of the rooms beside it, with the dark showing through the step between them.
##
## A vault runs along the way the room is open, from one opening to the other: a passage of
## vaulted rooms is then one vault, its sides resting on the passage walls. Where it is open as
## much one way as the other it runs east and west, so a hall of rooms open on every side is
## vaulted all one way.
static func shape(kind: String, large: bool, above: bool, sides: Array[String]) -> Dictionary:
	var edge: float = standard_edge()
	var rise: float = float((LARGE_RISE if large else RISE).get(kind, 0.0))
	var cap: float = INF
	if above:
		# Under another room there is only the gap between the walls' tops and its floor.
		cap = Grid.LEVEL_HEIGHT - STOREY_GAP
		edge = minf(edge, cap)
		rise = clampf(cap - edge, 0.0, rise)
	var along_x: int = int(sides[0] == OPEN) + int(sides[2] == OPEN)
	var along_z: int = int(sides[1] == OPEN) + int(sides[3] == OPEN)
	return {"kind": kind, "edge": snappedf(edge, 0.01), "rise": snappedf(rise, 0.05), "cap": cap,
		"large": large, "sides": sides, "axis": 1 if along_z > along_x else 0}

## Which kind of ceiling a room of the map has, or "" when it is under the open sky.
static func ceiling_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var key: String = "kind:" + id
	freshen(catalogue, overlay)
	if _outlines.has(key):
		return str(_outlines[key]["kind"])
	var patch: Dictionary = overlay.resolve(catalogue, id)
	var terrain: String = catalogue.field(id, "terrain", "")
	var sky: String = RoomSky.look_sky_of(catalogue, overlay, id)
	var stated: String = str(patch.get("masonry", ""))
	var roof: Array = roof_of(patch.get("materials"))
	var kind: String = kind_of(sky, str(patch.get("masonry", CaveRule.default_family(terrain))), stated, str(roof[0]), bool(roof[1]))
	if bool(patch.get("hewn", false)) and kind in [ROCK, HEWN]:
		# Rock cut by hand, in the cave's pieces or in a kit made for it: the cut roof; one of a hall's rooms keeps the
		# hall's one roof of rock (the Great Hall of Goblin-town).
		kind = ROCK if patch.get("ceiling_hall") is String else CUT
	# Under the open shaft of a space that shows what lies below (Storeys.open_above()): nothing overhead but the void.
	if Storeys.open_above(catalogue.layout, id):
		kind = ""
	_outlines[key] = {"kind": kind}
	return kind

## What `materials` (tools/readings_materials.py, ARCH.26) says a room's roof is built of: [TIMBER, VAULT or "", whether
## it speaks of the roof itself (ROOF_SAID)].
static func roof_of(materials: Variant) -> Array:
	if not materials is Dictionary:
		return ["", false]
	var roof: String = {"timber": TIMBER, "stone": VAULT}.get(str(materials.get("roof", "")), "")
	var how: Variant = materials.get("how", {})
	return [roof, how is Dictionary and str((how as Dictionary).get("roof", "")) in ROOF_SAID]

## Forgets what was worked out from the map in an earlier frame, or from another map.
static func freshen(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var source: String = "%d:%d" % [catalogue.get_instance_id(), overlay.get_instance_id()]
	var frame: int = Engine.get_process_frames()
	if frame != _outline_frame or source != _outline_source:
		_outlines.clear()
		_outline_frame = frame
		_outline_source = source

## Which kind of ceiling a room has; "" under the open sky. `roof` is what the tool says the roof is built of (TIMBER,
## VAULT or "", roof_of()), `said` whether it says so of the roof itself: then it wins over a stone masonry; else a
## stated stone masonry vaults the room, then `roof`, then timber, the house of boards on beams; a stated natural one, rock.
static func kind_of(sky: String, masonry: String, stated_masonry: String, roof: String = "", said: bool = false) -> String:
	if sky == RoomSky.UNDERGROUND:
		return HEWN if masonry == "worked" else ROCK   # cut stone underground is a hall somebody made; natural rock is a cave
	if sky != RoomSky.ROOFED:
		return ""
	if stated_masonry == "natural": return ROCK   # a natural cave the map calls INDOORS (FIX.482, readings_materials.natural_cave())
	if said and roof == TIMBER:
		return TIMBER
	# Every building's walls default to worked stone, so only a region or a room that says it is stone, or a roof said to be
	# stone, makes a vault of it.
	if stated_masonry == "worked" or roof == VAULT:
		return VAULT
	return TIMBER

## A room of rock cut by hand (`hewn`, MapOverlay.resolve()) has the cut ceiling where a cave would have its rock.
static func cut_of(kind: String, hewn: bool) -> String:
	return CUT if hewn and kind in [ROCK, HEWN] else kind

static func matches(pattern: RegEx, text: String) -> bool:
	return not text.is_empty() and pattern.search(text) != null

## The height every ceiling's edge hangs at: just under the tops of the kit's walls, the lower
## of its two families, or where the old flat ceiling hung without the kit.
##
## The kit's wall pieces rather than everything on a boundary: the arch over a doorway stands
## taller than the walls, and an edge tucked under the arch left a slit of sky over every
## other stretch of wall.
static func standard_edge() -> float:
	var top: float = INF
	for family: String in CaveKit.FAMILIES:
		var mesh: Mesh = CaveKit.mesh("wall", family)
		if mesh != null:
			top = minf(top, mesh.get_aabb().end.y)
	if top == INF:
		return MapRoomView.CEILING_HEIGHT
	return maxf(top - TUCK, 2.9)

## The height of a room's ceiling edge over its floor: the same for every room at its scale, so
## rooms of one scale joined by an opening meet (standard_edge()), and at the room's scale for a
## room drawn smaller than a cell, under its walls' tops (build()). `catalogue` is the map the room
## was built from; without it the room is taken at full size.
static func edge_of(view: MapRoomView, catalogue: MapCatalogue = null) -> float:
	return standard_edge() * scale_of_view(view, catalogue)

## The scale a room is drawn at (RoomFacts.room_scale()), from the map it was built from; 1
## without it.
static func scale_of_view(view: MapRoomView, catalogue: MapCatalogue) -> float:
	if catalogue == null or catalogue.layout == null or not catalogue.rooms.has(view.id):
		return 1.0
	return RoomFacts.room_scale(catalogue.layout, view.id)

## The highest point of any mesh under `node`, in `room`'s own space, or of only the meshes
## in `only` when that is given. Walked by hand rather than read from global transforms, so a
## room not yet in the tree can be asked.
static func tallest_under(node: Node3D, room: Node3D, only: Dictionary[Mesh, bool] = {}) -> float:
	var top: float = 0.0
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_view := child as MeshInstance3D
		if mesh_view.mesh == null or (not only.is_empty() and not only.has(mesh_view.mesh)):
			continue
		top = maxf(top, box_in(mesh_view, room).end.y)
	return top

## A mesh's bounds in `room`'s own space.
static func box_in(mesh_view: MeshInstance3D, room: Node3D) -> AABB:
	var into := Transform3D.IDENTITY
	var walk: Node = mesh_view
	while walk != null and walk != room:
		if walk is Node3D:
			into = (walk as Node3D).transform * into
		walk = walk.get_parent()
	return into * mesh_view.mesh.get_aabb()

## The opening a way up makes in the ceiling, from the floor its stairs take: a margin round
## them, kept inside the room, and carried out to any side it comes close to. A narrow strip
## of ceiling left between the opening and a wall read as a slab hanging on its own.
static func opening_for(stairs: Rect2) -> Rect2:
	var half: float = Grid.SIZE / 2.0
	var grown: Rect2 = stairs.grow(HOLE_MARGIN)
	var x0: float = clampf(grown.position.x, -half, half)
	var z0: float = clampf(grown.position.y, -half, half)
	var x1: float = clampf(grown.end.x, -half, half)
	var z1: float = clampf(grown.end.y, -half, half)
	if x0 - -half < SIDE_SNAP: x0 = -half
	if half - x1 < SIDE_SNAP: x1 = half
	if z0 - -half < SIDE_SNAP: z0 = -half
	if half - z1 < SIDE_SNAP: z1 = half
	if x1 - x0 < 0.5 or z1 - z0 < 0.5:
		return Rect2()
	return Rect2(x0, z0, x1 - x0, z1 - z0)

## A rectangle of the room's floor (x, z) turned by `quarters` quarter turns about the middle,
## the way a mesh turned by the room carries it: a turn of one takes east to north.
static func turn_rect(rect: Rect2, quarters: int) -> Rect2:
	if not rect.has_area():
		return rect
	var basis := Basis(Vector3.UP, float(quarters) * PI / 2.0)
	var result := Rect2()
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y)]
	for i: int in range(4):
		var turned: Vector3 = basis * Vector3(corners[i].x, 0.0, corners[i].y)
		var flat := Vector2(snappedf(turned.x, 0.001), snappedf(turned.z, 0.001))
		result = Rect2(flat, Vector2.ZERO) if i == 0 else result.expand(flat)
	return result

## The mesh for a plan, shared between rooms asking for the same one. A room with a way up
## has a shaft of its own where its stairs are, so its mesh is its own.
static func mesh_for(plan: Dictionary) -> ArrayMesh:
	var hole: Rect2 = plan["hole"]
	# Everything but the skirts is laid out in the mesh's own frame, so the turn is part of the
	# shape only where there are skirts, which are turned back into it.
	var skirted: bool = false
	for skirt: float in plan.get("skirts", []):
		skirted = skirted or skirt >= 0.0
	var key: String = "%s|%d|%.2f|%.2f|%s|%s|%.2f|%s|%s|%s|%s|%s|%s" % [plan["kind"], plan["variant"], plan["edge"], plan["rise"],
		plan["family"], plan["large"], minf(float(plan.get("cap", INF)), 99.0), str(plan["turn"]) if skirted else "-",
		plan.get("skirts", []), plan.get("sides", []), plan.get("through", []), plan.get("hall", Rect2()),
		plan.get("tops", []) if skirted else "-"] + ("|unseen" if bool(plan.get("unseen", false)) else "") \
		+ ("|painted" if bool(plan.get("painted", false)) else "")
	if not hole.has_area() and _meshes.has(key):
		return _meshes[key]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv: Vector2 = swatch(str(plan["family"]))
	var flat: bool = bool(plan.get("unseen", false)) and not hole.has_area()
	match "" if flat else str(plan["kind"]):
		"":
			# Out of sight (`unseen`): the dark has no form, one flat sheet at the walls' tops (material_for()), and just
			# under it the faint shapes of two or three ribs of rock, a shade off the black, so that the eye finds
			# something up there and reads depth, not a lid (the user, 2026-10-09: "render some shadows up there, to
			# make it certain - this is planned this way").
			var half: float = Grid.SIZE / 2.0
			var level: float = float(plan["edge"])
			quad(surface, Vector3(-half, level, -half), Vector3(half, level, -half), Vector3(half, level, half),
				Vector3(-half, level, half), Vector3.DOWN, UNSEEN_SHEET, uv)
			var rng := RandomNumberGenerator.new()
			rng.seed = int(plan["variant"]) * 7919 + 101
			for rib: int in range(2 + int(plan["variant"]) % 2):
				# A rib of rock: a broken line of stretches across the room, each of its own width, depth and tone, bent
				# at every joint, deepest towards the middle and gone into the sheet a unit and more short of either side
				# (two rooms of the dark side by side meet at the sheet alone). Rough, not a beam.
				var at: float = lerpf(-half + 2.5, half - 2.5, (rib + rng.randf_range(0.2, 0.8)) / 3.0)
				var reach: float = half - rng.randf_range(1.0, 3.5)
				var joints: int = 5 + rng.randi() % 3
				var line: Array[Vector3] = []
				var widths: Array[float] = []
				for k: int in range(joints + 1):
					var along: float = lerpf(-reach, reach, float(k) / joints) + (rng.randf_range(-0.5, 0.5) if k > 0 and k < joints else 0.0)
					var swell: float = sin(PI * float(k) / joints)
					line.append(Vector3(along, level - rng.randf_range(0.25, 0.9) * swell, at + rng.randf_range(-0.45, 0.45)))
					widths.append(rng.randf_range(0.25, 0.85) * (0.35 + 0.65 * swell))
				for k: int in range(joints):
					var tone: Color = UNSEEN_SHEET.lerp(Color.WHITE, rng.randf_range(0.12, 0.4))
					var a0: Vector3 = line[k] + Vector3(0.0, 0.0, -widths[k])
					var a1: Vector3 = line[k + 1] + Vector3(0.0, 0.0, -widths[k + 1])
					var b0: Vector3 = line[k] + Vector3(0.0, 0.0, widths[k])
					var b1: Vector3 = line[k + 1] + Vector3(0.0, 0.0, widths[k + 1])
					quad(surface, a0, a1, b1, b0, Vector3.DOWN, tone, uv)
					var flank: float = rng.randf_range(0.3, 0.9)
					toned_quad(surface, a0, a1, Vector3(a1.x, level, a1.z - flank), Vector3(a0.x, level, a0.z - flank), tone * 0.7, UNSEEN_SHEET, uv)
					toned_quad(surface, b0, b1, Vector3(b1.x, level, b1.z + flank), Vector3(b0.x, level, b0.z + flank), tone * 0.55, UNSEEN_SHEET, uv)
		ROCK, CUT:
			build_rock(surface, plan, uv)
		HEWN, VAULT:
			# A painted vault's stone (ribs, ends, skirts) is a surface of its own after the painted panels (build()).
			if bool(plan.get("painted", false)):
				var stone := SurfaceTool.new()
				stone.begin(Mesh.PRIMITIVE_TRIANGLES)
				build_vault(surface, plan, uv, stone)
				add_skirts(stone, plan, uv)
				var painted: ArrayMesh = surface.commit()
				stone.commit(painted)
				if not hole.has_area():
					_meshes[key] = painted
				return painted
			build_vault(surface, plan, uv)
		_:
			build_timber(surface, plan)
	add_skirts(surface, plan, uv)
	var mesh: ArrayMesh = surface.commit()
	if not hole.has_area():
		_meshes[key] = mesh
	return mesh

## What the ceiling is drawn with. Rock and stone take the material the room's own walls are
## drawn with, so a ceiling is the same rock in the same light as the walls it rests on, and
## batches with them; timber takes its colour from the vertices, washed by the region.
## The painted and inlaid ceilings (TODO FEAT.17): room key -> {picture, room, evidence}.
const MURALS: JSON = preload("res://data/props/murals.json")

## A ceiling picture's shader (ceiling_art()): laid straight up from below in the world's frame, one picture a grid cell, so it
## runs on across a hall's rooms, a vault's slopes and its beams; triplanar in each room's turned frame smeared it on the slopes
## and turned it room by room (FEAT.285, the user 2026-11-30 of Kizdin Crafts' tracery: "does not tile").
const ART_SHADER: Shader = preload("res://src/runtime/world/shaders/ceiling_art.gdshader")

## The picture a hand gives the room's ceiling (data/props/murals.json), laid over the vault from below, one picture a
## grid cell (ART_SHADER: a projection from above in the world's frame, so it follows any vault, dome or rock without UVs
## of its own and runs on from room to room); null for every other ceiling, and where nothing of it is seen.
## A vault that carries a picture (plan_for() `painted`) is built smooth, the picture on its panels alone (build_vault()), its
## ribs, ends and skirts of the walls' stone in a second surface: so the look studies of Trader's Way had it (FEAT.285, L2: a
## sky painted on one smooth vault between stone ribs, springing from the walls), where the picture lay over every block,
## joint, rib and skirt alike and the sky came down the walls (the user, 2026-11-30: the tiles "do not stack with the current
## ceiling geometry").
static func ceiling_art(view: MapRoomView, catalogue: MapCatalogue, plan: Dictionary) -> Material:
	var picture: String = ceiling_picture(view, catalogue, bool(plan.get("unseen", false)))
	if picture.is_empty():
		return null
	var material := ShaderMaterial.new()
	material.shader = ART_SHADER
	material.set_shader_parameter("art", load(picture))
	material.set_shader_parameter("tile", Grid.SIZE)
	return material

## The picture a room's ceiling carries (ceiling_art()), "" for none, and where nothing of it is seen (`unseen`).
static func ceiling_picture(view: MapRoomView, catalogue: MapCatalogue, unseen: bool) -> String:
	if catalogue == null or not catalogue.rooms.has(view.id) or unseen:
		return ""
	var entry: Variant = ((MURALS.data as Dictionary).get("ceilings", {}) as Dictionary).get(OverlayKeys.stable_key(catalogue, view.id))
	# Else the picture of the wall art the words put overhead only (PropWallArt.settle_wall_art(): 13354's domed ceiling).
	var picture: String = str((entry as Dictionary).get("picture", "")) if entry is Dictionary else str(view.get_meta("ceiling_mural", ""))
	return picture if not picture.is_empty() and ResourceLoader.exists(picture) else ""

static func material_for(view: MapRoomView, plan: Dictionary) -> Material:
	var kind: String = str(plan["kind"])
	# Out of sight: the dark itself, which no light finds.
	if bool(plan.get("unseen", false)):
		return MaterialLibrary.standard(UNSEEN_FAINT, 1.0, MaterialLibrary.UNSHADED | MaterialLibrary.CULL_OFF | MaterialLibrary.VERTEX_COLOURS)
	# Under a wall kit with colours of its own (elven, dwarven, orcish) the ceiling is the stone its walls come out in,
	# with the rock's detail, as a flight cut from those walls is (RoomWaysBuilder): the kit's texture is its model's
	# atlas and has no tiling to lay over a ceiling, and the base family's dressed blocks stood over elven and dwarven
	# halls (TODO FEAT.3 (6), FEAT.5).
	if kind != TIMBER and WallKitRule.own_colour(view.wall_kit) and WallKitRule.base(view.wall_kit) == str(plan["family"]):
		return Palette.shade(null, view.wall_rock(str(plan["family"])), 0.0, 0.0, Palette.DETAIL_ROCK)
	if kind != TIMBER:
		var wall: Mesh = CaveKit.mesh("wall", str(plan["family"]))
		if wall != null:
			return view.kit_material(wall)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	var base: Color = Color.WHITE
	if kind == ROCK or kind == CUT:
		base = PLAIN_ROCK
	elif kind != TIMBER:
		base = PLAIN_STONE
	material.albedo_color = base * view.kit_tint.lerp(Color.WHITE, 0.6)
	material.roughness = 1.0
	return material

## The texel of a kit's colour map its walls are mostly drawn in, found by weighing every
## triangle of the wall piece by its area. A ceiling is given that one texel everywhere and
## so comes out exactly the colour of the walls under it, through the same material.
static func swatch(family: String) -> Vector2:
	if _swatches.has(family):
		return _swatches[family]
	var found := Vector2(0.5, 0.5)
	var wall: Mesh = CaveKit.mesh("wall", family)
	if wall != null and wall.get_surface_count() > 0:
		var arrays: Array = GpuReadback.arrays(wall, 0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		if uvs is PackedVector2Array and not (uvs as PackedVector2Array).is_empty():
			var order: PackedInt32Array = indices if indices is PackedInt32Array else PackedInt32Array(range(points.size()))
			var weight: Dictionary[Vector2, float] = {}
			for t: int in range(0, order.size() - 2, 3):
				var a: Vector3 = points[order[t]]
				var area: float = (points[order[t + 1]] - a).cross(points[order[t + 2]] - a).length()
				var at: Vector2 = ((uvs as PackedVector2Array)[order[t]] * 64.0).floor() / 64.0 + Vector2(0.5, 0.5) / 64.0
				weight[at] = float(weight.get(at, 0.0)) + area
			var best: float = -1.0
			for at: Vector2 in weight:
				if weight[at] > best:
					best = weight[at]
					found = at
	_swatches[family] = found
	return found

## One triangle, seen from the side `toward` points to. Godot draws the face whose corners go
## round clockwise as the viewer sees them, so the corners are put in that order whichever
## way they were handed in, and the normal is the one facing the viewer.
static func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3,
		colour: Color, uv: Vector2) -> void:
	var normal: Vector3 = (b - a).cross(c - a)
	if normal.dot(toward) > 0.0:
		var swap: Vector3 = b
		b = c
		c = swap
		normal = -normal
	surface.set_normal(-normal.normalized())
	surface.set_color(colour)
	surface.set_uv(uv)
	for point: Vector3 in [a, b, c]:
		surface.add_vertex(point)

static func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		toward: Vector3, colour: Color, uv: Vector2) -> void:
	triangle(surface, a, b, c, toward, colour, uv)
	triangle(surface, a, c, d, toward, colour, uv)

## Carries the ceiling down the inside of any side whose wall stands lower than its edge.
##
## A room's sides are not all built alike: a building's walls are the kit's, four units tall,
## but a side onto a terrace or a yard can be a low wall of boxes or a run of boulders, and
## a ceiling hung under the tall walls left the sky showing over the low one. The skirt is
## the same stuff as the ceiling, so it reads as the ceiling coming down to meet the wall.
##
## The skirts are worked out in the room's own frame and the mesh is turned by the room, so
## each is turned back here into the mesh's frame.
static func add_skirts(surface: SurfaceTool, plan: Dictionary, uv: Vector2) -> void:
	var skirts: Array = plan.get("skirts", [])
	if skirts.is_empty():
		return
	var half: float = Grid.SIZE / 2.0
	var back := Basis(Vector3.UP, -float(plan["turn"]) * PI / 2.0)
	var kind: String = str(plan["kind"])
	var top: float = float(plan["edge"]) - (DROOP if kind == ROCK else 0.0) + 0.05
	var colour: Color = BEAM if kind == TIMBER else Color(0.8, 0.8, 0.8)
	var tex: Vector2 = Vector2.ZERO if kind == TIMBER else uv
	for side: int in range(mini(4, skirts.size())):
		var bottom: float = float(skirts[side])
		var tops: Array = plan.get("tops", [])
		if side < tops.size():
			top = maxf(top, float(tops[side]) + 0.05)
		if bottom < 0.0 or bottom >= top:
			continue
		var normal: Vector3 = (back * NORMALS[side]).round()
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var plane: Vector3 = normal * (half - 0.02)
		var a: Vector3 = plane - tangent * half
		var b: Vector3 = plane + tangent * half
		if bool(plan.get("unseen", false)):
			# The dark over a way into a lit room: faint at its foot, black by half its height.
			var mid: float = minf(bottom + 2.0, lerpf(bottom, top, 0.5))
			toned_quad(surface, b + Vector3.UP * bottom, a + Vector3.UP * bottom, a + Vector3.UP * mid, b + Vector3.UP * mid,
				UNSEEN_SHEET.lerp(Color.WHITE, 0.12), UNSEEN_SHEET, tex)
			quad(surface, a + Vector3.UP * mid, b + Vector3.UP * mid, b + Vector3.UP * top, a + Vector3.UP * top, -normal, UNSEEN_SHEET, tex)
			continue
		quad(surface, a + Vector3.UP * bottom, b + Vector3.UP * bottom, b + Vector3.UP * top,
			a + Vector3.UP * top, -normal, colour, tex)
		# Under a painted vault a tall skirt read as a plain grey band between the walls and the picture (FEAT.285,
		# 2026-12-01): a cornice at the wall's top and one under the springing make it a frieze of the walls' stone.
		if bool(plan.get("painted", false)) and top - bottom > CORNICE_FROM:
			add_ledge(surface, a, b, normal, bottom, 0.22, 0.3, colour.darkened(0.28), tex)
			add_ledge(surface, a, b, normal, top - 0.32, 0.32, 0.26, colour.darkened(0.28), tex)

## How tall a painted vault's skirt must be before it gets its cornices (add_skirts()).
const CORNICE_FROM: float = 1.2

## A moulded ledge along a skirt's foot: `depth` out from the wall into the room, `height` tall from `y`, its front
## and its top and underside (the ends are hidden in the corners where two ledges meet).
static func add_ledge(surface: SurfaceTool, a: Vector3, b: Vector3, normal: Vector3, y: float, depth: float,
		height: float, colour: Color, tex: Vector2) -> void:
	var inward: Vector3 = -normal * depth
	var low: Vector3 = Vector3.UP * y
	var high: Vector3 = Vector3.UP * (y + height)
	quad(surface, a + inward + low, b + inward + low, b + inward + high, a + inward + high, -normal, colour, tex)
	quad(surface, a + high, b + high, b + inward + high, a + inward + high, Vector3.UP, colour.lightened(0.08), tex)
	quad(surface, a + low, b + low, b + inward + low, a + inward + low, Vector3.DOWN, colour.darkened(0.2), tex)

## A number between -1 and 1 that is the same every time for the same arguments.
static func lattice(seed: int, x: int, z: int) -> float:
	return float(posmod(hash(Vector3i(seed, x, z)), 20001)) / 10000.0 - 1.0

## Smooth noise over the room, one value every `cell` units.
static func noise(seed: int, x: float, z: float, cell: float) -> float:
	var fx: float = x / cell
	var fz: float = z / cell
	var ix: int = floori(fx)
	var iz: int = floori(fz)
	var tx: float = smoothstep(0.0, 1.0, fx - ix)
	var tz: float = smoothstep(0.0, 1.0, fz - iz)
	return lerpf(lerpf(lattice(seed, ix, iz), lattice(seed, ix + 1, iz), tx),
		lerpf(lattice(seed, ix, iz + 1), lattice(seed, ix + 1, iz + 1), tx), tz)

## What lies along a side of the mesh, WALL where the plan does not say.
static func side_of(plan: Dictionary, side: int) -> String:
	var sides: Array = plan.get("sides", [])
	return str(sides[side]) if side < sides.size() else WALL

## Whether the ceiling runs on across a side of the mesh into the same ceiling next door (plan_for()).
static func side_runs_on(plan: Dictionary, side: int) -> bool:
	var through: Array = plan.get("through", [])
	return side_of(plan, side) == OPEN and side < through.size() and bool(through[side])

## Whether the opening for a way up reaches a side of the mesh, and so replaces that stretch of
## whatever closes the side with the shaft's own wall.
static func hole_touches(hole: Rect2, side: int) -> bool:
	if not hole.has_area():
		return false
	var half: float = Grid.SIZE / 2.0
	match side:
		0: return hole.position.x <= -half + 0.01
		1: return hole.position.y <= -half + 0.01
		2: return hole.end.x >= half - 0.01
		_: return hole.end.y >= half - 0.01

## The stretches along a side (as the coordinate running along it) that are not taken by the
## opening for a way up.
static func side_spans(hole: Rect2, side: int) -> Array[Vector2]:
	var half: float = Grid.SIZE / 2.0
	if not hole_touches(hole, side):
		return [Vector2(-half, half)]
	var from: float = hole.position.y if side % 2 == 0 else hole.position.x
	var to: float = hole.end.y if side % 2 == 0 else hole.end.x
	var spans: Array[Vector2] = []
	if from > -half + 0.01:
		spans.append(Vector2(-half, from))
	if to < half - 0.01:
		spans.append(Vector2(to, half))
	return spans

## A point on a side of the mesh, `along` the side, at `height`.
static func on_side(side: int, along: float, height: float) -> Vector3:
	var half: float = Grid.SIZE / 2.0
	match side:
		0: return Vector3(-half, height, along)
		1: return Vector3(along, height, -half)
		2: return Vector3(half, height, along)
		_: return Vector3(along, height, half)

## The parts of the rectangle [x0, x1] by [z0, z1] outside `hole`: itself when they do not
## meet, nothing when the hole covers it, and up to four pieces otherwise.
static func outside_of(x0: float, x1: float, z0: float, z1: float, hole: Rect2) -> Array[Rect2]:
	var whole := Rect2(x0, z0, x1 - x0, z1 - z0)
	if not hole.has_area() or not whole.intersects(hole):
		return [whole]
	var pieces: Array[Rect2] = []
	var hx0: float = maxf(hole.position.x, x0)
	var hx1: float = minf(hole.end.x, x1)
	var hz0: float = maxf(hole.position.y, z0)
	var hz1: float = minf(hole.end.y, z1)
	if hx0 > x0 + 0.001:
		pieces.append(Rect2(x0, z0, hx0 - x0, z1 - z0))
	if hx1 < x1 - 0.001:
		pieces.append(Rect2(hx1, z0, x1 - hx1, z1 - z0))
	if hz0 > z0 + 0.001:
		pieces.append(Rect2(hx0, z0, hx1 - hx0, hz0 - z0))
	if hz1 < z1 - 0.001:
		pieces.append(Rect2(hx0, hz1, hx1 - hx0, z1 - hz1))
	return pieces

## The underside of a rock ceiling at a point of the room, in the mesh's frame.
##
## Humped and broken up in the middle and at the room's height along every side. At a wall it
## comes down into the wall, and over an opening with nothing roofed beyond it lower still, as
## a cave's mouth is; over an opening onto a room with a ceiling it stays at the room's height
## the whole way along, which is where the next room's ceiling meets it.
static func rock_height(plan: Dictionary, x: float, z: float) -> float:
	var half: float = Grid.SIZE / 2.0
	var u: float = clampf(x / half, -1.0, 1.0)
	var v: float = clampf(z / half, -1.0, 1.0)
	var own_band: float = smoothstep(0.0, 1.0, clampf((1.0 - maxf(absf(u), absf(v))) / DROOP_REACH, 0.0, 1.0))
	var band: float = own_band
	var dome: float = pow((1.0 - u * u) * (1.0 - v * v), 0.7)
	# One of a hall's rooms (hall_of()): the dome is the hall's, and it comes down to the edge only at the sides that are
	# not onto the hall's other rooms; the roughness stays each room's own and dies at every side, so the rooms meet.
	var hall: Rect2 = plan.get("hall", Rect2())
	if hall.has_area():
		var hu: float = clampf((x - hall.get_center().x) / (hall.size.x / 2.0), -1.0, 1.0)
		var hv: float = clampf((z - hall.get_center().y) / (hall.size.y / 2.0), -1.0, 1.0)
		dome = pow((1.0 - hu * hu) * (1.0 - hv * hv), 0.7)
		var nearest: float = 2.0
		var from_sides: Array[float] = [1.0 + u, 1.0 + v, 1.0 - u, 1.0 - v]
		for side: int in range(4):
			if not side_runs_on(plan, side):
				nearest = minf(nearest, from_sides[side])
		band = smoothstep(0.0, 1.0, clampf(nearest / DROOP_REACH, 0.0, 1.0))
	var seed: int = int(plan["variant"]) * 7919 + 17
	var rise: float = float(plan["rise"])
	# As rough as the highest cave the rules give and no rougher: a hand's rise (a colossus' hall) is high, not wild.
	var rough: float = noise(seed, x, z, 4.5) * (0.35 + 0.12 * minf(rise, float(LARGE_RISE[ROCK]))) + noise(seed + 1, x, z, 1.7) * 0.22
	# How far from each side, as a share of half the room: west, north, east, south.
	var reach: Array[float] = [1.0 + u, 1.0 + v, 1.0 - u, 1.0 - v]
	var droop: float = 0.0
	var keep: float = 1.0
	for side: int in range(4):
		var near: float = 1.0 - smoothstep(0.0, 1.0, clampf(reach[side] / DROOP_REACH, 0.0, 1.0))
		match side_of(plan, side):
			WALL: droop = maxf(droop, near * DROOP)
			MOUTH: droop = maxf(droop, near * MOUTH_DROOP)
			_: keep = minf(keep, 1.0 - near)
	if str(plan["kind"]) == CUT:
		# Cut by hand: an even low arch from wall to wall, the pick's marks a hand deep. It comes down to its walls as the
		# rock does (droop), or it would stand a step over a cave's roof where the two meet across an open side.
		rough = noise(seed, x, z, 0.9) * 0.07 + noise(seed + 1, x, z, 2.6) * 0.05
	var height: float = float(plan["edge"]) - droop * keep + band * rise * dome + (own_band if hall.has_area() else band) * rough
	# Never up into a room overhead, however the rock would have gone.
	return minf(height, float(plan.get("cap", INF)))

## Where the grid of a rock ceiling runs across the room: evenly, with lines added along the
## edges of the opening for a way up so that no facet lies across it.
static func grid_lines(steps: int, from: float, to: float, cut: bool) -> PackedFloat32Array:
	var half: float = Grid.SIZE / 2.0
	var lines := PackedFloat32Array()
	for i: int in range(steps + 1):
		var at: float = -half + Grid.SIZE * i / steps
		if cut and i > 0 and i < steps and (absf(at - from) < 0.35 or absf(at - to) < 0.35):
			continue
		lines.append(at)
	if cut:
		for at: float in [from, to]:
			if absf(at) < half - 0.01:
				lines.append(at)
		lines.sort()
	return lines

## Faceted rock: a coarse grid with its corners pushed about, each face flat and shaded a
## little differently, and a few forms hanging from it.
static func build_rock(surface: SurfaceTool, plan: Dictionary, uv: Vector2) -> void:
	var hole: Rect2 = plan["hole"]
	var cut: bool = hole.has_area()
	var steps: int = 10
	var xs: PackedFloat32Array = grid_lines(steps, hole.position.x, hole.end.x, cut)
	var zs: PackedFloat32Array = grid_lines(steps, hole.position.y, hole.end.y, cut)
	var seed: int = int(plan["variant"]) * 7919 + 17
	var corners: Array[Array] = []
	var highest: float = -INF
	for i: int in range(xs.size()):
		var row: Array[Vector3] = []
		for j: int in range(zs.size()):
			var x: float = xs[i]
			var z: float = zs[j]
			# Inner corners wander so the facets are not a grid; the edge stays straight to
			# meet the walls and the next room, and so do the edges of an opening.
			var on_cut: bool = cut and (is_equal_approx(x, hole.position.x) or is_equal_approx(x, hole.end.x)
				or is_equal_approx(z, hole.position.y) or is_equal_approx(z, hole.end.y))
			if i > 0 and i < xs.size() - 1 and j > 0 and j < zs.size() - 1 and not on_cut:
				x += lattice(seed + 2, i, j) * minf(xs[i] - xs[i - 1], xs[i + 1] - xs[i]) * 0.3
				z += lattice(seed + 3, i, j) * minf(zs[j] - zs[j - 1], zs[j + 1] - zs[j]) * 0.3
			var point := Vector3(x, rock_height(plan, x, z), z)
			highest = maxf(highest, point.y)
			row.append(point)
		corners.append(row)
	for i: int in range(xs.size() - 1):
		for j: int in range(zs.size() - 1):
			var a: Vector3 = corners[i][j]
			var b: Vector3 = corners[i + 1][j]
			var c: Vector3 = corners[i + 1][j + 1]
			var d: Vector3 = corners[i][j + 1]
			if cut and hole.has_point(Vector2((xs[i] + xs[i + 1]) / 2.0, (zs[j] + zs[j + 1]) / 2.0)):
				continue
			var shade: float = 0.86 + 0.14 * (lattice(seed + 4, i, j) * 0.5 + 0.5)
			var other: float = 0.86 + 0.14 * (lattice(seed + 5, i, j) * 0.5 + 0.5)
			# Split along alternating diagonals, so the facets do not all lean one way.
			if (i + j) % 2 == 0:
				triangle(surface, a, b, c, Vector3.DOWN, Color(shade, shade, shade), uv)
				triangle(surface, a, c, d, Vector3.DOWN, Color(other, other, other), uv)
			else:
				triangle(surface, a, b, d, Vector3.DOWN, Color(shade, shade, shade), uv)
				triangle(surface, b, c, d, Vector3.DOWN, Color(other, other, other), uv)
	var cap: float = float(plan.get("cap", INF))
	# Over an opening with nothing roofed beyond it, the rock is faced: from outside, a face of
	# rock over a cave's mouth, not the edge of a sheet hanging in the air.
	var face_top: float = maxf(highest, minf(highest + FACE_OVER, cap))
	for side: int in range(4):
		if side_of(plan, side) != MOUTH:
			continue
		var line: Array[Vector3] = []
		if side % 2 == 0:
			for j: int in range(zs.size()):
				line.append(corners[0 if side == 0 else xs.size() - 1][j])
		else:
			for i: int in range(xs.size()):
				line.append(corners[i][0 if side == 1 else zs.size() - 1])
		face_side(surface, plan, side, line, face_top, Color(0.8, 0.8, 0.8), uv)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ceiling:%s:%d" % [plan["kind"], plan["variant"]])
	var count: int = 3 + int(plan["variant"]) % 3 + (3 if bool(plan["large"]) else 0)
	if str(plan["kind"]) == CUT:
		count = 0		# nothing hangs from a roof somebody cut
	for form: int in range(count):
		var at := Vector2(rng.randf_range(-5.5, 5.5), rng.randf_range(-5.5, 5.5))
		if cut and hole.grow(1.0).has_point(at):
			continue
		var top: float = rock_height(plan, at.x, at.y)
		var reach: float = minf(rng.randf_range(0.7, 1.7) * (1.6 if bool(plan["large"]) else 1.0), top - LOWEST_TIP)
		if reach < 0.3:
			continue
		hanging_rock(surface, Vector3(at.x, top, at.y), rng.randf_range(0.5, 1.0), reach, rng, uv, cap)
		# Often a smaller one beside it: rock hangs in clusters.
		if rng.randf() < 0.6:
			var near: Vector2 = at + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2))
			if cut and hole.grow(0.6).has_point(near):
				continue
			var near_top: float = rock_height(plan, near.x, near.y)
			var near_reach: float = minf(reach * rng.randf_range(0.35, 0.7), near_top - LOWEST_TIP)
			if near_reach >= 0.25:
				hanging_rock(surface, Vector3(near.x, near_top, near.y), rng.randf_range(0.2, 0.45), near_reach, rng, uv, cap)
	if cut:
		var walls: Array[Array] = []
		# The shaft's foot follows the grid lines along the opening's edges, which is where the
		# facets beside it end.
		for side: int in range(4):
			var foot: Array[Vector3] = []
			var fixed: float = [hole.position.x, hole.position.y, hole.end.x, hole.end.y][side]
			var lines: PackedFloat32Array = zs if side % 2 == 0 else xs
			var lo: float = hole.position.y if side % 2 == 0 else hole.position.x
			var hi: float = hole.end.y if side % 2 == 0 else hole.end.x
			for at: float in lines:
				if at < lo - 0.001 or at > hi + 0.001:
					continue
				var p: Vector3 = Vector3(fixed, 0.0, at) if side % 2 == 0 else Vector3(at, 0.0, fixed)
				p.y = rock_height(plan, p.x, p.z)
				foot.append(p)
			walls.append(foot)
		add_shaft(surface, plan, walls, Color(0.8, 0.8, 0.8), uv)

## A face closing a side of the ceiling from outside, from the line along which the ceiling
## meets that side up to `top`, except where the opening for a way up takes the side.
static func face_side(surface: SurfaceTool, plan: Dictionary, side: int, line: Array[Vector3], top: float,
		colour: Color, uv: Vector2) -> void:
	var outward: Vector3 = NORMALS[side]
	var hole: Rect2 = plan["hole"]
	for k: int in range(line.size() - 1):
		var a: Vector3 = line[k]
		var b: Vector3 = line[k + 1]
		var middle: float = (a.z + b.z) / 2.0 if side % 2 == 0 else (a.x + b.x) / 2.0
		var free: bool = false
		for span: Vector2 in side_spans(hole, side):
			free = free or (middle > span.x and middle < span.y)
		if not free:
			continue
		quad(surface, a + Vector3.DOWN * 0.02, b + Vector3.DOWN * 0.02, Vector3(b.x, top, b.z), Vector3(a.x, top, a.z),
			outward, colour, uv)

## Lines the opening for a way up with walls in the ceiling's own stuff, rising from where the
## ceiling ends round the opening to a cap, so the stairs lead up into stone and not into the
## dark where no room is drawn. `feet` are the points along each edge of the opening (west,
## north, east, south) where the ceiling meets it. An edge lying on a side of the room is also
## faced outward, since the rooms beside it can see it.
static func add_shaft(surface: SurfaceTool, plan: Dictionary, feet: Array[Array], colour: Color, uv: Vector2) -> void:
	var hole: Rect2 = plan["hole"]
	var half: float = Grid.SIZE / 2.0
	var highest: float = -INF
	for foot: Array in feet:
		for point: Vector3 in foot:
			highest = maxf(highest, point.y)
	var cap: float = float(plan.get("cap", INF))
	var top: float = highest + SHAFT_RISE if cap == INF else maxf(cap, highest + 0.3)
	var inward: Array[Vector3] = [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	for side: int in range(4):
		var foot: Array = feet[side]
		var fixed: float = [hole.position.x, hole.position.y, hole.end.x, hole.end.y][side]
		var outer: bool = absf(fixed) >= half - 0.01
		for k: int in range(foot.size() - 1):
			var a: Vector3 = foot[k]
			var b: Vector3 = foot[k + 1]
			var a0 := Vector3(a.x, a.y - 0.06, a.z)
			var b0 := Vector3(b.x, b.y - 0.06, b.z)
			var a1 := Vector3(a.x, top, a.z)
			var b1 := Vector3(b.x, top, b.z)
			# A shade under the ceiling, and the cap a shade under that, the way light from the
			# room below falls off in a shaft; never so dark that it reads as a hole.
			quad(surface, a0, b0, b1, a1, inward[side], colour * 0.95, uv)
			if outer:
				quad(surface, a0, b0, b1, a1, -inward[side], colour * 0.95, uv)
	var x0: float = hole.position.x
	var x1: float = hole.end.x
	var z0: float = hole.position.y
	var z1: float = hole.end.y
	quad(surface, Vector3(x0, top, z0), Vector3(x1, top, z0), Vector3(x1, top, z1), Vector3(x0, top, z1),
		Vector3.DOWN, colour * 0.85, uv)

## A rough cone of rock hanging from the ceiling at `root`, its base sunk into the rock, but
## never above `cap`.
static func hanging_rock(surface: SurfaceTool, root: Vector3, radius: float, reach: float,
		rng: RandomNumberGenerator, uv: Vector2, cap: float = INF) -> void:
	var sunk: float = clampf(cap - root.y, 0.0, 0.35)
	var sides: int = 6
	var ring: Array[Vector3] = []
	var turn: float = rng.randf() * TAU
	for k: int in range(sides):
		var angle: float = turn + TAU * k / sides
		var r: float = radius * rng.randf_range(0.75, 1.15)
		ring.append(root + Vector3(cos(angle) * r, sunk, sin(angle) * r))
	# A second ring part-way down, narrower and pushed off true, so the form bends like
	# something that dripped rather than a traffic cone.
	var waist: Array[Vector3] = []
	var lean := Vector3(rng.randf_range(-0.15, 0.15), 0.0, rng.randf_range(-0.15, 0.15))
	for k: int in range(sides):
		var outward: Vector3 = ring[k] - root
		outward.y = 0.0
		waist.append(root + outward * 0.45 + lean + Vector3.DOWN * reach * 0.45)
	var tip: Vector3 = root + lean * 2.0 + Vector3.DOWN * reach
	for k: int in range(sides):
		var n: int = (k + 1) % sides
		var shade: float = rng.randf_range(0.78, 0.95)
		var colour := Color(shade, shade, shade)
		var out_upper: Vector3 = ((ring[k] + ring[n]) / 2.0 - root) * Vector3(1, 0, 1) + Vector3.DOWN * 0.2
		quad(surface, ring[k], ring[n], waist[n], waist[k], out_upper, colour, uv)
		var out_lower: Vector3 = ((waist[k] + waist[n]) / 2.0 - root) * Vector3(1, 0, 1) + Vector3.DOWN * 0.3
		triangle(surface, waist[k], waist[n], tip, out_lower, colour * 0.95, uv)

## The underside of a vault across the room: at the edge at the walls, at the crown over the
## middle, and steep near the walls the way a vault springs from them.
static func vault_height(plan: Dictionary, across: float) -> float:
	# The vault runs along the mesh's own x: across it is z, in the room's width or its hall's (profile()).
	return profile(float(plan["edge"]), float(plan["rise"]), plan.get("hall", Rect2()), 0, 0.0, across)

## How many courses of blocks a vault is laid in, across the room.
const COURSES: int = 12

## The underside of a vault as it is built: straight across each course between the heights at
## its two edges, which is where a shaft's foot has to meet it.
static func course_height(plan: Dictionary, across: float) -> float:
	var half: float = Grid.SIZE / 2.0
	var width: float = Grid.SIZE / COURSES
	var course: int = clampi(floori((across + half) / width), 0, COURSES - 1)
	var z0: float = -half + width * course
	return lerpf(vault_height(plan, z0), vault_height(plan, z0 + width), (across - z0) / width)

## A barrel vault of dressed blocks laid in courses, with ribs across it.
##
## The vault runs along the mesh's own X, which its room turns to run along the way the room is
## open. Each course is a strip across it, broken into blocks with the joints staggered course
## to course; the blocks stand a hair proud of a darker bed, which is what draws the mortar
## between them. An opening for a way up is cut out of the courses exactly, block by block, so
## the vault runs whole up to the shaft round it.
static func build_vault(surface: SurfaceTool, plan: Dictionary, uv: Vector2, stone: SurfaceTool = null) -> void:
	var hole: Rect2 = plan["hole"]
	var half: float = Grid.SIZE / 2.0
	var block: float = 2.0
	var joint: float = 0.05
	var seed: int = int(plan["variant"]) * 104729 + 3
	var bed := Color(0.55, 0.55, 0.55)
	var edge: float = float(plan["edge"])
	var crown: float = maxf(vault_height(plan, 0.0), maxf(vault_height(plan, -half), vault_height(plan, half)))
	# A painted vault (`stone` given: build()): its panels one smooth plaster course after another, the picture over them
	# (ceiling_art()); its ends, faces and ribs go to `stone`.
	if stone != null:
		for course: int in range(COURSES):
			var z0: float = -half + Grid.SIZE * course / COURSES
			var z1: float = -half + Grid.SIZE * (course + 1) / COURSES
			for piece: Rect2 in outside_of(-half, half, z0, z1, hole):
				strip(surface, piece, z0, vault_height(plan, z0), z1, vault_height(plan, z1), Color.WHITE, uv)
		surface = stone
	for course: int in range(COURSES if stone == null else 0):
		var z0: float = -half + Grid.SIZE * course / COURSES
		var z1: float = -half + Grid.SIZE * (course + 1) / COURSES
		var h0: float = vault_height(plan, z0)
		var h1: float = vault_height(plan, z1)
		var stagger: float = block / 2.0 if course % 2 == 1 else 0.0
		var x: float = -half - stagger
		var index: int = 0
		while x < half:
			var x0: float = maxf(x, -half)
			var x1: float = minf(x + block, half)
			x += block
			index += 1
			if x1 - x0 < 0.05:
				continue
			# The bed behind the block, filling the joints.
			for piece: Rect2 in outside_of(x0, x1, z0, z1, hole):
				strip(surface, piece, z0, h0 + 0.05, z1, h1 + 0.05, bed, uv)
			var shade: float = 0.84 + 0.18 * (lattice(seed, course, index) * 0.5 + 0.5)
			var sink: float = 0.03 * (lattice(seed + 1, course, index) * 0.5 + 0.5)
			var bz0: float = z0 + joint
			var bz1: float = z1 - joint
			var bh0: float = vault_height(plan, bz0) - sink
			var bh1: float = vault_height(plan, bz1) - sink
			for piece: Rect2 in outside_of(x0 + joint, x1 - joint, bz0, bz1, hole):
				strip(surface, piece, bz0, bh0, bz1, bh1, Color(shade, shade, shade), uv)
	# The ends of the vault. Against a wall, a wall of its own above the room's walls, or a look
	# along the hall saw out over the top of the far wall into nothing. Over an opening onto
	# the same vault next door, nothing: the vault runs on. Over an opening onto a room roofed
	# some other way, the same end wall standing on the edge the two ceilings share, where the
	# other ceiling meets it. Over an opening onto nothing roofed, the end wall and a face on its
	# outside, so from outside it is a wall over the opening and not a vault seen through.
	var end_colour := Color(0.78, 0.78, 0.78)
	var through: Array = plan.get("through", [])
	for side: int in [0, 2]:
		var state: String = side_of(plan, side)
		if state == OPEN and side < through.size() and bool(through[side]):
			continue
		var end: float = -half if side == 0 else half
		var low: float = edge - 0.3 if state == WALL else edge
		for s: int in range(COURSES):
			var z0: float = -half + Grid.SIZE * s / COURSES
			var z1: float = -half + Grid.SIZE * (s + 1) / COURSES
			if not spans_hold(side_spans(hole, side), (z0 + z1) / 2.0):
				continue
			quad(surface, Vector3(end, low, z0), Vector3(end, low, z1),
				Vector3(end, vault_height(plan, z1) + 0.05, z1), Vector3(end, vault_height(plan, z0) + 0.05, z0),
				Vector3(-signf(end), 0.0, 0.0), end_colour, uv)
	for side: int in range(4):
		if side_of(plan, side) != MOUTH:
			continue
		var line: Array[Vector3] = []
		for k: int in range(COURSES + 1):
			line.append(on_side(side, -half + Grid.SIZE * k / COURSES, edge))
		face_side(surface, plan, side, line, crown + FACE_OVER, end_colour, uv)
	# Ribs across the vault, heavier in a great hall, and one at each end where the vault
	# meets its end walls or the next bay.
	var large: bool = bool(plan["large"])
	var width: float = 0.8 if large else 0.55
	var depth: float = 0.4 if large else 0.26
	var rib_colour := Color(0.97, 0.97, 0.97)
	var ribs: Array[float] = [-half + width / 2.0, -4.0, 0.0, 4.0, half - width / 2.0]
	if stone != null:
		# A painted vault's bays are wide, as the look study drew them: broad stone arches at the room's ends and middle,
		# the picture between them.
		width = 0.9
		depth = 0.35
		ribs = [-half + width / 2.0, 0.0, half - width / 2.0]
	for rib_x: float in ribs:
		var l: float = rib_x - width / 2.0
		var r: float = rib_x + width / 2.0
		var crossed: bool = hole.has_area() and r > hole.position.x and l < hole.end.x
		var segments: int = COURSES
		for s: int in range(segments):
			var z0: float = -half + Grid.SIZE * s / segments
			var z1: float = -half + Grid.SIZE * (s + 1) / segments
			var runs: Array[Vector2] = [Vector2(z0, z1)]
			if crossed:
				runs.clear()
				if z0 < hole.position.y:
					runs.append(Vector2(z0, minf(z1, hole.position.y)))
				if z1 > hole.end.y:
					runs.append(Vector2(maxf(z0, hole.end.y), z1))
			for run: Vector2 in runs:
				if run.y - run.x < 0.01:
					continue
				var h0: float = vault_height(plan, run.x) - 0.02
				var h1: float = vault_height(plan, run.y) - 0.02
				quad(surface, Vector3(l, h0 - depth, run.x), Vector3(r, h0 - depth, run.x),
					Vector3(r, h1 - depth, run.y), Vector3(l, h1 - depth, run.y), Vector3.DOWN, rib_colour, uv)
				quad(surface, Vector3(l, h0, run.x), Vector3(l, h0 - depth, run.x),
					Vector3(l, h1 - depth, run.y), Vector3(l, h1, run.y), Vector3.LEFT, rib_colour * 0.9, uv)
				quad(surface, Vector3(r, h0, run.x), Vector3(r, h0 - depth, run.x),
					Vector3(r, h1 - depth, run.y), Vector3(r, h1, run.y), Vector3.RIGHT, rib_colour * 0.9, uv)
				# A rib cut by the shaft is closed where it is cut.
				for cut: float in [run.x, run.y]:
					if crossed and (is_equal_approx(cut, hole.position.y) or is_equal_approx(cut, hole.end.y)):
						var h: float = vault_height(plan, cut) - 0.02
						var toward: Vector3 = Vector3.BACK if is_equal_approx(cut, hole.position.y) else Vector3.FORWARD
						quad(surface, Vector3(l, h, cut), Vector3(r, h, cut), Vector3(r, h - depth, cut),
							Vector3(l, h - depth, cut), toward, rib_colour * 0.85, uv)
	add_springing_ribs(surface, plan, uv, width, depth, rib_colour)
	if hole.has_area():
		add_shaft(surface, plan, vault_feet(plan, hole), end_colour, uv)

## A rib along each side a vault springs from where that side is open onto a room with a ceiling of its
## own. Two vaults side by side met there in a steep, dark valley down to the springing line, with nothing
## under it; the rib fills the foot of the valley and marks the line the two rest on, as an arcade's beam
## does. From the rib's inner edge a haunch slopes on up into the vault and takes the rest of the valley
## away. It was dropped for a while as a flat slab hiding the vault; the user compared the rib alone with
## the rib and haunch in Moria's Central Gathering Hall and chose the rib and haunch (2026-09-30). Each
## room lays its half, which meet on the edge they share; the outer face and the ends close it where the
## room beside has no rib of its own, a timber ceiling or rock.
static func add_springing_ribs(surface: SurfaceTool, plan: Dictionary, uv: Vector2, width: float, depth: float,
		colour: Color) -> void:
	var half: float = Grid.SIZE / 2.0
	var hole: Rect2 = plan["hole"]
	var edge: float = float(plan["edge"])
	var low: float = edge - depth
	var reach: float = width * 0.8
	# From the rib's inner edge a haunch slopes up into the vault, so what is left of the valley over the
	# rib is a slope lit as the vault is, not a steep face in shadow.
	var haunch: float = reach + width
	for side: int in [1, 3]:
		if side_of(plan, side) != OPEN or side_runs_on(plan, side):
			continue
		var outer: float = -half if side == 1 else half
		var inner: float = outer - signf(outer) * reach
		var far: float = outer - signf(outer) * haunch
		var top: float = vault_height(plan, far) + 0.02
		var inward := Vector3(0.0, 0.0, -signf(outer))
		for span: Vector2 in side_spans(hole, side):
			var a: float = span.x
			var b: float = span.y
			quad(surface, Vector3(a, low, outer), Vector3(b, low, outer), Vector3(b, low, inner), Vector3(a, low, inner),
				Vector3.DOWN, colour, uv)
			quad(surface, Vector3(a, low, inner), Vector3(b, low, inner), Vector3(b, top, far), Vector3(a, top, far),
				inward + Vector3.DOWN, colour * 0.92, uv)
			quad(surface, Vector3(a, low, outer), Vector3(b, low, outer), Vector3(b, edge, outer), Vector3(a, edge, outer),
				-inward, colour * 0.9, uv)
			for end: float in [a, b]:
				var toward := Vector3(signf(end - (a + b) / 2.0), 0.0, 0.0)
				quad(surface, Vector3(end, low, outer), Vector3(end, low, inner), Vector3(end, top, far),
					Vector3(end, edge, outer), toward, colour * 0.85, uv)

## Whether `at` lies in one of `spans`.
static func spans_hold(spans: Array[Vector2], at: float) -> bool:
	for span: Vector2 in spans:
		if at > span.x and at < span.y:
			return true
	return false

## Where a vault meets the edges of an opening cut in it: along the vault at one height, and
## across it at every joint between courses, which is where the built vault bends.
static func vault_feet(plan: Dictionary, hole: Rect2) -> Array[Array]:
	var half: float = Grid.SIZE / 2.0
	var width: float = Grid.SIZE / COURSES
	var across: PackedFloat32Array = [hole.position.y]
	for k: int in range(1, COURSES):
		var at: float = -half + width * k
		if at > hole.position.y + 0.01 and at < hole.end.y - 0.01:
			across.append(at)
	across.append(hole.end.y)
	var feet: Array[Array] = []
	for side: int in range(4):
		var foot: Array[Vector3] = []
		if side % 2 == 0:
			var x: float = hole.position.x if side == 0 else hole.end.x
			for z: float in across:
				foot.append(Vector3(x, course_height(plan, z), z))
		else:
			var z: float = hole.position.y if side == 1 else hole.end.y
			var h: float = course_height(plan, z)
			foot.append(Vector3(hole.position.x, h, z))
			foot.append(Vector3(hole.end.x, h, z))
		feet.append(foot)
	return feet

## A flat piece of a strip laid across the room from height `h0` at `z0` to `h1` at `z1`,
## covering `piece` of it, seen from below.
static func strip(surface: SurfaceTool, piece: Rect2, z0: float, h0: float, z1: float, h1: float,
		colour: Color, uv: Vector2) -> void:
	var a: float = lerpf(h0, h1, (piece.position.y - z0) / (z1 - z0))
	var b: float = lerpf(h0, h1, (piece.end.y - z0) / (z1 - z0))
	quad(surface, Vector3(piece.position.x, a, piece.position.y), Vector3(piece.end.x, a, piece.position.y),
		Vector3(piece.end.x, b, piece.end.y), Vector3(piece.position.x, b, piece.end.y), Vector3.DOWN, colour, uv)

## Boards on beams.
##
## The boards run along the mesh's own X, two units long with their ends staggered, over a
## dark bed that shows between them; the beams run across them underneath, every four units.
## Over an opening with nothing roofed beyond it, a board faces the edge.
static func build_timber(surface: SurfaceTool, plan: Dictionary) -> void:
	var hole: Rect2 = plan["hole"]
	var half: float = Grid.SIZE / 2.0
	var edge: float = float(plan["edge"])
	var seed: int = int(plan["variant"]) * 6007 + 11
	var width: float = 0.8
	var length: float = 2.0
	var gap: float = 0.025
	var planks: int = int(Grid.SIZE / width)
	for p: int in range(planks):
		var z0: float = -half + p * width
		var z1: float = z0 + width
		var stagger: float = float(posmod(p * 7 + int(plan["variant"]) * 3, 4)) * length / 4.0
		var x: float = -half - stagger
		var index: int = 0
		while x < half:
			var x0: float = maxf(x, -half)
			var x1: float = minf(x + length, half)
			x += length
			index += 1
			if x1 - x0 < 0.05:
				continue
			for piece: Rect2 in outside_of(x0, x1, z0, z1, hole):
				strip(surface, piece, z0, edge + 0.03, z1, edge + 0.03, GAP, Vector2.ZERO)
			var shade: float = 0.82 + 0.26 * (lattice(seed, p, index) * 0.5 + 0.5)
			for piece: Rect2 in outside_of(x0 + gap, x1 - gap, z0 + gap, z1 - gap, hole):
				strip(surface, piece, z0, edge, z1, edge, BOARD * shade, Vector2.ZERO)
	var beam_width: float = 0.42
	var beam_depth: float = 0.48
	for beam: int in range(4):
		var bx: float = -6.0 + beam * 4.0
		var l: float = bx - beam_width / 2.0
		var r: float = bx + beam_width / 2.0
		var shade: float = 0.85 + 0.2 * (lattice(seed + 1, beam, 0) * 0.5 + 0.5)
		var colour: Color = BEAM * shade
		var bottom: float = edge - beam_depth
		var crossed: bool = hole.has_area() and r > hole.position.x and l < hole.end.x
		for s: int in range(16):
			var z0: float = -half + s
			var z1: float = z0 + 1.0
			var runs: Array[Vector2] = [Vector2(z0, z1)]
			if crossed:
				runs.clear()
				if z0 < hole.position.y:
					runs.append(Vector2(z0, minf(z1, hole.position.y)))
				if z1 > hole.end.y:
					runs.append(Vector2(maxf(z0, hole.end.y), z1))
			for run: Vector2 in runs:
				if run.y - run.x < 0.01:
					continue
				quad(surface, Vector3(l, bottom, run.x), Vector3(r, bottom, run.x),
					Vector3(r, bottom, run.y), Vector3(l, bottom, run.y), Vector3.DOWN, colour, Vector2.ZERO)
				quad(surface, Vector3(l, edge, run.x), Vector3(l, bottom, run.x),
					Vector3(l, bottom, run.y), Vector3(l, edge, run.y), Vector3.LEFT, colour * 0.85, Vector2.ZERO)
				quad(surface, Vector3(r, edge, run.x), Vector3(r, bottom, run.x),
					Vector3(r, bottom, run.y), Vector3(r, edge, run.y), Vector3.RIGHT, colour * 0.85, Vector2.ZERO)
				# A beam cut by the shaft, or ending at a side, is closed at its end: over an
				# opening its end is seen from the next room. Over an opening onto a timber ceiling
				# whose beams run on from these it is not ended at all (plan_for()).
				for cut: float in [run.x, run.y]:
					var at_hole: bool = crossed and (is_equal_approx(cut, hole.position.y) or is_equal_approx(cut, hole.end.y))
					var at_side: bool = absf(cut) >= half - 0.01
					if at_side and not at_hole and side_runs_on(plan, 1 if cut < 0.0 else 3):
						continue
					if at_hole or at_side:
						var toward: Vector3 = Vector3.BACK if (at_hole and is_equal_approx(cut, hole.position.y)) \
							or (not at_hole and cut > 0.0) else Vector3.FORWARD
						quad(surface, Vector3(l, edge, cut), Vector3(r, edge, cut), Vector3(r, bottom, cut),
							Vector3(l, bottom, cut), toward, colour * 0.75, Vector2.ZERO)
	for side: int in range(4):
		if side_of(plan, side) != MOUTH:
			continue
		for span: Vector2 in side_spans(hole, side):
			var a: Vector3 = on_side(side, span.x, edge - 0.25)
			var b: Vector3 = on_side(side, span.y, edge - 0.25)
			var up := Vector3.UP * 0.6
			quad(surface, a, b, b + up, a + up, NORMALS[side], BEAM * 0.9, Vector2.ZERO)
			quad(surface, a, b, b + up, a + up, -NORMALS[side], BEAM * 0.8, Vector2.ZERO)
	if hole.has_area():
		var feet: Array[Array] = []
		for side: int in range(4):
			var fixed: float = [hole.position.x, hole.position.y, hole.end.x, hole.end.y][side]
			var foot: Array[Vector3] = []
			if side % 2 == 0:
				foot.append(Vector3(fixed, edge, hole.position.y))
				foot.append(Vector3(fixed, edge, hole.end.y))
			else:
				foot.append(Vector3(hole.position.x, edge, fixed))
				foot.append(Vector3(hole.end.x, edge, fixed))
			feet.append(foot)
		add_shaft(surface, plan, feet, BOARD * 1.2, Vector2.ZERO)
