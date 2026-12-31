class_name GardenCrossing
extends RefCounted

const Bridge = preload("res://src/runtime/rooms/garden_bridge.gd")
const NARROW := 1.15
const ORDINARY := 1.4
const HEDGED := 2.0 * Bridge.WALK * Bridge.UNIT
const FLARE := 1.0
const RISE := 0.45
const SLAB := 0.18
const EDGE := 0.1
const COPING := 0.06
const DEEP := 0.26
const RAIL := 0.89
const HANDRAIL := 0.045
const PANEL := 0.62
const BAY := 3
const RISER := 0.23
const FLIGHT_DEEP := 0.3
const LEG := 0.07
const SPRING := 2.35
const INSET := 0.3
const RIB := Vector2(0.06, 0.15)
const SPROUT := 0.045
const GROWN := 0.7
const STONE := "white_stone"
const WHITE := "f7f2e3"
const CLAY := "clay"
const CLAY_TONE := "b98564"
const BOX := Vector3(0.6, 0.18, 0.18)
const BRACKET := 0.022
const SEATED := 0.01
const HERBS := 14
const HERB_SIZE := Vector2(0.16, 0.2)
const HERB_STAND := 0.045
const HERB_LIFT := 0.9
const HERB_LEAN := 0.5
const BLOOMS := 4
const BLOOM_SIZE := Vector2(0.12, 0.11)
const POT: Array[Vector2] = [Vector2(0.115, 0.0), Vector2(0.16, 0.22), Vector2(0.18, 0.24), Vector2(0.18, 0.3)]
const POT_SIDES := 8
const LIP := 0.018
const SUNK := 0.035
const EARTH := "3d2f22"
const POT_HERBS := 9
const POT_BLOOMS := 5
const METRES := "metres"
const TOWARD := "toward"
const FOOT := "foot"
const DROP := "drop"
const FLIGHT := "StairParts"

static func arch_fit(catalogue: MapCatalogue, id: String, key: String) -> Dictionary:
	if TypedRead.text(BridgeCatalogue.room(key), "rails") != "carved":
		return {}
	var layout := catalogue.layout
	var under := RoomFloor.room_under(layout, id)
	if under.is_empty():
		return {}
	for side: int in MapLayout.HORIZONTAL.size():
		for other: String in catalogue.room_table.leads(id, MapLayout.HORIZONTAL[side]):
			if PropLooks.bridge_model(OverlayKeys.stable_key(catalogue, other)) != BridgeModel.GARDEN:
				continue
			var along_x := side % 2 == 0
			var toward := 1.0 if MapLayout.HORIZONTAL[side] in ["east", "north"] else -1.0
			var dims := layout.dims_of(id)
			var scale := clampf(layout.scale_of(id), 0.01, 1.0)
			var axis := 0 if along_x else 1
			var land := layout.rect_of(under)
			var edge := land.end[axis] if toward > 0.0 else land.position[axis]
			return {METRES: Vector3(dims[axis], scale, scale), TOWARD: toward, FOOT: absf(edge - layout.rect_of(id).get_center()[axis]) * Grid.SIZE - INSET,
				DROP: drop_under(layout, id, under)}
	return {}

static func drop_under(layout: MapLayout, id: String, under: String) -> float:
	var frame := layout.frame_of(id)
	return SpaceRead.floor_in_frame(layout, id, frame) - SpaceRead.floor_in_frame(layout, under, frame)

static func carries(catalogue: MapCatalogue, id: String, direction: String, kind: String, material: String) -> bool:
	if catalogue == null or catalogue.layout == null or kind != "stairs" or material != "stone" or not direction in ["up", "down"]:
		return false
	var far := KnownWays.far_end(catalogue, id, direction, DiscoveryPolicy.of(catalogue))
	var low := id if direction == "up" else far
	var high := far if direction == "up" else id
	if low.is_empty() or high.is_empty() or catalogue.layout.ground.deck_over(low) != high:
		return false
	return KitStair.people_of(KitStair.kit_for(BakedRooms.word(catalogue, low, "kit"), BakedRooms.word(catalogue, low, "culture"))) == "elven"

static func clear_of(catalogue: MapCatalogue, id: String, width: float) -> float:
	var deck := KnownWays.far_end(catalogue, id, "up", DiscoveryPolicy.of(catalogue))
	var narrow := not arch_fit(catalogue, deck, OverlayKeys.stable_key(catalogue, deck)).is_empty()
	return minf(NARROW if narrow else ORDINARY, width - 2.0 * EDGE)

static func started() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_uv(Vector2.ZERO)
	return tool

static func stand(parent: Node3D, label: String, tool: SurfaceTool, shape: Basis, kind := STONE, tone := WHITE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = GpuReadback.made(tool)
	node.material_override = HouseScans.shared_for(kind, tone, Palette.HOUSE_WALL)
	node.basis = shape
	parent.add_child(node)
	return node

static func shape_of(metres: Vector3) -> Basis:
	return Basis.from_scale(Vector3.ONE / metres)

static func build_arch(deck: Node3D, fit: Dictionary) -> void:
	var metres: Vector3 = fit.get(METRES, Vector3(0.375, 0.433, 0.433))
	var toward := TypedRead.num(fit, TOWARD, 1.0)
	var drop := TypedRead.num(fit, DROP, Grid.LEVEL_HEIGHT)
	var span := ObjectBridges.DECK_LENGTH * metres.x
	var shape := shape_of(metres) * Basis.from_scale(Vector3(toward, 1.0, toward))
	var stone := started()
	arch_walk(stone, span)
	arch_supports(stone, span, drop, TypedRead.num(fit, FOOT, span * 0.5 + 1.0))
	var clay := started()
	var body := Bridge.Growth.new()
	var leaves := Bridge.Growth.new()
	for side: float in [-1.0, 1.0]:
		for i: int in post_bays(span):
			var at := box_at(i, side, span)
			flower_box(clay, body, leaves, at, Vector3.RIGHT, i + int(side))
			brackets(stone, at, side, span)
	stand(deck, Bridge.Span.ROAD_NODE, stone, shape)
	stand(deck, "Boxes", clay, shape, CLAY, CLAY_TONE)
	Bridge.plant(deck, body, leaves, shape)
	var profile := PackedFloat32Array()
	for i: int in BridgeModel.INTERVALS + 1:
		profile.append(RISE / metres.y * DrawnGround.deck_profile(float(i) / BridgeModel.INTERVALS))
	deck.set_meta(BridgeModel.PROFILE, profile)
	var width := NARROW / metres.z
	deck.set_meta(ObjectBridges.WIDTH_META, width)
	deck.set_meta(ObjectBridges.RECT_META, Rect2(-ObjectBridges.DECK_LENGTH * 0.25, -width * 0.5, ObjectBridges.DECK_LENGTH * 0.5, width))

static func post_bays(span: float) -> int:
	return maxi(1, roundi(span / (PANEL * BAY)))

static func post_at(i: int, span: float) -> float:
	return lerpf(-span * 0.5, span * 0.5 - 0.1, float(i) / post_bays(span))

static func box_at(i: int, side: float, span: float) -> Vector3:
	var x := minf((post_at(i, span) + post_at(i + 1, span)) * 0.5, span * 0.5 - FLARE - BOX.x * 0.5 - EDGE * 0.5)
	return Vector3(x, lift_at(x, span) + COPING + RAIL - BOX.y * 0.5 - 0.02, (NARROW * 0.5 + EDGE * 0.5 + HANDRAIL - SEATED + BOX.z * 0.5) * side)

static func brackets(tool: SurfaceTool, at: Vector3, side: float, span: float) -> void:
	for end: float in [-1.0, 1.0]:
		var x := at.x + BOX.x * 0.3 * end
		var foot := Vector3(x, lift_at(x, span), (NARROW * 0.5 + EDGE * 0.7) * side)
		bar(tool, foot, Vector3(x, at.y - BOX.y * 0.5 + SEATED, at.z), BRACKET)

static func lift_at(x: float, span: float) -> float:
	return RISE * DrawnGround.deck_profile(x / span + 0.5)

static func half_at(x: float, span: float) -> float:
	return lerpf(NARROW, HEDGED, smoothstep(span * 0.5 - FLARE, span * 0.5, x)) * 0.5

static func arch_walk(tool: SurfaceTool, span: float) -> void:
	var stations := ceili(span / 0.25)
	var slab: Array[PackedVector3Array] = []
	var edges: Array[Array] = [[], []]
	for i: int in stations + 1:
		var x := span * (float(i) / stations - 0.5)
		var at := Vector3(x, lift_at(x, span), 0.0)
		var half := half_at(x, span)
		slab.append(section(at, Vector3.BACK * half, -SLAB, 0.0))
		for side: int in 2:
			edges[side].append(coping(at + Vector3.BACK * ((half + EDGE * 0.5) * (side * 2.0 - 1.0)), Vector3.BACK, -DEEP, COPING))
	loft(tool, slab)
	var bays := BAY * post_bays(span)
	for side: int in 2:
		var rings: Array[PackedVector3Array] = []
		rings.assign(edges[side])
		loft(tool, rings)
		var feet: Array[Vector3] = []
		for i: int in bays + 1:
			var x := lerpf(post_at(0, span), post_at(post_bays(span), span), float(i) / bays)
			feet.append(Vector3(x, lift_at(x, span) + COPING, (half_at(x, span) + EDGE * 0.5) * (side * 2.0 - 1.0)))
		rail(tool, feet, Vector3.BACK, true)

static func arch_supports(tool: SurfaceTool, span: float, drop: float, foot: float) -> void:
	var start := -span * 0.5
	var joint := span * 0.5
	var apart := NARROW * 0.5 + EDGE * 0.5
	trestle(tool, Vector3(start - 0.1, -drop, 0.0), Vector3.BACK, apart, drop - DEEP)
	for side: float in [-1.0, 1.0]:
		var near := PackedVector3Array()
		var far := PackedVector3Array()
		var wide := HEDGED * 0.5 + EDGE * 0.5
		for i: int in 17:
			var angle := PI * 0.5 * i / 16.0
			var x := start - 0.1 + (joint - start + 0.1) * (1.0 - cos(angle))
			near.append(Vector3(x, SPRING - drop + (drop - DEEP - SPRING) * sin(angle), (half_at(x, span) + EDGE * 0.5) * side))
			far.append(Vector3(foot - (foot - joint) * (1.0 - cos(angle)), SPRING - drop + (drop - DEEP - SPRING) * sin(angle), wide * side))
		rib(tool, near)
		rib(tool, far)
		plinth(tool, Vector3(foot, -drop, wide * side))
		bar(tool, Vector3(foot, -drop, wide * side), Vector3(foot, SPRING - drop + SEATED, wide * side), LEG)
		for i: int in range(1, 6):
			var x := lerpf(start, joint, i / 6.0)
			var from := height_on(near, x)
			var top := lift_at(x, span) - DEEP
			if top - from > 0.12:
				bar(tool, Vector3(x, from - 0.03, (half_at(x, span) + EDGE * 0.5) * side), Vector3(x, top + 0.03, (half_at(x, span) + EDGE * 0.5) * side), 0.035)

static func height_on(line: PackedVector3Array, x: float) -> float:
	for i: int in line.size() - 1:
		if x <= line[i + 1].x:
			return lerpf(line[i].y, line[i + 1].y, inverse_lerp(line[i].x, line[i + 1].x, x))
	return line[-1].y

static func build_flight(parent: Node3D, reach: float, size: Vector2, scale: float, clear: float) -> MeshInstance3D:
	var tool := started()
	lay_flight(tool, reach, size.y * scale, clear)
	return stand(parent, FLIGHT, tool, Basis.from_scale(Vector3(1.0 / scale, 1.0, 1.0 / scale)))

static func lay_flight(tool: SurfaceTool, rise: float, run: float, clear: float) -> void:
	var count := maxi(1, ceili(rise / RISER))
	var tread := run / count
	var step := rise / count
	var start := -run * 0.5
	var slope := rise / run
	var half := clear * 0.5
	for i: int in count:
		var z := start + i * tread
		var top := (i + 1) * step
		face(tool, [Vector3(-half, top, z), Vector3(half, top, z), Vector3(half, top, z + tread), Vector3(-half, top, z + tread)], Vector3.UP)
		face(tool, [Vector3(-half, top - step, z), Vector3(half, top - step, z), Vector3(half, top, z), Vector3(-half, top, z)], Vector3.FORWARD)
	var low := start + FLIGHT_DEEP / slope
	var under := rise - FLIGHT_DEEP
	face(tool, [Vector3(-half, 0.0, low), Vector3(half, 0.0, low), Vector3(half, under, -start), Vector3(-half, under, -start)], Vector3.DOWN)
	face(tool, [Vector3(-half, under, -start), Vector3(half, under, -start), Vector3(half, rise, -start), Vector3(-half, rise, -start)], Vector3.BACK)
	var cap := func(z: float) -> float: return minf(slope * (z - start) + step, rise) + COPING
	var bays := maxi(2, roundi(run / PANEL))
	for side: float in [-1.0, 1.0]:
		var x := (half + EDGE * 0.5) * side
		var board: Array[PackedVector3Array] = []
		for z: float in [start, start + (FLIGHT_DEEP + 0.03) / slope, -start - tread, -start]:
			var bottom := maxf(0.0, slope * (z - start) - FLIGHT_DEEP - 0.03)
			board.append(coping(Vector3(x, 0.0, z), Vector3.RIGHT, bottom, cap.call(z) as float))
		loft(tool, board)
		var feet: Array[Vector3] = []
		for i: int in bays + 1:
			var z := lerpf(start + 0.1, -start, float(i) / bays)
			feet.append(Vector3(x, cap.call(z) as float, z))
		rail(tool, feet, Vector3.RIGHT, false)

static func rail(tool: SurfaceTool, feet: Array[Vector3], axis: Vector3, posted_end: bool) -> void:
	var crowns: Array[Vector3] = []
	var widths: Array[float] = []
	for foot: Vector3 in feet:
		crowns.append(foot + Vector3.UP * RAIL)
		widths.append(HANDRAIL)
	KitStair.moulding(tool, crowns, widths, KitStair.LIGHT_STONE, axis)
	for i: int in feet.size():
		if i > 0:
			KitStair.leaf_panel(tool, crowns[i - 1], crowns[i], RAIL, axis)
		if i == feet.size() - 1 and posted_end or i < feet.size() - 1 and i % BAY == 0:
			KitStair.capped_post(tool, feet[i] - Vector3.UP * 0.02, crowns[i])

static func returns(tool: SurfaceTool, at: float, inner: float, outer: float) -> void:
	for side: float in [-1.0, 1.0]:
		var feet: Array[Vector3] = []
		for i: int in 3:
			feet.append(Vector3(at - EDGE * 0.5, COPING, lerpf(inner, outer, i / 2.0) * side))
		var line: Array[PackedVector3Array] = [coping(Vector3(feet[0].x, 0.0, feet[0].z), Vector3.RIGHT, -DEEP, COPING), coping(Vector3(feet[2].x, 0.0, feet[2].z), Vector3.RIGHT, -DEEP, COPING)]
		loft(tool, line)
		rail(tool, feet, Vector3.RIGHT, true)

static func trestle(tool: SurfaceTool, foot: Vector3, across: Vector3, apart: float, height: float) -> void:
	var along := across.cross(Vector3.UP)
	var top := foot + Vector3.UP * height
	for side: float in [-1.0, 1.0]:
		var base := foot + across * (apart * side)
		plinth(tool, base)
		bar(tool, base, base + Vector3.UP * height, LEG)
		var limb: Array[PackedVector3Array] = []
		for i: int in 9:
			var angle := PI * 0.5 * i / 8.0
			var point := top + across * (apart * cos(angle) * side) + Vector3.UP * (minf(apart * 1.35, height * 0.4) * (sin(angle) - 1.0))
			limb.append(section(point, along * 0.05, -0.1, DEEP - SLAB + SEATED))
		loft(tool, limb)

static func plinth(tool: SurfaceTool, at: Vector3) -> void:
	bar(tool, at, at + Vector3.UP * 0.08, 0.13)
	bar(tool, at + Vector3.UP * 0.08, at + Vector3.UP * 0.22, 0.1)

static func bar(tool: SurfaceTool, from: Vector3, to: Vector3, radius: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for at: Vector3 in [from, to]:
		var ring := PackedVector3Array()
		for k: int in 8:
			ring.append(at + Vector3(cos(TAU * (k + 0.5) / 8.0), 0.0, sin(TAU * (k + 0.5) / 8.0)) * radius)
		rings.append(ring)
	loft(tool, rings)

static func rib(tool: SurfaceTool, line: PackedVector3Array) -> void:
	var rings: Array[PackedVector3Array] = []
	var reach := 0.0
	for i: int in line.size():
		reach += line[i].distance_to(line[maxi(i - 1, 0)])
		var along := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var out := along.cross(Vector3.UP)
		out = out.normalized() if out.length() > 0.01 else Vector3.BACK
		var over := out.cross(along).normalized()
		over = over if over.y >= 0.0 else -over
		var grown := smoothstep(0.0, GROWN, reach)
		var top := line[i] + over * lerpf(SPROUT, 0.0, grown)
		var foot := line[i] - over * lerpf(SPROUT, RIB.y, grown)
		var wide := out * lerpf(SPROUT, RIB.x, grown)
		var narrow := out * lerpf(SPROUT, RIB.x * 0.45, grown)
		rings.append(PackedVector3Array([top - wide, top + wide, foot + narrow, foot - narrow]))
	loft(tool, rings)

static func section(at: Vector3, out: Vector3, low: float, high: float) -> PackedVector3Array:
	return PackedVector3Array([at - out + Vector3.UP * low, at + out + Vector3.UP * low, at + out + Vector3.UP * high, at - out + Vector3.UP * high])

static func coping(at: Vector3, across: Vector3, low: float, high: float) -> PackedVector3Array:
	var out := across * (EDGE * 0.5)
	var bevel := 0.025
	return PackedVector3Array([at - out + Vector3.UP * low, at + out + Vector3.UP * low, at + out + Vector3.UP * (high - bevel),
		at + out - across * bevel + Vector3.UP * high, at - out + across * bevel + Vector3.UP * high, at - out + Vector3.UP * (high - bevel)])

static func loft(tool: SurfaceTool, rings: Array[PackedVector3Array], caps := 2) -> void:
	for i: int in rings.size() - 1:
		var middle := (centre_of(rings[i]) + centre_of(rings[i + 1])) * 0.5
		for k: int in rings[i].size():
			var next := (k + 1) % rings[i].size()
			var corners: Array[Vector3] = [rings[i][k], rings[i][next], rings[i + 1][next], rings[i + 1][k]]
			face(tool, corners, (corners[0] + corners[1] + corners[2] + corners[3]) * 0.25 - middle)
	for end: int in caps:
		var ring := rings[-end]
		var out := centre_of(ring) - centre_of(rings[1] if end == 0 else rings[-2])
		for k: int in range(1, ring.size() - 1):
			var corners: Array[Vector3] = [ring[0], ring[k], ring[k + 1]]
			face(tool, corners, out)

static func centre_of(ring: PackedVector3Array) -> Vector3:
	var sum := Vector3.ZERO
	for point: Vector3 in ring:
		sum += point
	return sum / ring.size()

static func face(tool: SurfaceTool, corners: Array[Vector3], toward: Vector3) -> void:
	var normal := (corners[2] - corners[0]).cross(corners[-1] - corners[1] if corners.size() == 4 else corners[1] - corners[0])
	if normal.length_squared() < 1.0e-12:
		return
	normal = normal.normalized()
	normal = normal if normal.dot(toward) >= 0.0 else -normal
	if corners.size() == 4:
		BridgeAbutment.quad(tool, corners[0], corners[1], corners[2], corners[3], normal)
		return
	var turned := (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0
	for index: int in [0, 2, 1] if turned else [0, 1, 2]:
		tool.set_normal(normal)
		tool.add_vertex(corners[index])

static func planter(clay: SurfaceTool, body: Bridge.Growth, rings: Array[PackedVector3Array], inside: PackedVector3Array) -> Vector3:
	loft(clay, rings, 1)
	var brim := rings[-1]
	var middle := centre_of(brim) - Vector3.UP * SUNK
	var soil := body.points.size()
	for k: int in brim.size():
		var next := (k + 1) % brim.size()
		var low := inside[k] - Vector3.UP * SUNK
		var low_next := inside[next] - Vector3.UP * SUNK
		face(clay, [brim[k], brim[next], inside[next], inside[k]], Vector3.UP)
		face(clay, [inside[k], inside[next], low_next, low], middle - low)
		body.points.append(low)
		body.normals.append(Vector3.UP)
		body.colours.append(Color(EARTH).darkened(0.35))
	body.points.append(middle + Vector3.UP * SEATED)
	body.normals.append(Vector3.UP)
	body.colours.append(Color(EARTH))
	for k: int in brim.size():
		body.face(soil + brim.size(), soil + k, soil + (k + 1) % brim.size())
	return middle

static func flower_box(clay: SurfaceTool, body: Bridge.Growth, leaves: Bridge.Growth, at: Vector3, along: Vector3, lot: int) -> void:
	var across := along.cross(Vector3.UP)
	var half := BOX * 0.5
	var foot := oblong(at - Vector3.UP * half.y, along * half.x, across * (half.z * 0.8))
	var brim := oblong(at + Vector3.UP * half.y, along * half.x, across * half.z)
	var inside := oblong(at + Vector3.UP * half.y, along * (half.x - LIP), across * (half.z - LIP))
	var top := planter(clay, body, [foot, brim], inside)
	for i: int in HERBS + BLOOMS:
		var bloom := i >= HERBS
		var spread := fposmod((i + lot * 5) * Bridge.GOLDEN, 1.0) - 0.5
		var chance := fposmod((i + lot * 3) * Bridge.PLASTIC, 1.0) * 2.0 - 1.0
		var normal := (Vector3.UP * 0.8 + (across * chance + along * spread) * HERB_LEAN).normalized()
		var spot := top + along * (BOX.x * 0.86 * spread) + across * (BOX.z * 0.36 * chance) + Vector3.UP * (HERB_STAND + 0.02 * (1.0 - absf(chance)))
		if bloom:
			Bridge.card(leaves, spot + normal * 0.09, normal, i * 2.4, BLOOM_SIZE, Bridge.BLOSSOM_AT[i % 2], Bridge.BLOSSOM, 0.0)
		else:
			Bridge.card(leaves, spot, normal, i * 1.7, HERB_SIZE, Bridge.SPRAY_AT[i % 4], Bridge.SPRAY, HERB_LIFT)

static func oblong(at: Vector3, along: Vector3, across: Vector3) -> PackedVector3Array:
	return PackedVector3Array([at - along - across, at + along - across, at + along + across, at - along + across])

static func round_at(at: Vector3, radius: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for k: int in POT_SIDES:
		ring.append(at + Vector3.RIGHT.rotated(Vector3.UP, TAU * k / POT_SIDES) * radius)
	return ring

static func pot(clay: SurfaceTool, body: Bridge.Growth, leaves: Bridge.Growth, foot: Vector3, lot: int) -> void:
	var rings: Array[PackedVector3Array] = []
	for shape: Vector2 in POT:
		rings.append(round_at(foot + Vector3.UP * shape.y, shape.x))
	var brim := POT[-1]
	var top := planter(clay, body, rings, round_at(foot + Vector3.UP * brim.y, brim.x - LIP))
	for i: int in POT_HERBS + POT_BLOOMS:
		var reach := sqrt(fposmod((i + lot) * Bridge.PLASTIC, 1.0))
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + lot) * Bridge.GOLDEN)
		var normal := (Vector3.UP * 0.8 + out * (reach * HERB_LEAN)).normalized()
		var spot := top + out * (brim.x * 0.8 * reach) + Vector3.UP * (HERB_STAND + 0.02 * (1.0 - reach))
		if i < POT_HERBS:
			Bridge.card(leaves, spot, normal, i * 1.7, HERB_SIZE, Bridge.SPRAY_AT[i % 4], Bridge.SPRAY, HERB_LIFT)
		else:
			Bridge.card(leaves, spot + normal * 0.1, normal, i * 2.4, BLOOM_SIZE, Bridge.BLOSSOM_AT[i % 2], Bridge.BLOSSOM, 0.0)
