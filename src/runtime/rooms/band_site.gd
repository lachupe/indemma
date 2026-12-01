class_name BandSite
extends PlanJob
## One side's band of growth or rock as a plan job (RoomBands.build_band(), RoomPlans; ARCH.15): what its body reads, taken on the
## main thread (`ctx`, RoomBands.band_site()), the body's result (`ctx["out"]`), and where its batches stand (`holder`, `at`).
## The context stays a Dictionary: the C++ body (NativeBands, BandBodies) reads it as one; the job's own fields are typed here.

## The body's context (RoomBands.band_body()); its "kit", "frozen" and "out" are the job's (prepare(), reset()).
var ctx: Dictionary = {}
## Whether a body ran on it (compute(), native_body(), or a bake's result taken).
var made: bool = false

func _init(surface: Node3D = null, context: Dictionary = {}) -> void:
	holder = surface
	at = surface.get_child_count() if surface != null else -1
	ctx = context

func native_body(native: Object, main: bool) -> bool:
	Prof.begin("native.band_body")   # the C++ body's time, a Tracy zone when profiling (src/shared/core/prof.gd)
	var built: bool = bool(native.call(&"body", ctx))
	Prof.end("native.band_body")
	if not built:
		return false
	if main and bool((ctx["out"] as Dictionary)["missed"]):
		# The C++ body lacked a piece of the kit's table: GDScript's makes it again here, filling the table.
		ctx["out"] = RoomBands.fresh_out()
		return false
	made = true
	return true

func prepare(kit: Dictionary) -> void:
	ctx["kit"] = kit
	ctx["frozen"] = true

func compute(_frozen: bool) -> void:
	RoomBands.band_body(ctx)
	made = true

## Whether its body lacked a piece of the kit's table (RoomPlans' retries).
func missed() -> bool:
	return bool((ctx["out"] as Dictionary)["missed"])

func usable() -> bool:
	return made and not missed()

func lay_order() -> int:
	return 1

func budget() -> StringName:
	return &"room.side.band"

## Laid at `at` as the band was set up; a band's children are not shifted by those laid before it (RoomBands.band_done()).
func lay(view: MapRoomView, _shift: int) -> int:
	RoomBands.band_done(view, holder, ctx, at)
	MaterialLibrary.keep_under(holder)
	return 0

func reset(kit: Dictionary) -> PlanJob:
	var copy := BandSite.new()
	copy.holder = holder
	copy.at = at
	copy.ctx = ctx.duplicate()
	copy.ctx["kit"] = kit
	copy.ctx["frozen"] = false
	copy.ctx["out"] = RoomBands.fresh_out()
	return copy
