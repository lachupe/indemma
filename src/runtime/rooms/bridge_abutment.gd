class_name BridgeAbutment
extends RefCounted

# The abutments of a bridge raised over the river run under it (MapLayout.place_under_bridges()): a wall of
# masonry at each end of the deck the deck is walked onto from a bank, from under the deck down past the river's
# floor, its top following the bank's edge. The bank holds the deck's height along its side under the deck
# (MapElevation.abutment()) while the river room in the bridge's cell keeps its water level at the same line, so
# the bank's ground dropped 4 to 9 units straight down there, a bare grey face: "a 4-5 unit vertical wall where
# the raised bank meets the low river" at the Iron Bridge (238) and the Crumbled Bridge (12637), and at A Natural
# Bridge (7014) seven (the user's bridge survey, 2026-09-30). Raising the river's ground to meet the bank instead
# would tilt its water up the slope ("water flowing up", MapLayout.facing_in()), which the user turned down
# before; the abutment stands in front of the drop, as a bridge's does, and leaves the ground and the water alone.
#
# Built on the bridge's view (MapWindow.create_room()), since it is the bridge's and a river room not yet entered is
# not drawn (Discovery mode), and kept solid while the deck is seen through over the character in the river under it
# (WallFade.fade_all()): it stands beside them, not over them. Drawn through the palette (Palette.shade()), in
# the bridge's own stone, or dark rock under a bridge of wood or metal (colour_for()).

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## How far into the bridge's cell an abutment reaches from the bank's side, and how far along the side either way
## from its middle: within the deck's width, so that it stands under the deck and never out past its sides into the
## air over the bank's fall (reaching 7.2, past the deck, it stood out as pale blocks beside the Bridge over the
## Bruinen and the Iron Bridge: the user, 2026-09-30).
const DEPTH: float = 1.4
const REACH: float = ObjectBridges.DECK_WIDTH / 2.0 - 0.3
## Its top stays this far under the deck's top, clear of the planks and slabs (LandCodecs.DECK_THICKNESS), and
## its foot this far under the river's floor, so that no edge of it shows over the water.
const UNDER_DECK: float = LandCodecs.DECK_THICKNESS + 0.05
const FOOT: float = 0.6
## The least drop from the deck to the river's floor that earns an abutment: less is a step the ground's own edge
## takes.
const LEAST_DROP: float = 1.0
## How far apart along the side its top is read from the bank's ground.
const STEP: float = 0.4
const NODE_NAME: String = "Abutments"

## Adds the abutments to the view of bridge `id`, if it has a river run under it and banks it is walked onto.
## Nothing for a bridge of more or less than one whole cell, whose sides the banks do not meet whole.
static func build(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	var id: String = view.id
	var river: String = LayoutLand.river_under(layout, id)
	if river.is_empty() or not layout.rect_of(id).is_equal_approx(RectIndex.cell_rect(layout.cell_of(id))):
		return
	var deck: float = layout.ground.room_floor(id)
	var drop: float = deck - layout.ground.room_floor(river)
	if drop < LEAST_DROP:
		return
	var look: String = ""
	var holder: Node = view.get_node_or_null("Props/bridge")
	# A bridge drawn by a model stands on its own piers and abutments (BridgeModel, FIX.491).
	if BridgeModel.owns(holder):
		return
	if holder != null:
		look = str(holder.get_meta("appearance", ""))
	var stone: Material = Palette.shade(null, colour_for(look), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: bool = false
	var natural: bool = look.begins_with("natural") or look.contains("log") or look.contains("trunk")   # (logs laid over the banks: their rock, not masonry; FIX.525)
	if natural:
		tool.set_smooth_group(-1)
	for side: int in range(4):
		var bank: String = bank_across(catalogue, id, side)
		if bank.is_empty():
			continue
		var tops: PackedFloat32Array = bank_edge(catalogue, overlay, id, side, bank)
		if natural:
			add_leg(tool, side, tops, -drop - FOOT)
		else:
			add_wall(tool, side, tops, -drop - FOOT)
		any = true
	if not any:
		return
	var node := MeshInstance3D.new()
	node.name = NODE_NAME
	node.mesh = GpuReadback.made(tool)
	node.material_override = stone
	# Ground, at the land's scale (MapRoomView.ground, R.3 P2): the banks' edges it closes are the land's.
	RoomGroundFrame.ground_node(view).add_child(node)

## The stone of an abutment under a bridge of look `look` (the prop's appearance): a stone or marble bridge's own
## (ObjectBridges.deck_stone()), and under any other a dark rock like the banks'. A pale grey read as a box that
## did not belong to the bridge (the user, 2026-09-30).
static func colour_for(look: String) -> Color:
	if look.contains("marble"):
		return Color(0.66, 0.64, 0.6)
	if look.contains("stone"):
		return Color(0.43, 0.43, 0.4)
	return Color(0.36, 0.34, 0.3)

## The bank across side `side` of bridge `id`, dry land the deck is walked onto, whose side holds the deck's height
## (MapElevation.abutment(), asked from the bank), or "" for none.
static func bank_across(catalogue: MapCatalogue, id: String, side: int) -> String:
	var layout: MapLayout = catalogue.layout
	var back: int = (side + 2) % 4
	for other: Variant in layout.beside(id, side):
		var bank: String = str(other)
		# Walked onto from the deck, and dry: the shallows of a ford on the river's course below the Nen-i-Sul bridge
		# meet the deck as a bank does (MapElevation.continuous()) and stood a wall across the river's way.
		if bank == LayoutLand.river_under(layout, id) or not MapElevation.whole_cells(layout, bank) or layout.water(bank) \
				or not MapElevation.joined_across(catalogue, id, side, bank):
			continue
		if MapElevation.abutment(catalogue, bank, back, id, MapElevation.water_level(layout, bank)):
			return bank
	return ""

## The height of the bank's ground along its side toward the bridge, off the deck, at every STEP of the abutment's
## reach (-REACH to REACH along the side: x east on a north or south side, z south on a west or east one), never
## over UNDER_DECK under the deck's top.
static func bank_edge(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, bank: String) -> PackedFloat32Array:
	var layout: MapLayout = catalogue.layout
	var indoor: bool = MapPresentation.is_indoor(catalogue, overlay, bank)
	var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, bank, not indoor)
	# The bank's ground as its floor is drawn, its eased edge included (MapTerrain.build(); R.3 P1: relief_height() left
	# it out).
	var edge: PackedFloat32Array = PackedFloat32Array() if indoor else TerrainFacts.land_edge(catalogue, bank)
	var normal: Vector2 = outward(side)
	var tangent := Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
	var lift: float = layout.ground.room_floor(bank) - layout.ground.room_floor(id)
	var tops := PackedFloat32Array()
	var count: int = int(round(2.0 * REACH / STEP))
	for k: int in range(count + 1):
		var along: float = -REACH + 2.0 * REACH * k / count
		# The point of the side in the bank's own units, east and south of its middle.
		var local: Vector2 = -normal * Grid.SIZE * 0.5 + tangent * along
		tops.append(minf(lift + GroundHeight.room_drawn_at(relief, edge, local), -UNDER_DECK))
	return tops

## The way out of the bridge's cell across `side`, as (east, south).
static func outward(side: int) -> Vector2:
	return Vector2(Grid.OFFSETS[side].x, -Grid.OFFSETS[side].y)

## One abutment: a wall DEPTH thick against the bridge's side `side`, its top at `tops` along it (bank_edge()), its
## foot at `bottom`, all off the deck; its face into the cell, its top and its two ends. Its back stands against the
## bank's ground and is not drawn.
static func add_wall(tool: SurfaceTool, side: int, tops: PackedFloat32Array, bottom: float) -> void:
	var normal: Vector2 = outward(side)
	var tangent := Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
	var edge: float = Grid.SIZE * 0.5
	var at := func(across: float, along: float, height: float) -> Vector3:
		var flat: Vector2 = normal * across + tangent * along
		return Vector3(flat.x, height, flat.y)
	var inward := Vector3(-normal.x, 0.0, -normal.y)
	var count: int = tops.size() - 1
	for k: int in range(count):
		var a: float = -REACH + 2.0 * REACH * k / count
		var b: float = -REACH + 2.0 * REACH * (k + 1) / count
		var top_a: float = maxf(tops[k], bottom)
		var top_b: float = maxf(tops[k + 1], bottom)
		# The face into the bridge's cell.
		quad(tool, at.call(edge - DEPTH, a, bottom), at.call(edge - DEPTH, b, bottom), at.call(edge - DEPTH, b, top_b),
			at.call(edge - DEPTH, a, top_a), inward)
		# The top, from the face back to the bank; none where it is held at the deck's underside (bank_edge()), hidden under the
		# deck and flush with it and with the bridge model's own masonry there: drawn, the two fought (A3 flicker, 3184 Brandywine
		# Bridge: "two bridges flickering one over the other").
		if tops[k] >= -UNDER_DECK - 0.001 and tops[k + 1] >= -UNDER_DECK - 0.001:
			continue
		quad(tool, at.call(edge - DEPTH, a, top_a), at.call(edge - DEPTH, b, top_b), at.call(edge, b, top_b), at.call(edge, a, top_a),
			Vector3.UP)
	# The two ends.
	for end: int in [0, count]:
		var along: float = -REACH + 2.0 * REACH * end / count
		var top: float = maxf(tops[end], bottom)
		var facing: Vector2 = tangent * (-1.0 if end == 0 else 1.0)
		quad(tool, at.call(edge - DEPTH, along, bottom), at.call(edge, along, bottom), at.call(edge, along, top),
			at.call(edge - DEPTH, along, top), Vector3(facing.x, 0.0, facing.y))

## The leg of a natural bridge of rock (ObjectBridges.build_bridge_natural(); MAPEDIT.26, the Natural Bridge over the
## fissure, where the flat walls stood as "a flat grey wall with straight edges" on the cell's line): a rough face of
## rock against side `side` from `bottom` up to `tops` (bank_edge()), the arch's springing. Its foot flares out over
## the floor as fallen rock, it leans into the cell as it rises into the haunch of the deck's rock, and it wanders
## everywhere by ObjectBridges.rock_noise(), so that neither its foot nor its face follows the cell's line; towards
## the ends of its reach it comes back to the bank's own face. Faces only into the cell; its top meets the deck's rock.
## How many rows it is built in up its height, how far in it stands at its foot (with the fallen rock) and at its top,
## and how far its face wanders in and out.
const LEG_ROWS: int = 9
const LEG_FOOT: float = 1.7
const LEG_TOP: float = 2.9
const LEG_WANDER: float = 1.6

static func add_leg(tool: SurfaceTool, side: int, tops: PackedFloat32Array, bottom: float) -> void:
	var normal: Vector2 = outward(side)
	var tangent := Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
	var edge: float = Grid.SIZE * 0.5
	var count: int = tops.size() - 1
	var grid: Array[PackedVector3Array] = []
	for k: int in range(count + 1):
		var along: float = -REACH + 2.0 * REACH * k / count
		# Back to the bank's face at the ends of the reach.
		var ends: float = smoothstep(REACH, REACH - 2.2, absf(along))
		# Its top a broken line of rock, not the bank's straight edge.
		var top: float = maxf(tops[k] + 0.9 * (ObjectBridges.rock_noise(along * 0.6 + side * 19.0, 3.3) - 0.6), bottom + 0.5)
		var column := PackedVector3Array()
		for r: int in range(LEG_ROWS + 1):
			var u: float = float(r) / LEG_ROWS
			var height: float = lerpf(bottom, top, u)
			var lean: float = 0.2 + (LEG_TOP - 0.2) * u * u
			var fallen: float = (LEG_FOOT - 0.2) * pow(1.0 - u, 3.0)
			var wander: float = LEG_WANDER * ((ObjectBridges.rock_noise(along * 0.3 + side * 37.0, height * 0.35) - 0.5) * 1.6
				+ (ObjectBridges.rock_noise(along * 0.9 + side * 53.0, height * 0.9) - 0.5) * 0.8)
			var inward: float = maxf((lean + fallen + wander * (0.4 + 0.6 * (1.0 - u))) * ends, 0.0)
			var flat: Vector2 = normal * (edge - inward) + tangent * along
			column.append(Vector3(flat.x, height, flat.y))
		grid.append(column)
	var into := Vector3(-normal.x, 0.0, -normal.y)
	for k: int in range(count):
		for r: int in range(LEG_ROWS):
			rough_triangle(tool, grid[k][r], grid[k + 1][r], grid[k + 1][r + 1], into)
			rough_triangle(tool, grid[k][r], grid[k + 1][r + 1], grid[k][r + 1], into)
		# The top, from the face back to the bank, under the deck's rock.
		var back_a := Vector3(normal.x * edge + tangent.x * (-REACH + 2.0 * REACH * k / count), grid[k][LEG_ROWS].y,
			normal.y * edge + tangent.y * (-REACH + 2.0 * REACH * k / count))
		var back_b := Vector3(normal.x * edge + tangent.x * (-REACH + 2.0 * REACH * (k + 1) / count), grid[k + 1][LEG_ROWS].y,
			normal.y * edge + tangent.y * (-REACH + 2.0 * REACH * (k + 1) / count))
		rough_triangle(tool, grid[k][LEG_ROWS], grid[k + 1][LEG_ROWS], back_b, Vector3.UP)
		rough_triangle(tool, grid[k][LEG_ROWS], back_b, back_a, Vector3.UP)

## A triangle wound to face `facing`'s side, with its own flat normal.
static func rough_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, facing: Vector3) -> void:
	var cross: Vector3 = (b - a).cross(c - a)
	if cross.length_squared() < 1e-8:
		return
	if cross.dot(facing) > 0.0:
		var swap: Vector3 = b
		b = c
		c = swap
		cross = -cross
	# Godot's front faces are clockwise as seen, so the normal is the reverse of the counter-clockwise cross.
	var face: Vector3 = -cross.normalized()
	for corner: Vector3 in [a, b, c]:
		tool.set_normal(face)
		tool.add_vertex(corner)

## A flat quad a, b, c, d (in order round it) facing `facing`: its two triangles wound so that their front is on
## that side (Godot's front faces are clockwise as seen), with that normal.
static func quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, facing: Vector3) -> void:
	var corners: Array[Vector3] = [a, b, c, d]
	if (b - a).cross(c - a).dot(facing) > 0.0:
		corners = [a, d, c, b]
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(facing)
		tool.add_vertex(corners[index])
