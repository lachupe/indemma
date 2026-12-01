class_name HedgeRing
extends RefCounted

## The hedge ring of a gem (enclosure kind "hedge": Bree, the lore's "a sizable dike and a towering hedge that appear to comprise Bree's
## natural defences", the user, 2026-11-29): the laid hedge run (LowWallRun.PIECES "hedge") along each side of the gem's size, inside the
## dike the row's `ditch` digs, left out at the gates the bake decided (bake/socket_bed.py gates_of(), PalisadeRing.row_gates()) and at the
## row's `enclosure.open` spans [side, from, to] (the hill closing a side). Built in the gem's frame as the palisade ring is.

## How far inside the gem's edge the hedge's line runs when the row names no `inset` (it names the dike's width, so the hedge stands on the dike's inner side).
const INSET: float = 0.3
## How wide a gap a gate leaves in the hedge when the row names no `gate_width`.
const GATE_WIDTH: float = 5.0

## Whether gem row `row` has a hedge ring (its `enclosure` kind "hedge", with its `size`).
static func hedged_row(row: Dictionary) -> bool:
	var enclosure: Variant = row.get("enclosure")
	return enclosure is Dictionary and str((enclosure as Dictionary).get("kind", "")) == "hedge" and row.get("size") is Array

## The ring of gem row `row`, null where it has no hedge or the piece is missing.
static func of_row(row: Dictionary) -> Node3D:
	if not hedged_row(row):
		return null
	var run: Mesh = LowWallRun.mesh("hedge")
	if run == null:
		return null
	var enclosure: Dictionary = row["enclosure"]
	var size: Array = row["size"]
	var inset: float = float(enclosure.get("inset", INSET))
	var half := Vector2(float(size[0]) * 0.5 - inset, float(size[1]) * 0.5 - inset)
	var spec: Dictionary = LowWallRun.PIECES["hedge"]
	var thick: float = float(spec["thick"])
	var holder := Node3D.new()
	holder.name = "HedgeRing"
	holder.transform = PalisadeRing.row_frame(row)
	var gates: Array[Dictionary] = PalisadeRing.row_gates(row)
	for side: int in range(4):
		var outward: Vector2 = PalisadeRing.SIDE_OUT[side]
		var along_dir := Vector2(outward.y, -outward.x)
		var length: float = (half.x if side % 2 == 0 else half.y) * 2.0
		var line: Vector2 = outward * ((half.y if side % 2 == 0 else half.x) - thick * 0.5)
		var posts: Array[float] = []
		for span: Vector2 in side_spans(side, length, thick, gates, enclosure.get("open", []), float(enclosure.get("gate_width", GATE_WIDTH)), posts):
			for piece: Vector2 in PalisadeRing.run_pieces(span, posts, float(spec["length"])):
				var spot: Vector2 = line + along_dir * piece.x
				PalisadeRing.place(holder, run, str(spec["name"]), Vector3(spot.x, 0.0, spot.y), CaveKit.facing(Vector3(outward.x, 0.0, outward.y)),
					Vector3(piece.y, float(spec["height"]), thick), false)
	return holder

## The spans (along the side seen from outside, left to right) of side `side` (0 north, 1 east, 2 south, 3 west) `length` long that stand hedge:
## the whole side but a gate's gap and an `open` span; an east or west side stops a hedge's thickness short of each corner, so two sides meeting
## neither overlap nor leave a gap. `posts` gets every end that is a cut (a gate's or an open span's).
static func side_spans(side: int, length: float, thick: float, gates: Array[Dictionary], open: Variant, gate_width: float, posts: Array[float]) -> Array[Vector2]:
	var short: float = thick if side % 2 == 1 else 0.0
	var spans: Array[Vector2] = [Vector2(-length * 0.5 + short, length * 0.5 - short)]
	for gate: Dictionary in gates:
		if int(gate["side"]) == side:
			var at: float = float(gate["along"])
			spans = PalisadeRing.cut(spans, at - gate_width * 0.5, at + gate_width * 0.5)
			posts.append_array([at - gate_width * 0.5, at + gate_width * 0.5])
	for span: Variant in (open as Array):
		if ["north", "east", "south", "west"].find(str(span[0])) == side:
			var a: float = along_of(side, float(span[1]))
			var b: float = along_of(side, float(span[2]))
			spans = PalisadeRing.cut(spans, minf(a, b), maxf(a, b))
			posts.append_array([minf(a, b), maxf(a, b)])
	return PalisadeRing.long_spans(spans)

## A spot `offset` units along side `side` (east of the gem's middle for a north or south side, north for an east or west one: the gates' offset)
## as a distance along the side seen from outside (PalisadeRing.row_gates()).
static func along_of(side: int, offset: float) -> float:
	return offset if side == 1 or side == 2 else -offset
