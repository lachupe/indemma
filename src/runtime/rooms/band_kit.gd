class_name BandKit
extends RefCounted
## A band's kit: the tokens its body names its materials by and the kit's table a body on a worker reads (kit_mesh()).
## Moved out of RoomBands (R4 of docs/tasks/optimize/PLAN.md).

## The tokens a band's body names its materials by (band_piece()): the body may run on a worker thread
## (RoomPlans.work()), where no material is made or looked up (Palette and the rooms' remembered materials are the main
## thread's).
static func token_hedge(mesh: Mesh, shade: int) -> Array:
	return [TOKEN_HEDGE, mesh, shade]

static func token_shaded(mesh: Mesh, shade: int, tone: Color = Color.WHITE) -> Array:
	return [TOKEN_SHADED, mesh, shade, tone]

static func token_kit(mesh: Mesh) -> Array:
	return [TOKEN_KIT, mesh]

## The ground's own colour `tone`, flat (a bank's mound strip, SideKindBands.bank()): as a plinth's top is laid
## (RoomPlinths), its shading from the strip's vertex colours.
static func token_ground(tone: Color) -> Array:
	return [TOKEN_GROUND, tone]

const TOKEN_HEDGE: int = 0
const TOKEN_SHADED: int = 1
const TOKEN_KIT: int = 2
const TOKEN_GROUND: int = 3

## The kit's meshes and lists as a band's body asks for them: from the table ctx "kit" (RoomPlans.kit, shared by every
## room of a window and filled as the main thread's bodies ask; a table of its own for a room built with no window),
## so that a body on a worker thread reads a copy of the table and never NatureKit's own remembered meshes, which the
## main thread fills as it goes. A body on a worker (ctx "frozen") that asks for what its copy does not hold gets
## nothing and says so (kit_missed()): what it lacked is not made.
static func kit_mesh(ctx: Dictionary, piece: String) -> Mesh:
	var kit: Dictionary = ctx["kit"]
	var key: String = "m:" + piece
	if kit.has(key):
		return kit[key]
	if bool(ctx["frozen"]):
		kit_missed(ctx, key, piece)
		return null
	var found: Mesh = NatureMeshes.mesh(piece)
	kit[key] = found
	return found

static func kit_hedge(ctx: Dictionary, piece: String) -> Mesh:
	var kit: Dictionary = ctx["kit"]
	var key: String = "h:" + piece
	if kit.has(key):
		return kit[key]
	if bool(ctx["frozen"]):
		kit_missed(ctx, key, piece)
		return null
	var found: Mesh = NatureMeshes.hedge_mesh(piece)
	kit[key] = found
	return found

static func kit_present(ctx: Dictionary, pieces: Array[String]) -> Array[String]:
	var kit: Dictionary = ctx["kit"]
	var key: String = "p:%d" % pieces.hash()
	if kit.has(key):
		return kit[key]
	if bool(ctx["frozen"]):
		kit_missed(ctx, key, pieces)
		return NONE_PRESENT
	var found: Array[String] = NatureKit.present(pieces)
	kit[key] = found
	return found

static func kit_pool(ctx: Dictionary, name: String) -> Array[String]:
	var kit: Dictionary = ctx["kit"]
	var key: String = "o:" + name
	if kit.has(key):
		return kit[key]
	if bool(ctx["frozen"]):
		kit_missed(ctx, key, name)
		return NONE_PRESENT
	var found: Array[String] = NatureKit.pool(name)
	kit[key] = found
	return found

const NONE_PRESENT: Array[String] = []

## A body on a worker asked its copy of the kit's table for `key` and it was not there: said in ctx "out" ("missed",
## and what was asked under "missing": key to the piece, the list or the pool's name).
static func kit_missed(ctx: Dictionary, key: String, asked: Variant) -> void:
	var out: Dictionary = ctx["out"]
	out["missed"] = true
	if not out.has("missing"):
		out["missing"] = {}
	(out["missing"] as Dictionary)[key] = asked
