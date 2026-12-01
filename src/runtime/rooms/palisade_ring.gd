class_name PalisadeRing
extends RefCounted

## The one palisade round a palisaded settlement drawn as a miniature (Settlements.palisade_footprint(), FEAT.201; the
## user, 2026-11-06 at In Front of a Palisade 12998: "one palisade round the whole village", gates at its ways, no mixed
## edge). Its rooms stand small and apart on its footprint, so a run along each room's own side (LowWallRun "palisade")
## stood low and pale with grass between: the ring stands once on the footprint's edge instead, at full size in the
## parent's frame, the village palisade run (LowWallRun.PIECES "palisade") along each side, the next batch's ring corner at
## each corner, and the settlement's gate (Settlements.ring_gate_model()) wherever a way out of its rooms crosses the ring.
##
## Built in the footprint's frame (RectIndex.footprint_transform(): centred on the footprint, its front to -Z), on its ground.

## The corner piece: two runs meeting at a taller post, its post at the (-X, +Z) corner of its 4 by 4 box, its runs along
## that box's +Z and -X edges.
const CORNER: Dictionary = {"path": "res://assets/props/meshy-next/Palisade_Ring_Corner.glb", "reach": 4.0, "height": 3.6,
	"name": "PalisadeCorner", "post": Vector2(-1.0, 1.0)}
## How far inside the footprint's edge the ring's line runs, and how far its pieces are sunk into the ground, which slopes.
const INSET: float = 0.3
const SINK: float = 0.25

## The ring of miniature `space` under `root`, which stands at the space's frame (LocalSpaceRoot.configure()), where the space
## is a palisaded settlement drawn as a miniature (Settlements.palisade_footprint()): in the footprint's frame as the
## miniature's shell (LocalSpaceRoot.build_shell()), a gate wherever a way out of one of its rooms on the land crosses the
## ring, at that room's side. Nothing where it is no such settlement.
static func stand(root: Node3D, catalogue: MapCatalogue, overlay: MapOverlay, space: StringName) -> void:
	var layout: MapLayout = catalogue.layout
	if not Settlements.ring_on_footprint(layout, space) or not Settlements.palisaded_space(catalogue, overlay, layout, space):
		return
	var record: Dictionary = layout.space(space)
	var size: Vector2 = LayoutPlacement.fit_units(record, Vector2.ONE * Grid.SIZE)
	var quarter: bool = posmod(roundi(LayoutPlacement.fit_facing(record) / 90.0), 2) == 1
	var across: float = size.y if quarter else size.x
	var deep: float = size.x if quarter else size.y
	var holder := Node3D.new()
	holder.name = "PalisadeRing"
	root.add_child(holder)
	# A miniature's root stands at its rooms' frame, an instance's at its footprint (LocalSpaceRoot.configure()).
	var to_footprint: Transform3D = layout.frame_transform(space).affine_inverse() * RectIndex.footprint_transform(layout, space)
	holder.transform = to_footprint if Settlements.palisade_footprint(layout, space) else Transform3D.IDENTITY
	var back: Transform3D = to_footprint.affine_inverse()
	var claimed: Array = record.get("claimed", record.get("members", []))
	var gates: Array[Dictionary] = []
	for member: Variant in record.get("members", []):
		var id: String = str(member)
		if not catalogue.rooms.has(id) or layout.frame_of(id) != space:
			continue
		var placed: Transform3D = RectIndex.authored_placement(layout, id)
		for side: int in range(4):
			var targets: Array = (catalogue.exits_of(id).get(Grid.SIDES[side], {}) as Dictionary).get("outgoing", [])
			if targets.is_empty() or targets.any(func(target: Variant) -> bool: return str(target) in claimed or not catalogue.rooms.has(str(target))):
				continue
			var step: Vector3i = Grid.OFFSETS[side]
			var out: Vector3 = back * (placed * (Vector3(step.x, 0.0, -step.y) * Grid.SIZE * 0.5))
			var ring_side: int = (2 if out.z > 0.0 else 0) if absf(out.z) / deep >= absf(out.x) / across else (1 if out.x > 0.0 else 3)
			var outward: Vector2 = SIDE_OUT[ring_side]
			var along: float = Vector2(out.x, out.z).dot(Vector2(outward.y, -outward.x))
			if not gates.any(func(gate: Dictionary) -> bool: return int(gate["side"]) == ring_side and absf(float(gate["along"]) - along) < Grid.SIZE * 0.5):
				gates.append({"side": ring_side, "along": along})
	build(holder, across, deep, gates, Settlements.settlement_culture(catalogue, overlay, space), Settlements.ring_gate(catalogue, space))

## The ring of a gem in its socket (FEAT.287: the Dunlending camp south of 12998), built from its row as the bake decided it once
## (surface.json `sockets`, bake/socket_bed.py gates_of(): `enclosure` {kind, culture, gates [{side, offset}]}, `size` [width, depth],
## `sink`), in the gem's frame (GemStand.stand(): turned PI past the land's), on its bed. Null where the row has no palisade.
static func of_row(row: Dictionary) -> Node3D:
	if HedgeRing.hedged_row(row):
		return HedgeRing.of_row(row)
	if not palisaded_row(row):
		return null
	var gates: Array[Dictionary] = row_gates(row)
	var holder := Node3D.new()
	holder.name = "PalisadeRing"
	holder.transform = row_frame(row)
	var size: Array = row["size"]
	if not build(holder, float(size[0]), float(size[1]), gates, str((row["enclosure"] as Dictionary).get("culture", ""))):
		holder.free()
		return null
	return holder

## Whether gem row `row` has a palisade ring (its `enclosure` kind "palisade", with its `size`).
static func palisaded_row(row: Dictionary) -> bool:
	var enclosure: Variant = row.get("enclosure")
	return enclosure is Dictionary and str((enclosure as Dictionary).get("kind", "")) == "palisade" and row.get("size") is Array

## Whether gem row `row` has a ring of either kind, palisade or hedge (HedgeRing).
static func ringed_row(row: Dictionary) -> bool:
	return palisaded_row(row) or HedgeRing.hedged_row(row)

## The ring's frame in the gem's (GemStand.stand(): turned PI past the land's), on its bed (the row's `sink` over the model's bottom).
static func row_frame(row: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), Vector3.UP * float(row.get("sink", 0.0)))

## The gates of gem row `row`'s ring as build() takes them, each with the room its way comes from (the row's `enclosure.gates`
## [{side, offset, room}], bake/socket_bed.py gates_of()): [{"side", "along", "room"}].
static func row_gates(row: Dictionary) -> Array[Dictionary]:
	var gates: Array[Dictionary] = []
	for gate: Variant in ((row.get("enclosure", {}) as Dictionary).get("gates", []) as Array):
		var side: int = ["north", "east", "south", "west"].find(str((gate as Dictionary).get("side", "")))
		if side < 0:
			continue
		var offset: float = float((gate as Dictionary).get("offset", 0.0))
		# its spot on the side (x east, z south of the middle), and how far along the side that is seen from outside (build())
		var spot := Vector2(offset, 0.0) if side % 2 == 0 else Vector2(0.0, -offset)
		gates.append({"side": side, "along": spot.dot(Vector2(SIDE_OUT[side].y, -SIDE_OUT[side].x)), "room": str((gate as Dictionary).get("room", ""))})
	return gates

## FIX.604: where each gate of gem row `row`'s ring stands, in the gem's frame (GemStand.spot()): [{"room": the room its way comes from,
## "frame": the gate's middle on the bed, its +Z into the ring}]: the frame its leaf hangs in (GemStand.hang_gates()), so the leaf, which opens
## to its frame's -Z, swings outward (the user, 2026-11-19). [] where the row has no palisade.
static func gate_frames(row: Dictionary) -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	if not palisaded_row(row):
		return frames
	var size: Array = row["size"]
	var width: float = float(Settlements.ring_gate_model(str((row["enclosure"] as Dictionary).get("culture", "")))["width"])
	for gate: Dictionary in row_gates(row):
		var side: int = int(gate["side"])
		var spot: Vector2 = gate_spot(side, float(gate["along"]), float(size[0]), float(size[1]), width)
		var inward := Vector3(-SIDE_OUT[side].x, 0.0, -SIDE_OUT[side].y)
		frames.append({"room": gate["room"], "frame": row_frame(row) * Transform3D(Basis(Vector3.UP, CaveKit.facing(inward)), Vector3(spot.x, 0.0, spot.y))})
	return frames

## The gates of gem `row` whose way comes from room `id` and whose game exit has a door: [{"direction": the exit's (a compass word), "frame":
## the gate's (gate_frames(), the gem's frame), "hidden": the door's HIDDEN}]. The exit is the room's way into the gem's space
## (one of its `space`'s members), read from the map's own exits (a hidden one too, found or not: Discovery's exits_of() leaves it out until
## found, and its gate must stand shut, not open); its door is the exit's DOOR flag.
static func gate_doors(catalogue: MapCatalogue, row: Dictionary, id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if catalogue == null or not catalogue.rooms.has(id) or not row.get("space") is String:
		return found
	var members: Array = catalogue.layout.space(StringName(str(row["space"]))).get("members", [])
	var exits: Dictionary = catalogue.rooms[id].get("exits", {})
	for gate: Dictionary in gate_frames(row):
		if str(gate["room"]) != id:
			continue
		for direction: String in Grid.SIDES:
			var exit: Dictionary = exits.get(direction, {})
			if not (exit.get("outgoing", []) as Array).any(func(target: Variant) -> bool: return str(target) in members):
				continue
			if "DOOR" in (exit.get("flags", []) as Array):
				found.append({"direction": direction, "frame": gate["frame"], "hidden": "HIDDEN" in (exit.get("door_flags", []) as Array)})
			break
	return found

## Whether a drawn gem's ring gate holds the door of room `id`'s exit `direction` (gate_doors(), the one rule GemStand.hang_gates() hangs by): the
## leaf hangs in the gate, so the room's own side hangs none (RoomSides, as under a way-in model or a ring's gate tower). The side's leaf
## stood free on the room's edge a few units outside the gate, beside the gate's own (the Blackened Outpost's 111659 west, 2026-11-22: its
## edge record had lost the way-in model's mark, MAPEDIT.1089, so the side framed a door of its own).
static func holds_door(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout == null or layout.ground == null or layout.ground.surface == null:
		return false
	var row: Dictionary = layout.ground.surface.socket_of(id)
	if row.is_empty():
		return false
	if GemLeaves.holds(row, id, direction):
		return true         # the model's own leaf is this exit's door (FEAT.324)
	if not palisaded_row(row):
		return leads_into(catalogue, row, id, direction)
	return gate_doors(catalogue, row, id).any(func(gate: Dictionary) -> bool: return str(gate["direction"]) == direction)

## Whether room `id`'s exit `direction` leads into gem row `row`'s place (a room of its `space` or of one of its `also`): the gem's model draws
## that way's door, so the room's side hangs none (the castle of 562: 15757's secret west door stood as a rock screen on 15757's side, in
## front of the castle's gates, landing s1122i).
static func leads_into(catalogue: MapCatalogue, row: Dictionary, id: String, direction: String) -> bool:
	if not row.get("space") is String or not catalogue.rooms.has(id):
		return false
	var members: Array = []
	for space: Variant in [row["space"]] + (row.get("also", []) as Array):
		members.append_array(catalogue.layout.space(StringName(str(space))).get("members", []))
	var exit: Dictionary = (catalogue.rooms[id].get("exits", {}) as Dictionary).get(direction, {})
	return (exit.get("outgoing", []) as Array).any(func(target: Variant) -> bool: return str(target) in members.map(func(m: Variant) -> String: return str(m)))

## The middle of a gate `width` wide on side `side` of a ring `across` by `deep`, `along` that side seen from outside (build()'s gates), in
## the ring's frame (x, z): on the side's line, kept off its corner pieces.
static func gate_spot(side: int, along: float, across: float, deep: float, width: float) -> Vector2:
	var half := Vector2(across * 0.5 - INSET, deep * 0.5 - INSET)
	var reach: float = minf(float(CORNER["reach"]), minf(half.x, half.y))
	var outward: Vector2 = SIDE_OUT[side]
	var length: float = (half.x if side % 2 == 0 else half.y) * 2.0
	var line: Vector2 = outward * ((half.y if side % 2 == 0 else half.x) - float(LowWallRun.PIECES["palisade"]["thick"]) * 0.5)
	var at: float = clampf(along, -length * 0.5 + reach + width * 0.5, length * 0.5 - reach - width * 0.5)
	return line + Vector2(outward.y, -outward.x) * at

## Each side of the ring's way out of it (build()'s `side`): front (-Z), right (+X), back (+Z), left (-X).
const SIDE_OUT: Array[Vector2] = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]

## Builds the ring under `holder` (in the footprint's frame): `across` by `deep` the footprint, `gates` each {"side": 0 front
## (-Z), 1 right (+X), 2 back (+Z), 3 left (-X), "along": the gate's middle along that side, left to right seen from
## outside}, `culture` the settlement's and `named` the gate its words name (Settlements.ring_gate_model()). False where a model is missing.
static func build(holder: Node3D, across: float, deep: float, gates: Array[Dictionary], culture: String, named: String = "") -> bool:
	var run: Mesh = LowWallRun.mesh("palisade")
	var corner: Mesh = CaveKit.loaded("palisade_ring/corner", str(CORNER["path"]))
	var gate: Dictionary = Settlements.ring_gate_model(culture, named)
	var gate_mesh: Mesh = CaveKit.loaded("low_wall_run/" + str(gate["name"]), str(gate["path"]))
	if run == null or corner == null or gate_mesh == null:
		return false
	var half := Vector2(across * 0.5 - INSET, deep * 0.5 - INSET)
	var reach: float = minf(float(CORNER["reach"]), minf(half.x, half.y))
	for signs: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var turn: float = corner_turn(signs)
		var middle := Vector2(signs.x * (half.x - reach * 0.5), signs.y * (half.y - reach * 0.5))
		place(holder, corner, str(CORNER["name"]), Vector3(middle.x, 0.0, middle.y), turn,
			Vector3.ONE * reach / float(CORNER["reach"]), true)
	var spec: Dictionary = LowWallRun.PIECES["palisade"]
	for side: int in range(4):
		# The side's line, its middle and the way along it seen from outside (left to right), and how long it is.
		var outward: Vector2 = SIDE_OUT[side]
		var along_dir := Vector2(outward.y, -outward.x)
		var length: float = (half.x if side % 2 == 0 else half.y) * 2.0
		var line: Vector2 = outward * ((half.y if side % 2 == 0 else half.x) - float(spec["thick"]) * 0.5)
		var spans: Array[Vector2] = [Vector2(-length * 0.5 + reach, length * 0.5 - reach)]
		var posts: Array[float] = []
		var wings: Array[Vector2] = []
		for each: Dictionary in gates:
			if int(each["side"]) != side:
				continue
			var spot: Vector2 = gate_spot(side, float(each["along"]), across, deep, float(gate["width"]))
			var at: float = (spot - line).dot(along_dir)
			place(holder, gate_mesh, str(gate["name"]), Vector3(spot.x, 0.0, spot.y), CaveKit.facing(Vector3(outward.x, 0.0, outward.y)),
				Vector3(float(gate["width"]), float(gate["height"]), float(gate["depth"])), false)
			# the run is cut only at the gate's posts (`opening`, Settlements): it stands full height over the model's lower wings
			var gap: float = float(gate.get("opening", gate["width"])) * 0.5
			spans = cut(spans, at - gap, at + gap)
			posts.append_array([at - gap, at + gap])
			var wing: float = float(gate["width"]) * 0.5 - gap
			wings.append_array([Vector2(at - gap - wing, at - gap), Vector2(at + gap, at + gap + wing)])
		spans = long_spans(spans)
		# FIX.603: a gate's lower wing with no run from its post (the corner piece reaches past it: a small ring) gets one, into the corner
		for wing: Vector2 in wings:
			if wing.y - wing.x > 0.05 and not spans.any(func(span: Vector2) -> bool: return span.x <= wing.x + 0.01 and span.y >= wing.y - 0.01):
				spans = long_spans(cut(spans, wing.x, wing.y))
				spans.append(wing)
		for span: Vector2 in spans:
			for piece: Vector2 in run_pieces(span, posts, float(spec["length"]), Vector2(-length * 0.5, length * 0.5)):
				var spot: Vector2 = line + along_dir * piece.x
				place(holder, run, str(spec["name"]), Vector3(spot.x, 0.0, spot.y), CaveKit.facing(Vector3(outward.x, 0.0, outward.y)),
					Vector3(piece.y, float(spec["height"]), float(spec["thick"])), false)
	return true

## How far a run piece may be drawn longer or shorter than its own length (FIX.603): its stakes keep the ring's spacing.
const RUN_STRETCH: float = 0.1

## The drawn length of each run piece along span `span` (from, to along the side) of a run `own` long: the span shared out evenly where
## that keeps each piece within RUN_STRETCH of its own length, else the nearest length inside it (the pieces then overlap a little).
## The user, 2026-11-21 at 12998 (FIX.603): a short span beside a gate got one piece squeezed to fit (a 1-unit span: a quarter of its
## length), its stakes thinner and denser than the ring's.
static func run_length(span: Vector2, own: float) -> float:
	var count: int = run_count(span, own)
	return clampf((span.y - span.x) / count, own * (1.0 - RUN_STRETCH), own * (1.0 + RUN_STRETCH))

## How many run pieces stand along `span` (run_length()): the fewest whose lengths, stretched at most RUN_STRETCH, cover it.
static func run_count(span: Vector2, own: float) -> int:
	return maxi(1, ceili((span.y - span.x) / (own * (1.0 + RUN_STRETCH)) - 0.001))

## The run pieces along `span` as (middle along the side, drawn length): each run_length() long, end to end. `posts` are the side's gate
## posts (along the side): a span's end at one is a post, any other end a corner piece's or a wing's far edge. Where the pieces are longer
## than the span together, the rest goes past a free end (into the corner piece: its own runs and taller post hide it; half past each where
## both are free), never past a post into a gate's opening, nor past the side's `ends` (a small ring, whose corner pieces reach past a gate's
## wing: there the piece is cut to what is left, inside the corner piece); between two posts they overlap each other evenly inside the span.
static func run_pieces(span: Vector2, posts: Array[float], own: float, ends: Vector2 = Vector2(-INF, INF)) -> Array[Vector2]:
	var count: int = run_count(span, own)
	var piece: float = run_length(span, own)
	var rest: float = maxf(piece * count - (span.y - span.x), 0.0)
	var low: bool = not posts.any(func(post: float) -> bool: return absf(span.x - post) < 0.01)
	var high: bool = not posts.any(func(post: float) -> bool: return absf(span.y - post) < 0.01)
	var from: float = span.x - (rest * 0.5 if low and high else rest if low else 0.0)
	var to: float = span.y + (rest * 0.5 if low and high else rest if high and not low else 0.0)
	if from < ends.x or to > ends.y:
		if from < ends.x:
			to = minf(to + (ends.x - from) if high else to, ends.y)
			from = ends.x
		if to > ends.y:
			from = maxf(from - (to - ends.y) if low else from, ends.x)
			to = ends.y
		piece = minf(piece, to - from)
	var pieces: Array[Vector2] = []
	var step: float = (to - from - piece) / (count - 1) if count > 1 else 0.0
	for i: int in range(count):
		pieces.append(Vector2(from + piece * 0.5 + step * i if count > 1 else (from + to) * 0.5, piece))
	return pieces

## The turn about +Y that brings the corner piece's post (CORNER "post") to the ring's corner of signs `signs` (x, z).
static func corner_turn(signs: Vector2) -> float:
	var post: Vector2 = CORNER["post"]
	for quarter: int in range(4):
		var angle: float = quarter * PI * 0.5
		var turned := Vector2(post.x * cos(angle) + post.y * sin(angle), -post.x * sin(angle) + post.y * cos(angle))
		if turned.round() == signs:
			return angle
	return 0.0

## The spans of `spans` at least half a unit long (a shorter one stands no run piece).
static func long_spans(spans: Array[Vector2]) -> Array[Vector2]:
	var kept: Array[Vector2] = []
	for span: Vector2 in spans:
		if span.y - span.x >= 0.5:
			kept.append(span)
	return kept

## `spans` with (from, to) taken out.
static func cut(spans: Array[Vector2], from: float, to: float) -> Array[Vector2]:
	var left: Array[Vector2] = []
	for span: Vector2 in spans:
		if to <= span.x or from >= span.y:
			left.append(span)
			continue
		left.append(Vector2(span.x, from))
		left.append(Vector2(to, span.y))
	return left

## One piece at `at` turned `turn` about +Y: `size` its drawn size (`whole`: a scale of its own size instead), centred on its
## middle, its foot sunk SINK into the ground. Its material the model's own, as LowWallRun's.
static func place(holder: Node3D, piece: Mesh, label: String, at: Vector3, turn: float, size: Vector3, whole: bool) -> void:
	var box: AABB = piece.get_aabb()
	var native: Vector3 = box.size.max(Vector3.ONE * 0.01)
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = piece
	node.rotation = Vector3(0.0, turn, 0.0)
	node.scale = size if whole else size / native
	node.position = at - Vector3.UP * SINK + Basis.from_euler(node.rotation) * (-Vector3(box.get_center().x, box.position.y, box.get_center().z) * node.scale)
	var material: Material = Palette.shade(piece.surface_get_material(0) as StandardMaterial3D, WallKitRule.OWN_COLOUR, 1.0)
	node.material_override = material
	node.set_meta("opaque_material", material)
	holder.add_child(node, true)
