class_name SideDial
extends RefCounted
## The sides on the distance dial (FEAT.296, docs/tasks/distance-dial/spec.md, DistanceDial): what stands on a line along a room's
## side gets lower with its distance from the figure, each piece by its own distance (a long wall slopes down smoothly), its length
## along the side and its foot kept. SideDraw asks custom_of() for every piece it draws and gives its stand-ins material(), which
## draws them as before and lowers them as the palette's shader does. Near the figure (t = 0) every piece is as the bake placed it.
##
## - Only lower (class LINE, LOWER): what is built or laid, a field wall's stones (block), fences and deadfall logs, reeds, snow and
##   ice: a wall scaled in height stays a wall of flatter stones, a fence of shorter posts.
## - Lower and thinner (class LINE_THIN, THIN): what grows or is heaped, hedges and thickets, tussocks, boulder and rock lines,
##   stones, rubble and scree: as much thinner across the side as lower, about each piece's middle, never shorter along it, so a
##   closed side has no gap at any t. Their across direction is the side's (across_of(): its pieces' line in the tile); where a
##   tile holds too little of a side to tell, a piece only gets lower.
## - The pieces of a course only (ROLES: a closed side's, and an opening's flanking wall, enclosure).
## - Fixed: an opening's own parts (OPENING_ROLES: frame, lintel, ford, mouth, a kit's door and mouth: the gate's posts and the
##   doorway stay as they are, so the dial never covers or narrows a way through); a course's piece within GATE_REACH of one keeps
##   its height towards it (gate_share()): a far wall comes up to its gate's posts, smoothly, and meets them at full height. A town
##   wall and a building's back (mesh wall) and a palisade (post): a town's and a building's own, as are the city sides the old
##   per-room builders still draw (RoomSides: faces, sea cliffs); earth banks (one land mesh, BankMesh); a ridge lip's crag
##   (the cliff's, land); a tree platform's crowns and limbs; the trees of a side (they close nothing; their size is the woods'
##   question); the kit walls (SideKitDraw: a cave's rock face and a building's walls, with their door and arch modules).
## - The pivot: the land under the piece's middle (a side chunks row's `land`, the world's land at storey 0 the bake read). What stands over it comes
##   down towards it, what is under it (a foot sunk in a slope) stays: a foot never moves, a wall's stacked stones over the same
##   land stay stacked. Where there is no land field (a frame's or another storey's tile) a piece stays off the dial.

const LOWER: PackedStringArray = ["block", "fence", "log", "reed", "snow", "ice"]
const THIN: PackedStringArray = ["thicket", "tuft", "rock", "stone", "rubble", "scree"]
const ROLES: PackedStringArray = ["core", "hero", "cover", "small", "filler", "enclosure", "join"]
## An opening's own parts: fixed, and what the course beside them comes up to.
const OPENING_ROLES: PackedStringArray = ["frame", "lintel", "ford", "mouth", "kit_door", "kit_mouth"]
## How far (units, on the ground) from an opening's part a course's piece comes up towards full height: at the part it is fixed, from
## GATE_REACH on it is on the dial as any other.
const GATE_REACH: float = 4.0
## The least spread (units) of a side's pieces in a tile along their line for across_of() to tell the line's direction.
const LEAST_SPREAD: float = 1.0
const SHADER: String = "res://src/runtime/world/shaders/side_piece.gdshader"

## The dial class of a piece of mesh `mesh_name` and role `role`: LINE, LINE_THIN or OFF.
static func class_of(mesh_name: String, role: String) -> int:
	if not role in ROLES:
		return DistanceDial.OFF
	if mesh_name in LOWER:
		return DistanceDial.LINE
	if mesh_name in THIN:
		return DistanceDial.LINE_THIN
	return DistanceDial.OFF

## Whether a piece of mesh `mesh_name` and role `role` is on the dial.
static func lines(mesh_name: String, role: String) -> bool:
	return class_of(mesh_name, role) != DistanceDial.OFF

## How much of the dial a course's piece `away` units from the nearest opening part takes: 0 at the part (fixed), 1 from
## GATE_REACH on (INF: no opening near).
static func gate_share(away: float) -> float:
	return smoothstep(0.0, GATE_REACH, away)

## The custom data (DistanceDial.custom()) of a piece of mesh `mesh_name`, role `role`, drawn at `pose` (its origin's height in the
## land's frame) over land at height `land` (NAN: none known); `across` the side's across direction on the ground in the same frame
## (Vector3.ZERO: not known, the piece only gets lower), `gate_away` how far it stands from the nearest opening part (INF: none).
static func custom_of(dial: Dictionary, mesh_name: String, role: String, pose: Transform3D, land: float, across: Vector3 = Vector3.ZERO,
		gate_away: float = INF) -> Color:
	var kind: int = class_of(mesh_name, role)
	if not DistanceDial.on(dial) or kind == DistanceDial.OFF or is_nan(land):
		return DistanceDial.custom(dial, DistanceDial.OFF, 0.0)
	var turn: float = 0.0
	if kind == DistanceDial.LINE_THIN:
		# The across direction in the piece's own x-z plane (its basis is a turn about up and a scale even across x and z, SideDraw).
		var own: Vector3 = pose.basis.inverse() * across
		if Vector2(own.x, own.z).length() < 0.0001:
			kind = DistanceDial.LINE
		else:
			turn = fposmod(atan2(own.z, own.x), PI)
	var custom: Color = DistanceDial.custom(dial, kind, 0.0, (pose.origin.y - land) / maxf(pose.basis.y.length(), 0.0001))
	custom.r = turn
	custom.b = lerpf(1.0, custom.b, gate_share(gate_away))
	return custom

## The across direction of a side's line from its pieces' places on the ground `points` (x, z): the normal of the line they lie
## along, Vector3.ZERO where they spread less than LEAST_SPREAD along it (too few to tell).
static func across_of(points: Array) -> Vector3:
	if points.size() < 2:
		return Vector3.ZERO
	var mean := Vector2.ZERO
	for point: Vector2 in points:
		mean += point
	mean /= points.size()
	var xx: float = 0.0
	var xz: float = 0.0
	var zz: float = 0.0
	for point: Vector2 in points:
		var d: Vector2 = point - mean
		xx += d.x * d.x
		xz += d.x * d.y
		zz += d.y * d.y
	var angle: float = 0.5 * atan2(2.0 * xz, xx - zz)
	var along := Vector2(cos(angle), sin(angle))
	var lo: float = INF
	var hi: float = -INF
	for point: Vector2 in points:
		var at: float = (point - mean).dot(along)
		lo = minf(lo, at)
		hi = maxf(hi, at)
	if hi - lo < LEAST_SPREAD:
		return Vector3.ZERO
	return Vector3(-along.y, 0.0, along.x)

## The material of the stand-ins on the dial: SideDraw.material()'s look (side_piece.gdshader), one shared (MaterialLibrary.shaded()).
static func material() -> ShaderMaterial:
	return MaterialLibrary.shaded(load(SHADER) as Shader)
