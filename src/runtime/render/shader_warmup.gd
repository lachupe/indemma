class_name ShaderWarmup
extends Node3D

# The shader warm-up of the RenderingDevice renderers, Forward+ and Mobile (archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21),
# "followups: the warm-up, 2026-10-02"). With no shader cache the renderer compiles what it draws in the frame it
# first draws it: one frame of 134 s at the start on an integrated GPU, and most of a second entering a town on a
# discrete one. The same compiling done ahead, while the map loads and the loading panel moves, a few kinds a frame.
#
# What the engine does (Godot 4.7.2; read in its source by an adviser and measured with tools/pipeline_probe.gd):
#   - A pipeline belongs to a shader and a vertex format: the arrays a mesh's surface has, how they are packed, and
#     whether a skeleton moves it. A box drawn in a shader warms nothing for a wall drawn in it. So the set here is
#     of KINDS: a material (the feature combination of a StandardMaterial3D, MaterialLibrary.shader_key(); or a
#     shader of the project's) on a surface format and primitive, read off the game's own pieces as they are built.
#   - The renderer compiles a surface's pipelines on the worker threads as soon as an instance of it stands in the
#     world, hidden or out of every camera's sight, provided some viewport draws 3D at all. A draw that needs one
#     still being compiled waits for it: that wait is the long frame. Shown 20 s after it was made a piece costs no
#     frame anything; shown in the frame it is made, all of its compiling.
#   - A material bound to a mesh whose shader is still being compiled (source to SPIR-V) holds the next frame too. A
#     material made and bound to nothing starts that compiling and waits for nothing.
#   - The engine's counters (CompileWait.pipelines_asked()) count a pipeline when it is asked for, not when it is done, and
#     nothing says when the workers are through. Their queue is first in, first out, so a task of ours put behind
#     them (the marker, one at each priority) has run only once every compile asked for before it was taken up;
#     taken up is not done, and one pipeline of a large shader takes a thread seconds, so after the marker the
#     worker threads' own clocks are watched until they stand still (WorkerClock; Linux), or a time is waited.
#
# So the pass, a frame at a time (_advance()):
#   1. a small view off to the side (the "pump": it keeps the world drawn while the root's 3D is off, and it is the
#      camera the pieces are shown to), an empty frame of it;
#   2. the materials of the set made, a few a frame, bound to nothing; the marker waited for;
#   3. the kinds put on the stage in batches, hidden: a triangle of the kind's vertex format in its material; the
#      marker waited for; the batch before it then shown to the view, a few a frame (its pipelines were asked for a
#      whole batch earlier, so they are done: the marker alone only says they were taken up), which waits out what
#      may be left and has the renderer make the specialised pipelines of the scene's lights and fog in the
#      background; where a frame that showed some was long all the same, the next wait and come singly;
#   4. the load held meanwhile (holding_load(): the loader thread is usually done first on a cold start);
#   5. on a cold start the first view is opened with the root's 3D off (view_opening()), so that the window's own
#      rooms, whatever they are, are compiled the same way before they are drawn; switched on once they are built
#      and the marker has run (view_built());
#
# The modes (docs/current/world-streaming.md, "Start-up, renderers and the shader warm-up"). On the ThinkPad a cold start without the pass is one frame of 30 to 47 s; with
# the pass and warm caches it is clean; with the pass, cold, and the blind hold the GPU hung on 2026-10-02 in the
# frame that shows the held view, where the whole first view is culled in at once after everything was compiled in
# the background. What differs between those is switched by flags after `--`, each overriding the adapter's default
# (adopt_device()):
#   --warm-hold=blind|none|hidden (Hold). blind: step 5 above. none: the view opens after a cold pass as after a
#       warm one. hidden: the root's 3D stays on and its camera sees nothing of the world (cull mask 0: the sky is
#       still drawn, no shadow is) while the first view is built, the pass's own view and stage freed before that;
#       then the world is let in by steps, the camera's far plane brought out from STEP_FAR_FIRST by doubling, paced
#       by the frame's time as the batches are; before each step one flushed line (`WARM step N far=...
#       objects=...`), so that a hang names its step.
#   --warm-pass=background|plain (Pass). plain: no view of its own and nothing compiled ahead: each kind's piece is
#       made and shown in the main view in one frame, a few pixels at the screen's centre (under the loading panel
#       where that stands in the middle; it does not cover the screen), one kind every second frame, so that each
#       compile is the in-frame kind that does not hang there. No hold after it.
#   --warm-free-view=early|late: the pass's own view freed in the frame the held view is shown, or (late) four
#       frames after.

const SHIPPED: String = "res://data/render/warm_kinds.json"
const WALK: String = "user://warm_walk.json"
## Where the stage stands: far under and far beside everything a window draws, so that no camera of the game sees it
## and the rooms are not in its sun's shadow passes.
const STAGE_AT := Vector3(-90000.0, -3000.0, -90000.0)
const LEAVE_MOST_MS: int = 30000
const LEAVE_WAIT_MS: int = 10000
## A pass is cold (cold_by()) where no stamp of a pass gone through exists for this device (a first start, a new
## driver), or where the engine's shader cache (rendering/shader_compiler/shader_cache/enabled) gained a file during
## the set (some shader was compiled from its source: a new Godot, a changed shader). The time a pipeline took is no
## verdict: a warm set's time is mostly its waits (48-55 ms each under load, 2026-10-29; 151 ms each on a cache of
## 172 MB, 2026-12-04, FIX.821), and the time rules called such starts "compiled" and held their first view.
const SHADER_CACHE: String = "user://shader_cache"
## The stamp of the last pass gone through, by device (stamp_now(), warm_by(); FEAT.422, FIX.821): a start whose
## stamp matches is proven warm and does not hold the world for the pass (ADR 0242).
const STAMP: String = "user://warm_up_stamp.json"
const TEXT_UNREAD: String = "shaders_unread"
const FEATURES_NEW: String = "features_new"
const RECIPE: int = 1
## Where the engine keeps its pipeline cache (one file a renderer and device: pipelines.*.cache).
const PIPELINE_CACHE: String = "user://vulkan"
const PIPELINE_CACHE_SETTING: String = "rendering/rendering_device/pipeline_cache/enable"
## A frame of about a second (ms, from-to): the pace a Wayland compositor gives a window out of sight (another
## workspace), which the engine meets by waiting up to a second for the frame it may draw. The user's start of
## 2026-10-16 20:54 ran its first 5 minutes so (frames.jsonl: 1000 ms frames, 945 ms of them waiting on the GPU's
## fence, from the warm-up's first frame until the window was looked at), every pipeline from the caches (the
## driver's disk cache wrote nothing, the engine's file did not grow), and the line said "compiled" at 2129 ms each.
## Where most of the set's frames were such, the line says so instead of "compiled" (summary()); `cold` is as before.
const OUT_OF_SIGHT_MS: Vector2 = Vector2(900.0, 1150.0)
## A frame this short lets the next step take twice as many; one this long halves it.
const QUICK_MS: float = 40.0
const SLOW_MS: float = 100.0
const REPLAY_BIND_USEC := 5000
const STEP_MOST: int = 16
## The kinds bound in one batch, at first, at the least and at the most: the frame after binds their materials and
## builds their surfaces (15-20 ms each with a cold cache on a discrete card, next to nothing with a warm one), so
## the next batch is half as large after a long such frame and twice after a short one.
const BATCH_FIRST: int = 8
const BATCH_LEAST: int = 4
const BATCH_MOST: int = 32
## The bits of a surface's format that make its vertex format: the arrays but the index, their custom formats, and
## how they are packed.
const FORMAT_BITS: int = Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT \
	| Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2 | Mesh.ARRAY_FORMAT_CUSTOM0 \
	| Mesh.ARRAY_FORMAT_CUSTOM1 | Mesh.ARRAY_FORMAT_CUSTOM2 | Mesh.ARRAY_FORMAT_CUSTOM3 | Mesh.ARRAY_FORMAT_BONES \
	| Mesh.ARRAY_FORMAT_WEIGHTS | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
	| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
	| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) \
	| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT) | Mesh.ARRAY_FLAG_USE_2D_VERTICES \
	| Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | Mesh.ARRAY_FLAG_USES_EMPTY_VERTEX_ARRAY | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
## The format of every PrimitiveMesh (a box, a quad, a sphere): what PrimitiveMesh hands the renderer.
const PRIMITIVE_FORMAT: int = Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT \
	| Mesh.ARRAY_FORMAT_TEX_UV
## The features of a BaseMaterial3D whose shader asks the mesh for tangents (Godot's uses_tangent: NORMAL_MAP,
## BENT_NORMAL_MAP, TANGENT, BINORMAL, ANISOTROPY): the normal map (refraction's too), the bent normal map, the
## detail (it mixes NORMAL_MAP), anisotropy and the height map. Unless triplanar, which writes its own.
const TANGENT_FEATURES: PackedStringArray = ["normal_enabled", "bent_normal_enabled", "detail_enabled", "anisotropy_enabled",
	"heightmap_enabled"]
## A kind of a material alone, met on no piece (a combination the library keeps): drawn on the formats most of the
## plain materials' kinds have, ANY_FORMATS of them.
const ANY_FORMAT: int = 0
const ANY_FORMATS: int = 3
## The prefixes of a kind's material: a StandardMaterial3D's combination of features, a shader made in code (by the
## md5 of its code), a Label3D or Sprite3D by what chooses its shader. A shader of the project's is its path.
const STD: String = "std:"
const CODE: String = "code:"
const NODE: String = "node:"
const ON_FIGURES: String = "figure"
const ON_KITS: String = "catalogue"
const ON_WALKED: String = "walk"
## What chooses the shader of a Label3D and of a Sprite3D.
const LABEL_PROPERTIES: PackedStringArray = ["billboard", "shaded", "double_sided", "no_depth_test", "fixed_size",
	"alpha_cut", "alpha_antialiasing_mode", "texture_filter"]
const SPRITE_PROPERTIES: PackedStringArray = ["billboard", "shaded", "double_sided", "no_depth_test", "fixed_size",
	"alpha_cut", "alpha_antialiasing_mode", "texture_filter", "transparent"]
const PALETTE: String = "res://src/runtime/world/shaders/palette.gdshader"
const PALETTE_FADE: String = "res://src/runtime/world/shaders/palette_fade.gdshader"
const SENTINEL_FRAMES: int = 120
## How far the camera sees at the first step of Hold.HIDDEN's release; every step doubles it, up to its own.
const STEP_FAR_FIRST: float = 8.0
const TRACE_AFTER_FRAMES: int = 120
const TRACE_AFTER_MS: int = 20000
## Pass.PLAIN's pieces: how much smaller than the stage's, and how far beyond the camera's near plane.
const PLAIN_SCALE: float = 0.01
const PLAIN_AHEAD: float = 1.0
## The five kinds of pipeline the engine counts, by the name `--warm-trace` gives each.
const COUNTERS: Dictionary[String, int] = {
	"canvas": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS,
	"mesh": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
	"surface": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
	"draw": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
	"specialization": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION}

## How the first view is opened after a cold pass, and how the pass compiles (the header's modes).
enum Hold { BLIND, NONE, HIDDEN }
enum Pass { BACKGROUND, PLAIN }
const HOLD_NAMES: Dictionary[String, Hold] = {"blind": Hold.BLIND, "none": Hold.NONE, "hidden": Hold.HIDDEN}
const PASS_NAMES: Dictionary[String, Pass] = {"background": Pass.BACKGROUND, "plain": Pass.PLAIN}

enum Stage { OFF, PUMP, KICK, MARK, ATTACH, REVEAL, PLAIN, CLEAR, AWAIT_VIEW, HOLD, OPEN, STEP, CLOSE, JUDGE, SAVE }
## What each stage does in a frame, for the log's line (the longest frame's stage).
const STAGE_NAMES: Dictionary[Stage, String] = {Stage.OFF: "", Stage.PUMP: "the view's first frames",
	Stage.KICK: "making the materials", Stage.MARK: "waiting for the compiler", Stage.ATTACH: "putting a batch on the stage",
	Stage.REVEAL: "showing a batch", Stage.PLAIN: "resting between two kinds",
	Stage.CLEAR: "taking the pass's own view down", Stage.AWAIT_VIEW: "waiting for the load",
	Stage.HOLD: "the first view's rooms being built", Stage.OPEN: "showing the first view",
	Stage.STEP: "waiting between two steps of the first view", Stage.CLOSE: "the first view shown",
	Stage.JUDGE: "reading the shaders' text", Stage.SAVE: "saving the pipeline cache before the world is shown"}
const UNDRAWN_HELD: Array[Stage] = [Stage.OPEN, Stage.STEP]

var record_all: bool = false
## `--warm-trace`: the pass says what each long frame followed.
var trace: bool = false
var _traced: String = ""
var walk_path: String = WALK
## Where the stamp is read and written ("" neither: the tests that do not ask for it).
var stamp_path: String = STAMP
var warm_start: bool = false
var let_in_pressed: bool = false
var feature_groups: PackedStringArray = []
var features_compiled: Callable
var materials_compiled: Callable
## How the shader cache's files are counted, and where the pipeline cache is looked for (the tests give their own).
var cache_files: Callable = ShaderWarmup.shader_cache_files
var pipeline_cache_folder: String = PIPELINE_CACHE
var pipeline_cache_file: String = ""
var seal: PipelineCacheSeal = PipelineCacheSeal.new()
var _stamp_owed: bool = false
## A stamp exists for this device, matching or not (cold_by()).
var _stamped: bool = false
var cache_evidence: Dictionary = {}
var stamp_stale: bool = false
var shader_scan: Callable = ShaderCatalogue.scan
var _hashes: Dictionary = {}
var _drawn_ids: Dictionary[String, bool] = {}
var _stamp_barred: bool = false
var _text: Array[String] = []
var _text_task: int = -1
var _growth: Array[int] = []
var _growth_task: int = -1
var _saved: Dictionary = {}
var _observed: Dictionary = {}
var _kept_features: PackedStringArray = []
var pass_note: WarmNote = WarmNote.new()
var resumed: bool = false
var _resumed_whole: bool = false
var _noted: Dictionary = {}
var _trusted: Dictionary[String, bool] = {}
var _shown_ids: PackedStringArray = []
var _unproven_ids: PackedStringArray = []
var _bound_ids: PackedStringArray = []
var shipped_path: String = SHIPPED
var needs: Dictionary = {}
var features_on: PackedStringArray = []
var shader_paths: Callable = ShaderCatalogue.spatial
var dropped: int = 0
var _heavy_made: Dictionary[String, bool] = {}
## The modes (the header), as the command line gives them (_init()) over the adapter's defaults (adopt_device()); a
## test sets them by hand.
var hold: Hold = Hold.BLIND
var pass_mode: Pass = Pass.BACKGROUND
## `--warm-free-view=early`.
var free_early: bool = false
var cold_rounds: bool = false
var chunk_mb: float = -1.0
## `--warm-up=on|off`, "" where the command line says nothing.
var forced: String = ""
var hold_default: Hold = Hold.BLIND
var _adopted: bool = false
var ladder_path: String = StartLadder.RECORD
var sentinel_key: String = ""
var device_facts: Dictionary = {}

var stage: Stage = Stage.OFF
var kinds: Array[Dictionary] = []
var shipped_count: int = 0
var unheld: int = 0
var play: WarmPlayCount = WarmPlayCount.new()
var play_line: String = ""
var place: Callable = func() -> String: return "-"
## How the pass went, for the log's line and the tests: the kinds to show, kinds shown, kinds that could not be
## made, the frames it ran, the longest of them (ms), the most of one frame its own script took (usec), the pipelines asked for meanwhile.
var total: int = 0
var shown: int = 0
var skipped: int = 0
var frames: int = 0
## The set's frames, and of them those of OUT_OF_SIGHT_MS.
var set_frames: int = 0
var out_of_sight_frames: int = 0
var worst_frame_ms: float = 0.0
var worst_frame_in: String = ""
var _step_name: String = ""
var worst_script_usec: int = 0
var pipelines: int = 0
var set_ms: int = 0
var held_ms: int = 0
## Whether the set is through (or capped), whether it was cold, whether a cap ended it.
var set_done: bool = false
var _later: Array[Dictionary] = []
var tail: bool = false
var tail_kinds: int = 0
var tail_ms: int = 0
var tail_pipelines: int = 0
var tail_done: bool = false
## Where the pass's time goes, for the summary (FIX.821 P2: ~150 ms a pipeline with nothing compiled), the set's and
## the tail's apart: "batches"; "bound" the bind frames' time (the pipelines asked for, made there from the caches);
## "marker" the wait for the marker; "quiet" the wait after it (the settle and WorkerClock.compiled()); "paused" the
## waits after a long frame of showing; "least" the batches at BATCH_LEAST.
var pace: Dictionary[String, Dictionary] = {"set": pace_zero(), "tail": pace_zero()}
var replay_time := ReplayTime.new()
var _bind_usec := 0
var _tail_pipelines0: int = 0
## The files of the engine's shader cache when the pass began, -1 where it cannot be read.
var _cache_files0: int = -1
var cold: bool = false
var capped: bool = false
## Whether begin() ran in this process.
var begun: bool = false

var _view: SubViewport = null
var _stage_root: Node3D = null
var _skeleton: Skeleton3D = null
var _skin: Skin = null
## What is still to be made: the materials' ids, then the kinds.
var _kick: Array[String] = []
var _queue: Array[Dictionary] = []
## The batch on the stage, hidden, whose pipelines are being compiled, and the one before it, being shown; how many
## the next step makes, and the next shows; whether the last frame showed any, and until when none are shown.
var _batch: Array[Node3D] = []
var _showing: Array[Node3D] = []
var _step: int = 2
var _batch_size: int = BATCH_FIRST
var _bind_ms: float = SLOW_MS
var _show: int = 1
var _showed: bool = false
var _showed_waiting := false
var _pause_until_ms: int = 0
var _since_ms: int = 0
var _asked_since: int = 0
var _settle: bool = false
var _heavy_batch: bool = false
var _worker_ran_usec: int = -1
var _wait: CompileWait = null
var threads: WorkerClock = null
var draws: Callable = CompileStall.window_draws
var draw_count: Callable = CompileStall.frames_drawn
var draw_hidden: Callable = CompileStall.draw_hidden
var _drawing: bool = true
var _drawn_seen: int = -1
var _drawn_now: bool = false
var clock_ms: Callable = func() -> int: return Time.get_ticks_msec()
var _hold_stall: CompileStall = CompileStall.new()
var _view_made: int = 0
var _leaving_since_ms: int = -1
var _marker_wait: int = 0
var _after_mark: Stage = Stage.OFF
var _wait_since_ms: int = 0
var _piece: String = ""
## By material id: the material; and what is held for good (the shaders must not be freed while they compile, nor
## after: MaterialLibrary's header).
var _materials: Dictionary[String, Material] = {}
var _held: Array[Resource] = []
var _meshes: Dictionary[String, Mesh] = {}
var _started_ms: int = 0
var _made: int = 0
var _pipelines0: int = 0
var _last_usec: int = 0
var _frame: int = 0
## The root viewport whose 3D is off while the first view is held, null otherwise.
var _hidden: Viewport = null
## Hold.HIDDEN: the camera of the held viewport that sees nothing, its own cull mask and far plane, and what was set
## on it last (its owner may set either meanwhile, and that is then its own: OrbitRig.update_camera() sets `far`);
## whether the world is being let in, the step, how far the camera sees at it, and how many steps there were.
var _camera: Camera3D = null
var _mask_own: int = 0
var _far_own: float = 0.0
var _mask_set: int = 0
var _far_set: float = 0.0
var _stepping: bool = false
var _step_number: int = 0
var _step_far: float = 0.0
var steps: int = 0
## The lines said before the steps, in their order (_say_step()).
var step_lines: PackedStringArray = []
## Pass.PLAIN: the piece shown in the frame just drawn.
var _plain_piece: Node3D = null
var _unfade: Array[Node3D] = []
var _retire_after_draw: Array[Node3D] = []
var _on_demand: bool = false
var _released_frames: int = -1
var _released_ms: int = 0
var _counted: Dictionary[String, int] = {}
var _pass_entered: bool = false
var _start_watched: bool = false
var _start_open: bool = false
var _settled_ms: int = -1
var _chunk_in_play: bool = false
var _chunk_own: float = -1.0
var _world_shown: bool = false
var _after_save: Stage = Stage.AWAIT_VIEW
var _stamp_saved: bool = false
var _view_built: bool = false
var _view_opened: bool = false
var _hold_started_ms: int = 0
var _wait_frames: int = 0
var known: Dictionary[String, bool] = {}
var met: Array[Dictionary] = []
var _known_std: Dictionary[String, bool] = {}
var _pending: Array[int] = []
var _pending_frame: Array[int] = []
var _ids: Dictionary[int, Array] = {}
var _asked_seen: int = 0
var _rise_frame: int = -1000
var _kept_seen: int = -1
var _kept_looked_ms: int = 0
var _dirty_since_ms: int = -1
var _building: bool = false

static func wanted() -> bool:
	if DisplayServer.get_name() == "headless" or RenderPath.srgb_output():
		return false
	return default_on(RenderPath.method(), RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_name()) \
		and decided(forced_by(OS.get_cmdline_user_args()), GraphicsSettings.live_warm_up())

static func decided(forced: String, setting: String) -> bool:
	return warm_up_word(forced, setting) == "on"

## What the command line says of the warm-up: "on", "off", or "" where it says nothing (the first that names it).
static func forced_by(arguments: PackedStringArray) -> String:
	for argument: String in arguments:
		if argument == "--warm-up=on":
			return "on"
		if argument == "--warm-up=off":
			return "off"
	return ""

## The value of `--name=value` among the arguments (the first), "" where it is not given.
static func flag_value(arguments: PackedStringArray, name: String) -> String:
	for argument: String in arguments:
		if argument.begins_with("--%s=" % name):
			return argument.trim_prefix("--%s=" % name)
	return ""

static func modes_by(arguments: PackedStringArray, hold_by_default: Hold = Hold.BLIND) -> Dictionary:
	var said: PackedStringArray = []
	var modes: Dictionary = {"hold": hold_by_default, "pass": Pass.BACKGROUND, "free_early": false, "chunk_mb": -1.0}
	var given: String = flag_value(arguments, "warm-hold")
	var hold_given: bool = HOLD_NAMES.has(given)
	if hold_given:
		modes["hold"] = HOLD_NAMES[given]
	elif not given.is_empty():
		said.append("--warm-hold=%s is none of blind, none, hidden: %s, the default, is used" % [given, HOLD_NAMES.find_key(hold_by_default)])
	given = flag_value(arguments, "warm-pass")
	if PASS_NAMES.has(given):
		modes["pass"] = PASS_NAMES[given]
	elif not given.is_empty():
		said.append("--warm-pass=%s is neither background nor plain: background, the default, is used" % given)
	given = flag_value(arguments, "warm-free-view")
	if given in ["early", "late"]:
		modes["free_early"] = given == "early"
	elif not given.is_empty():
		said.append("--warm-free-view=%s is neither early nor late: late, the default, is used" % given)
	given = flag_value(arguments, "pipeline-cache-chunk")
	if given.is_valid_float() and given.to_float() > 0.0 and given.to_float() <= 4096.0:
		modes["chunk_mb"] = given.to_float()
	elif not given.is_empty():
		said.append("--pipeline-cache-chunk=%s is no size in megabytes (over 0, at most 4096): the default is kept" % given)
	if modes["pass"] == Pass.PLAIN and modes["hold"] != Hold.NONE:
		if hold_given:
			said.append("--warm-pass=plain has no hold: --warm-hold=none is used")
		modes["hold"] = Hold.NONE
	modes["said"] = said
	return modes

static func warm_up_word(forced_word: String, setting: String = GraphicsSettings.live_warm_up()) -> String:
	return forced_word if not forced_word.is_empty() else setting

static func skip_line(forced_word: String, setting: String = GraphicsSettings.live_warm_up()) -> String:
	return "Shader warm-up: skipped (warm-up=%s)." % warm_up_word(forced_word, setting)

## The modes in force as words, for the log and the start record.
func flags() -> String:
	var words: PackedStringArray = ["warm-up=%s" % warm_up_word(forced),
		"hold=%s" % HOLD_NAMES.find_key(hold), "pass=%s" % PASS_NAMES.find_key(pass_mode)]
	if free_early:
		words.append("free-view=early")
	if cold_rounds:
		words.append("cold-rounds=on")
	if chunk_mb > 0.0:
		words.append("chunk=%s" % number(chunk_mb))
	return " ".join(words)

## A number as the flags give it: at most three decimals, none where it is whole.
static func number(value: float) -> String:
	return String.num(value, 3).trim_suffix(".0")

## Whether every mode is this adapter's default: the log then says nothing of them.
func modes_default() -> bool:
	return hold == hold_default and pass_mode == Pass.BACKGROUND and not free_early \
		and chunk_mb <= 0.0

func graphics_extra() -> Dictionary:
	var extra: Dictionary = {"cache_check": cache_evidence} if not cache_evidence.is_empty() else {}
	if not modes_default():
		extra["warm_flags"] = flags()
	return extra

static func device_key(method: String, vendor: String, adapter: String, driver: String) -> String:
	return "%s|%s|%s|%s" % [method, vendor, adapter, driver]

func _read_device() -> void:
	var device: RenderingDevice = RenderingServer.get_rendering_device()
	var driver: String = RenderingServer.get_video_adapter_api_version()
	if device != null:
		driver += " " + device.get_device_pipeline_cache_uuid()
	device_facts = {"method": RenderPath.method(), "vendor": RenderingServer.get_video_adapter_vendor(),
		"adapter": RenderingServer.get_video_adapter_name(), "driver": driver}
	sentinel_key = device_key(device_facts["method"], device_facts["vendor"], device_facts["adapter"], driver)

func _enter_pass() -> void:
	if _pass_entered or sentinel_key.is_empty():
		return
	_pass_entered = true
	StartLadder.enter(StartLadder.WARM_PASS, {"warm": StartLadder.WARM_FORCED if forced == "on"
		else StartLadder.WARM_ON, "device": sentinel_key, "flags": flags()}, ladder_path)

func _watch_start() -> void:
	if _start_watched:
		return
	_start_watched = true
	_start_open = StartLadder.watching(ladder_path)
	StartLadder.enter(StartLadder.WORLD_FRAME, {}, ladder_path)

func start_settled(land_idle: bool, now_ms: int = Time.get_ticks_msec()) -> void:
	if not _start_open:
		return
	if _settled_ms < 0:
		_settled_ms = now_ms
		StartLadder.move(StartLadder.WORLD_FRAME, StartLadder.FIRST_MINUTE, ladder_path)
	if StartLadder.stable(_settled_ms, now_ms, land_idle):
		_start_open = false
		StartLadder.clean(ladder_path)

func raise_chunk() -> void:
	if _world_shown:
		return
	_keep_own_chunk()
	_chunk_in_play = false
	var mb: float = chunk_mb if chunk_mb > 0.0 else PipelineCacheSeal.HOLD_MB
	PipelineCacheSeal.set_chunk(mb)
	print("Pipeline cache: written every %s MB it grows while this start lasts." % number(mb))

func restore_chunk() -> void:
	if _chunk_in_play:
		return
	_keep_own_chunk()
	_chunk_in_play = true
	if TypedRead.num_of(ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING)) < PipelineCacheSeal.NEVER_MB:
		seal.closed_ms = int(seal.clock_ms.call())
	PipelineCacheSeal.set_chunk(PipelineCacheSeal.NEVER_MB)
	print("Pipeline cache: not written in play; once at the quit, if it grew.")

func release_chunk() -> void:
	if _chunk_own < 0.0:
		return
	PipelineCacheSeal.set_chunk(_chunk_own)
	_chunk_own = -1.0
	_chunk_in_play = false

func _keep_own_chunk() -> void:
	if _chunk_own < 0.0:
		_chunk_own = TypedRead.num_of(ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING))

## Whether the warm-up runs by default on this renderer and this adapter: on Mobile and Forward+, on every adapter,
## Intel's too since 2026-10-09 (the header). `vendor` and `adapter` stay in the signature for the callers and the
## test, which give the card's own words.
@warning_ignore("unused_parameter")
static func default_on(method: String, vendor: String, adapter: String) -> bool:
	return method in ["mobile", "forward_plus"]

## How the first view is opened after a cold pass where `--warm-hold` does not say: hidden on an Intel adapter (the
## round of 2026-10-07: the one hold with no frame over 250 ms after it), blind elsewhere, as it was.
static func default_hold(method: String, vendor: String, adapter: String) -> Hold:
	return Hold.HIDDEN if method in ["mobile", "forward_plus"] and is_intel(vendor, adapter) else Hold.BLIND

func adopt_device() -> void:
	if _adopted or DisplayServer.get_name() == "headless" or RenderPath.srgb_output():
		return
	if sentinel_key.is_empty():
		_read_device()
	adopt(str(device_facts.get("method", "")), str(device_facts.get("vendor", "")), str(device_facts.get("adapter", "")), OS.get_cmdline_user_args())

func adopt(method: String, vendor: String, adapter: String, arguments: PackedStringArray) -> void:
	_adopted = true
	hold_default = default_hold(method, vendor, adapter)
	var modes: Dictionary = modes_by(arguments, hold_default)
	hold = modes["hold"]
	pass_mode = modes["pass"]
	cold_rounds = method == "mobile" and is_intel(vendor, adapter) and hold == Hold.HIDDEN and pass_mode == Pass.BACKGROUND
	chunk_mb = modes["chunk_mb"]
	if hold_default != Hold.BLIND:
		print("Shader warm-up: on this adapter (%s, %s) the default is hold=%s; in force: %s." % [vendor, adapter,
			HOLD_NAMES.find_key(hold_default), flags()])

static func is_intel(vendor: String, adapter: String) -> bool:
	return vendor.to_lower().contains("intel") or adapter.to_lower().contains("intel")

## Those, the 2D canvas's and the specialised ones made in the background: MapLighting.pipelines_compiled()'s sum.
static func pipelines_all() -> int:
	return CompileWait.pipelines_asked() + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)

func _init() -> void:
	add_to_group(QuitExit.LEAVERS)
	name = "ShaderWarmup"
	record_all = "--warm-record" in OS.get_cmdline_user_args()
	if record_all:
		shipped_path = ""
	trace = "--warm-trace" in OS.get_cmdline_user_args()
	forced = forced_by(OS.get_cmdline_user_args())
	var modes: Dictionary = modes_by(OS.get_cmdline_user_args())
	hold = modes["hold"]
	pass_mode = modes["pass"]
	free_early = modes["free_early"]
	chunk_mb = modes["chunk_mb"]
	for line: String in modes["said"]:
		print("Shader warm-up: %s." % line)

func _ready() -> void:
	_last_usec = Time.get_ticks_usec()
	_asked_seen = CompileWait.pipelines_asked()
	get_tree().node_added.connect(_node_added)
	if known.is_empty():
		read_kinds()

func leave_at_quit() -> void:
	_exit_tree()

func _exit_tree() -> void:
	save_walk()
	if _hidden != null and is_instance_valid(_hidden):
		_hidden.disable_3d = false
	_let_go()
	Workers.let_go(_text_task)
	Workers.let_go(_growth_task)
	_text_task = -1
	_growth_task = -1
	if seal.running():
		seal.step = PipelineCacheSeal.Step.IDLE
	release_chunk()
	StartLadder.closed(ladder_path)
	if _wait != null:
		_wait.finish()

# --- The kinds ----------------------------------------------------------------------------------------------------

static func report_shader(phase: String, detail: String, shader_path: String = "") -> void:
	if phase in ["start", "apply", "compat_start"]:
		say_now("SHADER limits=" + JSON.stringify(SystemReport.limits()))
	if not shader_path.is_empty():
		var inputs := TypedRead.dict_of(JsonFile.fixed("res://data/render/shader_inputs.json"))
		var counts := TypedRead.arr(TypedRead.dict(inputs, RenderPath.method()), shader_path)
		detail += " tex_declared=%d tex_used=%d" % counts if counts.size() == 2 else " tex_declared=unknown tex_used=unknown"
	var frame := Engine.get_process_frames()
	var memory := ProcessMemory.read()
	var available := TypedRead.num(OS.get_memory_info(), "available", -1.0)
	var sample := "pipelines=%d rss_mb=%d peak_mb=%d swap_mb=%d available_mb=%d" % [pipelines_all(), memory["rss_mb"], memory["peak_mb"],
		memory["swap_mb"], roundi(available / 1048576.0) if available >= 0.0 else -1]
	sample += " video_mb=%s texture_mb=%d buffer_mb=%d" % [SystemReport.video_mem_used_mb(),
		roundi(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0),
		roundi(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0)]
	say_now("SHADER phase=%s ms=%d frame=%d %s %s" % [
		phase, Time.get_ticks_msec(), frame, sample, detail])


static func graphics_context() -> String:
	return "renderer=%s gpu=%s api=%s features=%s choices=%s land=%s/%s/%s shadows=%s cascades=%d model_textures=%s full_textures=%s character_textures=%s atlas=%s" % [
		RenderPath.method(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(),
		",".join(FeatureGroups.live_chosen()), JSON.stringify(FeatureGroups.live_words()), GraphicsSettings.live_land_detail(),
		GraphicsSettings.live_land_mesh(), GraphicsSettings.live_land_light(), GraphicsSettings.live_shadows(), GraphicsSettings.live_cascades(),
		GraphicsSettings.live_model_textures(), GraphicsSettings.live_full_textures(), GraphicsSettings.live_character_textures(), GraphicsSettings.live_atlas()]


func report_kind(phase: String, kind: Dictionary, index: int) -> void:
	var need := need_of(kind, needs)
	var left := _queue.size() + _batch.size() + _showing.size() + _unfade.size() + _later.size()
	if phase in ["bind", "show"]:
		left += 1
	report_shader(phase, "pass=%s index=%d shown=%d left=%d feature=%s heavy=%s kind=%s" % [
		"tail" if tail else "start", index, shown, left, need.get("feature", ""), is_heavy(need), kind_id(kind)], TypedRead.text(kind, "m"))


static func kind_id(kind: Dictionary) -> String:
	return "%s#%d#%d#%d" % [str(kind.get("m", "")), int(kind.get("f", 0)), int(kind.get("p", Mesh.PRIMITIVE_TRIANGLES)),
		1 if bool(kind.get("i", false)) else 0]

## The kinds in the file at `path`: [{m: the material's id, f: the surface's format (its FORMAT_BITS), p: its
## primitive, i: whether a skeleton or a blend shape moves it}], none where there is no such file.
static func read_file(path: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return found
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary:
		return found
	for entry: Variant in (parsed as Dictionary).get("kinds", []):
		if entry is Dictionary and not str((entry as Dictionary).get("m", "")).is_empty():
			var kind: Dictionary = entry
			found.append({"m": str(kind["m"]), "f": int(kind.get("f", 0)), "p": int(kind.get("p", Mesh.PRIMITIVE_TRIANGLES)),
				"i": bool(kind.get("i", false))})
	return found

func read_kinds() -> void:
	kinds.clear()
	known.clear()
	_known_std.clear()
	shipped_count = 0
	for kind: Dictionary in read_file(shipped_path):
		if _take(kind):
			shipped_count += 1

func drawn_kinds() -> Array[Dictionary]:
	for kind: Dictionary in twins():
		_take(kind)
	var drawable: Array[Dictionary] = []
	for kind: Dictionary in kinds:
		if int(kind["f"]) != ANY_FORMAT or str(kind["m"]).begins_with(NODE):
			drawable.append(kind)
	return drawable

## Takes a kind into the set if it is new: whether it was.
func _take(kind: Dictionary) -> bool:
	var id: String = kind_id(kind)
	if known.has(id):
		return false
	known[id] = true
	var material: String = str(kind["m"])
	if material.begins_with(STD):
		_known_std[material] = true
	kinds.append(kind)
	return true

## The kinds made of the set's own, which play swaps onto a piece already standing, so that no node entering the
## tree shows them: the see-through twin of every plain opaque material (MaterialLibrary.see_through()) and the
## faded twin of the palette's (Palette.faded()), each on its kind's format. And a material's kind met on no
## format (ANY_FORMAT) on the commonest formats of the plain ones.
## A material that asks for tangents goes only on the commonest formats that carry them: on one without normals (a
## bare triangle) the renderer warns "requires tangents with a mesh that doesn't contain tangents" (FIX.224).
func twins() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	var formats: Dictionary[String, int] = {}
	for kind: Dictionary in kinds:
		if str(kind["m"]).begins_with(STD) and int(kind["f"]) != ANY_FORMAT and not bool(kind["i"]):
			var key: String = "%d#%d" % [int(kind["f"]), int(kind["p"])]
			formats[key] = int(formats.get(key, 0)) + 1
	var sorted: Array = formats.keys()
	sorted.sort_custom(func(a: String, b: String) -> bool: return formats[a] > formats[b] or (formats[a] == formats[b] and a < b))
	var common: Array = sorted.slice(0, ANY_FORMATS)
	var common_tangent: Array = sorted.filter(func(key: String) -> bool:
		return key.get_slice("#", 0).to_int() & Mesh.ARRAY_FORMAT_TANGENT).slice(0, ANY_FORMATS)
	for kind: Dictionary in kinds:
		var material: String = str(kind["m"])
		if int(kind["f"]) == ANY_FORMAT and not material.begins_with(NODE):
			for key: String in (common_tangent if id_needs_tangents(material) else common):
				made.append({"m": material, "f": int(key.get_slice("#", 0)), "p": int(key.get_slice("#", 1)), "i": false})
			continue
		var twin: String = ""
		if material == PALETTE:
			twin = PALETTE_FADE
		elif material.begins_with(STD):
			twin = see_through_id(material)
		if not twin.is_empty() and twin != material:
			made.append({"m": twin, "f": kind["f"], "p": kind["p"], "i": kind["i"]})
	return made

## The id of the see-through twin of a plain material's id, as MaterialLibrary.see_through() makes it: the same with
## its transparency by alpha. "" where the id is none of a plain material's.
static func see_through_id(id: String) -> String:
	var parts: PackedStringArray = id.trim_prefix(STD).split("|")
	var at: int = MaterialLibrary.SHADER_PROPERTIES.find("transparency") + 1
	if at <= 0 or parts.size() != MaterialLibrary.SHADER_PROPERTIES.size() + 1:
		return ""
	parts[at] = str(BaseMaterial3D.TRANSPARENCY_ALPHA)
	return STD + "|".join(parts)

## A material's id: "" for one that cannot be made again (none, or of a class not known here).
func material_id(material: Material) -> String:
	if material == null:
		return ""
	var key: int = material.get_instance_id()
	var seen: Array = _ids.get(key, [])
	if not seen.is_empty() and (seen[0] as WeakRef).get_ref() == material:
		return seen[1]
	var id: String = id_of(material)
	if _ids.size() > 20000:
		_ids.clear()
	_ids[key] = [weakref(material), id]
	return id

static func id_of(material: Material) -> String:
	var plain := material as BaseMaterial3D
	if plain != null:
		return STD + MaterialLibrary.shader_key(plain)
	var shaded := material as ShaderMaterial
	if shaded != null and shaded.shader != null and shaded.shader.get_mode() == Shader.MODE_SPATIAL:
		var path: String = shaded.shader.resource_path
		return path if not path.is_empty() and not path.contains("::") else CODE + shaded.shader.code.md5_text()
	return ""

## Whether a material (or a pass after it) asks the mesh for tangents, as the renderer reads its shader: drawn on a
## surface without them (one built without normals; the RenderingServer gives every surface with normals tangents)
## Forward+ and Mobile warn each time the surface is set up.
static func needs_tangents(material: Material) -> bool:
	var passes: int = 0
	while material != null and passes < 8:
		var plain := material as BaseMaterial3D
		if plain != null and not plain.uv1_triplanar and not plain.uv2_triplanar:
			for feature: String in TANGENT_FEATURES:
				if plain.get(feature):
					return true
		var shaded := material as ShaderMaterial
		if shaded != null and shaded.shader != null and shaded.shader.get_mode() == Shader.MODE_SPATIAL \
				and code_needs_tangents(shaded.shader.code):
			return true
		material = material.next_pass
		passes += 1
	return false

## Whether a spatial shader's code asks for tangents: it reads TANGENT, BINORMAL or ANISOTROPY(_FLOW), or writes
## NORMAL_MAP or BENT_NORMAL_MAP, and writes no TANGENT or BINORMAL of its own. Comments left out.
static func code_needs_tangents(code: String) -> bool:
	var plain: String = RegEx.create_from_string("//[^\\n]*|/\\*[\\s\\S]*?\\*/").sub(code, "", true)
	if RegEx.create_from_string("\\b(TANGENT|BINORMAL)\\s*=[^=]").search(plain) != null:
		return false
	return RegEx.create_from_string("\\b(TANGENT|BINORMAL|NORMAL_MAP|ANISOTROPY|ANISOTROPY_FLOW|BENT_NORMAL_MAP)\\b").search(plain) != null

## Whether the material of a kind's id asks for tangents: a plain one by the features its id sets, a shader of the
## project's by its code. A shader made in code (CODE) is known by its hash only: not.
static func id_needs_tangents(id: String) -> bool:
	if id.begins_with(STD):
		var parts: PackedStringArray = id.trim_prefix(STD).split("|")
		for flat: String in ["uv1_triplanar", "uv2_triplanar"]:
			var at: int = MaterialLibrary.SHADER_PROPERTIES.find(flat) + 1
			if at > 0 and at < parts.size() and parts[at] == "true":
				return false
		for feature: String in TANGENT_FEATURES:
			var at: int = MaterialLibrary.SHADER_PROPERTIES.find(feature) + 1
			if at > 0 and at < parts.size() and parts[at] == "true":
				return true
		return false
	if id.begins_with("res://") and ResourceLoader.exists(id):
		var shader := load(id) as Shader
		return shader != null and code_needs_tangents(shader.code)
	return false

static func plain_from(id: String) -> BaseMaterial3D:
	var kind: BaseMaterial3D = MaterialLibrary.kind_for_key(id.trim_prefix(STD))
	if kind != null:
		return kind
	var parts: PackedStringArray = id.trim_prefix(STD).split("|")
	if parts.size() != MaterialLibrary.SHADER_PROPERTIES.size() + 1 or not ClassDB.is_parent_class(parts[0], "BaseMaterial3D") \
			or not ClassDB.can_instantiate(parts[0]):
		return null
	var material := ClassDB.instantiate(parts[0]) as BaseMaterial3D
	for index: int in range(MaterialLibrary.SHADER_PROPERTIES.size()):
		var value: String = parts[index + 1]
		var property: String = MaterialLibrary.SHADER_PROPERTIES[index]
		if value == "true" or value == "false":
			material.set(property, value == "true")
		elif value.is_valid_int():
			material.set(property, value.to_int())
	return material if STD + MaterialLibrary.shader_key(material) == id else null

## The kinds of one piece: each surface's format and primitive with each material it is drawn in (the override, the
## surface's, the mesh's own, their next passes and the overlay). A Label3D and a Sprite3D are a kind by themselves.
func kinds_of(piece: GeometryInstance3D) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if piece is Label3D or piece is Sprite3D:
		var words: PackedStringArray = [piece.get_class()]
		for property: String in (LABEL_PROPERTIES if piece is Label3D else SPRITE_PROPERTIES):
			words.append(str(int(piece.get(property))))
		found.append({"m": NODE + "|".join(words), "f": ANY_FORMAT, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false})
		return found
	var mesh: Mesh = null
	var moved: bool = false
	var instance := piece as MeshInstance3D
	if instance != null:
		mesh = instance.mesh
		moved = instance.skin != null or (instance.get_node_or_null(instance.skeleton) is Skeleton3D)
	elif piece is MultiMeshInstance3D:
		var batch: MultiMesh = (piece as MultiMeshInstance3D).multimesh
		mesh = batch.mesh if batch != null else null
	elif piece is CPUParticles3D:
		mesh = (piece as CPUParticles3D).mesh
	if mesh == null:
		return found
	var array := mesh as ArrayMesh
	for surface: int in range(mesh.get_surface_count()):
		var format: int = PRIMITIVE_FORMAT
		var primitive: int = Mesh.PRIMITIVE_TRIANGLES
		if array != null:
			format = array.surface_get_format(surface) & FORMAT_BITS
			primitive = array.surface_get_primitive_type(surface)
		elif not mesh is PrimitiveMesh:
			var drawn: Dictionary = GpuReadback.drawn_surface(mesh, surface)
			if drawn.is_empty():
				continue
			format = int(drawn["format"]) & FORMAT_BITS
			primitive = int(drawn["primitive"])
		elif mesh is PointMesh or mesh is RibbonTrailMesh or mesh is TubeTrailMesh or mesh is TextMesh:
			continue
		elif (mesh as PrimitiveMesh).add_uv2:
			format |= Mesh.ARRAY_FORMAT_TEX_UV2
		var instanced: bool = (moved and (format & Mesh.ARRAY_FORMAT_BONES) != 0) or (array != null and array.get_blend_shape_count() > 0)
		var material: Material = piece.material_override
		if material == null and instance != null:
			material = instance.get_surface_override_material(surface)
		if material == null:
			material = mesh.surface_get_material(surface)
		var passes: int = 0
		for drawn: Material in [material, piece.material_overlay]:
			while drawn != null and passes < 8:
				passes += 1
				var id: String = material_id(drawn)
				if not id.is_empty():
					found.append({"m": id, "f": format, "p": primitive, "i": instanced})
				drawn = drawn.next_pass
	return found

func _node_added(node: Node) -> void:
	if _building or not node is GeometryInstance3D:
		return
	_pending.append(node.get_instance_id())
	_pending_frame.append(_frame)

func _examine() -> void:
	var asked: int = CompileWait.pipelines_asked()
	if asked > _asked_seen:
		_rise_frame = _frame
		if stage == Stage.OFF:
			_look_at_kept()
	elif record_all and _frame % 120 == 0:
		_look_at_kept()
	_asked_seen = asked
	var until: int = Time.get_ticks_usec() + 1500
	var done: int = 0
	while done < _pending.size() and _pending_frame[done] <= _frame - 3:
		if record_all or _rise_frame >= _pending_frame[done]:
			var piece := instance_from_id(_pending[done]) as GeometryInstance3D
			if piece != null and piece.is_inside_tree():
				for kind: Dictionary in kinds_of(piece):
					note(kind)
		done += 1
		if (done & 15) == 0 and Time.get_ticks_usec() > until:
			break
	if done > 0:
		_pending = _pending.slice(done)
		_pending_frame = _pending_frame.slice(done)
	if _dirty_since_ms >= 0 and Time.get_ticks_msec() - _dirty_since_ms > 5000:
		save_walk()

## The combinations the library keeps that no kind has: a material swapped onto a piece that already stood (a tinted
## copy, a twin). At most once a second, and only when the renderer was asked for something.
func _look_at_kept() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _kept_looked_ms < 1000:
		return
	_kept_looked_ms = now
	var kept: Array[BaseMaterial3D] = MaterialLibrary.kept_materials()
	if kept.size() == _kept_seen:
		return
	_kept_seen = kept.size()
	for material: BaseMaterial3D in kept:
		var id: String = material_id(material)
		if not _known_std.has(id):
			note({"m": id, "f": ANY_FORMAT, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false})

func note(kind: Dictionary) -> bool:
	var id: String = kind_id(kind)
	if known.has(id):
		return false
	known[id] = true
	var material: String = str(kind["m"])
	if material.begins_with(STD):
		_known_std[material] = true
	if record_all:
		met.append(kind)
		if _dirty_since_ms < 0:
			_dirty_since_ms = Time.get_ticks_msec()
		return true
	if material.begins_with(CODE):
		return false
	unheld += 1
	print("Shader warm-up: drawn but not held: %s (%d this run)." % [id, unheld])
	FrameBudget.tally(&"unheld_kinds", unheld)
	return true

func warming() -> bool:
	return stage != Stage.OFF and stage != Stage.CLOSE and not (stage == Stage.STEP and _stepping)

func count_play(rose: Dictionary[String, int], frame_ms: float) -> PackedStringArray:
	var lines := play.count_rise(rose, WarmPlayCount.explained_by(warming()), frame_ms, FrameBudget.long_frame_usec())
	play_line = ""
	if WarmPlayCount.rose_any(rose) and (not warming() or rose.get("draw", 0) > 0):
		play_line = _catalogue_line(rose, frame_ms)
		print(play_line)
	return lines

func _catalogue_line(rose: Dictionary[String, int], frame_ms: float) -> String:
	var fresh: PackedStringArray = []
	var listed: PackedStringArray = []
	var pieces: int = 0
	var until: int = Time.get_ticks_usec() + 500
	var index: int = _pending.size() - 1
	while index >= 0 and _pending_frame[index] >= _frame - 3 and Time.get_ticks_usec() <= until:
		var piece := instance_from_id(_pending[index]) as GeometryInstance3D
		index -= 1
		if piece == null or not piece.is_inside_tree():
			continue
		pieces += 1
		for kind: Dictionary in kinds_of(piece):
			var id: String = kind_id(kind)
			var unseen: bool = not known.has(id)
			var words: String = WarmPlayCount.piece_words(piece, id, unseen)
			if unseen and not fresh.has(words):
				fresh.append(words)
			elif not unseen and not listed.has(words):
				listed.append(words)
	fresh.append_array(listed)
	return WarmPlayCount.catalogue_line(rose, frame_ms, str(place.call()), _scene_words(), pieces, fresh)

func _scene_words() -> String:
	var world: World3D = get_viewport().find_world_3d() if is_inside_tree() else null
	var around: Environment = world.environment if world != null else null
	return "fog=%d vfog=%d shadows=%s" % [int(around != null and around.fog_enabled),
		int(around != null and around.volumetric_fog_enabled), GraphicsSettings.live_shadows()]

func save_walk() -> void:
	if _dirty_since_ms < 0 or walk_path.is_empty():
		return
	_dirty_since_ms = -1
	var lines: PackedStringArray = []
	for kind: Dictionary in met:
		lines.append("\t\t" + JSON.stringify({"m": kind["m"], "f": int(kind["f"]), "p": int(kind["p"]), "i": bool(kind["i"])}))
	IoQueue.replace(walk_path, "{\n\t\"version\": 1,\n\t\"kinds\": [\n%s\n\t]\n}\n" % ",\n".join(lines))

# --- The pass -----------------------------------------------------------------------------------------------------

func begin(force: bool = false) -> void:
	if begun or not is_inside_tree():
		return
	_watch_start()
	if not force:
		if DisplayServer.get_name() == "headless" or RenderPath.srgb_output():
			return
		if sentinel_key.is_empty():
			_read_device()
	if not force and not wanted():
		print(skip_line(forced))
		return
	begun = true
	if not modes_default():
		print("Shader warm-up: %s." % flags())
	if known.is_empty():
		read_kinds()
	needs = read_needs(shipped_path)
	features_on = FeatureGroups.live_chosen()
	report_shader("start", "%s %s device=%s groups=%s" % [graphics_context(), flags(), sentinel_key, ",".join(feature_groups)])
	_enter_pass()
	var parts: Array = pick(drawn_kinds(), needs, features_on, RenderingServer.get_rendering_device() != null)
	_queue = parts[0]
	dropped = int(parts[1])
	total = _queue.size()
	_drawn_ids.clear()
	_kick = materials_of(_queue, needs)
	_kick.append_array(unlisted(_kick))
	if pass_mode == Pass.PLAIN:
		_kick.clear()
	_wait = CompileWait.new(threads)
	_read_text()
	_observed = stamp_now()
	report_shader("plan", "kinds=%d excluded=%d view=%s cache_files=%d" % [total, dropped, _observed["view"], _observed["shader_cache_files"]])
	_cache_files0 = TypedRead.int_of(_observed, "shader_cache_files", -1)
	_started_ms = Time.get_ticks_msec()
	_pipelines0 = pipelines_all()
	_wait_frames = 0
	stage = Stage.PUMP
	add_child(WarmFirst.build(RenderPath.method() == "mobile"))
	var stamps: Dictionary = read_stamps(stamp_path)
	_stamped = not sentinel_key.is_empty() and stamps.has(sentinel_key)
	_saved = TypedRead.dict_of(stamps[sentinel_key]) if _stamped else {}
	cache_evidence = {"background": pass_mode == Pass.BACKGROUND,
		"shader_files": _cache_files0, "previous_shader_files": TypedRead.int_of(_saved, "shader_cache_files", -1),
		"pipeline_cache": _observed["pipeline_cache"], "pipeline_bytes": _observed["pipeline_cache_bytes"],
		"previous_pipeline_bytes": TypedRead.int_of(_saved, "pipeline_cache_bytes", -1)}
	pass_note.path = WarmNote.path_of(stamp_path) if not sentinel_key.is_empty() else ""
	_noted = WarmNote.read(pass_note.path)
	_judge()

func _read_text() -> void:
	var into: Array[String] = []
	var hashes: Dictionary = {}
	var read: Callable = shader_scan
	_text = into
	_hashes = hashes
	_text_task = Workers.start(func() -> void:
		var catalogue: ShaderCatalogue = read.call()
		into.append(catalogue.digest)
		hashes.merge(catalogue.kinds), null, true, "the shaders' text")

func _text_known() -> bool:
	if _text_task < 0:
		return true
	if not Workers.is_done(_text_task):
		return false
	Workers.wait_and_forget(_text_task)
	_text_task = -1
	return true

func _text_hash() -> String:
	return _text[0] if _text_task < 0 and not _text.is_empty() else ""

func _judge() -> void:
	var warm: bool = warm_by(_saved, _observed, cache_evidence)
	var reason: String = TypedRead.text(cache_evidence, "reason")
	var note_reason: String = stamp_reason(_noted, _observed) if not warm and not _noted.is_empty() else "none"
	if pass_mode == Pass.BACKGROUND and _text_task >= 0 and (TEXT_UNREAD in [reason, note_reason] or not warm and _saved.has("proven")):
		stage = Stage.JUDGE
		return
	report_shader("verdict", "reason=%s note=%s" % [reason, note_reason])
	if reason in ["match", FEATURES_NEW]:
		_kept_features = TypedRead.strings(_saved, "features")
	if warm and pass_mode == Pass.BACKGROUND:
		_begin_warm()
		return
	stage = Stage.PUMP
	if not note_reason in ["match", "none"]:
		pass_note.drop()
		var fresh := WarmNote.new()
		fresh.path = pass_note.path
		pass_note = fresh
	if pass_mode != Pass.BACKGROUND:
		return
	var proven: Dictionary[String, bool] = _proven_by_stamp()
	if note_reason == "match":
		for id: String in TypedRead.strings(_noted, "sealed"):
			proven[id] = true
	if not proven.is_empty():
		_resume(proven, note_reason == "match")

static func reusable(saved: Dictionary, now: Dictionary) -> bool:
	var then: PackedStringArray = TypedRead.strings(saved, "features")
	var here: PackedStringArray = TypedRead.strings(now, "features")
	for group: String in FeatureGroups.GROUPS:
		if (group in then) != (group in here):
			return false
	var rebased: Dictionary = saved.duplicate()
	for key: String in ["build", "shaders", "features"]:
		rebased[key] = now.get(key)
	return warm_by(rebased, now)

func _hash_of(id: String) -> String:
	var material: String = id.get_slice("#", 0)
	return TypedRead.text(_hashes, material if material.begins_with("res://") else "")

func _proven_by_stamp() -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	if not reusable(_saved, _observed):
		return found
	var saved: Dictionary = TypedRead.dict(_saved, "proven")
	for id: String in saved:
		if not _hash_of(id).is_empty() and str(saved[id]) == _hash_of(id):
			found[id] = true
	return found

func _add_proven() -> void:
	if sentinel_key.is_empty() or _saved.is_empty() or view_words() != str(_observed.get("view", "")):
		return
	var stamp: Dictionary = _saved.duplicate()
	stamp["recipe"] = RECIPE
	stamp["proven"] = _proven_now()
	write_stamp(stamp_path, sentinel_key, stamp)

func _proven_now() -> Dictionary:
	var found: Dictionary = {}
	for id: String in _proven_by_stamp():
		found[id] = _hash_of(id)
	for id: String in _drawn_ids:
		if not _hash_of(id).is_empty():
			found[id] = _hash_of(id)
	return found

func _resume(proven: Dictionary[String, bool], from_note: bool) -> void:
	var rest: Array[Dictionary] = []
	for kind: Dictionary in _queue:
		var id: String = kind_id(kind)
		if proven.has(id):
			_trusted[id] = true
			_later.append(kind)
		else:
			rest.append(kind)
	if _later.is_empty():
		return
	resumed = true
	_resumed_whole = rest.is_empty()
	pass_note.sealed = PackedStringArray(_trusted.keys())
	if not from_note:
		_select_replay()
	_queue = rest
	var trusted_materials: Array[String] = materials_of(_later, needs)
	_kick = materials_of(_queue, needs)
	_kick.append_array(unlisted(_kick + trusted_materials))
	print("Shader warm-up: %d unchanged draws after the view, %d held for." % [
		_later.size(), _queue.size()])

func _select_replay() -> void:
	var count: int = _later.size()
	_later = WarmMaterials.replay(_later, RenderPath.method(), RenderingServer.get_current_rendering_driver_name())
	var shared: int = count - _later.size()
	if shared > 0:
		report_shader("replay", "selected=%d shared=%d" % [_later.size(), shared])
		total -= shared

func _begin_warm() -> void:
	warm_start = true
	_queue.append_array(_later)
	_later = _queue
	_queue = []
	_select_replay()
	_kick = []
	cold = false
	set_done = true
	set_ms = 0
	pipelines = 0
	print("Shader warm-up: this start is proven warm (its stamp matches); the world is not held, %d kinds after the view." % _later.size())
	if _view_opened:
		_released()
		stage = Stage.CLOSE
	else:
		stage = Stage.AWAIT_VIEW

static func pick(drawable: Array[Dictionary], table: Dictionary, given: PackedStringArray, device: bool) -> Array:
	var wanted: Array[Dictionary] = []
	for kind: Dictionary in drawable:
		var need: Dictionary = need_of(kind, table)
		if feature_on(need, given) and (device or not bool(need.get("device", false))):
			wanted.append(kind)
	return [by_cost(wanted, table), drawable.size() - wanted.size()]

static func need_of(kind: Dictionary, table: Dictionary) -> Dictionary:
	var found: Variant = table.get(str(kind["m"]), {})
	return found if found is Dictionary else {}

static func shown_compiled(plain: bool, wait: CompileWait) -> bool:
	return plain or wait == null or not wait.timed_out

func _note_shown(kind: Dictionary) -> void:
	if materials_compiled.is_valid() and shown_compiled(pass_mode == Pass.PLAIN, _wait):
		materials_compiled.call(PackedStringArray([str(kind["m"])]))

static func is_heavy(need: Dictionary) -> bool:
	return bool(need.get("heavy", false))

static func feature_on(need: Dictionary, given: PackedStringArray) -> bool:
	var feature: String = str(need.get("feature", ""))
	return feature.is_empty() or feature in given

static func kinds_of_features(features: PackedStringArray, path: String = SHIPPED) -> Array[Dictionary]:
	var table: Dictionary = read_needs(path)
	var found: Array[Dictionary] = []
	for kind: Dictionary in read_file(path):
		var feature: String = str(need_of(kind, table).get("feature", ""))
		if not feature.is_empty() and feature in features:
			found.append(kind)
	return found

static func by_cost(queue: Array[Dictionary], table: Dictionary) -> Array[Dictionary]:
	var light: Array[Dictionary] = []
	var heavy: Array[Dictionary] = []
	for kind: Dictionary in queue:
		if is_heavy(need_of(kind, table)):
			heavy.append(kind)
		else:
			light.append(kind)
	light.append_array(heavy)
	return light

static func read_needs(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary or not (parsed as Dictionary).get("needs") is Dictionary:
		return {}
	return (parsed as Dictionary)["needs"]

static func materials_of(queue: Array[Dictionary], table: Dictionary = {}) -> Array[String]:
	var made: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	for kind: Dictionary in queue:
		var material: String = str(kind["m"])
		if is_heavy(need_of(kind, table)):
			continue
		if not seen.has(material) and not material.begins_with(NODE):
			seen[material] = true
			made.append(material)
	return made

func _make_view() -> void:
	_building = true
	_view = SubViewport.new()
	_view.name = "WarmView"
	_view.size = GraphicsSettings.glow_fit(Vector2i(128, 128), _view.scaling_3d_scale)
	_on_demand = tail and _trusting() and WarmMaterials.shares_layouts(RenderPath.method(), RenderingServer.get_current_rendering_driver_name())
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE if _on_demand else SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var camera := Camera3D.new()
	camera.far = 60.0
	_view.add_child(camera)
	camera.look_at_from_position(STAGE_AT + Vector3(0.0, 6.0, 10.0), STAGE_AT + Vector3(0.0, 0.0, -3.0), Vector3.UP)
	if not feature_groups.is_empty():
		var world: World3D = _view.find_world_3d()
		camera.environment = FeatureWarm.environment_of(world.environment if world != null else null, feature_groups)
	camera.current = true
	_stage_root = Node3D.new()
	_stage_root.name = "WarmStage"
	add_child(_stage_root)
	_stage_root.global_position = STAGE_AT
	_building = false

## The plain pass's stage: in the main view, its pieces PLAIN_SCALE of the size, put before the camera a kind at a time.
func _make_plain_stage() -> void:
	_building = true
	_stage_root = Node3D.new()
	_stage_root.name = "WarmStage"
	add_child(_stage_root)
	_building = false

## Where the plain pass's piece stands: at the middle of the screen (whatever the camera's projection and offsets),
## a little beyond its near plane, facing it. Far off where the viewport has no camera: nothing is drawn then.
func _plain_place() -> Transform3D:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return Transform3D(Basis.IDENTITY, STAGE_AT)
	var at: Vector3 = camera.project_position(get_viewport().get_visible_rect().size * 0.5, camera.near + PLAIN_AHEAD)
	return Transform3D(camera.global_basis.orthonormalized().scaled(Vector3.ONE * PLAIN_SCALE), at)

func _free_view() -> void:
	_building = true
	_batch.clear()
	_showing.clear()
	_unfade.clear()
	_retire_after_draw.clear()
	_plain_piece = null
	if _view != null:
		_view.free()
		_view = null
	if _stage_root != null:
		_stage_root.free()
		_stage_root = null
	_skeleton = null
	_building = false

## Whether the load should wait before it opens the view: the set is still being compiled, or (Hold.HIDDEN) the
## pass's own view is still being taken down.
func holding_load() -> bool:
	return stage != Stage.OFF and (not set_done or stage in [Stage.CLEAR, Stage.SAVE])

func view_opening(viewport: Viewport, device: bool = RenderingServer.get_rendering_device() != null) -> void:
	report_shader("view_open", "stage=%s cold=%s" % [Stage.keys()[stage], cold])
	_view_opened = true
	if not begun and stage == Stage.OFF and device:
		play.start()
	if stage != Stage.AWAIT_VIEW or viewport == null or not holds_first_view():
		restore_chunk()
	if stage != Stage.AWAIT_VIEW:
		return
	if holds_first_view() and viewport != null:
		_hidden = viewport
		if hold == Hold.HIDDEN:
			_stepping = false
			_mask()
			if not RenderingServer.frame_pre_draw.is_connected(_mask):
				RenderingServer.frame_pre_draw.connect(_mask)
		else:
			_hidden.disable_3d = true
		_view_built = false
		_view_made = 0
		_hold_stall.restart()
		_hold_started_ms = int(clock_ms.call())
		_since_ms = _hold_started_ms
		_asked_since = CompileWait.pipelines_asked()
		_wait_since_ms = _hold_started_ms
		_piece = "the first view"
		stage = Stage.HOLD
	else:
		_released()
		_wait_frames = 0
		stage = Stage.CLOSE

func holds_first_view() -> bool:
	return not warm_start and not let_in_pressed and hold != Hold.NONE and pass_mode == Pass.BACKGROUND

func view_built(built: bool, made: int = 0) -> void:
	_view_built = built
	_view_made = made

## Whether the first view is held: drawn with the root's 3D off, or to a camera that sees none or only the nearest
## of it yet.
func holding_view() -> bool:
	return _hidden != null

## Hold.HIDDEN, before every frame is drawn (RenderingServer.frame_pre_draw, and once in each frame of ours): the held
## viewport's camera, whichever it is by now (the first-person view has its own), sees nothing of the world, or, once
## the world is let in, everything as far as the step in hand; a camera that is no longer the viewport's has its
## own mask and far plane back. What its owner set on it meanwhile is its own from then on.
func _mask() -> void:
	if _hidden == null or not is_instance_valid(_hidden) or hold != Hold.HIDDEN:
		return
	var camera: Camera3D = _hidden.get_camera_3d()
	if camera != _camera:
		_unmask()
		_camera = camera
		if camera != null:
			_mask_own = camera.cull_mask
			_far_own = camera.far
			_mask_set = _mask_own
			_far_set = _far_own
	if camera == null:
		return
	if camera.cull_mask != _mask_set:
		_mask_own = camera.cull_mask
	if camera.far != _far_set:
		_far_own = camera.far
	camera.cull_mask = _mask_own if _stepping else 0
	camera.far = minf(_step_far, _far_own) if _stepping else _far_own
	_mask_set = camera.cull_mask
	_far_set = camera.far

## The masked camera's own mask and far plane back, exactly, where they are still what was set here.
func _unmask() -> void:
	if _camera != null and is_instance_valid(_camera):
		if _camera.cull_mask == _mask_set:
			_camera.cull_mask = _mask_own
		if _camera.far == _far_set:
			_camera.far = _far_own
	_camera = null

## The held view is held no longer: the camera has its own back and nothing is set before a frame's drawing.
func _let_go() -> void:
	_unmask()
	_stepping = false
	_hidden = null
	if RenderingServer.frame_pre_draw.is_connected(_mask):
		RenderingServer.frame_pre_draw.disconnect(_mask)

func _released() -> void:
	_world_shown = true
	restore_chunk()
	if _released_frames >= 0:
		return
	_released_frames = 0
	_released_ms = Time.get_ticks_msec()
	report_shader("view_shown", "shown=%d of %d capped=%s warm_start=%s" % [shown, total, capped, warm_start])
	for counter: String in COUNTERS:
		_counted[counter] = RenderingServer.get_rendering_info(COUNTERS[counter])
	play.start()

func _after_release(frame_ms: float) -> void:
	_released_frames += 1
	if trace and _released_frames <= TRACE_AFTER_FRAMES and Time.get_ticks_msec() - _released_ms <= TRACE_AFTER_MS:
		var rose: PackedStringArray = []
		for counter: String in COUNTERS:
			var count: int = RenderingServer.get_rendering_info(COUNTERS[counter])
			rose.append("%s=+%d" % [counter, count - int(_counted.get(counter, count))])
			_counted[counter] = count
		print("WARM released=%d t=%d frame_ms=%.0f %s" % [_released_frames, Time.get_ticks_msec() - _started_ms, frame_ms, " ".join(rose)])
	if _released_frames >= maxi(SENTINEL_FRAMES, TRACE_AFTER_FRAMES):
		_released_frames = -1
		if _pass_entered:
			_pass_entered = false
			StartLadder.leave(StartLadder.WARM_PASS, ladder_path)

## A line that must be in the log before what follows it hangs the GPU and takes the program along: print() where the
## project flushes every line (application/run/flush_stdout_on_print: debug builds do), else the error stream, which
## Godot always flushes, in the log file too.
static func say_now(line: String) -> void:
	if bool(ProjectSettings.get_setting_with_override("application/run/flush_stdout_on_print")):
		print(line)
	else:
		printerr(line)

## The line before a step of Hold.HIDDEN's release (`word`: its number, or "done" after the last): how far the camera
## sees after it, and what the held viewport drew in the frame before, whose length is `frame_ms`.
func _say_step(word: String, far: float, frame_ms: float) -> void:
	var view: RID = _hidden.get_viewport_rid() if _hidden != null and is_instance_valid(_hidden) else RID()
	var seen: PackedInt32Array = [0, 0, 0]
	if view.is_valid():
		var kind: RenderingServer.ViewportRenderInfoType = RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
		seen[0] = RenderingServer.viewport_get_render_info(view, kind, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)
		seen[1] = RenderingServer.viewport_get_render_info(view, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		seen[2] = RenderingServer.viewport_get_render_info(view, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	step_lines.append("WARM step %s far=%s objects=%d draw_calls=%d primitives=%d frame_ms=%.0f t=%d all=%d" % [word, number(far),
		seen[0], seen[1], seen[2], frame_ms, Time.get_ticks_msec() - _started_ms, pipelines_all()])
	say_now(step_lines[step_lines.size() - 1])

func left_for_later() -> Array[Dictionary]:
	return _later.duplicate()

func progress() -> Dictionary:
	var waiting: bool = stage in [Stage.MARK, Stage.HOLD, Stage.OPEN, Stage.STEP]
	return {"active": stage != Stage.OFF, "left": _queue.size() + _batch.size() + _showing.size() + _unfade.size() + _later.size(), "warmed": begun, "wanted": true,
		"piece": _piece, "piece_ms": int(clock_ms.call()) - _wait_since_ms if waiting else 0, "capped": capped, "hung": capped,
		"counted": false, "pipelines": pipelines_all(), "cold": cold or _cold_so_far(), "holding": holding_view(),
		"building": stage == Stage.HOLD, "waited": _waited(),
		"still_ms": still_ms(), "still_most_ms": CompileStall.most_ms(_wait == null or _wait.clock().readable())}

func _waited() -> int:
	if stage != Stage.MARK or _after_mark == Stage.OPEN:
		return 1
	return _shown_ids.size() + (_batch.size() if not _batch.is_empty() else _bound_ids.size())

func _waited_ids() -> String:
	if _after_mark == Stage.OPEN:
		return _piece
	if _batch.is_empty():
		return ", ".join(_bound_ids)
	var ids: PackedStringArray = []
	for piece: Node3D in _batch:
		ids.append(kind_id(piece.get_meta(&"warm_kind")))
	return ", ".join(ids)

func still_ms() -> int:
	match stage:
		Stage.MARK:
			return _wait.stall.still_ms if _wait.begun() else 0
		Stage.HOLD:
			return _hold_stall.still_ms
	return 0

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"render.shader_warmup")
	process_frame_work(_delta)
	FrameBudget.end(&"render.shader_warmup")

func _wants_drawn() -> bool:
	return not _unfade.is_empty() or _plain_piece != null or (stage == Stage.MARK and _marker_wait > 0)

func _see_drawn() -> void:
	var count: int = draw_count.call()
	var hidden: bool = count == _drawn_seen and _wants_drawn() and draw_hidden.call()
	_drawn_now = hidden or count != _drawn_seen
	_drawn_seen = count

func _count_drawn() -> bool:
	for piece: Node3D in _retire_after_draw:
		piece.visible = false
	_retire_after_draw.clear()
	if tail and _trusting() and pass_mode == Pass.BACKGROUND:
		_retire_after_draw.append_array(_unfade)
	for piece: Node3D in _unfade:
		var kind: Dictionary = piece.get_meta(&"warm_kind")
		_note_shown(kind)
		_shown_ids.append(kind_id(kind))
		_drawn_ids[kind_id(kind)] = true
		shown += 1
	var restored := WarmMaterials.unfade(_unfade)
	if restored and _on_demand:
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	return restored

func _reveal(piece: Node3D) -> void:
	var kind: Dictionary = piece.get_meta(&"warm_kind")
	report_kind("show", kind, shown + _unfade.size() + 1)
	if _on_demand and _unfade.is_empty():
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	piece.visible = true
	_unfade.append(piece)

func process_frame_work(_delta: float) -> void:
	if not leaving():
		_see_drawn()
	var began: int = Time.get_ticks_usec()
	var frame_ms: float = (began - _last_usec) / 1000.0
	_last_usec = began
	_frame += 1
	_drawing = bool(draws.call())
	if play.running:
		count_play(play.read(), frame_ms)
	_examine()
	if seal.running():
		_tick_seal()
	if leaving():
		return
	if _released_frames >= 0:
		_after_release(frame_ms)
	if stage != Stage.OFF:
		frames += 1
		if frame_ms > worst_frame_ms and frames > 1:
			worst_frame_ms = frame_ms
			worst_frame_in = _step_name
		if not set_done and frames > 1:
			set_frames += 1
			if frame_ms >= OUT_OF_SIGHT_MS.x and frame_ms <= OUT_OF_SIGHT_MS.y:
				out_of_sight_frames += 1
		if trace and (frame_ms > 50.0 or _step_name != _traced):
			print("WARM t=%d frame_ms=%.0f after=[%s] shown=%d/%d left=%d asked=%d all=%d piece=%s" % [Time.get_ticks_msec() - _started_ms,
				frame_ms, _step_name, shown, total, _queue.size(), CompileWait.pipelines_asked(), pipelines_all(), _piece])
			_traced = _step_name
		_step_name = STAGE_NAMES[stage] if stage != Stage.MARK else "waiting for the compiler, before %s" % STAGE_NAMES[_after_mark]
		_building = true
		if tail:
			replay_time.split(Time.get_ticks_usec(), _replay_work())
		_advance(frame_ms)
		if tail:
			var ended := Time.get_ticks_usec()
			if replay_time.bucket == "bind":
				_bind_usec = ended - replay_time.last
			var marking := stage == Stage.MARK and _wait.begun() and not _overlaps()
			var pause := maxi(0, _pause_until_ms - int(clock_ms.call())) if stage == Stage.REVEAL else 0
			replay_time.split(ended, "marker" if marking else "frame", ended + pause * 1000)
		_building = false
		_mask()
		worst_script_usec = maxi(worst_script_usec, Time.get_ticks_usec() - began)

func _replay_work() -> String:
	match stage:
		Stage.ATTACH: return "bind"
		Stage.REVEAL: return "show"
		Stage.MARK:
			if _marker_wait > 0:
				return "frame"
			return "show" if _overlaps() else "marker"
	return "pump"

func _give_up(before: String) -> void:
	capped = true
	_shown_ids.clear()
	_unproven_ids.clear()
	say_now("Shader warm-up: gave up before %s: for %d s no worker thread compiled, no pipeline was asked for and none came through; %d kinds left out; waited for: %s." % [
		before, CompileStall.most_ms(_wait.clock().readable()) / 1000, _queue.size() + _batch.size() + _showing.size(),
		_waited_ids()])

func _advance(frame_ms: float) -> void:
	var now: int = clock_ms.call()
	var again: bool = _drawn_now and _count_drawn()
	if not _drawing and stage in UNDRAWN_HELD:
		return
	if _showed_waiting:
		_pace_show(frame_ms, now)
		_showed_waiting = false
	if stage == Stage.MARK and _after_mark == Stage.REVEAL:
		if _drawn_now:
			_bind_ms = maxf(_bind_ms, frame_ms)
			if _marker_wait > 0:
				_paced("bound", int(frame_ms))
		if _marker_wait == 0 and _overlaps():
			stage = Stage.REVEAL
	match stage:
		Stage.JUDGE:
			if _text_known():
				_observed["shaders"] = _text_hash()
				_judge()
		Stage.PUMP:
			_wait_frames += 1
			if _wait_frames == 2 and pass_mode == Pass.PLAIN:
				_make_plain_stage()
			elif _wait_frames == 2:
				_make_view()
			elif _wait_frames >= 5:
				_since_ms = now
				stage = Stage.PLAIN if pass_mode == Pass.PLAIN else Stage.KICK
		Stage.KICK:
			_pace(frame_ms)
			for index: int in range(mini(_step, _kick.size())):
				var id: String = _kick.pop_front()
				_make_material(id)
			if _kick.is_empty():
				_mark(Stage.ATTACH, 1, true)
		Stage.MARK:
			if let_in_pressed and _after_mark == Stage.OPEN:
				stage = Stage.OPEN
				return
			if _marker_wait > 0:
				if _drawn_now:
					_marker_wait -= 1
					if _can_show_waiting():
						replay_time.split(Time.get_ticks_usec(), "show")
						_show_step(frame_ms, now)
						_showed_waiting = _showed
			elif not _wait.begun():
				_paced("marks", 1)
				_wait.begin(_since_ms, _asked_since, _wait_since_ms, _settle, _after_mark == Stage.ATTACH, _proof())
			elif _wait.through(now, _drawing):
				report_shader("wait_timeout" if _wait.timed_out else "wait_end", "next=%s marker_ms=%d quiet_ms=%d shown=%d drawn_since=%d proof=%s rounds=%d worker_cpu_ms=%d kinds=%s" % [
					STAGE_NAMES[_after_mark], _wait.marker_ms, _wait.quiet_ms, shown, _shown_ids.size(),
					str(CompileWait.Proof.find_key(_wait.proof)).to_lower(), _wait.rounds_done, _worker_cpu_ms(), _waited_ids()])
				if _wait.timed_out:
					_give_up(STAGE_NAMES[_after_mark])
					if _after_mark == Stage.OPEN:
						stage = Stage.OPEN
						return
					_kick.clear()
					_queue.clear()
					_end_set()
					return
				_paced("marker", _wait.marker_ms)
				_paced("quiet", _wait.quiet_ms)
				_note_through()
				stage = _after_mark
		Stage.ATTACH:
			if not _queue.is_empty() and _heavy_first(_queue[0]):
				return
			_bound_ids.clear()
			_watch_growth()
			_since_ms = now
			_asked_since = CompileWait.pipelines_asked()
			if _bind_ms > SLOW_MS:
				_batch_size = maxi(_batch_size / 2, BATCH_LEAST)
			elif _bind_ms < QUICK_MS:
				_batch_size = mini(_batch_size * 2, BATCH_MOST)
			_bind_ms = 0.0
			_paced("batches", 1)
			if _batch_size == BATCH_LEAST:
				_paced("least", 1)
			_heavy_batch = false
			var taken: int = 0
			while taken < _batch_size and not _queue.is_empty():
				var alone: bool = is_heavy(need_of(_queue[0], needs))
				if alone and taken > 0:
					break
				_heavy_batch = alone
				var piece: Node3D = _make_piece(_queue.pop_front())
				taken += 1
				if piece != null:
					_batch.append(piece)
				if alone:
					break
			_mark(Stage.REVEAL, 2, _queue.is_empty())
		Stage.REVEAL:
			if not _unfade.is_empty():
				return
			if _showing.is_empty():
				if _batch.is_empty() and _queue.is_empty():
					_end_set()
					return
				_showing = _batch
				_batch = []
				if not _queue.is_empty():
					stage = Stage.ATTACH
					return
			_show_step(frame_ms, now)
		Stage.PLAIN:
			if _plain_piece != null:
				if _drawn_now and not again:
					_plain_piece.visible = false
					_plain_piece = null
			elif _queue.is_empty():
				_end_set()
			else:
				var kind: Dictionary = _queue.pop_front()
				_make_material(str(kind["m"]))
				_stage_root.global_transform = _plain_place()
				_plain_piece = _make_piece(kind)
				if _plain_piece != null:
					_plain_piece.position = Vector3.ZERO
					_reveal(_plain_piece)
					_step_name = "making and showing one kind in the main view"
		Stage.CLEAR:
			_wait_frames += 1
			if _wait_frames == 4:
				_free_view()
			elif _wait_frames >= 6:
				stage = Stage.AWAIT_VIEW
		Stage.SAVE:
			if not seal.running():
				_piece = ""
				_wait_frames = 0
				if _view_opened:
					_released()
					stage = Stage.CLOSE
				else:
					stage = _after_save
		Stage.AWAIT_VIEW:
			pass
		Stage.HOLD:
			if let_in_pressed:
				stage = Stage.OPEN
			elif _view_built:
				_mark(Stage.OPEN, 2, true)
			elif _hold_stall.hung(now, Vector2i(CompileWait.pipelines_asked(), _view_made), _wait.clock(), _drawing):
				_give_up(STAGE_NAMES[Stage.OPEN])
				stage = Stage.OPEN
		Stage.OPEN:
			held_ms = now - _hold_started_ms
			if hold == Hold.HIDDEN:
				_step_number = 0
				_showed = false
				_pause_until_ms = 0
				stage = Stage.STEP
				return
			var viewport: Viewport = _hidden if _hidden != null and is_instance_valid(_hidden) else null
			if free_early:
				_free_view()
			if viewport != null:
				viewport.disable_3d = false
			_hidden = null
			_released()
			_wait_frames = 0
			stage = Stage.CLOSE
		Stage.STEP:
			if _showed and frame_ms > SLOW_MS:
				_pause_until_ms = now + clampi(int(frame_ms * 2.0), 200, 4000)
			_showed = false
			if now < _pause_until_ms and not let_in_pressed:
				return
			if _step_number > 0 and (_step_far >= _far_own or let_in_pressed):
				_say_step("done", _far_own, frame_ms)
				steps = _step_number
				_let_go()
				_wait_frames = 0
				stage = Stage.CLOSE
				return
			_step_number += 1
			_step_far = minf(STEP_FAR_FIRST if _step_number == 1 else _step_far * 2.0, _far_own)
			_say_step(str(_step_number), _step_far, frame_ms)
			if _step_number == 1:
				_released()
				_stepping = true
			_showed = true
			_step_name = "step %d of the first view" % _step_number
		Stage.CLOSE:
			_wait_frames += 1
			if _wait_frames >= 4 and _text_known():
				_close()

func _can_show_waiting() -> bool:
	return tail and not stamp_stale and _on_demand and _overlaps() and _drawing and not _heavy_batch and not _showing.is_empty() \
		and _unfade.is_empty() and _bind_ms < SLOW_MS and _bind_usec <= REPLAY_BIND_USEC

func _pace_show(frame_ms: float, now: int) -> void:
	if _showed and frame_ms > SLOW_MS:
		_show = 1
		_pause_until_ms = now + clampi(int(frame_ms * 2.0), 200, 4000)
		_paced("paused", _pause_until_ms - now)
	elif _showed and frame_ms < QUICK_MS:
		_show = mini(_show * 2, STEP_MOST)
	_showed = false

func _show_step(frame_ms: float, now: int) -> void:
	_pace_show(frame_ms, now)
	if now < _pause_until_ms:
		return
	for index: int in range(mini(_show, _showing.size())):
		_reveal(_showing.pop_front() as Node3D)
		_showed = true
	if _showed:
		_step_name = "showing %d of a batch" % mini(_show, STEP_MOST)

## The next step's size by the last frame's length.
func _pace(frame_ms: float) -> void:
	if frame_ms < QUICK_MS:
		_step = mini(_step * 2, STEP_MOST)
	elif frame_ms > SLOW_MS:
		_step = maxi(_step / 2, 1)

func _mark(next: Stage, wait: int, settle: bool = false) -> void:
	_after_mark = next
	_marker_wait = wait
	_settle = settle
	_wait_since_ms = clock_ms.call()
	_worker_ran_usec = -1 if _overlaps() else _wait.clock().ran_usec()
	stage = Stage.MARK

func _worker_cpu_ms() -> int:
	var ran: int = _wait.clock().ran_usec()
	return -1 if ran < 0 or _worker_ran_usec < 0 else (ran - _worker_ran_usec) / 1000

func _proof() -> CompileWait.Proof:
	if _trusting():
		return CompileWait.Proof.ONE_ROUND
	if cold_rounds and not tail and _after_mark == Stage.REVEAL and not _settle and not _heavy_batch:
		return CompileWait.Proof.TWO_ROUNDS
	return CompileWait.Proof.STILL

## Whether a batch goes on to the next without waiting for the marker (FIX.821 P2): on a start proven warm by its
## stamp, between batches only (not after the last, not before the materials are bound, and never with `--warm-trace`).
func _overlaps() -> bool:
	return _trusting() and not trace and _after_mark == Stage.REVEAL and not _settle

func _trusting() -> bool:
	return warm_start or (resumed and tail and not let_in_pressed)

func _notes() -> bool:
	return not pass_note.path.is_empty() and pass_mode == Pass.BACKGROUND and _stamps_anew() \
		and str(_observed.get("pipeline_cache", "off")) != "off"

func _note_through() -> void:
	if not _trusting():
		for id: String in _shown_ids:
			if not _trusted.has(id):
				_unproven_ids.append(id)
	_shown_ids.clear()
	if _wait.proof == CompileWait.Proof.TWO_ROUNDS:
		return
	var ids: PackedStringArray = _unproven_ids
	_unproven_ids = []
	if not ids.is_empty() and _notes() and view_words() == str(_observed.get("view", "")):
		pass_note.add(ids, _note_fields(), cache_file(), cache_files)

func _note_fields() -> Dictionary:
	var fields: Dictionary = _observed.duplicate()
	fields["shaders"] = _text_hash() if _text_known() else ""
	fields["features"] = _features_warmed()
	return fields

func _cold_so_far() -> bool:
	if set_done or stage == Stage.OFF:
		return cold
	return not (_stamped or _resumed_whole)

## Whether a set was cold (SHADER_CACHE, STAMP): no stamp for this device (`stamped` false), or the shader cache's
## files grew from `files_before` to `files_after` (-1: not readable, the cache's growth then says nothing).
static func cold_by(stamped: bool, files_before: int, files_after: int) -> bool:
	if not stamped:
		return true
	return files_before >= 0 and files_after > files_before

## The files under the engine's shader cache (two levels of folders: the shader, its version), 0 where it is not made
## yet, -1 where it is off.
static func shader_cache_files() -> int:
	if not bool(ProjectSettings.get_setting("rendering/shader_compiler/shader_cache/enabled", false)):
		return -1
	if not DirAccess.dir_exists_absolute(SHADER_CACHE):
		return 0
	return _files_under(SHADER_CACHE, 3)

static func _files_under(path: String, depth: int) -> int:
	var count: int = DirAccess.get_files_at(path).size()
	if depth > 0:
		for folder: String in DirAccess.get_directories_at(path):
			count += _files_under(path.path_join(folder), depth - 1)
	return count

func _end_set() -> void:
	report_shader("pass_end", "pass=%s shown=%d skipped=%d capped=%s" % ["tail" if tail else "start", shown, skipped, capped])
	if tail:
		_end_tail()
		return
	var files_after: int = cache_files.call()
	cache_evidence["shader_files_after"] = files_after
	cache_evidence["pipeline_bytes_after"] = int(PipelineCacheSeal.state_of(cache_file())[0])
	cache_evidence["capped"] = capped
	cold = cold_by(_stamped or _resumed_whole, _cache_files0, files_after) or capped
	set_done = true
	set_ms = Time.get_ticks_msec() - _started_ms
	pipelines = pipelines_all() - _pipelines0
	_piece = ""
	_wait_frames = 0
	if pass_mode == Pass.PLAIN:
		# Its pieces go with the set.
		_free_view()
	if _view_opened:
		_released()
		stage = Stage.CLOSE
		return
	stage = Stage.CLEAR if hold == Hold.HIDDEN and _view != null else Stage.AWAIT_VIEW
	if not capped and not let_in_pressed and shown > 0 and pipeline_cache_state(cache_file()) != "off":
		_after_save = stage
		stage = Stage.SAVE
		_piece = "the pipeline cache's save"
		seal.proves = true
		restore_chunk()
		_begin_seal()

func _close() -> void:
	_building = true
	_unfade.clear()
	_retire_after_draw.clear()
	_batch.clear()
	_showing.clear()
	if _view != null:
		_view.queue_free()
		_view = null
	if _stage_root != null:
		_stage_root.queue_free()
		_stage_root = null
	_skeleton = null
	_building = false
	if not _later.is_empty():
		_begin_tail()
		return
	if features_compiled.is_valid():
		features_compiled.call(feature_groups)
	stage = Stage.OFF
	if warm_start and not stamp_stale and not capped and not _saved.has("proven"):
		_add_proven()
	if not capped and not sentinel_key.is_empty() and _stamps_anew() and not _stamp_saved:
		_stamp_owed = true
		if pipeline_cache_state(cache_file()) == "off":
			_stamp_owed = false
			_stamp_through()
	print(summary())

func cache_file() -> String:
	return pipeline_cache_file if not pipeline_cache_file.is_empty() else PipelineCacheSeal.file_of(pipeline_cache_folder)

func _begin_seal() -> void:
	seal.begin(cache_file())

func _stamp_through() -> bool:
	if view_words() == str(_observed.get("view", "")):
		var stamp: Dictionary = stamp_now()
		stamp["proven"] = _proven_now()
		write_stamp(stamp_path, sentinel_key, stamp)
		return true
	remove_stamp(stamp_path, sentinel_key)
	return false

func _stamps_anew() -> bool:
	return (not warm_start or stamp_stale) and not _stamp_barred

func leaving() -> bool:
	return _leaving_since_ms >= 0

func keeps_compiled() -> bool:
	if not is_inside_tree():
		return false
	var now: int = clock_ms.call()
	if not leaving():
		if _trusting():
			_tail_compiled()
		var compiling: bool = stage != Stage.OFF and not warm_start
		if not (compiling or seal.running() or _stamp_owed or seal.grew()):
			return false
		if pipeline_cache_state(cache_file()) == "off":
			return false
		_leaving_since_ms = now
		seal.proves = true
		if not seal.running():
			_begin_seal()
		seal.in_flight_ms = 0
	if not seal.running():
		return false
	var waited: int = now - _leaving_since_ms
	if waited <= LEAVE_WAIT_MS or seal.writing() and waited <= LEAVE_MOST_MS:
		return true
	print("Pipeline cache: no whole write seen %d s after the quit was asked, not counted as saved; no stamp." % (waited / 1000))
	seal.step = PipelineCacheSeal.Step.IDLE
	return false

func _tick_seal() -> void:
	if not seal.tick():
		return
	var held: bool = stage == Stage.SAVE
	if leaving() and stage != Stage.OFF and not held:
		print("Shader warm-up: cut short by the quit after %d of %d kinds; the pipeline cache holds %.1f MB of them for the next start." % [
			shown, total, maxi(seal.bytes, 0) / 1048576.0])
		if seal.proven() and _notes():
			pass_note.seal(_note_fields(), seal.bytes, cache_files)
		return
	if seal.bytes < 0:
		print("Pipeline cache: no whole write seen after the ask, not counted as saved%s." % ("; no stamp" if held or _stamp_owed else ""))
		return
	var stamps: bool = not capped and (_stamp_owed or held and _later.is_empty() and _stamps_anew() and not sentinel_key.is_empty())
	if not stamps:
		if held and seal.proven() and _notes():
			pass_note.seal(_note_fields(), seal.bytes, cache_files)
		print("Pipeline cache: %s, %.1f MB." % ["nothing new since the last save" if seal.queued == PipelineCacheSeal.Queued.NONE else "saved",
			seal.bytes / 1048576.0])
		return
	_stamp_owed = false
	_stamp_saved = true
	var stamped: bool = _stamp_through()
	pass_note.drop()
	print("Shader warm-up: the pipeline cache is saved with the pass's pipelines (%.1f MB); %s." % [seal.bytes / 1048576.0,
		"stamp written" if stamped else "no stamp, the view settings changed during the pass"])

func _begin_tail() -> void:
	tail = true
	_queue = by_cost(_later, needs)
	_later = []
	tail_kinds = _queue.size()
	report_shader("tail", "kinds=%d" % tail_kinds)
	_kick = materials_of(_queue, needs)
	_kick.append_array(unlisted(_kick))
	_batch_size = BATCH_FIRST
	_bind_ms = SLOW_MS
	_show = 1
	_step = 2
	if resumed and not let_in_pressed:
		_cache_files0 = int(cache_files.call())
	replay_time = ReplayTime.new()
	replay_time.began = Time.get_ticks_usec()
	replay_time.last = replay_time.began
	_tail_pipelines0 = pipelines_all()
	_wait_frames = 0
	stage = Stage.PUMP

func unlisted(kicked: Array[String]) -> Array[String]:
	var found: Array[String] = []
	if not shader_paths.is_valid():
		return found
	for path: String in shader_paths.call():
		var need: Dictionary = needs.get(path, {}) if needs.get(path) is Dictionary else {}
		if not _materials.has(path) and not path in kicked and not _heavy_made.has(path) and not is_heavy(need) \
				and feature_on(need, features_on):
			found.append(path)
	return found

func _end_tail() -> void:
	if _trusting():
		_tail_compiled()
	replay_time.split(Time.get_ticks_usec(), "frame")
	tail_ms = (replay_time.last - replay_time.began) / 1000
	say_now("SHADER_REPLAY " + replay_time.words())
	tail_pipelines = pipelines_all() - _tail_pipelines0
	tail = false
	tail_done = true
	_piece = ""
	_wait_frames = 0
	stage = Stage.CLOSE

func _tail_compiled() -> bool:
	if not stamp_stale:
		_judge_growth(int(cache_files.call()))
	return stamp_stale

func _watch_growth() -> void:
	if not _trusting() or stamp_stale:
		return
	if _growth_task >= 0:
		if not Workers.is_done(_growth_task):
			return
		Workers.wait_and_forget(_growth_task)
		_growth_task = -1
		_judge_growth(_growth[0])
		if stamp_stale:
			return
	var into: Array[int] = []
	var count: Callable = cache_files
	_growth = into
	_growth_task = Workers.start(func() -> void: into.append(int(count.call())), null, false, "the shader cache's files")

func _judge_growth(files: int) -> void:
	if not cold_by(true, _cache_files0, files):
		return
	stamp_stale = true
	remove_stamp(stamp_path, sentinel_key)
	pass_note.drop()
	if not warm_start:
		_stamp_barred = true
		_stamp_owed = false
		print("Shader warm-up: a kind counted as compiled here before was compiled after the view; no stamp is written and the next start holds the world.")
		return
	_stamp_owed = true
	_kept_features = []
	print("Shader warm-up: the stamp said warm but a shader was compiled in the tail; the stamp is deleted, and a true one is written once the pass is through.")

## Whether the pass is over, its tail included, or not running (before begin() too: begin() is called as the load
## starts). The gate of online Play reads it (ADR 0209, ADR 0242).
func done() -> bool:
	return stage == Stage.OFF

func holds_play() -> bool:
	return not done() and not warm_start and not let_in_pressed and not tail and not tail_done

func offers_let_in() -> bool:
	return not let_in_pressed and (holding_load() or holding_view() or holds_play())

func let_in() -> void:
	if not offers_let_in():
		return
	let_in_pressed = true
	if stage == Stage.SAVE and seal.step == PipelineCacheSeal.Step.WAIT:
		seal.step = PipelineCacheSeal.Step.IDLE
	if _wait != null:
		_wait.finish()
	if not set_done:
		var rest: Array[Dictionary] = []
		for piece: Node3D in _unfade + _batch + _showing:
			if is_instance_valid(piece) and piece.has_meta(&"warm_kind"):
				rest.append(piece.get_meta(&"warm_kind"))
		rest.append_array(_queue)
		rest.append_array(_later)
		_later = rest
		_unfade.clear()
		_batch.clear()
		_showing.clear()
		_queue.clear()
		_kick.clear()
		print("Shader warm-up: LET ME IN; %d kinds go to the tail after the view." % _later.size())
		_end_set()
	else:
		print("Shader warm-up: LET ME IN; the first view and online Play are let go.")

# --- The stamp (FEAT.422, FIX.821, ADR 0242) ------------------------------------------------------------------------

func stamp_now() -> Dictionary:
	var shipped: String = FileAccess.get_file_as_string(shipped_path) if FileAccess.file_exists(shipped_path) else ""
	var build: String = "%s|%d" % [str(ProjectSettings.get_setting("application/config/version", "")), shipped.hash()]
	return {"engine": str(Engine.get_version_info().get("hash", "")), "build": build, "device": sentinel_key,
		"view": view_words(), "shader_cache_files": cache_files.call(), "pipeline_cache": pipeline_cache_state(cache_file()),
		"pipeline_cache_bytes": int(PipelineCacheSeal.state_of(cache_file())[0]), "kinds": total,
		"shaders": _text_hash(), "features": _features_warmed(), "recipe": RECIPE}

func view_words() -> String:
	var root: Viewport = get_tree().root if is_inside_tree() else null
	if root == null:
		return ""
	return "msaa=%d taa=%s atlas=%d/%s" % [root.msaa_3d, root.use_taa, root.positional_shadow_atlas_size,
		root.positional_shadow_atlas_16_bits]

func _features_warmed() -> Array[String]:
	var found: Array[String] = []
	for feature: String in features_on + feature_groups + _kept_features:
		if not feature in found:
			found.append(feature)
	found.sort()
	return found

static func pipeline_cache_state(file: String) -> String:
	if not bool(ProjectSettings.get_setting(PIPELINE_CACHE_SETTING, true)):
		return "off"
	return "present" if int(PipelineCacheSeal.state_of(file)[0]) > 0 and not PipelineCacheSeal.cut_off(file) else "missing"

static func warm_by(saved: Dictionary, now: Dictionary, evidence: Dictionary = {}) -> bool:
	var reason: String = stamp_reason(saved, now)
	evidence["reason"] = reason
	return reason == "match"

static func stamp_reason(saved: Dictionary, now: Dictionary) -> String:
	if saved.is_empty():
		return "no_device_stamp"
	for key: String in ["engine", "build", "device", "view"]:
		if not saved.has(key) or str(saved[key]) != str(now.get(key, "")):
			return key + "_changed"
		if key != "view" and str(saved[key]).is_empty():
			return key + "_missing"
	if TypedRead.int_of(saved, "recipe", 1) != TypedRead.int_of(now, "recipe", 1):
		return "recipe_changed"
	var files_then: int = TypedRead.int_of(saved, "shader_cache_files", -1)
	var files_now: int = TypedRead.int_of(now, "shader_cache_files", -1)
	if files_then >= 0 and files_now < files_then:
		return "shader_files_decreased"
	if files_then < 0 and files_now >= 0:
		return "previous_shader_count_unknown"
	var cache: String = str(now.get("pipeline_cache", ""))
	if not cache in ["present", "off"]:
		return "pipeline_missing"
	if str(saved.get("pipeline_cache", "")) != cache:
		return "pipeline_mode_changed"
	if cache != "off":
		var bytes_then: int = TypedRead.int_of(saved, "pipeline_cache_bytes", -1)
		if bytes_then <= 0:
			return "previous_pipeline_size_unknown"
		if TypedRead.int_of(now, "pipeline_cache_bytes", -1) < bytes_then:
			return "pipeline_shrank"
	var text_then: String = TypedRead.text(saved, "shaders")
	var text_now: String = TypedRead.text(now, "shaders")
	if text_then.is_empty():
		return "shaders_missing"
	if text_now.is_empty():
		return TEXT_UNREAD
	if text_then != text_now:
		return "shaders_changed"
	var features_then: PackedStringArray = TypedRead.strings(saved, "features")
	for feature: String in TypedRead.strings(now, "features"):
		if not feature in features_then:
			return FEATURES_NEW
	return "match"

## The stamps by device key ({} where there is no file, or it is not readable).
static func read_stamps(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JsonFile.read(path)
	if parsed is Dictionary and (parsed as Dictionary).get("stamps") is Dictionary:
		return (parsed as Dictionary)["stamps"]
	return {}

static func write_stamp(path: String, key: String, stamp: Dictionary) -> void:
	if path.is_empty() or key.is_empty():
		return
	var stamps: Dictionary = read_stamps(path)
	stamps[key] = stamp
	JsonFile.write(path, {"version": 1, "stamps": stamps})

static func remove_stamp(path: String, key: String) -> void:
	var stamps: Dictionary = read_stamps(path)
	if not stamps.has(key):
		return
	stamps.erase(key)
	JsonFile.write(path, {"version": 1, "stamps": stamps})

## What the pass did, in a line for the log.
func summary() -> String:
	var each: float = float(set_ms) / pipelines if pipelines > 0 else 0.0
	var said: String = "Shader warm-up (%s): %d of %d kinds shown (%d shipped, %d made of them; %d could not be made; %d drawn but not held), %d pipelines in %.1f s (%.0f ms each: %s), longest frame %.0f ms" % [
		RenderPath.method(), shown, total, shipped_count, kinds.size() - shipped_count,
		skipped, unheld, pipelines, set_ms / 1000.0, each, verdict_words(), worst_frame_ms]
	if not worst_frame_in.is_empty():
		said += " (%s)" % worst_frame_in
	if dropped > 0:
		said += "; %d kinds left out with their feature off" % dropped
	if capped:
		said += "; given up where nothing compiled any more, the rest compiles when first seen"
	if held_ms > 0:
		said += "; the first view held %.1f s for its own" % (held_ms / 1000.0)
	if steps > 0:
		said += ", then let in over %d steps" % steps
	if warm_start:
		said += "; proven warm by its stamp, nothing held"
	if resumed:
		said += "; %d kinds not held for, compiled before and unchanged" % _trusted.size()
	if tail_done:
		said += "; after LET ME IN, or on a warm or resumed start, %d kinds in play: %d pipelines in %.1f s" % [tail_kinds,
			tail_pipelines, tail_ms / 1000.0]
	for part: String in ["set", "tail"]:
		if int(pace[part]["batches"]) > 0:
			said += "; %s" % pace_words(part, pace[part])
	if not modes_default():
		said += "; %s" % flags()
	return said + "."

## A pace with nothing counted yet.
static func pace_zero() -> Dictionary:
	return {"batches": 0, "least": 0, "marks": 0, "bound": 0, "marker": 0, "quiet": 0, "paused": 0}

## Counts `amount` into the pace of the set, or of the tail while it runs.
func _paced(key: String, amount: int) -> void:
	var part: Dictionary = pace["tail" if tail else "set"]
	part[key] = int(part[key]) + amount

## A pace in the summary's words: "the set paced: 32 batches (30 at the least), bound 9.1 s, waits: marker 4.0 s,
## quiet 52.3 s, paused 3.2 s".
static func pace_words(part: String, counted: Dictionary) -> String:
	return "the %s paced: %d batches (%d at the least, %d markers), bound %.1f s, waits: marker %.1f s, quiet %.1f s, paused %.1f s" % [
		part, int(counted["batches"]), int(counted["least"]), int(counted.get("marks", 0)), int(counted["bound"]) / 1000.0,
		int(counted["marker"]) / 1000.0, int(counted["quiet"]) / 1000.0, int(counted["paused"]) / 1000.0]

## What the line says of the pipelines' time: compiled, from the caches, or neither known where the window was out of
## sight for most of the set (out_of_sight()).
func verdict_words() -> String:
	if not cold:
		return "from the caches"
	if out_of_sight():
		return "%d of %d frames a second long: the window was out of sight, which says nothing of the caches" % [
			out_of_sight_frames, set_frames]
	return "compiled"

## Whether most of the set's frames were of OUT_OF_SIGHT_MS (at least 10 of them).
func out_of_sight() -> bool:
	return out_of_sight_frames >= 10 and out_of_sight_frames * 2 >= set_frames

func _make_material(id: String) -> void:
	if _materials.has(id):
		return
	report_shader("material", "pass=%s id=%s" % ["tail" if tail else "start", id], id)
	var made: Material = WarmMaterials.material_of(id)
	if made is ShaderMaterial:
		(made as ShaderMaterial).shader.get_rid()
	if made != null:
		_held.append(made)
		_materials[id] = made
	_bound_ids.append(id)
	_piece = _short(id)

func _heavy_first(kind: Dictionary) -> bool:
	var id: String = str(kind["m"])
	if not is_heavy(need_of(kind, needs)) or _heavy_made.has(id) or pass_mode == Pass.PLAIN:
		return false
	_heavy_made[id] = true
	_make_material(id)
	_step_name = "one heavy shader alone"
	_mark(Stage.ATTACH, 1, true)
	return true

## A kind's name for the panel: the shader's file, or "standard material".
static func _short(id: String) -> String:
	if id.begins_with(STD):
		return "standard material"
	if id.begins_with(NODE):
		return id.trim_prefix(NODE).get_slice("|", 0)
	if id.begins_with(CODE):
		return "shader made in code"
	return id.get_file().get_basename()

func _make_piece(kind: Dictionary) -> Node3D:
	report_kind("bind", kind, _made + 1)
	var id: String = str(kind["m"])
	var spot := Vector3(_made % 16 * 0.3 - 2.4, 0.0, -float((_made / 16) % 16) * 0.3)
	_made += 1
	var piece: Node3D = null
	if id.begins_with(NODE):
		piece = _make_node(id)
	else:
		var material: Material = _materials.get(id)
		var mesh: Mesh = mesh_of(int(kind["f"]), int(kind["p"]), bool(kind["i"]))
		if material != null and mesh != null:
			var instance := MeshInstance3D.new()
			instance.mesh = mesh
			instance.material_override = material
			if bool(kind["i"]) and (int(kind["f"]) & Mesh.ARRAY_FORMAT_BONES) != 0:
				_bones().add_child(instance)
				instance.skin = _skin
			piece = instance
	if piece == null:
		report_kind("skipped", kind, _made)
		skipped += 1
		return null
	piece.visible = false
	WarmMaterials.compile_only(piece as GeometryInstance3D)
	piece.set_meta(&"warm_kind", kind)
	if piece.get_parent() == null:
		_stage_root.add_child(piece)
	piece.position = spot
	_piece = _short(id)
	return piece

## The skeleton the skinned kinds hang on: one bone.
func _bones() -> Skeleton3D:
	if _skeleton == null:
		_skeleton = Skeleton3D.new()
		_skeleton.add_bone("root")
		_stage_root.add_child(_skeleton)
		_skin = Skin.new()
		_skin.add_bind(0, Transform3D.IDENTITY)
	return _skeleton

## A Label3D or a Sprite3D of a kind's id.
func _make_node(id: String) -> Node3D:
	var words: PackedStringArray = id.trim_prefix(NODE).split("|")
	var label: bool = words[0] == "Label3D"
	var properties: PackedStringArray = LABEL_PROPERTIES if label else SPRITE_PROPERTIES
	if words.size() != properties.size() + 1 or not words[0] in ["Label3D", "Sprite3D"]:
		return null
	var piece: GeometryInstance3D
	if label:
		var made := Label3D.new()
		made.text = "x"
		made.pixel_size = 0.002
		piece = made
	else:
		var made := Sprite3D.new()
		made.texture = ImageTexture.create_from_image(Image.create_empty(2, 2, false, Image.FORMAT_RGBA8))
		made.pixel_size = 0.05
		piece = made
	for index: int in range(properties.size()):
		var was: Variant = piece.get(properties[index])
		piece.set(properties[index], words[index + 1] == "1" if was is bool else words[index + 1].to_int())
	return piece

## A triangle (a line, a point) with the arrays of `format`, packed as it says: the smallest mesh of that vertex
## format. Null where the engine makes another format of it.
func mesh_of(format: int, primitive: int, moved: bool) -> Mesh:
	var key: String = "%d#%d#%d" % [format, primitive, 1 if moved else 0]
	if _meshes.has(key):
		return _meshes[key]
	var made: Mesh = make_mesh(format, primitive, moved and (format & Mesh.ARRAY_FORMAT_BONES) == 0)
	_meshes[key] = made
	return made

static func make_mesh(format: int, primitive: int, blended: bool = false) -> ArrayMesh:
	var count: int = 1 if primitive == Mesh.PRIMITIVE_POINTS else (2 if primitive == Mesh.PRIMITIVE_LINES else 3)
	var corners: Array[Vector3] = [Vector3(-0.1, 0.0, 0.0), Vector3(0.1, 0.0, 0.0), Vector3(0.0, 0.2, 0.0)]
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	if format & Mesh.ARRAY_FLAG_USE_2D_VERTICES:
		var flat := PackedVector2Array()
		for index: int in range(count):
			flat.append(Vector2(corners[index].x, corners[index].y))
		arrays[Mesh.ARRAY_VERTEX] = flat
	else:
		var points := PackedVector3Array()
		for index: int in range(count):
			points.append(corners[index])
		arrays[Mesh.ARRAY_VERTEX] = points
	if format & Mesh.ARRAY_FORMAT_NORMAL:
		var normals := PackedVector3Array()
		normals.resize(count)
		normals.fill(Vector3.BACK)
		arrays[Mesh.ARRAY_NORMAL] = normals
	if format & Mesh.ARRAY_FORMAT_TANGENT:
		var tangents := PackedFloat32Array()
		for index: int in range(count):
			tangents.append_array([1.0, 0.0, 0.0, 1.0])
		arrays[Mesh.ARRAY_TANGENT] = tangents
	if format & Mesh.ARRAY_FORMAT_COLOR:
		var colours := PackedColorArray()
		colours.resize(count)
		colours.fill(Color.WHITE)
		arrays[Mesh.ARRAY_COLOR] = colours
	for slot: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if format & (1 << slot):
			var uvs := PackedVector2Array()
			for index: int in range(count):
				uvs.append(Vector2(corners[index].x * 5.0 + 0.5, corners[index].y * 5.0))
			arrays[slot] = uvs
	var flags: int = format & (Mesh.ARRAY_FLAG_USE_2D_VERTICES | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	for custom: int in range(4):
		if format & (Mesh.ARRAY_FORMAT_CUSTOM0 << custom):
			var shift: int = Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + custom * Mesh.ARRAY_FORMAT_CUSTOM_BITS
			var type: int = (format >> shift) & Mesh.ARRAY_FORMAT_CUSTOM_MASK
			flags |= type << shift
			if type <= Mesh.ARRAY_CUSTOM_RGBA_HALF:
				var bytes := PackedByteArray()
				bytes.resize(count * (8 if type == Mesh.ARRAY_CUSTOM_RGBA_HALF else 4))
				arrays[Mesh.ARRAY_CUSTOM0 + custom] = bytes
			else:
				var floats := PackedFloat32Array()
				floats.resize(count * (type - Mesh.ARRAY_CUSTOM_R_FLOAT + 1))
				arrays[Mesh.ARRAY_CUSTOM0 + custom] = floats
	if format & Mesh.ARRAY_FORMAT_BONES:
		var wide: int = 8 if format & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4
		var bones := PackedInt32Array()
		bones.resize(count * wide)
		var weights := PackedFloat32Array()
		weights.resize(count * wide)
		for index: int in range(count):
			weights[index * wide] = 1.0
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	var shapes: Array = []
	if blended:
		mesh.add_blend_shape(&"warm")
		var shape: Array = []
		shape.resize(Mesh.ARRAY_MAX)
		for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT]:
			shape[slot] = arrays[slot]
		shapes.append(shape)
	GpuReadback.add_shown(mesh, primitive, arrays, shapes, {}, flags)
	if mesh.get_surface_count() != 1 or (mesh.surface_get_format(0) & FORMAT_BITS) != format:
		return null
	return mesh


class ReplayTime:
	var usec: Dictionary[String, int] = {"pump": 0, "bind": 0, "show": 0, "marker": 0, "pause": 0, "frame": 0}
	var began := 0
	var last := 0
	var bucket := "frame"
	var pause_end := 0

	func split(now: int, following: String, until: int = 0) -> void:
		var paused := clampi(pause_end - last, 0, now - last)
		usec["pause"] += paused
		usec[bucket] += now - last - paused
		last = now
		bucket = following
		pause_end = until

	func words() -> String:
		var detail := "elapsed_us=%d" % (last - began)
		for key: String in usec:
			detail += " %s_us=%d" % [key, usec[key]]
		return detail
