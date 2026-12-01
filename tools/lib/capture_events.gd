class_name CaptureEvents
extends RefCounted

# The capture console's readiness (FEAT.355): each event the moment the work it names is through, read from the systems
# that do the work, never from a clock. The console reads poll() once a frame; an event fires when its part turns true
# after the last mark(), and fires again after the next mark() (a command that unsettles the view marks).
#
#   goto_done       the body is in the room asked for and the window has chosen its frame (MapWindow.current)
#   rooms_ready     the local room cache fill for the view has ended its work: MapWindow.settled() (nothing pending,
#                   waking, retiring or roofing), the surround built, no room waiting for its plan (RoomPlans), the
#                   room's view standing, and no mob body waiting (RoomMobs)
#   tiles_idle      no kit file read under way or queued (KitWarmer), the barrier meshes made (BarrierPreload), and the
#                   land bake with nothing pending or queued (LandBake.idle())
#   shaders_ready   the start's shader warm-up through (ShaderWarmup back at OFF) and the land's variants compiled
#   camera_settled  the camera at rest (OrbitRig.at_rest()), or the character's eyes, and the words over the world laid
#                   where the crowding puts them (LabelKinds.at_rest(), FIX.347: a shot caught names still easing apart)
#   ui_settled      one laid-out frame after the last change of the interface
#   settled         all of the above at once
#
# The watchdog is the console's: it reads moved_msec, the last time an event fired (or the last mark()).

signal fired(event: String, data: Dictionary)

const PARTS: Array[String] = ["goto_done", "rooms_ready", "tiles_idle", "shaders_ready", "camera_settled", "ui_settled"]
const SETTLED: String = "settled"
const UI: String = "ui_settled"

var app: MapExplorer
## The room the last #goto asked for.
var room: String = ""
## Each part's state at the last poll(), and the settled one.
var state: Dictionary[String, bool] = {}
## The events fired since the last mark().
var since: Dictionary[String, bool] = {}
## Frames laid out since the last change of the interface (ui_settled after one).
var ui_frames: int = 1
## Ticks (ms) of the last event fired or the last mark(): the watchdog's measure (an event that moves, not a count of
## work, which a run that never settles changes forever).
var moved_msec: int = 0
## Ticks (ms) of the last mark(): each event says how long after it fired (`after_ms`), for the record.
var marked_msec: int = 0

func _init(explorer: MapExplorer) -> void:
	app = explorer
	mark()

## A command changed something: every part is read afresh, and each fires again once it holds.
func mark() -> void:
	since.clear()
	for part: String in PARTS + [SETTLED]:
		state[part] = false
	moved_msec = Time.get_ticks_msec()
	marked_msec = moved_msec

## The interface changed (#hud, #open, #close): ui_settled waits for a laid-out frame.
func ui_changed() -> void:
	ui_frames = 0

## Reads every part once (call once a frame) and fires what turned true.
func poll() -> void:
	if not is_instance_valid(app) or not app.is_inside_tree():
		return
	ui_frames += 1
	var now: Dictionary[String, bool] = parts()
	var all: bool = true
	for part: String in PARTS:
		all = all and now[part]
		_turn(part, now[part])
	_turn(SETTLED, all)

func _turn(part: String, value: bool) -> void:
	if value == state[part]:
		return
	state[part] = value
	# Fired once after each mark(): a part that drops and comes back (the land bake taking a chunk) is read again by the
	# waits (holds()), not said again.
	if value and not since.has(part):
		since[part] = true
		moved_msec = Time.get_ticks_msec()
		var data: Dictionary = data_of(part)
		data["after_ms"] = moved_msec - marked_msec
		fired.emit(part, data)

## Each part as it stands now.
func parts() -> Dictionary[String, bool]:
	var window: MapWindow = app.window
	var goto: bool = not room.is_empty() and window.current == room
	var rooms: bool = goto and window.settled() and not window.surround.building and window.plans.pending() == 0 \
		and window.view_of(room) != null and (window.mobs == null or window.mobs.waiting() == 0)
	var tiles: bool = window.warmer.busy() == 0 and window.barrier_preload.done and land_idle()
	var shaders: bool = app.startup_watch.warmup.stage == ShaderWarmup.Stage.OFF and land_warmed()
	var camera: bool = (app.first_person or app.rig.at_rest()) and LabelKinds.at_rest()
	return {"goto_done": goto, "rooms_ready": rooms, "tiles_idle": tiles, "shaders_ready": shaders, "camera_settled": camera,
		"ui_settled": ui_frames >= 1}

## Whether the land bake (land_bake.gd, no class name) has nothing pending or queued, and whether its variants are compiled.
func land_idle() -> bool:
	var bake: Node = app.world_terrain.land_bake
	return bake == null or bool(bake.call("idle"))

func land_warmed() -> bool:
	var bake: Node = app.world_terrain.land_bake
	return bake == null or bool(bake.call("warmed"))

## The counts of work still waiting, by part: what a timeout names, and what the watchdog watches move.
func work() -> Dictionary:
	var window: MapWindow = app.window
	return {"room": window.current, "pending": window.pending.size(), "waking": window.resting_pool.waking.size(),
		"spaces": window.local_spaces.spaces_waiting.size(), "retiring": window.retiring.size(),
		"surround": window.surround.building, "plans": window.plans.pending(),
		"mobs": window.mobs.waiting() if window.mobs != null else 0, "kits": window.warmer.busy(),
		"barriers": not window.barrier_preload.done, "land": not land_idle(),
		"warmup": ShaderWarmup.STAGE_NAMES.get(app.startup_watch.warmup.stage, ""),
		"camera": not (app.first_person or app.rig.at_rest())}

## Whether `event` fired since the last mark() and, for settled, still holds now.
func holds(event: String) -> bool:
	return since.has(event) and (event != SETTLED or state[SETTLED])

## The parts not yet true, each with the counts that hold it: what a reply says when the watchdog gives up.
func busy() -> Dictionary:
	var now: Dictionary[String, bool] = parts()
	var counts: Dictionary = work()
	var out: Dictionary = {}
	for part: String in PARTS:
		if not now[part]:
			out[part] = counts
	return out

## What an event carries.
func data_of(event: String) -> Dictionary:
	match event:
		"goto_done":
			return {"room": room, "frame": str(app.window.active_frame), "storey": app.window.drawn_storey}
		"rooms_ready":
			return {"room": room, "built": app.window.views.size(), "woken": app.window.resting_pool.waking.size()}
		_:
			return {}

## The settled state of every part, for a reply.
func summary() -> Dictionary:
	var out: Dictionary = {}
	for part: String in PARTS + [SETTLED]:
		out[part] = state.get(part, false)
	return out
