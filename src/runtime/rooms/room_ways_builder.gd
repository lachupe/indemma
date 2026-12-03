class_name RoomWaysBuilder
extends RefCounted

# How a way up or down is built: its meshes, its materials and the climb played on a figure that
# takes it. What a way is, where it stands and the route along it are rules, and stay in RoomWays
# (src/shared/map/room_ways.gd), which the model reads; this half takes the room's view, the cave kit
# and the figures, so that the rules no longer reach the builders
# (docs/current/architecture.md, "Split files"). Moved as it was; RoomWays keeps one-line forwarders for one round.

## Muted colours, washed by the region in the material; wood, rope and stone are WayPalette, the one palette of every way.
const WOOD := WayPalette.WOOD
const WOOD_DARK := WayPalette.WOOD_DARK
const ROPE := WayPalette.ROPE
const BARK := Color(0.33, 0.27, 0.21)
const LEAF := Color(0.22, 0.26, 0.19)
const EARTH := Color(0.38, 0.33, 0.26)
const ROCK := Color(0.38, 0.37, 0.36)
const STONE := WayPalette.STONE
const IRON := Color(0.24, 0.24, 0.25)
## The arrow on the floor at a way's mouth (WayMouth.arrow()): the pale of the glyph over it (MapRoomView.way_arrow()).
const ARROW := Color(0.8, 0.78, 0.62)
## The tread of a ledge worn by feet, and steps hewn in its rock, as shades of the rock they are cut in.
const WORN := Color(0.8, 0.75, 0.66)
const HEWN := Color(1.0, 0.98, 0.94)
## The boulders a ledge's talus and the rim of its face are drawn from: NatureKit.BANK_ROCKS without its slabs, cobbles,
## outcrops and standing stones, which are squared or stand like stumps and read as masonry.
const LEDGE_ROCKS: Array[String] = ["boulder", "rock", "rock_c", "rock_f", "boulder_round_a", "boulder_round_b"]
## How far the normal a ledge's rock is lit by leans at most, as the tangent of its tilt: the land's own
## (slope_light.gdshaderinc's SLOPE_SUN_LEAN, 40 degrees), so that a side turned from the sun is a shade darker as a
## mountain's is, not near black.
const LIT_LEAN: float = 0.8391
## The same for the rock of a path along a flank (Mesher.ledge_path(), round 4): 24 degrees. Its talus looks along
## the face, not the way the face looks, and lit as steeply as the face it stood a shade darker than the face it
## climbs wherever it was turned from the sun.
const TALUS_LEAN: float = 0.45
## The flat pieces of the kit a bank's rough steps are laid from (dress_bank()).
const BANK_STEPS: Array[String] = ["rock_flat", "grey_slab", "rock_small_flat"]

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

static var _meshes: Dictionary = {}

## The way materials that are rock or stone: a model in one of them is drawn as the walls' rock in a cave (build()).
const ROCK_MATERIALS: Array[String] = ["stone", "rock"]

## The library clip played while climbing: a pull-up that ends where it starts, so that it loops.
const CLIMB_CLIP: String = "ClimbUp_1m"

## Steps in a straight flight of one storey.
const FLIGHT_STEPS: int = 16

## Builds the way into `parent`, a node at the way's pivot in its frame. `anchor` is the room's
## place for it, carrying its kind and size (see RoomLayout.resolve()).
static func build(view: MapRoomView, parent: Node3D, direction: String, anchor: Dictionary) -> void:
	var kind: String = str(anchor.get("way", "stairs"))
	# The record's material (WayRules wrote it once, RoomWays.material_for()); no second guess from the terrain here.
	var material: String = str(anchor.get("way_material", ""))
	var lining: String = WayMouth.lining(view)
	# What its end looks like (WayMouth, fact way.mouth): the room's finish, as its walls have it, and the ring's variant.
	anchor = anchor.duplicate()
	anchor[WayMouth.FINISH] = WayMouth.finish(view)
	anchor[WayMouth.SEED] = WayMouth.seed_of(view.id, direction)
	var family: String = "natural" if lining == "rock" or material == "rock" else "worked"
	# Under the open sky there are no kit walls to match, and the kit's warm rock stands out
	# against the grey boulders round it; plain colours there.
	var kit: bool = lining != "earth" and CaveRule.available(family) and CaveKit.mesh("wall", family) != null
	var size: Vector2 = RoomWays.size_of(anchor)
	# A hand's ruin over a way down (way_head()) is the way: nothing of the built stair, its box or its lining is drawn,
	# and no hole is cut in the floor (RoomExits.stair_hole()); the way is walked into the ruin's opening. The user,
	# 2026-10-10, of the catacomb shown on the built way: "The exit down should NOT look like this. Ruins should sit on
	# the floor, be part of the room."
	var head: String = way_head(view, direction)
	if not head.is_empty():
		var standing: MeshInstance3D = head_model(view, head, direction, anchor)
		if standing != null:
			parent.add_child(standing)
			view.side_facts.model_way[direction] = true
			return
	# The way into a space whose stairwell is a hand's model (the catacomb, LocalSpaceRoot): that model is the way, and
	# the built stair under it showed as a box with a lit edge.
	if space_head(view, direction):
		view.side_facts.model_way[direction] = true
		return
	# An opening in the floor out in the open: set into the drawn ground round it, its lining up to the ground at its
	# corners (FIX.231). It was built at the anchor's height whatever the land did there, and stood as a dark box with a
	# frame on it 1.9 over the snow at Shady Place 8475.
	var fine: bool = view._catalogue.layout.ground.has_land()
	if sunk(direction, anchor, fine):
		var ground: Callable = view_ground(view)
		var floor_y: float = way_floor(direction, anchor, ground, fine)
		var sink: float = floor_y - RoomLayout.point(anchor).y
		if absf(sink) > 0.01:
			# At the way's floor in the drawn ground (Placement, HANG: the height GroundWays' own rule gives).
			var at_floor: Placement.Spot = Placement.spot(Callable())
			at_floor.level = parent.position.y + sink
			Placement.place(parent, at_floor, Placement.Footing.HANG)
			view.set_meta(WAY_SINK + direction, sink)
			anchor = anchor.duplicate()
			if direction == "down":
				anchor["lining_tops"] = lining_tops(direction, anchor, ground, floor_y)
			WayMouth.on_ground(anchor, direction, ground, floor_y)
	var door: bool = bool(anchor.get("way_door", false))
	var model: String = chosen_model(view, model_kind(kind, material), direction, model_material(kind, material), anchor)
	if not model.is_empty():
		anchor = anchor.duplicate()
		anchor["way_model"] = model
	# Among the cave kit's walls under rock: the way's rock is the walls' rock, lit as they are.
	var walled: bool = kit and view.in_rock()
	# The walls' own family (the room's masonry), not the way's: a way of rock in a hall of dressed stone is that stone.
	var walls: String = view.masonry if CaveKit.FAMILIES.has(view.masonry) else family
	var key: String = "%s|%s|%s|%s|%s|%s|%s|%.2f,%.2f|%.2f|%s|%s" % [kind, direction, material, lining, family, kit, door, size.x, size.y,
		RoomWays.reach_of(anchor, direction), model, walled] \
		+ ("|%s" % [anchor["lining_tops"]] if anchor.has("lining_tops") else "") + ("|off_deck" if bool(anchor.get("off_deck", false)) else "") \
		+ "|%s|%d|%s|%s|%.2f" % [anchor[WayMouth.FINISH], anchor[WayMouth.SEED], RoomLayout.baked(anchor), anchor.get(WayMouth.TOPS, ""),
			float(anchor.get(WayMouth.ARROW_Y, 0.0))]
	if not _meshes.has(key):
		var mesher := Mesher.new(kit, RoomCeiling.swatch(family) if kit else Vector2.ZERO)
		mesher.own_normals = walled
		shape(mesher, kind, direction, size, material, lining, door, anchor)
		_meshes[key] = [mesher.solid_mesh(), mesher.plain_mesh(), mesher.rough_mesh(), mesher.model, mesher.timber_mesh(), mesher.dark_mesh(), mesher.shaft_mesh(),
			mesher.colour_of(mesher.shaft_stuff)]
	var meshes: Array = _meshes[key]
	if meshes[2] != null:
		# A ledge's rock, in the rock of the face it climbs (MapRoomView.build_face()), so that the two are one cliff.
		var rock := MeshInstance3D.new()
		rock.name = "Rock"
		SightLand.mark(rock)
		rock.mesh = meshes[2]
		# Under rock, among the cave kit's walls, the walls' rock (MapRoomView.wall_rock()): the face's is the open
		# country's grey, and stood as a blue-grey slab against a brown cave wall.
		# With the grain of rock (WayMaterial, FIX.272), as every piece of a way.
		rock.material_override = WayMaterial.over(Palette.shade(null, view.wall_rock(walls), 0.0, 0.0, Palette.DETAIL_ROCK) if walled \
			else view.face_material(), WayMaterial.ROCK)
		# No shadow of its own, as the face has none: it is lit by its leaning normals (lit_normal()), and its own
		# shadow would lie on the very sides those keep from going black. Tried again in round 3 with the winding
		# path: casting, the rock darkened its own side towards the room and the face behind it at three in the
		# afternoon, which is the black side back. Its boulders cast theirs.
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(rock)
	if meshes[0] != null:
		var solid := MeshInstance3D.new()
		solid.name = "Stone"
		solid.mesh = meshes[0]
		# Among the cave kit's walls under rock the steps are cut from the walls' own stone: the colour the room's walls
		# come out in (MapRoomView.wall_rock(), its wall kit's where it wears one). In the family's own swatch a flight
		# in a dwarven hall had a brown side beside grey ashlar (Felak-azan, 119445; TODO FIX.47, the off-screen
		# pictures of 2026-10-08).
		# A shade lighter than that colour (STONE_LIFT, FIX.47): the walls are drawn in their kit's texture, whose lit
		# face comes out lighter than its flat colour does on the flight's plain end, which stood as a dark slab in
		# the hall from the play camera (41.8 against the walls' 58.6 of 255 in the off-screen picture).
		var stone: Color = view.wall_rock(walls)
		solid.material_override = WayMaterial.over(Palette.shade(null, Color(minf(stone.r * STONE_LIFT, 1.0), minf(stone.g * STONE_LIFT, 1.0),
			minf(stone.b * STONE_LIFT, 1.0), stone.a), 0.0, 0.0, Palette.DETAIL_ROCK), WayMaterial.STONE) if walled \
			else view.kit_material(CaveKit.mesh("wall", family))
		parent.add_child(solid)
	# What is not cut from the kit, by what it is made of (Mesher.timber_stuff()): stone, earth and iron, and timber.
	for part: Array in [[meshes[1], "Plain", WayMaterial.STONE], [meshes[4], "Timber", WayMaterial.TIMBER]]:
		if part[0] == null:
			continue
		var plain := MeshInstance3D.new()
		plain.name = str(part[1])
		plain.mesh = part[0]
		plain.material_override = WayMaterial.plain(view.kit_tint, str(part[2]))
		parent.add_child(plain)
	# The bottom of a way down, seen through its opening: an opening's dark (OpeningDark, FIX.715), lighter at the well's rim, near black
	# in its middle, in the stone round it.
	if meshes[6] != null:
		var well := MeshInstance3D.new()
		well.name = "Well"
		well.mesh = meshes[6]
		well.material_override = OpeningDark.shaft(view.kit_tint * (meshes[7] as Color))
		parent.add_child(well)
	if meshes[5] != null:
		var bottom := MeshInstance3D.new()
		bottom.name = "Dark"
		bottom.mesh = meshes[5]
		bottom.material_override = OpeningDark.flat(view.kit_tint * STONE)
		parent.add_child(bottom)
	# The arrow on the floor at the way's arrow point, pointing at it (WayMouth.arrow()): beside the way's pieces, not one of them.
	if kind != "water" and not bool(anchor.get("off_deck", false)) and parent.get_parent() is Node3D:
		var arrow_key: String = "arrow|%s|%s|%.2f,%.2f|%.2f" % [kind, direction, size.x, size.y, float(anchor.get(WayMouth.ARROW_Y, 0.0))]
		if not _meshes.has(arrow_key):
			var drawn := Mesher.new(false, Vector2.ZERO)
			WayMouth.arrow(drawn, anchor, WayMouth.arrow_target(anchor, direction))
			_meshes[arrow_key] = drawn.plain_mesh()
		var arrow := MeshInstance3D.new()
		arrow.name = "Arrow"
		arrow.mesh = _meshes[arrow_key]
		arrow.transform = parent.transform
		arrow.material_override = WayMaterial.plain(view.kit_tint, WayMaterial.STONE)
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(parent.get_parent() as Node3D).add_child(arrow)
	if not str(meshes[3]).is_empty():
		var stair: MeshInstance3D = way_model(str(meshes[3]), direction == "up", RoomWays.reach_of(anchor, direction), size)
		# A model of stone or rock among the cave kit's walls under rock is cut from their rock, as the built steps
		# are (`solid`, above): its own texture's light and dark in the walls' colour. Elsewhere it keeps its own.
		if walled and material in ROCK_MATERIALS:
			for surface: int in range(stair.mesh.get_surface_count()):
				stair.set_surface_override_material(surface, view.wall_rock_material(stair.mesh, surface, walls))
		parent.add_child(stair)

## The stair model that draws a way of `kind` in `material`, or "" where it stays built (NatureKit.way_pieces()). The
## same way gets the same model every time the map is drawn, and rooms vary among the models that suit them:
## - a hand's choice wins: the room's overlay entry `way_models` ({"up": "<piece>"}, or "built" to keep the built steps);
## - else pick_model(): the models that fit the way's size, those whose tags the room's words name (or, where the words
## How much lighter than the walls' flat colour the built steps among them are drawn (build(), `solid`).
const STONE_LIFT: float = 1.3

##   name none, the untagged and the `anywhere` ones), and among them one by a hash of the room and the direction.
static func chosen_model(view: MapRoomView, kind: String, direction: String, material: String, anchor: Dictionary) -> String:
	var pieces: Array[String] = model_pieces(view, kind, material, hand_model(view, direction))
	if pieces.is_empty() or view._catalogue == null or not view._catalogue.rooms.has(view.id):
		return ""
	if view._overlay != null:
		var hand: String = str((view._overlay.resolve(view._catalogue, view.id).get("way_models", {}) as Dictionary).get(direction, ""))
		if hand == "built":
			return ""
		if hand in pieces:
			return hand
	var words: String = RoomWords.joined(view._catalogue, view.id)
	return pick_model(pieces, kind, RoomWays.reach_of(anchor, direction), RoomWays.size_of(anchor), words, "%s|%s" % [view.id, direction])

## The stair models that may draw a way of `kind` in `material` in the room of `view` (chosen_model(), GroundWayBuilder.stair_model()):
## a piece only a hand places only where `said` names it, a piece for some terrains only in those.
static func model_pieces(view: MapRoomView, kind: String, material: String, said: String) -> Array[String]:
	var pieces: Array[String] = []
	for piece: String in NatureKit.way_pieces(kind, material):
		# A piece only a hand places (its way's `hand_only`: the marble stair of Moria's east gate).
		if bool((NatureKit.entry_of(piece).get("way", {}) as Dictionary).get("hand_only", false)) and piece != said:
			continue
		# A piece for some terrains only (its way's `terrains`: the rock-cut steps underground and in the hills).
		var terrains: Array = (NatureKit.entry_of(piece).get("way", {}) as Dictionary).get("terrains", [])
		if terrains.is_empty() or view.terrain in terrains:
			pieces.append(piece)
	return pieces

## The model a hand named for the room's way in `direction` (the overlay's `way_models`), "" for none.
static func hand_model(view: MapRoomView, direction: String) -> String:
	if view._overlay == null or view._catalogue == null or not view._catalogue.rooms.has(view.id):
		return ""
	return str((view._overlay.resolve(view._catalogue, view.id).get("way_models", {}) as Dictionary).get(direction, ""))

## The model a hand stands over the room's way in `direction` as its mouth (`way_models` naming a piece whose entry is a
## `way_head`), "" for none: the ruin is then the way, with nothing of the built one (build()). The user, 2026-10-10, of the ways down into underground ruins
## that are their rooms' own ways: "cant we put the same miniaturized way down in the room? As a way down."
static func way_head(view: MapRoomView, direction: String) -> String:
	var piece: String = hand_model(view, direction)
	if piece.is_empty() or not bool(NatureKit.entry_of(piece).get("way_head", false)):
		return ""
	return piece

## A way that a model is (a ruin, a space's stairwell model) is kept in the view's SideFacts.model_way: nothing built,
## no hole cut (RoomExits.stair_hole(), asked after the build too, when the view no longer holds the map).
## How tall a way's ruin stands at the most: a ruin one walks into, as tall as the catacomb at a space's stairwell; it
## is drawn smaller only where the room has no room for it (head_model()), never smaller than its way's footprint.
const HEAD_TALLEST: float = Grid.LEVEL_HEIGHT * 0.85
## How far the ruin's foot is sunk into the ground, so that it grows out of it.
const HEAD_SINK: float = 0.15
## How far it keeps from the room's sides (its walls stand there), and how far from where people stand.
const HEAD_INSET: float = 0.3
const HEAD_SPOT: float = 0.45

## The ways down that open in the floor: their frame and lining stand on the ground round the opening (sunk()).
const SUNK_KINDS: Array[String] = ["hole", "trapdoor", "ladder", "rope", "rope_ladder", "stairs", "winding"]
## The samples across an opening, each way, where the ground round it is read (way_floor()).
const SUNK_SAMPLES: int = 5

## Whether the way `direction` is an opening in the floor that is set into the drawn ground (FIX.231; the user,
## 2026-10-16, at Shady Place 8475: "this exit down is standing out, literally. and quite a lot"): a way down of
## SUNK_KINDS, not on a side, a ledge, a slope or an arrow alone, and with no height of its own in its anchor (a
## hand's `at` with three values keeps it).
##
## With the bake's fine grid (`fine`, SPEC section 2: "each way end stands at at() of its own footprint corners") a way up
## of the same kinds is set on the ground under its footprint too, as a way down is.
static func sunk(direction: String, anchor: Dictionary, fine: bool = false) -> bool:
	return (direction == "down" or (fine and direction == "up")) and str(anchor.get("way", "")) in SUNK_KINDS \
		and not RoomWays.arrow_only(anchor) and (anchor.get("at", []) as Array).size() < 3 and not bool(anchor.get("off_deck", false))

## The height of the floor the way `direction` is built on, in the room's ground frame (FIX.231,
## tests/ways_on_ground_smoke.gd). A sunk() opening: the lowest drawn ground over the opening it cuts
## (RoomWays.hole()), so that nothing of it stands out of the land; `ground` reads the drawn ground at a point (x, z)
## of the room's frame, NAN where there is none (a level floor). Any other way: its anchor's own height.
static func way_floor(direction: String, anchor: Dictionary, ground: Callable, fine: bool = false) -> float:
	var own: float = RoomLayout.point(anchor).y
	if not sunk(direction, anchor, fine):
		return own
	var low: float = INF
	for at: Vector3 in opening_samples(direction, anchor):
		var y: float = float(ground.call(Vector2(at.x, at.z)))
		if is_nan(y):
			return own
		low = minf(low, y)
	return low if is_finite(low) else own

## The points of the room's frame over the opening of the way `direction`, SUNK_SAMPLES each way.
static func opening_samples(direction: String, anchor: Dictionary) -> Array[Vector3]:
	var cut: Rect2 = RoomWays.hole(anchor) if direction == "down" else RoomWays.footprint(anchor)
	var points: Array[Vector3] = []
	for i: int in range(SUNK_SAMPLES):
		for j: int in range(SUNK_SAMPLES):
			points.append(RoomWays.in_room(direction, anchor, Vector3(cut.position.x + cut.size.x * i / (SUNK_SAMPLES - 1.0), 0.0,
				cut.position.y + cut.size.y * j / (SUNK_SAMPLES - 1.0))))
	return points

## How high the lining of a sunk() opening reaches over its floor at the opening's four corners ((x0, z0), (x1, z0),
## (x1, z1), (x0, z1) of RoomWays.hole() in the way's frame): up to the drawn ground there, so that where the land
## rises across the opening its cut side is lined to the top and not left open. Rounded so that ways share meshes.
static func lining_tops(direction: String, anchor: Dictionary, ground: Callable, floor_y: float) -> PackedFloat32Array:
	var cut: Rect2 = RoomWays.hole(anchor)
	var tops := PackedFloat32Array()
	for corner: Vector2 in [cut.position, Vector2(cut.end.x, cut.position.y), cut.end, Vector2(cut.position.x, cut.end.y)]:
		var at: Vector3 = RoomWays.in_room(direction, anchor, Vector3(corner.x, 0.0, corner.y))
		tops.append(maxf(snappedf(float(ground.call(Vector2(at.x, at.z))) - floor_y, 0.05), 0.02))
	return tops

## The drawn ground of the room `view` at a point (x, z) of its ground frame, as the way's pieces read it
## (GroundHeight.in_room()); NAN on a floor with no relief.
static func view_ground(view: MapRoomView) -> Callable:
	return func(at: Vector2) -> float:
		if not view.ground_facts.has_relief():
			return NAN
		return GroundHeight.in_room(view, RoomGroundFrame.from_ground(view, Vector3(at.x, 0.0, at.y)))

## How far the way `direction` of `view` was set down into the ground from its anchor's height (build(), sunk()); the
## lid over it follows (RoomExits.build_vertical_door()). The view's meta, with the direction (the bake-hashed ExitLines reads it).
const WAY_SINK: String = "way_sink_"

## The ruin `piece` as the way `direction` (way_head()), in the way's frame: on the ground (by its ground line where it has one,
## WayModel.seat_head()), sunk HEAD_SINK into it, its opening (the file's +Z) turned to -Z, the way's mouth's side; its front at the
## mouth and its body over the way where it fits so, else its back at the way's back, else in the middle, each first straight on,
## then up to 3 aside. As tall as HEAD_TALLEST where the room has room for it -- inside the room HEAD_INSET from its sides, clear of
## where people stand (the room's spots, its middle and three units round it, HEAD_SPOT round each) and of its other way up or down
## -- else the largest that does, and at the least as large as fits the way's own footprint. Null where the piece has no mesh.
static func head_model(view: MapRoomView, piece: String, direction: String, anchor: Dictionary) -> MeshInstance3D:
	var mesh: Mesh = NatureKit.mesh(piece)
	if mesh == null:
		return null
	var box: AABB = mesh.get_aabb()
	var size: Vector2 = RoomWays.size_of(anchor)
	var front: float = -size.y * 0.5
	var least: float = minf(minf(size.x / maxf(box.size.x, 0.001), size.y / maxf(box.size.z, 0.001)),
		HEAD_TALLEST / maxf(box.size.y, 0.001))
	var fit: float = least
	var shift := Vector2(0.0, front)
	var tall: float = HEAD_TALLEST; var found: bool = false
	var ground_of: Callable = func(at: Vector3) -> float: return GroundHeight.in_room(view, RoomWays.in_room(direction, anchor, at))
	while tall > box.size.y * least and not found:
		var trial: float = tall / maxf(box.size.y, 0.001)
		var wide: float = box.size.x * trial
		var deep: float = box.size.z * trial
		# Its front at the way's mouth and its body over the way first, then its back at the way's back, then aside.
		for along: float in [front, size.y * 0.5 - deep, -deep * 0.5]:
			for aside: float in [0.0, -1.5, 1.5, -3.0, 3.0]:
				if head_room_for(view, direction, anchor, Rect2(aside - wide * 0.5, along, wide, deep)) and WayModel.even_under(ground_of, Rect2(aside - wide * 0.5, along, wide, deep)):   # never over a step (FIX.593)
					fit = trial
					shift = Vector2(aside, along)
					found = true
					break
			if found:
				break
		tall -= 0.25
	var node := MeshInstance3D.new()
	node.name = "WayHead"
	node.mesh = mesh
	node.basis = Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * fit)
	var middle := Vector3(shift.x, 0.0, shift.y + box.size.z * fit * 0.5)
	var ground: float = GroundHeight.in_room(view, RoomWays.in_room(direction, anchor, middle))
	node.position = Vector3(shift.x + box.get_center().x * fit, ground - box.position.y * fit - HEAD_SINK, shift.y + box.end.z * fit)
	WayModel.seat_head(node, box, piece, ground_of, HEAD_SINK)
	node.set_meta("head_scale", fit)
	return node

## Whether the room's way `direction` leads into a space whose stairwell is a hand's model (`stairwell_model`, the
## catacomb at a way down into a crypt), standing at this room's way: then that model is the way and nothing is built.
static func space_head(view: MapRoomView, direction: String) -> bool:
	if view._catalogue == null or view._catalogue.layout == null:
		return false
	var layout: MapLayout = view._catalogue.layout
	for target: Variant in (view._catalogue.exits_of(view.id).get(direction, {}) as Dictionary).get("outgoing", []):
		var space: StringName = layout.space_of(str(target))
		var front: Dictionary = layout.front_way(space)
		if not str(layout.space(space).get("stairwell_model", "")).is_empty() and str(front.get("room", "")) == view.id \
				and str(front.get("dir", "")) == direction:
			return true
	return false

## Whether a ruin on `rect` of the way's floor (x across, y along its frame's z) keeps inside the room and clear of
## where people stand and of the room's other way (head_model()).
static func head_room_for(view: MapRoomView, direction: String, anchor: Dictionary, rect: Rect2) -> bool:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for corner: Vector2 in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y)]:
		var at: Vector3 = RoomWays.in_room(direction, anchor, Vector3(corner.x, 0.0, corner.y))
		low = Vector2(minf(low.x, at.x), minf(low.y, at.z))
		high = Vector2(maxf(high.x, at.x), maxf(high.y, at.z))
	var flat := Rect2(low, high - low)
	var half: float = Grid.SIZE * 0.5 - HEAD_INSET
	if not Rect2(-half, -half, half * 2.0, half * 2.0).encloses(flat):
		return false
	var spots: Array[Vector2] = [Vector2.ZERO, Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]
	for spot: String in RoomLayout.SPOTS:
		if view.anchors.has("spot:" + spot):
			var at: Vector3 = RoomLayout.point(view.anchors["spot:" + spot])
			spots.append(Vector2(at.x, at.z))
	for spot: Vector2 in spots:
		if flat.intersects(Rect2(spot - Vector2.ONE * HEAD_SPOT, Vector2.ONE * HEAD_SPOT * 2.0)):
			return false
	for other: String in ["up", "down"]:
		if other != direction and view.anchors.has("exit:" + other) and flat.intersects(RoomLayout.stairwell_rect(other, view.anchors["exit:" + other])):
			return false
	return true

static func pick_model(pieces: Array[String], kind: String, h: float, size: Vector2, words: String, seed: String) -> String:
	var tagged: Array[String] = []
	var plain: Array[String] = []
	for piece: String in pieces:
		var way: Dictionary = NatureKit.entry_of(piece).get("way", {})
		if kind == "stairs":
			var steep: float = float(way.get("slope", 0.0))
			var wanted: float = h / maxf(size.y, 0.1)
			if steep <= 0.0 or steep > wanted * 2.0 or wanted > steep * 2.0:
				continue
		var tags: Array = way.get("tags", [])
		var named: bool = false
		for tag: Variant in tags:
			named = named or words.contains(str(tag))
		if named:
			tagged.append(piece)
		elif tags.is_empty() or bool(way.get("anywhere", false)):
			plain.append(piece)
	var pool: Array[String] = tagged if not tagged.is_empty() else plain
	# A slope's ramp stands where no words name it too: the other choice is the bare wedge (FIX.290).
	if pool.is_empty() and kind == "slope":
		pool = pieces
	if pool.is_empty():
		return ""
	return pool[absi(seed.hash()) % pool.size()]

## A stair model in place of the built steps (chosen_model(), data/props/imported_pieces.json): standing on the floor
## going up, or hanging under it going down, as tall as the way's reach.
## - A winding stair is as wide as the built one's steps (1.5 out from the post), mirrored where its treads turn the other
##   way, and turned so that its lowest tread (up) or its highest (down) starts where the built stair's first does, at
##   -Z, so the walk round it (RoomWays) climbs its treads. Angles are atan2(z, x), as tools/meshy_kit/install.py
##   measures them; the turn is baked into a copy of the mesh, so its box stays the stair's own square (the footprint
##   checks measure the box).
## - A flight fills the built flight's footprint (`size`: across x, along z) rising to the back (+Z) going up, falling
##   to the back going down: turned by quarters (its box stays square) from the axis and the way install.py found it
##   rising along, and stretched to the footprint and the reach. A slope's model (the scree slope) the same.
static func way_model(piece: String, up: bool, h: float, size: Vector2) -> MeshInstance3D:
	var way: Dictionary = NatureKit.entry_of(piece).get("way", {})
	var node := MeshInstance3D.new()
	node.name = "StairModel"
	node.position = Vector3(0.0, 0.0 if up else -h, 0.0)
	var tall: float = h / NatureKit.height_of(piece)
	if str(way.get("kind", "")) in ["stairs", "slope"]:
		var along_x: bool = str(way.get("run_axis", "z")) == "x"
		var toward: float = float(way.get("rise_toward", 1.0))
		# Basis(UP, φ) takes +X to (cos φ, 0, -sin φ): -90° brings +X to +Z, 90° brings -X there, 180° turns -Z to +Z.
		var turn: float = (-90.0 if toward > 0.0 else 90.0) if along_x else (0.0 if toward > 0.0 else 180.0)
		var run: float = float(way.get("run", 1.0))
		var across: float = float(way.get("across", 1.0))
		node.mesh = NatureKit.mesh(piece)
		node.basis = Basis.from_scale(Vector3((size.x - 0.2) / across, tall, size.y / run * (1.0 if up else -1.0))) \
			* Basis(Vector3.UP, deg_to_rad(turn))
		return node
	var bottom: float = float(way.get("bottom_angle", -90.0))
	var turn_by: float = float(way.get("turn", 360.0))
	var mirror: float = 1.0
	if turn_by < 0.0:
		# The built stair turns from -Z towards +X going up; z -> -z turns the model's treads the same way.
		mirror = -1.0
		bottom = -bottom
		turn_by = -turn_by
	var start: float = bottom if up else bottom + turn_by
	var spread: float = 1.5 / (NatureKit.width_of(piece) * 0.5)
	# A turn about Y by φ takes atan2(z, x) down by φ: φ = start + 90 brings the first tread to -90. The mirror (z -> -z)
	# comes first, so the turn is about the mirrored model: φ' = -φ in its own frame.
	var key: String = "model|%s|%s" % [piece, up]
	if not _meshes.has(key):
		_meshes[key] = turned(NatureKit.mesh(piece), deg_to_rad(start + 90.0) * mirror)
	node.mesh = _meshes[key]
	node.scale = Vector3(spread, tall, spread * mirror)
	return node

## A copy of `whole` turned by `angle` about Y: vertices, normals and tangents.
static func turned(whole: Mesh, angle: float) -> ArrayMesh:
	var turn := Basis(Vector3.UP, angle)
	var result := ArrayMesh.new()
	for surface: int in range(whole.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(whole, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(vertices.size()):
			vertices[i] = turn * vertices[i]
		arrays[Mesh.ARRAY_VERTEX] = vertices
		if arrays[Mesh.ARRAY_NORMAL] != null:
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i: int in range(normals.size()):
				normals[i] = turn * normals[i]
			arrays[Mesh.ARRAY_NORMAL] = normals
		if arrays[Mesh.ARRAY_TANGENT] != null:
			var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			for i: int in range(0, tangents.size(), 4):
				var t: Vector3 = turn * Vector3(tangents[i], tangents[i + 1], tangents[i + 2])
				tangents[i] = t.x
				tangents[i + 1] = t.y
				tangents[i + 2] = t.z
			arrays[Mesh.ARRAY_TANGENT] = tangents
		GpuReadback.add_held(result, whole.surface_get_primitive_type(surface), arrays)
		result.surface_set_material(surface, whole.surface_get_material(surface))
	return result

## The normal a face of a ledge's rock, or of the face it climbs, is lit by: its own up to LIT_LEAN off the
## vertical, and leaning no further the same way beyond it.
static func lit_normal(normal: Vector3, lean: float = LIT_LEAN) -> Vector3:
	var flat := Vector2(normal.x, normal.z)
	if normal.y > 0.0 and flat.length() <= normal.y * lean:
		return normal
	flat = flat.normalized() * lean if flat.length() > 0.0001 else Vector2.ZERO
	return Vector3(flat.x, 1.0, flat.y).normalized()

## The shape of one kind of way, into `m`.
static func shape(m: Mesher, kind: String, direction: String, size: Vector2, material: String, lining: String,
		door: bool, anchor: Dictionary) -> void:
	var up: bool = direction == "up"
	var sx: float = 1.0 if up else -1.0
	var back: float = size.y / 2.0
	var h: float = RoomWays.reach_of(anchor, direction)
	m.height = h
	# Open water is swum through: nothing stands in it, and the surface over it is not cut.
	if kind == "water":
		return
	# A ladder off a bridge's deck (WayRules.off_deck_way()): hung from the deck's edge, just outside it, down to what lies
	# under the deck, its rails standing on over the deck as handholds; nothing cut in the deck, no lining.
	if bool(anchor.get("off_deck", false)):
		m.ladder(Vector3(0.0, -h, back + 0.18), Vector3(0.0, 1.0, back + 0.18), 0.54)
		for aside: float in [-0.34, 0.34]:
			m.box(Vector3(aside, -0.15, back + 0.05), Vector3(0.08, 0.3, 0.3), "wood")
		return
	if not up:
		# A stair model stands on the well's bottom: no dark floor drawn under it, flush with its lowest treads (A3 flicker, 13241).
		# Its opening and rim, from the record and the room's finish (WayMouth, the one drawer of a way's end).
		WayMouth.opening(m, kind, material, lining, anchor, str(anchor.get("way_model", "")).is_empty())
	match kind:
		"ladder":
			if up:
				m.ladder(Vector3(0.0, 0.0, back - 0.08 - RoomWays.LADDER_LEAN), Vector3(0.0, h, back - 0.08), 0.54)
			else:
				m.ladder(Vector3(0.0, -h, back - 0.1), Vector3(0.0, -0.05 if door else 0.9, back - 0.1), 0.54)
		"trapdoor":
			# Under a hinged leaf the ladder stops at the floor, so that the shut leaf lies flat.
			var top: float = h - 0.2 if up else (-0.05 if door else 0.7)
			var foot: float = 0.0 if up else -h
			m.ladder(Vector3(0.0, foot, back - 0.12), Vector3(0.0, top, back - 0.12), 0.54)
			if up:
				m.frame(Rect2(-0.55, back - 1.05, 1.1, 0.93), h - 0.15, "wood")
			if not up and not door:
				# Shut by nobody: the leaf stands open against the wall behind it.
				m.slab(Vector3(0.0, 0.45, back - 0.2), Vector3(1.1, 0.9, 0.07), "wood", -0.2)
		"rope_ladder":
			if up:
				m.box(Vector3(0.0, h - 0.06, back - 0.12), Vector3(1.0, 0.12, 0.12), "wood")
				if lining == "earth":
					m.posts(Vector3(0.0, 0.0, back - 0.12), 0.44, h - 0.12)
				m.rope_ladder(Vector3(0.0, h - 0.1, back - 0.12), Vector3(0.0, 0.15, back - 0.12))
			else:
				for side: float in [-0.35, 0.35]:
					m.box(Vector3(side, 0.2, back - 0.05), Vector3(0.1, 0.4, 0.1), "wood")
				m.rope_ladder(Vector3(0.0, 0.3, back - 0.12), Vector3(0.0, -h + 0.3, back - 0.12))
		"rope":
			if up:
				var at := Vector3(0.15 * sx, 0.0, back - 0.35)
				m.box(Vector3(0.0, h - 0.07, at.z), Vector3(1.2, 0.14, 0.14), "wood")
				if lining == "earth":
					m.posts(Vector3(0.0, 0.0, at.z), 0.5, h - 0.14)
				m.rope(at + Vector3.UP * (h - 0.1), at + Vector3.UP * 0.25)
				for i: int in range(3):
					m.slab(at + Vector3(0.08 * (i - 1), 0.04 + i * 0.05, -0.12 + 0.06 * i), Vector3(0.34, 0.05, 0.3), "rope", 0.6 * i)
			else:
				m.box(Vector3(0.0, 0.45, back - 0.08), Vector3(0.16, 0.9, 0.16), "wood")
				m.rope(Vector3(0.0, 0.8, back - 0.14), Vector3(0.0, 0.05, back - 0.6))
				m.rope(Vector3(0.0, 0.05, back - 0.6), Vector3(0.0, -h + 0.4, back - 0.6))
		"climb", "hole":
			if up and hewn(kind, material, lining):
				# A hole up in a built place is reached by steps cut up the wall to it, not by a rock face with holds
				# (FIX.47's leftovers, the user 2026-10-04).
				m.flight(true, size, material)
			elif not up and kind == "hole" and hewn(kind, material, lining):
				# A hole in a built place (a carved hall, a cellar) has steps cut down round its sides, a narrow
				# winding stair inside the opening, under the lip of stones round it (FIX.47: Felak-Azan's way
				# down was a bare square hole with a frame), and a kerb along the opening (WayMouth.kerb()).
				m.winding(false, material, 0.64, 0.1, false)
			elif WayMouth.finish_of(anchor) == WayMouth.FINISHED and kind == "climb" and up:
				# A climb in a built place: a buttress of its stone with holds.
				m.rock_face(Vector3(0.0, 0.0, back), size.x - 0.2, h, material)
			else:
				# A natural hole or climb (and one in rock cut by hand): a knotted rope from a spike over the rim, or out of the
				# roof, that one sees from above (the user, 2026-12-02: "rope hanging or ladder visibly going down"); its kind
				# stays "climb", the look is the rope. Holds on the well's back face were not seen from over it.
				WayMouth.climbing_rope(m, anchor, up, h)
		"tree":
			if up:
				m.trunk(Vector3(0.3 * sx, 0.0, 0.3), h, 0.42, sx, 0.7)
			else:
				m.trunk(Vector3(0.0, -h, 0.1), h + 0.35, 0.34, sx, 0.42)
		"winding":
			var model: String = str(anchor.get("way_model", ""))
			if model.is_empty():
				m.winding(up, material)
			else:
				# A stair model stands in for the built steps (way_model()); its treads count as theirs for the smokes.
				m.model = model
				m.steps += RoomWays.WINDING_STEPS
		"stairs":
			var model: String = str(anchor.get("way_model", ""))
			if model.is_empty():
				m.flight(up, size, material)
			else:
				m.model = model
				m.steps += FLIGHT_STEPS
		"slope":
			var slope_model: String = str(anchor.get("way_model", ""))
			if hewn(kind, material, lining):
				# A slope in a built place or on a road is cut as steps, not left a bare wedge (FIX.47, FIX.290): a stair model
				# where one fits (model_kind()), else the built flight.
				if slope_model.is_empty():
					m.flight(up, size, material)
				else:
					m.model = slope_model
					m.steps += FLIGHT_STEPS
			elif not slope_model.is_empty():
				# A natural slope is the way kit's ramp (the scree slope, textured, seated in the land; model_material()).
				m.model = slope_model
				m.ramps += 1
			else:
				# Only where the kit is not installed: the bare wedge (FIX.290 counts these: none with the kit).
				m.slope(up, size, material)
				m.bare += 1

## The way kind whose models draw a way of `kind` in `material` (chosen_model()): a slope cut as steps (hewn()) takes the stair
## models (the way kit's flights: FIX.290, the user at 3991: "Why are we using this brick, if we have better stairs?"), any
## other its own kind.
static func model_kind(kind: String, material: String) -> String:
	return "stairs" if hewn(kind, material) and kind == "slope" else kind

## The material whose models draw a way of `kind` in `material`: a natural slope (rock or earth) takes the way kit's ramp of
## rock (its scree slope: earth and rock alike, never the bare wedge, FIX.290); any other its own.
static func model_material(kind: String, material: String) -> String:
	return "rock" if kind == "slope" and material in ["rock", "earth"] else material

## Whether a way of `kind` in `material` is cut as steps where its kind alone would leave it bare: a slope or a hole in
## a built place ("stone": INDOORS or CITY, RoomWays.material_for()), where a ramp reads as a grey wedge and an opening
## as a square pit (FIX.47); a slope in a worked tunnel is stone too (RoomWays.worked(): by the words and by the zone,
## the user 2026-10-04). In natural rock and earth they stay a ramp and a pit with holds. `lining` is not asked: kept
## for the callers.
static func hewn(kind: String, material: String, _lining: String = "") -> bool:
	return kind in ["slope", "hole"] and material == "stone"

## Plays the way out of a way on a figure that has just been sent along `route` and on to the
## room: climbing the first `climb_seconds` of it with the climbing clip, facing `facing`, then
## turning to walk the rest as it was going to. A figure in the saddle, or sent somewhere else in
## the meantime, is left alone.
## The climb played on `figure` for `climb_seconds`, facing `facing` (the face, RoomWays.climb_facing()), then its walk at `walk_speed`
## (review 2026-10-18 E13): CLIMB_CLIP going up, and going down (`rise` below 0) the same clip played backwards, the pack having no
## climb down; its pace follows the climb's time, one loop of the clip for each CLIMB_CLIP_RISE climbed (CLIMB_PACE_RANGE).
const CLIMB_CLIP_RISE: float = 1.0
const CLIMB_PACE_RANGE := Vector2(0.6, 3.0)
static func climb(figure: EntityView, climb_seconds: float, facing: Vector3, walk_speed: float, rise: float = 1.0) -> void:
	if figure.saddle.mount != null or climb_seconds <= 0.0 or not figure.is_inside_tree():
		return
	BodyModel.override_clips(figure, {"climb": CLIMB_CLIP})
	figure.face_towards(facing, 0.0)
	figure.actions.play("climb", 0.1)
	var length: float = figure.clip_length("climb")
	if length > 0.0:
		var pace: float = clampf(absf(rise) / CLIMB_CLIP_RISE * length / climb_seconds, CLIMB_PACE_RANGE.x, CLIMB_PACE_RANGE.y)
		figure.actions.set_speed(-pace if rise < 0.0 else pace)
	var target: Vector3 = figure.target_position
	Later.after(figure, climb_seconds, func() -> void:
		if not figure.moving() or figure.target_position != target:
			return
		var ahead: Vector3 = target - figure.position
		ahead.y = 0.0
		if ahead.length() > 0.01:
			figure.face_towards(ahead)
		figure.actions.play(figure.gait_for(walk_speed)))

## Builds the meshes of a way: stone cut from the kit where the room has it, into one surface
## that takes the kit's material with every vertex on the swatch its walls are drawn in; and
## everything else, and the stone too where there is no kit, into one vertex-coloured surface.
class Mesher:
	var kit: bool
	var uv: Vector2
	var solid := SurfaceTool.new()
	var plain := SurfaceTool.new()
	## The rock of a ledge (stuff "cliff", and its shades): a surface of its own, drawn in the rock of the face it
	## climbs (MapRoomView.face_material()), which its vertex colours shade.
	var rough := SurfaceTool.new()
	## The timber, rope, bark and leaves of what is not cut from the kit (timber_stuff()): a surface of its own, drawn as
	## timber (WayMaterial.TIMBER, FIX.272); `plain` keeps the stone, earth and iron.
	var timber := SurfaceTool.new()
	## The bottom of a way down (dark_quad()): a surface of its own, drawn as an opening's dark (OpeningDark.flat()).
	var dark := SurfaceTool.new()
	## The walls of a way down's well (shaft_quad()): a surface of their own, going down into the dark (OpeningDark.shaft()), in the
	## colour of their stuff (`shaft_stuff`) at the lip.
	var shaft := SurfaceTool.new()
	var shaft_stuff: String = ""
	## What was built, for the smokes (tests/stairs_smoke.gd, FIX.47): steps of a flight or a winding stair, edge
	## stones or rails round a way down's opening, and bare ramps (slope()).
	var steps: int = 0
	## The imported stair model that stands in for the built steps (chosen_model()), or "".
	var model: String = ""
	var edges: int = 0
	var ramps: int = 0
	## The bare wedges among the ramps (slope() with no model: only without the way kit, FIX.290).
	var bare: int = 0
	var solid_used: bool = false
	var plain_used: bool = false
	var rough_used: bool = false
	var timber_used: bool = false
	var dark_used: bool = false
	var shaft_used: bool = false
	## Whether the rock being cut is lit from straight above whatever way it faces (ledge_strips()).
	var lit_up: bool = false
	## Whether the ledge's rock keeps the normals its faces have (lit()): under rock, where the light is what the
	## character carries, at its own height, and no sun from above.
	var own_normals: bool = false
	## How far the way goes up or down: see RoomWays.reach_of().
	var height: float = Grid.LEVEL_HEIGHT

	## The normal a face of the ledge's rock is lit by: RoomWaysBuilder.lit_normal() under the sky, which leans it up
	## towards the sun so that a face turned from it is a shade darker and not black; its own under rock, where that
	## lean turned every face from the lantern, and the rock stood near black and in the fill's blue-grey beside
	## walls the lantern lit warm (the off-screen pictures of 2026-10-08, the orc mine and the catacombs).
	func lit(normal: Vector3, lean: float = RoomWaysBuilder.LIT_LEAN) -> Vector3:
		return normal if own_normals else RoomWaysBuilder.lit_normal(normal, lean)

	func _init(with_kit: bool, swatch: Vector2) -> void:
		kit = with_kit
		uv = swatch
		solid.begin(Mesh.PRIMITIVE_TRIANGLES)
		plain.begin(Mesh.PRIMITIVE_TRIANGLES)
		rough.begin(Mesh.PRIMITIVE_TRIANGLES)
		timber.begin(Mesh.PRIMITIVE_TRIANGLES)
		dark.begin(Mesh.PRIMITIVE_TRIANGLES)
		shaft.begin(Mesh.PRIMITIVE_TRIANGLES)

	func solid_mesh() -> ArrayMesh:
		return solid.commit() if solid_used else null

	func plain_mesh() -> ArrayMesh:
		return plain.commit() if plain_used else null

	func rough_mesh() -> ArrayMesh:
		return rough.commit() if rough_used else null

	func timber_mesh() -> ArrayMesh:
		return timber.commit() if timber_used else null

	func dark_mesh() -> ArrayMesh:
		return dark.commit() if dark_used else null

	func shaft_mesh() -> ArrayMesh:
		return shaft.commit() if shaft_used else null

	## A wall of a way down's well, `a` and `b` its top corners, `c` and `d` its bottom ones, facing `toward`: UV.y 0 at the lip, 1 at
	## the bottom (OpeningDark.shaft()).
	func shaft_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3, top: float = 0.0, foot: float = 1.0) -> void:
		shaft_used = true
		var corners: Array[Vector3] = [a, b, c, d]
		var uvs: Array[Vector2] = [Vector2(0.0, top), Vector2(1.0, top), Vector2(1.0, foot), Vector2(0.0, foot)]
		var normal: Vector3 = (b - a).cross(c - a)
		var turn: bool = normal.dot(toward) > 0.0
		for i: int in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
			shaft.set_normal(toward.normalized())
			shaft.set_uv(uvs[i])
			shaft.add_vertex(corners[i])

	## The dark bottom of a way down, corners `a` to `d` round it facing up: its UVs 0..1 across the opening, so that its dark is lighter
	## at the rim and near black in the middle (OpeningDark.flat()).
	func dark_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		dark_used = true
		var corners: Array[Vector3] = [a, b, c, d]
		var uvs: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]
		var turn: bool = (b - a).cross(c - a).dot(Vector3.UP) > 0.0
		for i: int in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
			dark.set_normal(Vector3.UP)
			dark.set_uv(uvs[i])
			dark.add_vertex(corners[i])

	## Whether a stuff is timber, rope or growth (the timber surface).
	func timber_stuff(stuff: String) -> bool:
		return stuff in ["wood", "wood_dark", "rope", "bark", "leaf"]

	## The colour of a stuff, and whether it is cut from the kit.
	func colour_of(stuff: String) -> Color:
		match stuff:
			"wood": return WOOD
			"wood_dark": return WOOD_DARK
			"rope": return ROPE
			"bark": return BARK
			"leaf": return LEAF
			"earth": return EARTH
			"rock": return ROCK
			"stone": return STONE
			"iron": return IRON
			"cliff": return Color.WHITE
			"cliff_worn": return WORN
			"cliff_hewn": return HEWN
			"arrow": return ARROW
		return STONE

	func from_kit(stuff: String) -> bool:
		return kit and stuff in ["rock", "stone"]

	func triangle(a: Vector3, b: Vector3, c: Vector3, toward: Vector3, stuff: String, shade: float = 1.0) -> void:
		var cliff: bool = stuff.begins_with("cliff")
		var surface: SurfaceTool = rough if cliff else solid if from_kit(stuff) else timber if timber_stuff(stuff) else plain
		if cliff:
			rough_used = true
		elif from_kit(stuff):
			solid_used = true
		elif timber_stuff(stuff):
			timber_used = true
		else:
			plain_used = true
		var normal: Vector3 = (b - a).cross(c - a)
		if normal.length() < 0.000001:
			return
		if normal.dot(toward) > 0.0:
			var swap: Vector3 = b
			b = c
			c = swap
			normal = -normal
		surface.set_normal((Vector3.UP if lit_up and not own_normals else lit(-normal.normalized())) if cliff else -normal.normalized())
		surface.set_color(Color.WHITE if from_kit(stuff) else colour_of(stuff) * shade)
		surface.set_uv(uv)
		for point: Vector3 in [a, b, c]:
			surface.add_vertex(point)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3, stuff: String, shade: float = 1.0) -> void:
		triangle(a, b, c, toward, stuff, shade)
		triangle(a, c, d, toward, stuff, shade)

	## A convex solid of eight corners: four round its foot and the four over them, in the same
	## order. Each face is turned away from the middle.
	func hexa(p: Array[Vector3], stuff: String, shade: float = 1.0) -> void:
		var middle := Vector3.ZERO
		for point: Vector3 in p:
			middle += point / 8.0
		var faces: Array[Array] = [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
		for face: Array in faces:
			var a: Vector3 = p[face[0]]
			var b: Vector3 = p[face[1]]
			var c: Vector3 = p[face[2]]
			var d: Vector3 = p[face[3]]
			quad(a, b, c, d, (a + b + c + d) / 4.0 - middle, stuff, shade)

	func box(center: Vector3, size: Vector3, stuff: String, turn: float = 0.0, shade: float = 1.0) -> void:
		var basis := Basis(Vector3.UP, turn)
		var half: Vector3 = size / 2.0
		var p: Array[Vector3] = []
		for y: float in [-half.y, half.y]:
			for corner: Vector2 in [Vector2(-half.x, -half.z), Vector2(half.x, -half.z), Vector2(half.x, half.z), Vector2(-half.x, half.z)]:
				p.append(center + basis * Vector3(corner.x, y, corner.y))
		hexa(p, stuff, shade)

	## A board or slab tipped back about its width by `lean` radians.
	func slab(center: Vector3, size: Vector3, stuff: String, lean: float) -> void:
		var basis := Basis(Vector3.RIGHT, lean)
		var half: Vector3 = size / 2.0
		var p: Array[Vector3] = []
		for y: float in [-half.y, half.y]:
			for corner: Vector2 in [Vector2(-half.x, -half.z), Vector2(half.x, -half.z), Vector2(half.x, half.z), Vector2(-half.x, half.z)]:
				p.append(center + basis * Vector3(corner.x, y, corner.y))
		hexa(p, stuff)

	## A beam of square section from `a` to `b`, `width` across and `depth` deep.
	func beam(a: Vector3, b: Vector3, width: float, depth: float, stuff: String) -> void:
		var along: Vector3 = (b - a).normalized()
		var side: Vector3 = Vector3.RIGHT if absf(along.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var across: Vector3 = along.cross(side).normalized()
		side = across.cross(along).normalized()
		var p: Array[Vector3] = []
		for end: Vector3 in [a, b]:
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				p.append(end + side * corner.x * width / 2.0 + across * corner.y * depth / 2.0)
		hexa(p, stuff)

	## A tapering round piece from `a` to `b`, closed at both ends.
	func tube(a: Vector3, b: Vector3, radius_a: float, radius_b: float, stuff: String, sides: int = 6) -> void:
		var along: Vector3 = (b - a).normalized()
		var side: Vector3 = Vector3.RIGHT if absf(along.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var u: Vector3 = along.cross(side).normalized()
		var v: Vector3 = u.cross(along).normalized()
		var ring_a: Array[Vector3] = []
		var ring_b: Array[Vector3] = []
		for k: int in range(sides):
			var angle: float = TAU * k / sides
			var out: Vector3 = u * cos(angle) + v * sin(angle)
			ring_a.append(a + out * radius_a)
			ring_b.append(b + out * radius_b)
		for k: int in range(sides):
			var n: int = (k + 1) % sides
			var outward: Vector3 = (ring_a[k] + ring_a[n]) / 2.0 - a
			quad(ring_a[k], ring_a[n], ring_b[n], ring_b[k], outward, stuff)
		for k: int in range(1, sides - 1):
			triangle(ring_a[0], ring_a[k], ring_a[k + 1], -along, stuff)
			triangle(ring_b[0], ring_b[k], ring_b[k + 1], along, stuff)

	## The walls of a way down through the floor to one storey down, the dark floor at the bottom (not `floored`: a model's, 0.05 under its treads). A rim: a lip of stones.
	## `tops`: how high the lining reaches at the opening's corners (x0, z0), (x1, z0), (x1, z1), (x0, z1), where the
	## ground round a sunk opening rises over its floor (RoomWaysBuilder.lining_tops()); 0.02 at each where empty.
	func lining(cut: Rect2, stuff: String, rim: bool, tops: PackedFloat32Array = PackedFloat32Array(), floored: bool = true) -> void:
		var h: float = height
		var x0: float = cut.position.x
		var x1: float = cut.end.x
		var z0: float = cut.position.y
		var z1: float = cut.end.y
		var t: PackedFloat32Array = tops if tops.size() == 4 else PackedFloat32Array([0.02, 0.02, 0.02, 0.02])
		# A stair model's well: its floor 0.05 under the lowest treads, not on them (13241's flicker) nor left out (the void at its corners, FIX.613).
		var bottom: float = -h if floored else -h - 0.05
		# The well's walls go down into the dark (OpeningDark.shaft()): the stone round it at the lip, near black below; seen from over
		# the mouth, a hole with depth, not a black square (FIX.715, 518's mine shaft).
		shaft_stuff = stuff
		shaft_quad(Vector3(x0, t[0], z0), Vector3(x0, t[3], z1), Vector3(x0, bottom, z1), Vector3(x0, bottom, z0), Vector3.RIGHT)
		shaft_quad(Vector3(x1, t[1], z0), Vector3(x1, t[2], z1), Vector3(x1, bottom, z1), Vector3(x1, bottom, z0), Vector3.LEFT)
		shaft_quad(Vector3(x0, t[0], z0), Vector3(x1, t[1], z0), Vector3(x1, bottom, z0), Vector3(x0, bottom, z0), Vector3.BACK)
		shaft_quad(Vector3(x0, t[3], z1), Vector3(x1, t[2], z1), Vector3(x1, bottom, z1), Vector3(x0, bottom, z1), Vector3.FORWARD)
		dark_quad(Vector3(x0, bottom + 0.02 * float(floored), z0), Vector3(x1, bottom + 0.02 * float(floored), z0), Vector3(x1, bottom + 0.02 * float(floored), z1), Vector3(x0, bottom + 0.02 * float(floored), z1))
		if rim:
			edges += 1
			var lip: float = 0.28
			for edge: Array in [[Vector3((x0 + x1) / 2.0, 0.0, z0 - lip / 2.0), Vector3(cut.size.x + 2.0 * lip, 0.0, lip)],
					[Vector3((x0 + x1) / 2.0, 0.0, z1 + lip / 2.0), Vector3(cut.size.x + 2.0 * lip, 0.0, lip)],
					[Vector3(x0 - lip / 2.0, 0.0, (z0 + z1) / 2.0), Vector3(lip, 0.0, cut.size.y)],
					[Vector3(x1 + lip / 2.0, 0.0, (z0 + z1) / 2.0), Vector3(lip, 0.0, cut.size.y)]]:
				var size: Vector3 = edge[1]
				size.y = 0.26
				box((edge[0] as Vector3) + Vector3.UP * 0.13, size, stuff)

	## The top of a way on a side, standing on the raised room's rim over the lower room beyond it
	## (RoomWays.place_on_side()): the head of a ladder leaning on the face, the stake a rope is tied
	## to, a lip of stones where a climb comes over, and the head of a flight or a slope (stair_head()).
	## A tree meets the rim on its own and needs nothing. `back` is where the side is, the lower room
	## lying beyond it; `mode` (RoomWays.head_mode()) is "beneath" where the way goes down under this
	## floor (a bridge's deck) and "beside" where it goes down beside it in the same cell; `width` is
	## how wide the way is.
	func rim(kind: String, back: float, stuff: String, width: float = 1.8, mode: String = "") -> void:
		match kind:
			"ladder", "trapdoor", "rope_ladder":
				for side: float in [-0.27, 0.27]:
					beam(Vector3(side, -0.35, back + 0.08), Vector3(side, 0.85, back + 0.08), 0.07, 0.09, "wood_dark")
				box(Vector3(0.0, 0.62, back + 0.08), Vector3(0.54, 0.045, 0.05), "wood")
			"rope":
				box(Vector3(0.0, 0.35, back - 0.35), Vector3(0.14, 0.7, 0.14), "wood")
				rope(Vector3(0.0, 0.5, back - 0.35), Vector3(0.0, 0.03, back + 0.04))
			"climb", "hole":
				for i: int in range(3):
					box(Vector3(-0.55 + i * 0.55, 0.08 + 0.03 * (i % 2), back - 0.22 - 0.06 * i), Vector3(0.46, 0.18, 0.38),
						stuff, 0.4 * (i - 1))
			"stairs", "slope":
				stair_head(kind == "stairs", back, width, stuff, mode)

	## The head of a flight or a slope going down from this floor, so that the way down is seen where it
	## starts even where the flight itself stands out of sight -- over the rim in the room below, or
	## under a bridge's deck: a landing at the side, and for a flight a newel post either side of it,
	## the gap in the parapet or the rail it is reached through, with the rail going on down along it.
	## Under the floor (`mode` "beneath") the flight runs back into the room under it, and the opening it
	## goes down through is drawn over the floor: dark, kerbed, with the first steps in it, each a shade
	## darker the deeper it is. Beside a bridge's deck ("beside") the flight goes down in the open from the
	## landing at the bank, back towards the middle of the cell, the way it was placed (place_on_side()): no
	## opening, the posts inside the flight's own width so that the outer one stands in the cell, and the
	## rails running down the whole flight at its grade to newels at its foot. Built as over a rim, they ran
	## from the landing on out beyond the side, into the ground of the bank ("the newel rail runs beyond the
	## back into the bank cell's ground", a review of the first version, 2026-09-30).
	func stair_head(flight: bool, back: float, width: float, stuff: String, mode: String = "") -> void:
		var beneath: bool = mode == "beneath"
		var beside: bool = mode == "beside"
		var inward: float = -1.0 if beneath or beside else 1.0
		var half: float = width / 2.0
		box(Vector3(0.0, 0.03, back - 0.35), Vector3(width, 0.06, 0.7), stuff)
		if beneath:
			var near: float = back - 0.7
			var length: float = 1.9
			dark_quad(Vector3(-half + 0.08, 0.035, near), Vector3(half - 0.08, 0.035, near), Vector3(half - 0.08, 0.035, near - length),
				Vector3(-half + 0.08, 0.035, near - length))
			for side: float in [-1.0, 1.0]:
				box(Vector3(side * (half - 0.04), 0.06, near - length / 2.0), Vector3(0.12, 0.12, length), stuff)
			box(Vector3(0.0, 0.06, near - length - 0.06), Vector3(width, 0.12, 0.12), stuff)
			for i: int in range(3):
				box(Vector3(0.0, 0.045, near - 0.22 - i * 0.58), Vector3(width - 0.3, 0.02, 0.34), stuff, 0.0, 0.85 - 0.22 * i)
		if not flight:
			return
		var post: String = "wood_dark" if stuff == "wood" else stuff
		var grade: float = clampf(height / 5.0, 0.3, 1.0)
		for side: float in [-1.0, 1.0]:
			var x: float = side * (half - 0.08 if beside else half + 0.08)
			box(Vector3(x, 0.5, back - 0.12), Vector3(0.16, 1.0, 0.16), post)
			box(Vector3(x, 1.03, back - 0.12), Vector3(0.2, 0.06, 0.2), post)
			if beside:
				# Down the whole flight, which rises from 0.3 inside its mouth end to its back (Mesher.flight()), to a
				# newel at its foot.
				var foot: float = -back + 0.3
				beam(Vector3(x, 0.92, back - 0.12), Vector3(x, 0.92 - height, foot), 0.06, 0.06, post)
				box(Vector3(x, 0.5 - height, foot), Vector3(0.16, 1.0, 0.16), post)
				continue
			var run: float = 1.6
			beam(Vector3(x, 0.92, back - 0.12), Vector3(x, 0.92 - run * grade, back - 0.12 + inward * run), 0.06, 0.06, post)

	## The edge of a flight's opening in the floor (`cut`, the mouth at its low Z end, where feet come in): a kerb of
	## stones along its two long sides and its far end, inside the cut so that the way takes no more floor, and for a
	## wooden flight a rail on posts along the two long sides as well (FIX.47).
	func stair_edge(cut: Rect2, stuff: String) -> void:
		var kerb: float = 0.14
		var tall: float = 0.16
		var mid: Vector2 = cut.get_center()
		var kerb_stuff: String = "wood_dark" if stuff == "wood" else stuff
		for x: float in [cut.position.x + kerb / 2.0, cut.end.x - kerb / 2.0]:
			box(Vector3(x, tall / 2.0, mid.y), Vector3(kerb, tall, cut.size.y), kerb_stuff)
		box(Vector3(mid.x, tall / 2.0, cut.end.y - kerb / 2.0), Vector3(cut.size.x - 2.0 * kerb, tall, kerb), kerb_stuff)
		edges += 1
		if stuff != "wood":
			return
		for x: float in [cut.position.x + kerb / 2.0, cut.end.x - kerb / 2.0]:
			for z: float in [cut.position.y + 0.06, cut.end.y - 0.06]:
				box(Vector3(x, 0.5, z), Vector3(0.09, 1.0, 0.09), "wood_dark")
			box(Vector3(x, 0.96, mid.y), Vector3(0.07, 0.06, cut.size.y - 0.1), "wood")

	## Two posts `apart` either side of `foot`, up `height`: what a rope or a rope ladder hangs
	## from under the open sky, where there is no ceiling to hang it from.
	func posts(foot: Vector3, apart: float, height: float) -> void:
		for side: float in [-apart, apart]:
			box(foot + Vector3(side, height / 2.0, 0.0), Vector3(0.12, height, 0.12), "wood_dark")

	## A plain frame of boards round `cut`, at `height`.
	func frame(cut: Rect2, height: float, stuff: String) -> void:
		var board: float = 0.1
		var mid: Vector2 = cut.get_center()
		box(Vector3(mid.x, height, cut.position.y - board / 2.0), Vector3(cut.size.x + 2.0 * board, 0.06, board), stuff)
		box(Vector3(mid.x, height, cut.end.y + board / 2.0), Vector3(cut.size.x + 2.0 * board, 0.06, board), stuff)
		box(Vector3(cut.position.x - board / 2.0, height, mid.y), Vector3(board, 0.06, cut.size.y), stuff)
		box(Vector3(cut.end.x + board / 2.0, height, mid.y), Vector3(board, 0.06, cut.size.y), stuff)

	## The one timber ladder of every way (WayBuilder, ARCH.15: a room's way and a way over the ground alike): two rails
	## and rungs a foot apart, from `foot` to `top`, `width` between the rails along `across` (level), the rails standing
	## `over` past the top as handholds.
	func ladder(foot: Vector3, top: Vector3, width: float, over: float = 0.0, across: Vector3 = Vector3.RIGHT) -> void:
		var reach: Vector3 = (top - foot).normalized() * over
		for side: float in [-width / 2.0, width / 2.0]:
			beam(foot + across * side, top + reach + across * side, 0.07, 0.09, "wood_dark")
		var turn: float = atan2(-across.z, across.x)
		var rungs: int = int((top.y - foot.y - 0.2) / 0.3)
		for i: int in range(rungs):
			var t: float = (0.3 + i * 0.3) / (top.y - foot.y)
			var at: Vector3 = foot.lerp(top, t)
			box(at, Vector3(width, 0.045, 0.05), "wood", turn)

	## Two ropes with wooden rungs between, hanging from `top` to `foot`.
	func rope_ladder(top: Vector3, foot: Vector3) -> void:
		for side: float in [-0.25, 0.25]:
			tube(top + Vector3(side, 0.0, 0.0), foot + Vector3(side, 0.0, 0.0), 0.022, 0.022, "rope", 4)
		var rungs: int = int((top.y - foot.y) / 0.33)
		for i: int in range(rungs):
			box(Vector3(top.x, top.y - 0.2 - i * 0.33, top.z), Vector3(0.56, 0.04, 0.07), "wood")

	## A rope from `top` to `foot`, knotted every so often.
	func rope(top: Vector3, foot: Vector3) -> void:
		tube(top, foot, 0.035, 0.035, "rope", 5)
		var length: float = top.distance_to(foot)
		var knots: int = int(length / 0.45)
		for i: int in range(1, knots):
			box(top.lerp(foot, float(i) / knots), Vector3(0.09, 0.08, 0.09), "rope", 0.7)

	## A buttress of rock with its back to the wall at `back_centre`, `width` across and `depth`
	## deep, in three rough courses.
	func rock_face(back_centre: Vector3, width: float, height: float, stuff: String) -> void:
		var courses: int = 3
		for i: int in range(courses):
			var y0: float = back_centre.y + height * i / courses - (0.05 if i > 0 else 0.0)
			var y1: float = back_centre.y + height * (i + 1) / courses
			# Broad and deep at the foot, narrowing to the top: a crag, not a slab.
			var depth: float = ROCK_DEPTHS[i]
			var above: float = ROCK_DEPTHS[i + 1] if i + 1 < courses else ROCK_DEPTHS[i] * 0.8
			var w: float = width * [1.0, 0.86, 0.7][i] / 2.0
			var w1: float = width * [0.9, 0.76, 0.56][i] / 2.0
			var shift: float = [0.0, 0.08, -0.06][i]
			var front: float = back_centre.z - depth
			var front1: float = back_centre.z - above
			var p: Array[Vector3] = [
				Vector3(-w + shift, y0, front), Vector3(w + shift, y0, front + 0.08), Vector3(w + shift, y0, back_centre.z), Vector3(-w + shift, y0, back_centre.z),
				Vector3(-w1 + shift, y1, front1 + 0.04), Vector3(w1 + shift, y1, front1), Vector3(w1 + shift, y1, back_centre.z), Vector3(-w1 + shift, y1, back_centre.z)]
			hexa(p, stuff)
			# Holds for hands and feet on the course's face, which leans back as it rises.
			var rows: int = int((y1 - y0) / 0.34)
			for k: int in range(rows):
				var t: float = (k + 0.5) / rows
				var y: float = lerpf(y0, y1, t)
				var z: float = lerpf(front, front1, t) - 0.05
				var x: float = shift + (-0.4 if (k + i) % 2 == 0 else 0.36) * lerpf(w, w1, t)
				box(Vector3(x, y, z), Vector3(0.24, 0.11, 0.16), stuff, 0.3 * ((k % 3) - 1))

	## How deep each course of a rock face is, from the foot up.
	const ROCK_DEPTHS: Array[float] = [0.85, 0.62, 0.42]

	## A trunk rising `height` from `foot`, stubs of branches `reach` long round it for hands and
	## feet, turned away from the walls behind the way.
	func trunk(foot: Vector3, height: float, radius: float, sx: float, reach: float) -> void:
		tube(foot, foot + Vector3.UP * 0.5, radius * 1.45, radius, "bark", 7)
		tube(foot + Vector3.UP * 0.45, foot + Vector3.UP * height, radius, radius * 0.7, "bark", 7)
		var bearings: Array[float] = [-2.4, -1.4, -3.0, -1.9, -2.7, -1.6, -2.2]
		var count: int = int(height / 0.62)
		for i: int in range(count):
			var angle: float = bearings[i % bearings.size()]
			var y: float = 0.8 + i * 0.62
			if y > height - 0.2:
				break
			var out := Vector3(sx * cos(angle), 0.0, sin(angle))
			var root: Vector3 = foot + Vector3.UP * y + out * radius * 0.8
			tube(root, root + out * reach + Vector3.UP * 0.25, 0.09, 0.04, "bark", 5)

	## Wedges round a post, one whole turn to one storey, up or down through the floor.
	## `outer` and `inner` are the radii of the steps; a narrow stair cut round a hole's sides (`post` false) has no
	## post, the steps meeting at its middle.
	func winding(up: bool, stuff: String, outer: float = 1.5, inner: float = 0.16, post: bool = true) -> void:
		var h: float = height
		var count: int = RoomWays.WINDING_STEPS
		var rise: float = h / count
		var sx: float = 1.0 if up else -1.0
		var thick: float = 0.07 if stuff == "wood" else 0.3
		if post:
			tube(Vector3(0.0, 0.0 if up else -h, 0.0), Vector3(0.0, h if up else 0.0, 0.0), 0.17, 0.17,
				stuff if stuff == "wood" else "stone", 8)
		for i: int in range(count):
			var a0: float = i * TAU / count - 0.01
			var a1: float = (i + 1) * TAU / count + 0.01
			var top: float = (i + 1) * rise if up else -(i + 1) * rise
			var bottom: float = top - thick if up else maxf(top - thick, -h)
			if top - bottom < 0.02:
				continue
			var p: Array[Vector3] = []
			for y: float in [bottom, top]:
				p.append(Vector3(sx * sin(a0) * inner, y, -cos(a0) * inner))
				p.append(Vector3(sx * sin(a0) * outer, y, -cos(a0) * outer))
				p.append(Vector3(sx * sin(a1) * outer, y, -cos(a1) * outer))
				p.append(Vector3(sx * sin(a1) * inner, y, -cos(a1) * inner))
			hexa(p, stuff if stuff == "wood" else "stone")
			steps += 1

	## A straight flight along the wall, rising from the room side to the back (up), or falling
	## from the floor to the back one storey down (down). Stone steps are solid to the floor under
	## them; wooden ones are treads on two stringers.
	func flight(up: bool, size: Vector2, stuff: String) -> void:
		var h: float = height
		var back: float = size.y / 2.0
		var start: float = -back if up else -back + 0.3
		var run: float = (back - start) / FLIGHT_STEPS
		var rise: float = h / FLIGHT_STEPS
		var width: float = size.x - 0.2
		for i: int in range(FLIGHT_STEPS):
			var z0: float = start + i * run
			var top: float = (i + 1) * rise if up else -(i + 1) * rise
			if stuff == "wood":
				box(Vector3(0.0, top - 0.03, z0 + run / 2.0), Vector3(width, 0.06, run + 0.02), "wood")
			else:
				var floor_y: float = 0.0 if up else -h
				box(Vector3(0.0, (top + floor_y) / 2.0, z0 + run / 2.0), Vector3(width, absf(top - floor_y), run + 0.01), "stone")
			steps += 1
		if stuff == "wood":
			for side: float in [-width / 2.0 - 0.04, width / 2.0 + 0.04]:
				var low := Vector3(side, -0.15, start) if up else Vector3(side, -0.2, start)
				var high := Vector3(side, h - 0.15, back) if up else Vector3(side, -h + 0.2, back)
				beam(low, high, 0.08, 0.3, "wood_dark")

	## A ramp of rock or earth along the wall, rough on top, solid under it, with stones at its foot.
	func slope(up: bool, size: Vector2, stuff: String) -> void:
		ramps += 1
		var h: float = height
		var back: float = size.y / 2.0
		var start: float = -back if up else -back + 0.3
		var half: float = size.x / 2.0 - 0.05
		var rows: int = 8
		var floor_y: float = 0.0 if up else -h
		for i: int in range(rows):
			var t0: float = float(i) / rows
			var t1: float = float(i + 1) / rows
			var z0: float = lerpf(start, back, t0)
			var z1: float = lerpf(start, back, t1)
			var y0: float = t0 * h if up else -t0 * h
			var y1: float = t1 * h if up else -t1 * h
			var bump0: float = [0.0, 0.08, -0.05, 0.06, -0.07, 0.05, -0.04, 0.07, 0.0][i]
			var bump1: float = [0.0, 0.08, -0.05, 0.06, -0.07, 0.05, -0.04, 0.07, 0.0][i + 1]
			var p: Array[Vector3] = [
				Vector3(-half, floor_y, z0), Vector3(half, floor_y, z0), Vector3(half, floor_y, z1), Vector3(-half, floor_y, z1),
				Vector3(-half + 0.08, maxf(y0 + bump0, floor_y + 0.02) if up else y0 + bump0, z0),
				Vector3(half, y0 - bump0 * 0.5, z0), Vector3(half, y1 - bump1 * 0.5, z1),
				Vector3(-half + 0.08, y1 + bump1, z1)]
			if up and i == 0:
				p[4].y = 0.02
				p[5].y = 0.02
			hexa(p, stuff)
		if up:
			for k: int in range(3):
				var at := Vector3(-half + 0.3, 0.18, start + 0.6 + k * 1.1)
				box(at, Vector3(0.45 - 0.08 * k, 0.36 - 0.06 * k, 0.5), stuff, 0.5 * k)
