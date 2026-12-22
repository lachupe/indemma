class_name GemStand
extends RefCounted
## A special place's gem in its socket (FEAT.287, docs/tasks/backlog/features/FEAT.287.md): the model the bake's record names, stood
## where the bake laid its bed (surface.json `sockets`, WorldSurface.sockets: bake/sockets/socket_bed.py, checked by bake/sockets/socket_fit.py).
## Nothing here reads the ground: the bed is level at the row's `level`, the model's bottom stands at `level - sink` (a sunk base: the
## crown's drum let into the hill top), and its parts (a few fallen blocks at the drum's foot) on the bed. A room ATOP the gem stands
## on the gem's floor because the bake gave it that floor (the row's `floors`, GroundHeight.baked_floor()), so the room's frame is the
## flagstones'. A row the fit check failed draws no bed: its model alone as before the gem where the bake's switch keeps the old drawing.
## Built with the room's props (MapWindow, after MapProps.build()), by the first room on or atop the gem, as part of the room: it fades
## and hides with it; an instance front AWAY from its room (the Dunlending camp south of 12998) by the room it is entered from, with its
## palisade ring as the bake decided it (PalisadeRing.of_row()). No Placement, no MapProps.seat(), no ModelFooting: those seat things on read
## ground (tests/architecture_smoke.gd `gem_seat`, allowlist 0).

## The least mean brightness (sRGB, the texture's own before the room's palette) a gem's part is drawn at (not its one model: a whole
## model is the place's look as made, the Dol Guldur rockspire's black rock). Seen from
## above, the high view, a darker piece read as a hole in the bed, not as a thing on it (the Blackened Outpost's black-dyed orc
## tents, ks2_orc_tent_black: mean 0.17, "black holes from above", 2026-11-22: a tent's steep cloth faces the high view edge on, so
## its texture's light is all it shows; lifted to 0.3 the tents still drew at a fifth of the bare earth's light); a gem is a landmark and
## must read (the user's rule: nothing darkens the view). The piece keeps its hue and the room's palette, only its light is raised to this (lift()).
const LEAST_BRIGHTNESS: float = 0.45

## A part's `rise` (FIX.308, the user 2026-12-01: "let the houses climb a bit"): a house stands that much over the bed, on nothing but its
## own footing (the user, 2026-12-01, of a stone block under it: "Better without this thing then with it"; then "Lower the houses": a rise
## stays within what the house's own footing hides). The schema keeps a rise in 0..GemSchema.RISE_MOST.

## The node the gem stands under, in the room's view.
const NODE_NAME: String = "Gem"
## A gem model's front faces north at turn 0, as a prop facing 0 does (Compass.yaw_of(0.0)); `turn` turns it counter clockwise.
const FRONT_YAW: float = PI
const CHANNEL_BED: float = 0.65

## Stands the drawn gem room `view` carries (carrier()) under it; null where it carries none, or its model is not installed. A gem that
## failed the fit check and keeps the place's old drawing (the row's `fallback` "old", the bake's switch) stands its model alone (old()).
static func stand(view: MapRoomView, catalogue: MapCatalogue) -> Node3D:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout == null or layout.ground == null or layout.ground.land.surface == null:
		return null
	for floor_row: Variant in layout.ground.land.surface.floor_gems_of(view.id):
		stand_floor(view, floor_row as Dictionary, layout)
	var row: Dictionary = layout.ground.land.surface.socket_of(view.id)
	if row.is_empty():
		return old(view, layout.ground.land.surface.failed_socket_of(view.id), layout.cell_of(view.id))
	hang_gates(view, catalogue, row)        # the leaves of the gates its ways in from this room pass (FIX.604)
	# the model's own leaves on the exits of this room (FEAT.324), lifted as the model they are cut from
	for leaf: MeshInstance3D in GemLeaves.hang(view, spot_in(row, layout, view.id) if (row.get("leaves", []) as Array).size() > 0 else Transform3D.IDENTITY, row):
		if bool((NatureKit.entry_of(piece_of(row)).get("gem", {}) as Dictionary).get("lift", false)):
			lift(leaf, view)
	# (a gem is something to stand: a model, parts, or a ring; the Dunlending village with its parts lost stood nothing, not even its ring)
	if carrier(row) != view.id or piece_of(row).is_empty() and (row.get("parts", []) as Array).is_empty() and not PalisadeRing.palisaded_row(row):
		return null
	var holder := Node3D.new()
	holder.name = NODE_NAME
	holder.transform = spot_in(row, layout, view.id)
	holder.set_meta("gem", str(row.get("id", "")))
	var piece: String = piece_of(row)
	if not piece.is_empty():
		var model: MeshInstance3D = MapProps.kit_piece({"piece": piece}, view)
		if model == null:
			holder.free()
			return null
		if bool((NatureKit.entry_of(piece).get("gem", {}) as Dictionary).get("lift", false)):
			lift(model, view)       # a model its gem block marks dark as made (the orc camp's black-stained stakes and tents)
		holder.add_child(model)
	var gate := GemLeaves.outer_pair(catalogue, view.id, row)
	var halves: Array[MeshInstance3D] = []
	var parts := town_parts(holder, row) + TypedRead.arr(row, "plug")
	var quay_base := 0.0
	var masonry: Array[AABB] = []
	if row.has("waterway"):
		quay_base = channel_foot(row)
	for part: Variant in parts:
		var p: Dictionary = part
		var asked: Dictionary = {"piece": str(p["piece"])}
		if p.get("tint") is String:
			asked["tint"] = str(p["tint"])
		var node: MeshInstance3D = MapProps.kit_piece(asked, view)
		if node == null:
			continue
		lift(node, view)
		node.transform = part_spot(p, float(row.get("sink", 0.0))) * node.transform
		holder.add_child(node)
		if TypedRead.flag(p, "quay") and quay_base < 0:
			var bounds := node.transform * node.get_aabb()
			var bottom := quay_base
			var foot := bounds.position
			foot.y = bottom
			var size := bounds.size
			size.y = bounds.position.y - bottom + 0.05
			if size.y > 0.0:
				masonry.append(AABB(foot, size))
		if p["piece"] == gate.get("outer_pair"):
			halves.append(node)
	if not masonry.is_empty():
		HouseKitCrown.add_course(holder, "QuayFoundations", masonry, HouseKitCrown.material_for("rubble", "82786a"))
	if row.has("waterway"):
		WaterArch.stand(holder, row, quay_base)
	if halves.size() == 2:
		GemLeaves.hang_pair(view, holder, gate["direction"], halves)
	var ring: Node3D = PalisadeRing.of_row(row)     # its enclosure, as the bake decided it (gates on its ways in)
	if ring != null:
		holder.add_child(ring)
	view.add_child(holder)
	return holder

## A model on the room's own floor (a `socket: floor` row, bake/sockets/socket_bed.py floor_row(): no bed, any room, at any depth), in that room's view.
static func stand_floor(view: MapRoomView, row: Dictionary, layout: MapLayout) -> Node3D:
	var model: MeshInstance3D = MapProps.kit_piece({"piece": piece_of(row)}, view)
	if model == null:
		return null
	var holder := Node3D.new()
	holder.name = NODE_NAME + "Floor"
	var own: Transform3D = Transform3D(RectIndex.size_basis(layout, view.id), RectIndex.size_offset(layout, view.id))
	holder.transform = own.affine_inverse() * floor_spot(row)
	holder.set_meta("gem", str(row.get("id", "")))
	holder.add_child(model)
	view.add_child(holder)
	return holder

## Where a floor model stands in its room's frame (the frame's 0 is the room's floor): its bottom on the floor (less a sunk base), `at`
## [east, north] units from the room's middle, turned by its `turn`, at its `scale`. The bake's numbers only.
static func floor_spot(row: Dictionary) -> Transform3D:
	var at: Array = row.get("at", [0.0, 0.0])
	var scale: float = float(row.get("scale", 1.0))
	var place := Vector3(float(at[0]), -float(row.get("sink", 0.0)) * scale, -float(at[1]))
	return Transform3D(Basis(Vector3.UP, FRONT_YAW + deg_to_rad(float(row.get("turn", 0.0)))).scaled(Vector3.ONE * scale), place)

## A failed gem's old drawing (FEAT.287: the place as before the gem, its bed not laid, its room's own props, sides and icon): its model
## alone, as the room's hand line stood it before (the Crown of Weathertop's whole model), its floor at the room's floor; no parts, no
## ring (an instance front's old icon and ring are LocalSpaceRoot's, GemStand.fronts() false). null for none.
static func old(view: MapRoomView, row: Dictionary, cell: Vector3i) -> Node3D:
	if row.is_empty() or carrier(row) != view.id or piece_of(row).is_empty():
		return null
	var model: MeshInstance3D = MapProps.kit_piece({"piece": piece_of(row)}, view)
	if model == null:
		return null
	var holder := Node3D.new()
	holder.name = NODE_NAME
	holder.transform = old_spot(row, cell, view.id)
	holder.set_meta("gem", str(row.get("id", "")))
	holder.set_meta("fallback", "old")
	holder.add_child(model)
	view.add_child(holder)
	return holder

## Where a failed gem's model stands in its room's frame: at the socket's centre, turned by its turn, the room's floor on the gem's floor
## (a room ATOP it: the gem's `floor` over the model's bottom) or on its base (a room ON it: the base let down by its `sink`).
static func old_spot(row: Dictionary, cell: Vector3i, id: String) -> Transform3D:
	var centre: Array = row.get("centre", [cell.x, cell.y])
	var atop: bool = str((row.get("rooms", {}) as Dictionary).get(id, "")) == "atop"
	var under: float = float(row.get("floor", 0.0)) if atop else float(row.get("sink", 0.0))
	var at := Vector3((float(centre[0]) - cell.x) * Grid.SIZE, -under, -(float(centre[1]) - cell.y) * Grid.SIZE)
	return Transform3D(Basis(Vector3.UP, FRONT_YAW + deg_to_rad(float(row.get("turn", 0.0)))), at)

## FIX.604 (design section 3.4, step S7 early): hangs a leaf in each gate of gem `row`'s ring (PalisadeRing.gate_frames()) whose way comes from
## room `view` and whose game exit has a door (PalisadeRing.gate_doors()): the ring gate's own leaf (GemRingGate.hang(): the leaf a
## palisade ring's gate hangs in a miniature, RoomDoors.GATE_HALF wide, which the ring's gate model is built to take), in the room's view so
## it turns with the room's door: hung shut, opened by the exit's state (DoorState), always outward (the user, 2026-11-19: Door.fixed); a
## hidden door is a gate anyone sees (DoorLook.SEEN_FAMILIES, FIX.512), shut until found and opened. An exit with no door hangs none: the
## gate stands open. Returns how many leaves it hung.
static func hang_gates(view: MapRoomView, catalogue: MapCatalogue, row: Dictionary) -> int:
	var layout: MapLayout = catalogue.layout
	var hung: int = 0
	for gate: Dictionary in PalisadeRing.gate_doors(catalogue, row, view.id):
		var holder := Node3D.new()
		holder.name = Door.GEM_GATE + str(gate["direction"])   # where WayLid.door_leaves() finds it: DoorState turns it
		holder.transform = spot_in(row, layout, view.id) * (gate["frame"] as Transform3D)   # the gem's frame as its carrier's holder stands it
		view.add_child(holder)
		GemRingGate.hang(view, holder, Transform3D.IDENTITY)
		for leaf: Node in holder.get_children():
			if Door.of(leaf) != null:
				Door.of(leaf).fixed = true
				hung += 1
	return hung

static func town_parts(holder: Node3D, row: Dictionary) -> Array:
	var parts := TypedRead.arr(row, "parts")
	if row.get("gem") != "instance_front" or parts.is_empty():
		return parts
	var space := TypedRead.text(row, "space")
	var plan := HouseKitCrown.portal_plan(space)
	var socket := TypedRead.dict(plan, "socket")
	if socket.is_empty() or socket.get("id") != row.get("id") or not TypedRead.flag(row, "drawn") or not TypedRead.flag(row, "laid"):
		return parts
	var roads := TypedRead.dict(socket, "roads")
	var gates := TypedRead.arr(TypedRead.dict(row, "enclosure"), "gates")
	for room: String in roads:
		if not TypedRead.dict(row, "rooms").has(room):
			return parts
		var matched := false
		for gate: Dictionary in gates:
			if gate.get("room") == room and gate.get("side") == roads[room]:
				matched = true
		if not matched:
			return parts
	var replacements := TypedRead.arr(socket, "replace")
	var missing := replacements.duplicate()
	var retained := []
	for part: Dictionary in parts:
		var piece := TypedRead.text(part, "piece")
		if not replacements.has(piece):
			retained.append(part)
		elif missing.has(piece):
			missing.erase(piece)
		else:
			return parts
	if not missing.is_empty() or replacements.is_empty():
		return parts
	var town := PortalIcon.new()
	town.name = "Settlement"
	if not HouseKitCrown.build_exterior(town, space, plan):
		town.free()
		return parts
	town.transform = Transform3D(Basis(Vector3.UP, -FRONT_YAW), Vector3.UP * TypedRead.num(row, "sink"))
	holder.add_child(town)
	return retained


## The gem's own model, "" for none: a row with no piece (the Dunlending camp, built of its parts and ring) carries `piece` null, which
## str() would make "<null>" (the preview of 2026-11-16 drew nothing of the camp: the model "<null>" was not found).
static func piece_of(row: Dictionary) -> String:
	return str(row["piece"]) if row.get("piece") is String else ""

## The room that draws the gem: the first of its rooms on or atop it, by id; for a gem none stands on (an instance front AWAY from the
## room it is entered from: the Dunlending camp south of 12998), the room whose plate the bake laid its bed in (the row's `carrier`), so
## the camp is built, fades and hides with the room one sees it from. "" for none.
static func carrier(row: Dictionary) -> String:
	var rooms: Dictionary = row.get("rooms", {})
	var ids: Array = rooms.keys().filter(func(id: Variant) -> bool: return str(rooms[id]) in ["on", "atop"])
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	return str(ids[0]) if not ids.is_empty() else str(row.get("carrier", ""))

## Whether local space `space` has a drawn gem as its outside (WorldSurface.socket_of_space()): LocalSpaceRoot then stands no model, ground
## or ring of its own at its way in (the gem is all of them).
static func fronts(layout: MapLayout, space: String) -> bool:
	return layout != null and layout.ground != null and layout.ground.land.surface != null and not layout.ground.land.surface.socket_of_space(space).is_empty()

## What way_piece() gives for a way the drawn gem draws itself: no piece stands there.
const FRONTED: String = "<gem>"

## The piece at a way from room `room` into local space `space` whose Portal is `portal` (BakedEdges.portal_on()): FRONTED where the drawn
## gem of `space` (surface.json `sockets`, laid and drawn: the bake's verdict) is entered from `room` -- the way bake/sockets/gem_fronts.py marks,
## read from the row itself, so no record that lost the mark draws the old way-in model (MAPEDIT.1089: a live edge record, made again
## after the overlay moved, kept `piece` "" without `gem`, and LocalSpaceRoot.configure_portal() stood its fallback hut at the Blackened
## Outpost's 111659 and 112378). Else, for a way the bake marked as a gem's whose fit check failed, the way's old piece (`gem_old_piece`,
## the row's fallback: the place as before the gem); else its `piece`.
static func way_piece(layout: MapLayout, portal: Dictionary, space: String, room: String) -> String:
	if fronted_way(layout, space, room):
		return FRONTED
	if portal.has("gem"):
		return str(portal.get("gem_old_piece", portal.get("piece", "")))
	return str(portal.get("piece", ""))

## Whether the way from room `room` into space `space` is drawn by that space's drawn gem (bake/sockets/gem_fronts.py fronted(): the gem's row names
## the space and the room is one of its rooms).
static func fronted_way(layout: MapLayout, space: String, room: String) -> bool:
	if not fronts(layout, space):
		return false
	var row := layout.ground.land.surface.socket_of_space(space)
	return TypedRead.dict(row, "rooms").has(room) or TypedRead.arr(TypedRead.dict(row, "waterway"), "openings").any(
		func(opening: Dictionary) -> bool: return str(opening.get("portal", "")) == room)

static func channel_foot(row: Dictionary) -> float:
	var foot := 0.0
	for level: Variant in TypedRead.arr(TypedRead.dict(row, "waterway"), "levels"):
		foot = minf(foot, float(level) - float(row["level"]) - CHANNEL_BED)
	return foot

## Where the gem's model stands in the frame of the room in `cell` whose floor is `room_floor`: its bottom at the bed's level less its
## sink, its middle at the socket's centre, turned by its turn, at its `scale` (sockets S3: uniform, the bake's solved one; the model, its
## parts and its ring scale together). The bake's numbers only.
static func spot(row: Dictionary, cell: Vector3i, room_floor: float) -> Transform3D:
	var centre: Array = row.get("centre", [cell.x, cell.y])
	var scale: float = float(row.get("scale", 1.0))
	var bottom: float = float(row["level"]) - float(row.get("sink", 0.0)) * scale
	var at := Vector3((float(centre[0]) - cell.x) * Grid.SIZE, bottom - room_floor, -(float(centre[1]) - cell.y) * Grid.SIZE)
	return Transform3D(Basis(Vector3.UP, FRONT_YAW + deg_to_rad(float(row.get("turn", 0.0)))).scaled(Vector3.ONE * scale), at)

## The gem's frame in the view of room `id` as the window stands that view (RectIndex.room_transform(): its cell, floor, and a sized or
## off-centre room's size_basis() and size_offset()): the one placement the gem, its parts and ring (stand(), in its carrier's view) and its
## gate leaves (hang_gates(), in each entering room's view) share, so a leaf always stands in its gate whichever room draws it.
static func spot_in(row: Dictionary, layout: MapLayout, id: String) -> Transform3D:
	var own: Transform3D = Transform3D(RectIndex.size_basis(layout, id), RectIndex.size_offset(layout, id))
	return own.affine_inverse() * spot(row, layout.cell_of(id), layout.ground.room_floor(id))

## A part's place in the gem's frame: `at` [east, north] units of the gem's front at turn 0, on the bed (`sink` over the model's
## bottom, less the piece's own sink), turned by its `turn` (degrees counter clockwise), at its `scale`.
static func part_spot(part: Dictionary, sink: float) -> Transform3D:
	var at: Array = part["at"]
	var scale: float = float(part.get("scale", 1.0))
	# (the gem's frame is turned FRONT_YAW: its east is the world's west at turn 0); the piece's own `sink` (data/props/imported_pieces.json)
	# let into the bed: a tent's round ground plate under it, not a dark disc on it
	var own: float = float(NatureKit.entry_of(str(part.get("piece", ""))).get("sink", 0.0))
	var place := Vector3(-float(at[0]), sink - own * scale + float(part.get("rise", 0.0)), float(at[1]))
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(part.get("turn", 0.0)))).scaled(Vector3.ONE * scale), place)

## The height a room ATOP the gem stands at over the model's bottom (the gem's floor), and where that is in the room's frame: the
## row's `floors` less the model's bottom. A rule the smoke holds: the two meet within 0.05.
static func floor_over_bottom(row: Dictionary, id: String) -> float:
	return float((row.get("floors", {}) as Dictionary).get(id, NAN)) - (float(row["level"]) - float(row.get("sink", 0.0)) * float(row.get("scale", 1.0)))

## Draws a gem's model or part `node` (MapProps.kit_piece(): in room `view`'s palette) no darker than LEAST_BRIGHTNESS: each surface whose
## texture is darker on the mean (Palette.mean_colour()) takes the room's tint raised by the ratio, so its mean lands on it.
static func lift(node: MeshInstance3D, view: MapRoomView) -> void:
	if node == null or node.mesh == null or view == null:
		return
	for surface: int in range(node.mesh.get_surface_count()):
		var gain: float = lift_gain(Palette.mean_colour(node.mesh, surface))
		if gain <= 1.0:
			continue
		var tint: Color = view.kit_tint
		node.set_surface_override_material(surface, Palette.shade(node.mesh.surface_get_material(surface) as StandardMaterial3D,
			Color(tint.r * gain, tint.g * gain, tint.b * gain, tint.a), view.kit_saturation))

## How much a surface of mean colour `mean` is lifted (lift()): LEAST_BRIGHTNESS over its brightness where that is below, else 1. A near
## black mean (under 0.02: a flat black or an unread texture) is left alone: no ratio lifts it sensibly.
static func lift_gain(mean: Color) -> float:
	var brightness: float = mean.r * 0.2126 + mean.g * 0.7152 + mean.b * 0.0722
	return LEAST_BRIGHTNESS / brightness if brightness >= 0.02 and brightness < LEAST_BRIGHTNESS else 1.0
