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
#   - The engine's counters (pipelines_asked()) count a pipeline when it is asked for, not when it is done, and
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
#   6. then the twins (twins(): the see-through and faded ones play swaps onto a piece already standing, and the
#      kept materials put on guessed formats), the same way over again with a view and a stage of their own, the
#      game playable meanwhile (the tail, `--warm-twins=after`, the default since 2026-10-29). No first view draws
#      them, and they were 54 of the 122 kinds of a start with no record and about 40 % of its pipelines (Mobile,
#      measured: storage/tmp/warmup, FEAT.154 L1), which a cold start held the load for. A twin swapped on before
#      the tail has reached it is compiled when first drawn, as without the pass. `--warm-twins=held` puts them
#      back in the set that holds the load; the plain pass always has them there.
# Nothing is persisted here but the list of kinds: the engine keeps its shader cache (user://shader_cache) and
# pipeline cache (user://vulkan), and the driver its own, and a pass gone through leaves its stamp (STAMP): a start
# whose stamp matches (warm_by()) holds nothing and runs every kind in the tail after the view (ADR 0242).
#
# The record (the list heals itself). Every GeometryInstance3D that enters the tree is looked at a few frames later
# if the renderer was asked for a pipeline meanwhile (_examine()): a kind neither shipped nor recorded goes into
# RECORD, at most RECORD_MOST of them, and is warmed at the next start. So do the feature combinations the library
# keeps (MaterialLibrary.kept_materials()) that no piece's kind has: a material swapped onto a piece already
# standing. `--warm-record` records every kind met, with or without a renderer, none taken as known: SHIPPED is
# made so, headless
# (tools/long_frames_probe.gd over the towns, the caves and a crowd).
#
# Where it runs (wanted(), default_on()): on Mobile and on Forward+ by default (Forward+ since 2026-10-02, the
# user's yes), on every adapter; on an Intel one with the hidden hold, and the pipeline cache's chunk is
# INTEL_CHUNK_MB there (default_hold(), default_chunk(); since 2026-10-07). Intel on by default since 2026-10-09 (the
# user's yes): the release 20e8c90b on the ThinkPad hung the GPU with the warm-up OFF, on a start cold for the day's
# shaders, and started clean with it on (TODO P.14), so off was no safer than on. History: on
# 2026-10-02 the pass with the blind hold hung the ThinkPad's Intel iGPU on every cold Mobile start (3 of 3: i915 GPU
# HANG, the Vulkan device lost, a crash 50-90 s in; archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21), "First: the shader warm-up hangs
# the iGPU"), so Intel was off; the round of 2026-10-07 on the same Mesa and kernel hung in none of its six runs, and
# the hidden hold was the one with no long frame at all (docs/current/world-streaming.md, "Start-up, renderers and the shader warm-up"). The hang was not
# reproduced, not explained, on the same driver; the sentinel below is what catches it if it comes back. `--warm-up=on|off` after `--` forces it either way. The Compatibility renderer keeps MapLighting's own pass. Main thread only.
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
#   --warm-scale=F: the root's 3D scale in the frame the view is shown and SCALE_FRAMES after it.
#   --warm-free-view=early|late: the pass's own view freed in the frame the held view is shown, or (late) four
#       frames after.
#   --pipeline-cache-chunk=MB: the engine writes the whole pipeline cache out, under the device's lock, every time
#       it has grown by rendering_device/pipeline_cache/save_chunk_size_mb (0.25 in this project, read at every
#       pipeline made: rendering_device.cpp:8643), so on a driver whose pipelines are 0.4 MB each nearly every one
#       saves 130 MB and more. The flag is the chunk from the load's beginning until the start has settled.
# The sentinel (always): a start that dies in or right after the pass (a hung GPU takes the program with it, and so
# does a kill or a crash of anything else meanwhile) leaves PENDING behind; the next start finds it and counts it in
# VERDICTS for that renderer, adapter and driver. One death is tried again; DEATHS_MOST in a row, with no cold pass
# gone through between them, and the pass is off there until one of the three changes, RETRY_HOURS go by or
# `--warm-up=on` forces a try (sentinel_start(), sentinel_passed()).

## The kinds shipped with the game, and those this machine's play met beyond them.
const SHIPPED: String = "res://data/render/warm_kinds.json"
const RECORD: String = "user://warm_kinds.json"
## The most kinds the record keeps (the newest), and the most a `--warm-record` run writes.
const RECORD_MOST: int = 256
const RECORD_ALL_MOST: int = 4096
## Where the stage stands: far under and far beside everything a window draws, so that no camera of the game sees it
## and the rooms are not in its sun's shadow passes.
const STAGE_AT := Vector3(-90000.0, -3000.0, -90000.0)
## How long the load is held for the set, and the first view for its rooms, at the most (ms): past it the rest
## compiles when first seen, as without the pass.
const SET_CAP_MS: int = 300000
const VIEW_CAP_MS: int = 120000
## A pass is cold (cold_by()) where no stamp of a pass gone through exists for this device (a first start, a new
## driver), or where the engine's shader cache (rendering/shader_compiler/shader_cache/enabled) gained a file during
## the set (some shader was compiled from its source: a new Godot, a changed shader). The time a pipeline took is no
## verdict: a warm set's time is mostly its waits (48-55 ms each under load, 2026-10-29; 151 ms each on a cache of
## 172 MB, 2026-12-04, FIX.821), and the time rules called such starts "compiled" and held their first view.
const SHADER_CACHE: String = "user://shader_cache"
## The stamp of the last pass gone through, by device (stamp_now(), warm_by(); FEAT.422, FIX.821): a start whose
## stamp matches is proven warm and does not hold the world for the pass (ADR 0242).
const STAMP: String = "user://warm_up_stamp.json"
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
const STEP_MOST: int = 16
## The kinds bound in one batch, at first, at the least and at the most: the frame after binds their materials and
## builds their surfaces (15-20 ms each with a cold cache on a discrete card, next to nothing with a warm one), so
## the next batch is half as large after a long such frame and twice after a short one.
const BATCH_FIRST: int = 8
const BATCH_LEAST: int = 4
const BATCH_MOST: int = 32
## The longest wait after a marker (_settle_ms()).
const SETTLE_MOST_MS: int = 5000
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
## What chooses the shader of a Label3D and of a Sprite3D.
const LABEL_PROPERTIES: PackedStringArray = ["billboard", "shaded", "double_sided", "no_depth_test", "fixed_size",
	"alpha_cut", "alpha_antialiasing_mode", "texture_filter"]
const SPRITE_PROPERTIES: PackedStringArray = ["billboard", "shaded", "double_sided", "no_depth_test", "fixed_size",
	"alpha_cut", "alpha_antialiasing_mode", "texture_filter", "transparent"]
const PALETTE: String = "res://src/runtime/world/shaders/palette.gdshader"
const PALETTE_FADE: String = "res://src/runtime/world/shaders/palette_fade.gdshader"
const SHADER_FOLDER: String = "res://src/runtime/world/shaders"
## The sentinel's files: PENDING stands while a pass that may hang the GPU runs and for SENTINEL_FRAMES after its view
## is shown; VERDICTS has the devices (device_key()) a start died on, and those the pass went through on (OK_MOST).
const PENDING: String = "user://warm_up.pending"
const VERDICTS: String = "user://warm_up.json"
const SENTINEL_FRAMES: int = 120
const OK_MOST: int = 8
## How many starts in a row may die in or right after the pass on one device before it is off there. 2: the hang of
## 2026-10-02 came 3 times of 3, so a second death straight after the first tells it from one kill or one crash of
## something else, and every start more that is allowed to die is one more crash for the player.
const DEATHS_MOST: int = 2
## A device the pass is off on is tried again once this long after the last death was found (h): the game's shaders
## change, and a fix to them is no new driver (the land's shader of 2026-11-20, FIX.572: off for good on the laptop
## after two starts killed in its endless compile, FIX.581). A death of the try counts on and starts the wait again.
const RETRY_HOURS: int = 24
## The pipeline cache's chunk on an Intel adapter while a start lasts (default_chunk()): what the round of 2026-10-07
## ran with. ANV's pipelines are about 0.4 MB each and the cache 135 to 168 MB there.
const INTEL_CHUNK_MB: float = 64.0
## The project's setting `--pipeline-cache-chunk` sets for the start.
const CHUNK_SETTING: String = "rendering/rendering_device/pipeline_cache/save_chunk_size_mb"
## How far the camera sees at the first step of Hold.HIDDEN's release; every step doubles it, up to its own.
const STEP_FAR_FIRST: float = 8.0
## For how many frames after the view is shown `--warm-scale` holds, and `--warm-trace` writes a line a frame (or
## for TRACE_AFTER_MS, whichever ends first).
const SCALE_FRAMES: int = 30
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

enum Stage { OFF, PUMP, KICK, MARK, ATTACH, REVEAL, PLAIN, CLEAR, AWAIT_VIEW, HOLD, OPEN, STEP, CLOSE }
## What each stage does in a frame, for the log's line (the longest frame's stage).
const STAGE_NAMES: Dictionary[Stage, String] = {Stage.OFF: "", Stage.PUMP: "the view's first frames",
	Stage.KICK: "making the materials", Stage.MARK: "waiting for the compiler", Stage.ATTACH: "putting a batch on the stage",
	Stage.REVEAL: "showing a batch", Stage.PLAIN: "resting between two kinds",
	Stage.CLEAR: "taking the pass's own view down", Stage.AWAIT_VIEW: "waiting for the load",
	Stage.HOLD: "the first view's rooms being built", Stage.OPEN: "showing the first view",
	Stage.STEP: "waiting between two steps of the first view", Stage.CLOSE: "the first view shown"}

## The ShaderMaterials of the project's shaders and of those made in code, one each, asked for once the shaders are
## made (WarmMaterials.all(), given by the explorer's StartupWatch).
var materials_provider: Callable = Callable()
## Whether every kind met is recorded (`--warm-record`), and where the record goes.
var record_all: bool = false
## `--warm-trace`: the pass says what each long frame followed.
var trace: bool = false
var _traced: String = ""
var record_path: String = RECORD
## Where the stamp is read and written ("" neither: the tests that do not ask for it).
var stamp_path: String = STAMP
## This start was proven warm by its stamp (warm_by()): every kind went to the tail, nothing held the load.
var warm_start: bool = false
## How the shader cache's files are counted, and where the pipeline cache is looked for (the tests give their own).
var cache_files: Callable = ShaderWarmup.shader_cache_files
var pipeline_cache_folder: String = PIPELINE_CACHE
## A stamp exists for this device, matching or not (cold_by()).
var _stamped: bool = false
## The tail was stopped by its time cap; the stamp is then not written.
var tail_capped: bool = false
## A warm start's tail compiled a shader from its source: the stamp lied, and was deleted.
var stamp_stale: bool = false
var shipped_path: String = SHIPPED
## The modes (the header), as the command line gives them (_init()) over the adapter's defaults (adopt_device()); a
## test sets them by hand.
var hold: Hold = Hold.BLIND
var pass_mode: Pass = Pass.BACKGROUND
## `--warm-scale`: the root's 3D scale while the view is first shown, 0 for none.
var scale_3d: float = 0.0
## `--warm-free-view=early`.
var free_early: bool = false
## `--warm-twins=after|held`: the twins compiled after the first view is open (the tail, header step 6), or in the set
## that holds the load.
var twins_after: bool = true
## `--pipeline-cache-chunk`: megabytes, -1 for the project's own.
var chunk_mb: float = -1.0
## `--warm-up=on|off`, "" where the command line says nothing.
var forced: String = ""
## What the hold and the chunk are on this adapter where no flag names them (adopt()): modes_default() is by them.
var hold_default: Hold = Hold.BLIND
var chunk_default: float = -1.0
var _adopted: bool = false
## The sentinel: its files; this device (device_key(); "" where there is none to watch: headless, a test) and what is
## written of it into PENDING; what the start found (sentinel_start()).
var pending_path: String = PENDING
var verdicts_path: String = VERDICTS
var sentinel_key: String = ""
var device_facts: Dictionary = {}
var sentinel: Dictionary = {}

var stage: Stage = Stage.OFF
## The kinds of this run, as read (shipped and recorded) and with those made of them (twins()).
var kinds: Array[Dictionary] = []
var shipped_count: int = 0
var recorded_count: int = 0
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
## The tail (header step 6): the twins waiting for it, whether it runs, and what it did (kinds, ms, pipelines).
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
var _marker_done_ms: int = -1
var _tail_started_ms: int = 0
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
var _pause_until_ms: int = 0
## Since when the step in hand runs and what the renderer had been asked for by then (_settle_ms()); whether the
## marker is followed by that wait, and until when (-1: not waiting).
var _since_ms: int = 0
var _asked_since: int = 0
var _settle: bool = false
var _settle_until_ms: int = -1
## The worker threads' clocks: whether they stand still, the one rule for "compiled" (LandBake waits on it too).
var _clock: WorkerClock = null
## The marker (see the header): the task's id, -1 for none; the frames still to wait before it is posted; the stage
## that follows it.
var _marker: int = -1
var _marker_low: int = -1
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
## Since the view was shown: the frames (-1: not shown yet, or all done) and when; the viewport whose scale is
## lowered and its own scale; the pipeline counters at the last frame; whether this run wrote PENDING.
var _released_frames: int = -1
var _released_ms: int = 0
var _scaled: Viewport = null
var _scale_own: float = 1.0
var _counted: Dictionary[String, int] = {}
var _pending_written: bool = false
var _sentinel_looked: bool = false
## The project's own chunk while `--pipeline-cache-chunk` holds another.
var _chunk_raised: bool = false
var _chunk_own: Variant = null
var _view_built: bool = false
var _view_opened: bool = false
var _hold_started_ms: int = 0
var _wait_frames: int = 0
## The record: every kind known (shipped, recorded, made of them, met), by kind_id(); the plain materials' ids
## known on any format; those met this run beyond them; the nodes that entered the tree, not looked at yet (instance
## id, frame); a material's id by its instance id, with a weak reference to it.
var known: Dictionary[String, bool] = {}
var recorded: Array[Dictionary] = []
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

## Whether this run warms the shaders up here: `--warm-up=on` or `=off` after `--` decides; otherwise the stored
## setting of Game > Graphics… where it is on or off (decided()); otherwise default_on()
## for this renderer and this adapter (see the header). Never headless, where nothing is drawn, nor on Compatibility.
static func wanted() -> bool:
	if DisplayServer.get_name() == "headless" or RenderPath.srgb_output():
		return false
	return decided(forced_by(OS.get_cmdline_user_args()), GraphicsSettings.live_warm_up(),
		default_on(RenderPath.method(), RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_name()))

## Whether the warm-up runs, from the command line's word `forced` ("on", "off", "" for none), the stored setting
## `setting` (Game > Graphics…: "auto", "on", "off"; GraphicsSettings) and the renderer's and adapter's default
## (default_on()): the command line wins, then a setting other than auto, then the default. The sentinel's own
## "off" after deaths (sentinel_start()) still holds against the setting; only the command line overrides it.
static func decided(forced: String, setting: String, default: bool) -> bool:
	if forced in ["on", "off"]:
		return forced == "on"
	if setting in ["on", "off"]:
		return setting == "on"
	return default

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

## The modes the command line asks for: {hold: Hold, pass: Pass, scale: the 3D scale or 0, free_early, chunk_mb: the
## megabytes or -1, said: a line for each value that is none of its flag's, which then has its default}. The hold and
## the chunk where no flag names them are `hold_by_default` and `chunk_by_default` (the adapter's: default_hold(),
## default_chunk()). The plain pass has no hold: nothing was compiled behind the view's back.
static func modes_by(arguments: PackedStringArray, hold_by_default: Hold = Hold.BLIND, chunk_by_default: float = -1.0) -> Dictionary:
	var said: PackedStringArray = []
	var modes: Dictionary = {"hold": hold_by_default, "pass": Pass.BACKGROUND, "scale": 0.0, "free_early": false, "chunk_mb": chunk_by_default,
		"twins_after": true}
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
	given = flag_value(arguments, "warm-scale")
	if given.is_valid_float() and given.to_float() >= 0.1 and given.to_float() <= 1.0:
		modes["scale"] = given.to_float()
	elif not given.is_empty():
		said.append("--warm-scale=%s is no scale from 0.1 to 1: none is set" % given)
	given = flag_value(arguments, "warm-free-view")
	if given in ["early", "late"]:
		modes["free_early"] = given == "early"
	elif not given.is_empty():
		said.append("--warm-free-view=%s is neither early nor late: late, the default, is used" % given)
	given = flag_value(arguments, "warm-twins")
	if given in ["after", "held"]:
		modes["twins_after"] = given == "after"
	elif not given.is_empty():
		said.append("--warm-twins=%s is neither after nor held: after, the default, is used" % given)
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

## The modes in force as words, for the log and the sentinel's files.
func flags() -> String:
	var words: PackedStringArray = ["warm-up=%s" % (forced if not forced.is_empty() else "default"),
		"hold=%s" % HOLD_NAMES.find_key(hold), "pass=%s" % PASS_NAMES.find_key(pass_mode)]
	if scale_3d > 0.0:
		words.append("scale=%s" % number(scale_3d))
	if free_early:
		words.append("free-view=early")
	if chunk_mb > 0.0:
		words.append("chunk=%s" % number(chunk_mb))
	if not twins_after:
		words.append("twins=held")
	return " ".join(words)

## A number as the flags give it: at most three decimals, none where it is whole.
static func number(value: float) -> String:
	return String.num(value, 3).trim_suffix(".0")

## Whether every mode is this adapter's default: the log then says nothing of them.
func modes_default() -> bool:
	return hold == hold_default and pass_mode == Pass.BACKGROUND and scale_3d <= 0.0 and not free_early and twins_after \
		and ((chunk_mb <= 0.0 and chunk_default <= 0.0) or is_equal_approx(chunk_mb, chunk_default))

## What the start-up log's graphics step says of this start beyond its own (StartupMonitor.graphics_extra): the modes
## where one is not the default's, and what the sentinel found.
func graphics_extra() -> Dictionary:
	var extra: Dictionary = {}
	if not modes_default():
		extra["warm_flags"] = flags()
	if not str(sentinel.get("note", "")).is_empty():
		extra["warm_sentinel"] = str(sentinel["note"])
	return extra

# --- The sentinel -------------------------------------------------------------------------------------------------

## What tells one device from another for the sentinel: the renderer, the adapter by the vendor's and its own name,
## and the driver (the API's version and the driver's own id of its pipeline cache, which changes with every build
## of it).
static func device_key(method: String, vendor: String, adapter: String, driver: String) -> String:
	return "%s|%s|%s|%s" % [method, vendor, adapter, driver]

## VERDICTS as read: {ok: [device keys the pass went through on], failed: {device key: {flags, started, found}}}.
static func read_verdicts(path: String) -> Dictionary:
	var verdicts: Dictionary = {"ok": [], "failed": {}}
	if not FileAccess.file_exists(path):
		return verdicts
	var parsed: Variant = JsonFile.read(path)
	if parsed is Dictionary:
		if (parsed as Dictionary).get("ok") is Array:
			verdicts["ok"] = (parsed as Dictionary)["ok"]
		if (parsed as Dictionary).get("failed") is Dictionary:
			verdicts["failed"] = (parsed as Dictionary)["failed"]
	return verdicts

static func write_verdicts(path: String, verdicts: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"version": 1, "ok": verdicts["ok"], "failed": verdicts["failed"]}, "\t") + "\n")

## Writes PENDING: the device, the modes in force and when. On the disk before this returns.
static func write_pending(path: String, key: String, facts: Dictionary, flags_in_force: String, now: String) -> void:
	var entry: Dictionary = facts.duplicate()
	entry["key"] = key
	entry["flags"] = flags_in_force
	entry["time"] = now
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(entry, "\t") + "\n")
		file.close()

static func remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

## How many starts in a row died on the device `key`, by VERDICTS' `failed` (an entry without a count is one).
static func deaths_of(failed: Dictionary, key: String) -> int:
	if not failed.get(key) is Dictionary:
		return 0
	return maxi(1, int((failed[key] as Dictionary).get("deaths", 1)))

## What a start makes of what the last ones left, on the device `key`, with the command line's `forced_word` ("on",
## "off", ""): {allowed: whether the pass may run where it is wanted, died: PENDING was found, deaths: how many starts
## in a row died on this device, recorded: that is DEATHS_MOST or more, pending_wanted: PENDING is to be written as
## the pass begins, note: a line for the log}.
##   - PENDING found: the last start died in or right after the pass (or was killed there, or something else crashed
##     meanwhile: the file cannot tell). Its device's count in VERDICTS goes up by one, with its modes; PENDING is
##     removed.
##   - Fewer than DEATHS_MOST on this device: the pass runs again. A cold pass gone through clears the count
##     (sentinel_passed()); one from the caches leaves it, since only cold starts ever hung.
##   - DEATHS_MOST or more: without the pass, until the renderer, the adapter or the driver changes, or RETRY_HOURS
##     have gone by since the last death was found (`now` and the entry's `found`, both dates; then one try).
##   - `--warm-up=on` runs the pass all the same, and writes PENDING again.
##   - PENDING is written as the pass begins where VERDICTS does not have the device as gone through (a first start,
##     a new driver, a start after a death); otherwise only once a pass is found cold (_end_set()).
static func sentinel_start(pending: String, verdicts_file: String, key: String, forced_word: String, now: String) -> Dictionary:
	var verdicts: Dictionary = read_verdicts(verdicts_file)
	var failed: Dictionary = verdicts["failed"]
	var passed: Array = verdicts["ok"]
	var found: Dictionary = {"allowed": true, "died": false, "deaths": 0, "recorded": false, "pending_wanted": false, "note": ""}
	var dead: String = ""
	if FileAccess.file_exists(pending):
		var parsed: Variant = JsonFile.read(pending)
		var left: Dictionary = parsed if parsed is Dictionary else {}
		dead = str(left.get("key", key))
		failed[dead] = {"flags": str(left.get("flags", "")), "started": str(left.get("time", "")), "found": now,
			"deaths": deaths_of(failed, dead) + 1}
		passed.erase(dead)
		write_verdicts(verdicts_file, verdicts)
		remove_file(pending)
		found["died"] = true
		found["note"] = "the last start (%s, %s) died in or right after the pass" % [str(left.get("time", "?")), str(left.get("flags", "?"))]
	var deaths: int = deaths_of(failed, key)
	found["deaths"] = deaths
	found["recorded"] = deaths >= DEATHS_MOST
	if bool(found["recorded"]):
		if bool(found["died"]) and dead == key:
			found["note"] += ", the %s in a row on this adapter and driver" % ordinal(deaths)
		else:
			found["note"] += ("; " if bool(found["died"]) else "") + "%d starts in a row (the last %s, %s) died in or right after the pass on this adapter and driver" % [
				deaths, str((failed[key] as Dictionary).get("started", "?")), str((failed[key] as Dictionary).get("flags", "?"))]
		var last: int = int(Time.get_unix_time_from_datetime_string(str((failed[key] as Dictionary).get("found", ""))))
		var at: int = int(Time.get_unix_time_from_datetime_string(now))
		if forced_word == "on":
			found["note"] += "; --warm-up=on runs it all the same"
		elif last > 0 and at - last >= RETRY_HOURS * 3600:
			found["note"] += "; tried again, %d h since the last (off again if this start dies too)" % ((at - last) / 3600)
		else:
			found["allowed"] = false
			found["note"] += "; off until the adapter or its driver changes or %d h go by (--warm-up=on tries it now)" % RETRY_HOURS
	elif bool(found["died"]):
		if dead == key:
			found["note"] += "; tried again (the %s in a row on this adapter and driver: off after %d)" % [ordinal(deaths), DEATHS_MOST]
		else:
			found["note"] += ", on another adapter or driver; it runs on this one"
	found["pending_wanted"] = bool(found["allowed"]) and not key in passed
	return found

static func ordinal(count: int) -> String:
	return "first" if count == 1 else "second" if count == 2 else "third" if count == 3 else "%dth" % count

## The pass went through on the device `key` and its view has been shown for a while: PENDING goes, and VERDICTS has
## the device as gone through. `was_cold`: whether its pipelines were compiled. Where starts had died on the device, a
## cold pass gone through ends their row (the count is cleared, forced or not: it is the very thing that died); one
## from the caches leaves the count and the device not yet "gone through", since no start with warm caches ever hung.
static func sentinel_passed(pending: String, verdicts_file: String, key: String, was_cold: bool = true) -> void:
	remove_file(pending)
	var verdicts: Dictionary = read_verdicts(verdicts_file)
	var passed: Array = verdicts["ok"]
	var failed: Dictionary = verdicts["failed"]
	if failed.has(key):
		if not was_cold:
			return
		failed.erase(key)
	elif key in passed:
		return
	if not key in passed:
		passed.append(key)
	verdicts["ok"] = passed.slice(maxi(0, passed.size() - OK_MOST))
	write_verdicts(verdicts_file, verdicts)

## This device, for the sentinel.
func _read_device() -> void:
	var device: RenderingDevice = RenderingServer.get_rendering_device()
	var driver: String = RenderingServer.get_video_adapter_api_version()
	if device != null:
		driver += " " + device.get_device_pipeline_cache_uuid()
	device_facts = {"method": RenderPath.method(), "vendor": RenderingServer.get_video_adapter_vendor(),
		"adapter": RenderingServer.get_video_adapter_name(), "driver": driver}
	sentinel_key = device_key(device_facts["method"], device_facts["vendor"], device_facts["adapter"], driver)

## Looks at what the last starts left, once a run, and says what it found.
func _look_at_sentinel() -> void:
	if _sentinel_looked or sentinel_key.is_empty():
		return
	_sentinel_looked = true
	sentinel = sentinel_start(pending_path, verdicts_path, sentinel_key, forced, Time.get_datetime_string_from_system())
	if not str(sentinel["note"]).is_empty():
		print("Shader warm-up: %s." % sentinel["note"])

func _write_pending() -> void:
	if _pending_written or sentinel_key.is_empty():
		return
	_pending_written = true
	write_pending(pending_path, sentinel_key, device_facts, flags(), Time.get_datetime_string_from_system())

## PENDING of this run's own goes: the run ends by itself, which is not dying.
func _remove_pending() -> void:
	if _pending_written:
		_pending_written = false
		remove_file(pending_path)

# --- The pipeline cache's chunk -----------------------------------------------------------------------------------

## `--pipeline-cache-chunk`: the chunk for the start, from the load's beginning (StartupWatch.begin_warmup()).
func raise_chunk() -> void:
	if chunk_mb <= 0.0 or _chunk_raised:
		return
	_chunk_raised = true
	_chunk_own = ProjectSettings.get_setting(CHUNK_SETTING)
	ProjectSettings.set_setting(CHUNK_SETTING, chunk_mb)
	print("Pipeline cache: written every %s MB it grows while this start lasts (the project's: %s MB)." % [
		number(chunk_mb), str(_chunk_own)])

## The project's own chunk back, once the start has settled (StartupWatch.watch_startup()): the engine writes the cache
## at the next pipeline made that finds it grown by that much, or as the program ends.
func restore_chunk() -> void:
	if not _chunk_raised:
		return
	_chunk_raised = false
	ProjectSettings.set_setting(CHUNK_SETTING, _chunk_own)
	print("Pipeline cache: the project's chunk again (%s MB)." % str(_chunk_own))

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

## The pipeline cache's chunk for the start where `--pipeline-cache-chunk` does not say: INTEL_CHUNK_MB on an Intel
## adapter, with the warm-up or without it; -1, the project's own, elsewhere (no other card was measured with it, and
## on the NVIDIA card the cache is a few MB).
static func default_chunk(method: String, vendor: String, adapter: String) -> float:
	return INTEL_CHUNK_MB if method in ["mobile", "forward_plus"] and is_intel(vendor, adapter) else -1.0

## Takes this machine's adapter for the defaults of the hold and the chunk, once, before the chunk is raised and the
## pass begun (StartupWatch.begin_warmup()). Not headless nor on Compatibility, where there is no device to ask.
func adopt_device() -> void:
	if _adopted or DisplayServer.get_name() == "headless" or RenderPath.srgb_output():
		return
	if sentinel_key.is_empty():
		_read_device()
	adopt(str(device_facts.get("method", "")), str(device_facts.get("vendor", "")), str(device_facts.get("adapter", "")), OS.get_cmdline_user_args())

## The same for an adapter given by hand: its defaults, and over them what `arguments` say (modes_by()).
func adopt(method: String, vendor: String, adapter: String, arguments: PackedStringArray) -> void:
	_adopted = true
	hold_default = default_hold(method, vendor, adapter)
	chunk_default = default_chunk(method, vendor, adapter)
	var modes: Dictionary = modes_by(arguments, hold_default, chunk_default)
	hold = modes["hold"]
	pass_mode = modes["pass"]
	chunk_mb = modes["chunk_mb"]
	twins_after = modes["twins_after"]
	if hold_default != Hold.BLIND or chunk_default > 0.0:
		print("Shader warm-up: on this adapter (%s, %s) the default is hold=%s%s; in force: %s." % [vendor, adapter,
			HOLD_NAMES.find_key(hold_default), " chunk=%s" % number(chunk_default) if chunk_default > 0.0 else "", flags()])

static func is_intel(vendor: String, adapter: String) -> bool:
	return vendor.to_lower().contains("intel") or adapter.to_lower().contains("intel")

## How many pipelines the renderer has been asked for since the program started by a mesh loaded, a surface built
## and a draw that found none: the ones a frame may wait for. 0 headless and on Compatibility.
static func pipelines_asked() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)

## Those, the 2D canvas's and the specialised ones made in the background: MapLighting.pipelines_compiled()'s sum.
static func pipelines_all() -> int:
	return pipelines_asked() + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS) \
		+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)

func _init() -> void:
	name = "ShaderWarmup"
	record_all = "--warm-record" in OS.get_cmdline_user_args()
	if record_all:
		# The record of such a run is the whole list, to be shipped: nothing is taken as known.
		shipped_path = ""
	trace = "--warm-trace" in OS.get_cmdline_user_args()
	forced = forced_by(OS.get_cmdline_user_args())
	var modes: Dictionary = modes_by(OS.get_cmdline_user_args())
	hold = modes["hold"]
	pass_mode = modes["pass"]
	scale_3d = modes["scale"]
	free_early = modes["free_early"]
	chunk_mb = modes["chunk_mb"]
	twins_after = modes["twins_after"]
	for line: String in modes["said"]:
		print("Shader warm-up: %s." % line)

func _ready() -> void:
	_last_usec = Time.get_ticks_usec()
	_asked_seen = pipelines_asked()
	get_tree().node_added.connect(_node_added)
	if known.is_empty():
		read_kinds()

func _exit_tree() -> void:
	save_record()
	if _hidden != null and is_instance_valid(_hidden):
		_hidden.disable_3d = false
	_let_go()
	_unscale()
	restore_chunk()
	_remove_pending()
	_finish_marker()

# --- The kinds ----------------------------------------------------------------------------------------------------

## What tells one kind from another.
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

## Reads the shipped kinds and this machine's record, and makes the set of this run of them (`kinds`).
func read_kinds() -> void:
	kinds.clear()
	known.clear()
	_known_std.clear()
	var shipped: Array[Dictionary] = read_file(shipped_path)
	var mine: Array[Dictionary] = read_file(record_path)
	shipped_count = 0
	recorded_count = 0
	for kind: Dictionary in shipped:
		if _take(kind):
			shipped_count += 1
	for kind: Dictionary in mine:
		if _take(kind):
			recorded_count += 1
			recorded.append(kind)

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

## The plain material of an id (its class and its SHADER_PROPERTIES set as the id says), null where the id does not
## give that combination back. Its colours and textures are the class's own: they choose no shader.
static func plain_from(id: String) -> BaseMaterial3D:
	var parts: PackedStringArray = id.trim_prefix(STD).split("|")
	if parts.size() != MaterialLibrary.SHADER_PROPERTIES.size() + 1 or not ClassDB.is_parent_class(parts[0], "BaseMaterial3D") \
			or not ClassDB.can_instantiate(parts[0]):
		return null
	# By its class's name, which is the id's first word: a StandardMaterial3D or an ORMMaterial3D.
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
	if array == null and not mesh is PrimitiveMesh:
		return found
	for surface: int in range(mesh.get_surface_count()):
		var format: int = PRIMITIVE_FORMAT
		var primitive: int = Mesh.PRIMITIVE_TRIANGLES
		if array != null:
			format = array.surface_get_format(surface) & FORMAT_BITS
			primitive = array.surface_get_primitive_type(surface)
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

# --- The record ---------------------------------------------------------------------------------------------------

func _node_added(node: Node) -> void:
	if _building or not node is GeometryInstance3D:
		return
	_pending.append(node.get_instance_id())
	_pending_frame.append(_frame)

## Looks at the pieces that entered the tree three frames ago or more, where the renderer was asked for a pipeline
## since they did (or every one, `record_all`): their kinds not known yet are recorded. At most a millisecond or so
## of it a frame; the rest waits.
func _examine() -> void:
	var asked: int = pipelines_asked()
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
		save_record()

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

## A kind met: recorded if it is not known. Whether it was new.
func note(kind: Dictionary) -> bool:
	var id: String = kind_id(kind)
	if known.has(id):
		return false
	known[id] = true
	if str(kind["m"]).begins_with(CODE) and not record_all:
		# A shader made in code is known by a hash of its text, which the next start cannot make again (FEAT.154 S-b):
		# 112 of the 199 kinds of one machine's record, every one "could not be made" (FIX.821 P3).
		return false
	if str(kind["m"]).begins_with(STD):
		_known_std[str(kind["m"])] = true
	recorded.append(kind)
	var most: int = RECORD_ALL_MOST if record_all else RECORD_MOST
	if recorded.size() > most:
		recorded = recorded.slice(recorded.size() - most)
	if _dirty_since_ms < 0:
		_dirty_since_ms = Time.get_ticks_msec()
	return true

## A kind of the record that cannot be made (a shader gone, a hash of code no longer there) leaves the record, so that
## it does not take the place of a live one (RECORD_MOST).
func forget(kind: Dictionary) -> void:
	var id: String = kind_id(kind)
	var before: int = recorded.size()
	recorded = recorded.filter(func(mine: Dictionary) -> bool: return kind_id(mine) != id)
	if recorded.size() != before and _dirty_since_ms < 0:
		_dirty_since_ms = Time.get_ticks_msec()

## Writes the record, if it has changed.
func save_record() -> void:
	if _dirty_since_ms < 0 or record_path.is_empty():
		return
	_dirty_since_ms = -1
	var file := FileAccess.open(record_path, FileAccess.WRITE)
	if file == null:
		return
	var lines: PackedStringArray = []
	for kind: Dictionary in recorded:
		lines.append("\t\t" + JSON.stringify({"m": kind["m"], "f": int(kind["f"]), "p": int(kind["p"]), "i": bool(kind["i"])}))
	file.store_string("{\n\t\"version\": 1,\n\t\"kinds\": [\n%s\n\t]\n}\n" % ",\n".join(lines))

# --- The pass -----------------------------------------------------------------------------------------------------

## Starts the pass (see the header): once per run. `force` runs it where it is not wanted (the tests, headless).
func begin(force: bool = false) -> void:
	if begun or not is_inside_tree():
		return
	if not force:
		# Nothing to warm and no device to watch headless or on Compatibility (wanted()).
		if DisplayServer.get_name() == "headless" or RenderPath.srgb_output():
			return
		if sentinel_key.is_empty():
			_read_device()
	# What the last starts left is looked at whether or not the pass is wanted: a start forced on that died is recorded.
	_look_at_sentinel()
	if not force and not (wanted() and bool(sentinel.get("allowed", true))):
		return
	begun = true
	if not modes_default():
		print("Shader warm-up: %s." % flags())
	if bool(sentinel.get("pending_wanted", false)):
		_write_pending()
	if known.is_empty():
		read_kinds()
	var made: Array[Dictionary] = []
	for kind: Dictionary in twins():
		if _take(kind):
			made.append(kind)
	var drawable: Array[Dictionary] = kinds.filter(func(kind: Dictionary) -> bool:
		return int(kind["f"]) != ANY_FORMAT or str(kind["m"]).begins_with(NODE))
	var parts: Array = held_and_later(drawable, recorded, made, twins_after and pass_mode == Pass.BACKGROUND)
	_queue = parts[0]
	_later = parts[1]
	total = _queue.size() + _later.size()
	_kick = materials_of(_queue)
	if pass_mode == Pass.PLAIN:
		# Each material is made with its piece, in the piece's frame.
		_kick.clear()
	_clock = WorkerClock.new()
	_cache_files0 = cache_files.call()
	_started_ms = Time.get_ticks_msec()
	_pipelines0 = pipelines_all()
	_wait_frames = 0
	stage = Stage.PUMP
	var stamps: Dictionary = read_stamps(stamp_path)
	_stamped = not sentinel_key.is_empty() and stamps.has(sentinel_key)
	if _stamped and pass_mode == Pass.BACKGROUND and stamps[sentinel_key] is Dictionary \
			and warm_by(stamps[sentinel_key], stamp_now()):
		_begin_warm()

## A start proven warm (warm_by()): every kind goes to the tail, which runs after the view with its own view and
## stage; the set is empty and done, so neither the load nor the first view is held.
func _begin_warm() -> void:
	warm_start = true
	var all_later: Array[Dictionary] = []
	all_later.append_array(_queue)
	all_later.append_array(_later)
	_later = all_later
	_queue = []
	_kick = []
	cold = false
	set_done = true
	set_ms = 0
	pipelines = 0
	print("Shader warm-up: this start is proven warm (its stamp matches); the world is not held, %d kinds after the view." % _later.size())
	if _view_opened:
		_released(get_viewport())
		stage = Stage.CLOSE
	else:
		stage = Stage.AWAIT_VIEW

## Which kinds hold a first start and which compile after the view (ADR 0243; facts row `start.held_kinds`): of
## `drawable` (every kind of the set that can be drawn, the twins among them), the held part is all but the twins
## (`twins_made`) and this machine's record (`record`); the later part is the twins, then the recorded kinds, the newest first. With `after` false (the
## plain pass, `--warm-twins=held`) everything is held. Returns [held, later].
static func held_and_later(drawable: Array[Dictionary], record: Array[Dictionary], twins_made: Array[Dictionary], after: bool) -> Array:
	var held: Array[Dictionary] = []
	var later: Array[Dictionary] = []
	if not after:
		# The twins are in `drawable` too (_take() put them in the set).
		held.assign(drawable)
		return [held, later]
	var mine: Dictionary[String, bool] = {}
	for kind: Dictionary in record:
		mine[kind_id(kind)] = true
	var twin_ids: Dictionary[String, bool] = {}
	for kind: Dictionary in twins_made:
		twin_ids[kind_id(kind)] = true
	later.assign(twins_made)
	var recorded_later: Array[Dictionary] = []
	for kind: Dictionary in drawable:
		var id: String = kind_id(kind)
		if twin_ids.has(id):
			continue
		if mine.has(id):
			recorded_later.append(kind)
		else:
			held.append(kind)
	recorded_later.reverse()
	later.append_array(recorded_later)
	return [held, later]

## The materials of `queue` to be made ahead, each once, in its order.
static func materials_of(queue: Array[Dictionary]) -> Array[String]:
	var made: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	for kind: Dictionary in queue:
		var material: String = str(kind["m"])
		if not seen.has(material) and not material.begins_with(NODE):
			seen[material] = true
			made.append(material)
	return made

func _make_view() -> void:
	_building = true
	_view = SubViewport.new()
	_view.name = "WarmView"
	_view.size = Vector2i(128, 128)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var camera := Camera3D.new()
	camera.far = 60.0
	_view.add_child(camera)
	camera.look_at_from_position(STAGE_AT + Vector3(0.0, 6.0, 10.0), STAGE_AT + Vector3(0.0, 0.0, -3.0), Vector3.UP)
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

## Frees the pass's own view and stage at once, before this frame is drawn (the modes that take them down early;
## _close() lets them go as the frame ends).
func _free_view() -> void:
	_building = true
	_batch.clear()
	_showing.clear()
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
	return stage != Stage.OFF and (not set_done or stage == Stage.CLEAR)

## The view is being opened (the frame that builds the window's first rooms): on a cold start the root's 3D goes off
## until they are compiled (see the header), or with Hold.HIDDEN its camera sees nothing of them; with Hold.NONE, and
## after the plain pass, it opens as after a warm one. `viewport` is the root's.
func view_opening(viewport: Viewport) -> void:
	_view_opened = true
	if stage != Stage.AWAIT_VIEW:
		return
	if cold and viewport != null and hold != Hold.NONE and pass_mode == Pass.BACKGROUND:
		_hidden = viewport
		if hold == Hold.HIDDEN:
			_stepping = false
			_mask()
			if not RenderingServer.frame_pre_draw.is_connected(_mask):
				RenderingServer.frame_pre_draw.connect(_mask)
		else:
			_hidden.disable_3d = true
		_view_built = false
		_hold_started_ms = Time.get_ticks_msec()
		_since_ms = _hold_started_ms
		_asked_since = pipelines_asked()
		_wait_since_ms = _hold_started_ms
		_piece = "the first view"
		stage = Stage.HOLD
	else:
		_released(viewport)
		_wait_frames = 0
		stage = Stage.CLOSE

## Told once a frame while the first view is held: whether its rooms are all built.
func view_built(built: bool) -> void:
	_view_built = built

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

## The first view is shown from this frame on: `--warm-scale`, the trace's lines a frame and the sentinel's wait count
## from here. Once a run.
func _released(viewport: Viewport) -> void:
	if _released_frames >= 0:
		return
	_released_frames = 0
	_released_ms = Time.get_ticks_msec()
	for counter: String in COUNTERS:
		_counted[counter] = RenderingServer.get_rendering_info(COUNTERS[counter])
	if scale_3d > 0.0 and viewport != null:
		_scaled = viewport
		_scale_own = viewport.scaling_3d_scale
		viewport.scaling_3d_scale = scale_3d

func _unscale() -> void:
	if _scaled != null and is_instance_valid(_scaled):
		_scaled.scaling_3d_scale = _scale_own
	_scaled = null

## A frame after the view was shown (`frame_ms`: the one just ended): with `--warm-trace` a line with its length and
## what the renderer was asked for in it, each of the five kinds of pipeline apart; the scale back after SCALE_FRAMES;
## after SENTINEL_FRAMES the start is taken as gone through.
func _after_release(frame_ms: float) -> void:
	_released_frames += 1
	if trace and _released_frames <= TRACE_AFTER_FRAMES and Time.get_ticks_msec() - _released_ms <= TRACE_AFTER_MS:
		var rose: PackedStringArray = []
		for counter: String in COUNTERS:
			var count: int = RenderingServer.get_rendering_info(COUNTERS[counter])
			rose.append("%s=+%d" % [counter, count - int(_counted.get(counter, count))])
			_counted[counter] = count
		print("WARM released=%d t=%d frame_ms=%.0f %s" % [_released_frames, Time.get_ticks_msec() - _started_ms, frame_ms, " ".join(rose)])
	if _released_frames > SCALE_FRAMES:
		_unscale()
	if _released_frames >= maxi(SENTINEL_FRAMES, TRACE_AFTER_FRAMES):
		_released_frames = -1
		_unscale()
		if _pending_written:
			_pending_written = false
			sentinel_passed(pending_path, verdicts_path, sentinel_key, cold)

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

## How the pass stands, in the shape of MapLighting.warm_progress() for StartupMonitor.follow_graphics(): `left` the
## kinds not shown yet; `piece` what is waited for and since when; `cold` whether its pipelines were compiled (true)
## or came from the caches; `holding` whether the first view is held (the world not drawn yet).
func progress() -> Dictionary:
	var waiting: bool = stage in [Stage.MARK, Stage.HOLD, Stage.OPEN, Stage.STEP]
	return {"active": stage != Stage.OFF, "left": _queue.size() + _batch.size() + _showing.size() + _later.size(), "warmed": begun, "wanted": true,
		"piece": _piece, "piece_ms": Time.get_ticks_msec() - _wait_since_ms if waiting else 0, "capped": capped,
		"counted": false, "pipelines": pipelines_all(), "cold": cold or _cold_so_far(), "holding": holding_view()}

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"render.shader_warmup")
	process_frame_work(_delta)
	FrameBudget.end(&"render.shader_warmup")

func process_frame_work(_delta: float) -> void:
	var began: int = Time.get_ticks_usec()
	var frame_ms: float = (began - _last_usec) / 1000.0
	_last_usec = began
	_frame += 1
	_examine()
	if _released_frames >= 0:
		_after_release(frame_ms)
	if stage != Stage.OFF:
		frames += 1
		# The frame that has just ended was the last step's.
		if frame_ms > worst_frame_ms and frames > 1:
			worst_frame_ms = frame_ms
			worst_frame_in = _step_name
		if not set_done and frames > 1:
			set_frames += 1
			if frame_ms >= OUT_OF_SIGHT_MS.x and frame_ms <= OUT_OF_SIGHT_MS.y:
				out_of_sight_frames += 1
		if trace and (frame_ms > 50.0 or _step_name != _traced):
			# `--warm-trace`: a line for every frame over 50 ms and every change of step, the frame's length being the
			# last step's.
			print("WARM t=%d frame_ms=%.0f after=[%s] shown=%d/%d left=%d asked=%d all=%d piece=%s" % [Time.get_ticks_msec() - _started_ms,
				frame_ms, _step_name, shown, total, _queue.size(), pipelines_asked(), pipelines_all(), _piece])
			_traced = _step_name
		_step_name = STAGE_NAMES[stage] if stage != Stage.MARK else "waiting for the compiler, before %s" % STAGE_NAMES[_after_mark]
		_building = true
		_advance(frame_ms)
		_building = false
		_mask()
		worst_script_usec = maxi(worst_script_usec, Time.get_ticks_usec() - began)

func _advance(frame_ms: float) -> void:
	var now: int = Time.get_ticks_msec()
	if not set_done and now - _started_ms > SET_CAP_MS:
		capped = true
		_kick.clear()
		_queue.clear()
		_end_set()
		return
	if tail and stage != Stage.CLOSE and now - _tail_started_ms > SET_CAP_MS:
		# What is left of the twins compiles when first seen.
		_kick.clear()
		_queue.clear()
		tail_capped = true
		_end_tail()
		return
	match stage:
		Stage.PUMP:
			# The view, two frames after the pass began (the program's first frame is long by itself), then two empty
			# frames of it: the sky and the tone mapping are made, and what the scene's lights ask of every pipeline is
			# known before the first surface.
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
				_make_material(_kick.pop_front())
			if _kick.is_empty():
				# The provider's own (the shaders made in code) are made here, a frame before the first is bound.
				_provided()
				_mark(Stage.ATTACH, 1, true)
		Stage.MARK:
			if _after_mark == Stage.REVEAL:
				_bind_ms = maxf(_bind_ms, frame_ms)
				if _marker_wait > 0:
					_paced("bound", int(frame_ms))
			if _marker_wait > 0:
				_marker_wait -= 1
			elif _overlaps():
				# Proven warm: the pipelines come from the caches as the batch is bound, so the next batch goes on without
				# the marker and the threads' check; the last batch keeps both, which covers every batch before it.
				stage = _after_mark
			elif _marker < 0 and _settle_until_ms < 0:
				_paced("marks", 1)
				_marker = Workers.start(_noop, null, true, "ShaderWarmup marker")
				_marker_low = Workers.start(_noop, null, false, "ShaderWarmup marker (low priority)")
			elif _marker >= 0 and WorkerThreadPool.is_task_completed(_marker) and WorkerThreadPool.is_task_completed(_marker_low):
				_finish_marker()
				_marker_done_ms = now
				_paced("marker", now - _wait_since_ms)
				_settle_until_ms = now + (_settle_ms(now) if _settle and not _clock.readable() else 0)
				_clock.restart()
			elif _marker < 0 and now >= _settle_until_ms and (_compiles_through() or now - _wait_since_ms > VIEW_CAP_MS):
				_settle_until_ms = -1
				if _marker_done_ms >= 0:
					_paced("quiet", now - _marker_done_ms)
					_marker_done_ms = -1
				stage = _after_mark
		Stage.ATTACH:
			_since_ms = now
			_asked_since = pipelines_asked()
			if _bind_ms > SLOW_MS:
				_batch_size = maxi(_batch_size / 2, BATCH_LEAST)
			elif _bind_ms < QUICK_MS:
				_batch_size = mini(_batch_size * 2, BATCH_MOST)
			_bind_ms = 0.0
			_paced("batches", 1)
			if _batch_size == BATCH_LEAST:
				_paced("least", 1)
			for index: int in range(mini(_batch_size, _queue.size())):
				var piece: Node3D = _make_piece(_queue.pop_front())
				if piece != null:
					_batch.append(piece)
			# The frame after binds the materials and has the renderer asked for the pipelines; the marker goes behind them.
			# The batch is shown after the next one's marker; the last of all after a wait of its own.
			_mark(Stage.REVEAL, 2, _queue.is_empty())
		Stage.REVEAL:
			# The batch before the one just bound: its pipelines were asked for a whole batch earlier. A frame that was
			# long after pieces were shown waited for theirs all the same: the next ones wait a while, and come singly.
			if _showed and frame_ms > SLOW_MS:
				_show = 1
				_pause_until_ms = now + clampi(int(frame_ms * 2.0), 200, 4000)
				_paced("paused", _pause_until_ms - now)
			elif _showed and frame_ms < QUICK_MS:
				_show = mini(_show * 2, STEP_MOST)
			_showed = false
			if now < _pause_until_ms:
				return
			for index: int in range(mini(_show, _showing.size())):
				(_showing.pop_front() as Node3D).visible = true
				shown += 1
				_showed = true
			if _showed:
				_step_name = "showing %d of a batch" % mini(_show, STEP_MOST)
			if _showing.is_empty():
				if not _batch.is_empty() and _queue.is_empty():
					# The last batch, which has had its own wait: shown next.
					_showing = _batch
					_batch = []
				elif not _queue.is_empty():
					_showing = _batch
					_batch = []
					stage = Stage.ATTACH
				else:
					_end_set()
		Stage.PLAIN:
			# A kind a frame, made and shown in it in the main view: what it needs compiled is compiled in that frame's
			# drawing, as on a start without the pass. Then a frame of rest, whose length paces nothing; then the next.
			_provided()
			if _plain_piece != null:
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
					_plain_piece.visible = true
					shown += 1
					_step_name = "making and showing one kind in the main view"
		Stage.CLEAR:
			# Hold.HIDDEN: the last pieces shown get their frames of the pass's view, as before the view goes late; then it
			# and the stage are freed, and only then is the load let on to build the first view.
			_wait_frames += 1
			if _wait_frames == 4:
				_free_view()
			elif _wait_frames >= 6:
				stage = Stage.AWAIT_VIEW
		Stage.AWAIT_VIEW:
			pass
		Stage.HOLD:
			if _view_built or now - _hold_started_ms > VIEW_CAP_MS:
				capped = capped or not _view_built
				_mark(Stage.OPEN, 2, true)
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
			_released(viewport)
			_wait_frames = 0
			stage = Stage.CLOSE
		Stage.STEP:
			# Hold.HIDDEN: the world let in, the camera's far plane out by doubling up to its own. Paced as the batches
			# are shown: the next step in the frame after a step, a wait after a frame that was long. The line before
			# each step is in the log before the step is drawn.
			if _showed and frame_ms > SLOW_MS:
				_pause_until_ms = now + clampi(int(frame_ms * 2.0), 200, 4000)
			_showed = false
			if now < _pause_until_ms:
				return
			if _step_number > 0 and _step_far >= _far_own:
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
				_released(_hidden)
				_stepping = true
			_showed = true
			_step_name = "step %d of the first view" % _step_number
		Stage.CLOSE:
			# A few frames more of the view, for the pieces shown last; then it goes, and what was made stays held.
			_wait_frames += 1
			if _wait_frames >= 4:
				_close()

## The next step's size by the last frame's length.
func _pace(frame_ms: float) -> void:
	if frame_ms < QUICK_MS:
		_step = mini(_step * 2, STEP_MOST)
	elif frame_ms > SLOW_MS:
		_step = maxi(_step / 2, 1)

## Waits for the marker, `wait` frames from now, then goes on to `next`; with `settle`, after the wait _settle_ms()
## gives as well.
func _mark(next: Stage, wait: int, settle: bool = false) -> void:
	_after_mark = next
	_marker_wait = wait
	_settle = settle
	_settle_until_ms = -1
	_wait_since_ms = Time.get_ticks_msec()
	stage = Stage.MARK

## How long to wait once the marker has run, where nothing more is queued behind it to give the compiler time: the
## marker running means every compile asked for before it was taken up, not that it is done, and as many as there
## are worker threads may still be at it. Three times what one took, by the time since the step began (_since_ms)
## and what was asked for in it; where no pipeline was asked for (the materials made, whose shaders are compiled
## from their source), as long again as it took. Between 0 and SETTLE_MOST_MS.
func _settle_ms(now: int) -> int:
	var took: int = now - _since_ms
	var asked: int = pipelines_asked() - _asked_since
	if asked <= 0:
		return mini(took, SETTLE_MOST_MS) if _after_mark == Stage.ATTACH else 0
	var each: float = float(took) * minf(OS.get_processor_count(), asked) / asked
	return clampi(int(each * 3.0), 100, SETTLE_MOST_MS)

## Whether a batch goes on to the next without waiting for the marker (FIX.821 P2): on a start proven warm by its
## stamp, between batches only (not after the last, not before the materials are bound, and never with `--warm-trace`).
func _overlaps() -> bool:
	return warm_start and not trace and _after_mark == Stage.REVEAL and not _settle

## Whether what the last batch asked for is through: where the stamp proves the caches warm, every worker thread having
## broken off once since the marker (WorkerClock.through()); on a cold start, no thread in a long run for CLEAR_MS
## (WorkerClock.compiled()), the guard for compiles that pause in the driver.
func _compiles_through() -> bool:
	return _clock.through() if warm_start else _clock.compiled()

func _finish_marker() -> void:
	if _marker >= 0:
		WorkerThreadPool.wait_for_task_completion(_marker)
		WorkerThreadPool.wait_for_task_completion(_marker_low)
		_marker = -1
		_marker_low = -1

func _noop() -> void:
	pass

## Whether the set is cold as far as is known while it runs: a set with no stamp for this device is (cold_by()).
func _cold_so_far() -> bool:
	if set_done or stage == Stage.OFF:
		return cold
	return not _stamped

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
	if tail:
		_end_tail()
		return
	cold = cold_by(_stamped, _cache_files0, cache_files.call()) or capped
	set_done = true
	set_ms = Time.get_ticks_msec() - _started_ms
	pipelines = pipelines_all() - _pipelines0
	_piece = ""
	_wait_frames = 0
	if pass_mode == Pass.PLAIN:
		# Its pieces go with the set.
		_free_view()
	if cold:
		# The sentinel: the frames that show a view after a cold pass are the ones that hung a GPU.
		_write_pending()
	# A view opened before the set was through (a load that did not wait) is not hidden after the fact.
	if _view_opened:
		_released(get_viewport())
		stage = Stage.CLOSE
	elif hold == Hold.HIDDEN and _view != null:
		stage = Stage.CLEAR
	else:
		stage = Stage.AWAIT_VIEW

func _close() -> void:
	_building = true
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
	stage = Stage.OFF
	if not capped and not tail_capped and not stamp_stale and not sentinel_key.is_empty():
		write_stamp(stamp_path, sentinel_key, stamp_now())
	print(summary())

## The tail (header step 6): the twins, with a view and a stage made again, after the first view is open.
func _begin_tail() -> void:
	tail = true
	_queue = _later
	_later = []
	tail_kinds = _queue.size()
	_kick = materials_of(_queue)
	_batch_size = BATCH_FIRST
	_bind_ms = SLOW_MS
	_show = 1
	_step = 2
	_tail_started_ms = Time.get_ticks_msec()
	_tail_pipelines0 = pipelines_all()
	_wait_frames = 0
	stage = Stage.PUMP

func _end_tail() -> void:
	if warm_start and cold_by(true, _cache_files0, cache_files.call()):
		# The stamp said warm and a shader was compiled from its source all the same (a cleared cache, a change the
		# stamp does not see): the next start is judged without it.
		stamp_stale = true
		remove_stamp(stamp_path, sentinel_key)
		print("Shader warm-up: the stamp said warm but the shader cache grew in the tail; stamp deleted, the next start holds the world.")
	tail_ms = Time.get_ticks_msec() - _tail_started_ms
	tail_pipelines = pipelines_all() - _tail_pipelines0
	tail = false
	tail_done = true
	_piece = ""
	_wait_frames = 0
	stage = Stage.CLOSE

## Whether the pass is over, its tail included, or not running (before begin() too: begin() is called as the load
## starts). The gate of online Play reads it (ADR 0209, ADR 0242).
func done() -> bool:
	return stage == Stage.OFF

## Whether the pass keeps online Play shut (ADR 0242 item 9, the one owner): while it compiles, that is a start not proven warm
## by its stamp, until the pass is done. A warm start's pass only re-checks the caches: Play opens with the world, the pass
## going on under the start's small line (the user, 2026-12-04 23:4x: "we allow users to click on play during warm up. compiling
## is another story").
func holds_play() -> bool:
	return not done() and not warm_start

# --- The stamp (FEAT.422, FIX.821, ADR 0242) ------------------------------------------------------------------------

## What a start's stamp says, now: {engine, build, device, view, shader_cache_files, pipeline_cache}. `engine` the
## Godot build's hash; `build` the game's version and the shipped kinds' text; `device` the sentinel's key (renderer,
## adapter, driver); `view` the root viewport's settings that make pipelines of their own (Godot's "features met
## late"); `pipeline_cache` whether the engine's file is there ("off" where the setting has it off).
func stamp_now() -> Dictionary:
	var shipped: String = FileAccess.get_file_as_string(shipped_path) if FileAccess.file_exists(shipped_path) else ""
	var build: String = "%s|%d" % [str(ProjectSettings.get_setting("application/config/version", "")), shipped.hash()]
	var view: String = ""
	var root: Viewport = get_tree().root if is_inside_tree() else null
	if root != null:
		view = "msaa=%d ssaa=%d taa=%s scale=%s mode=%d deband=%s atlas=%d/%s" % [root.msaa_3d, root.screen_space_aa,
			root.use_taa, number(root.scaling_3d_scale), root.scaling_3d_mode, root.use_debanding,
			root.positional_shadow_atlas_size, root.positional_shadow_atlas_16_bits]
	return {"engine": str(Engine.get_version_info().get("hash", "")), "build": build, "device": sentinel_key,
		"view": view, "shader_cache_files": cache_files.call(), "pipeline_cache": pipeline_cache_state(pipeline_cache_folder),
		"kinds": total}

## "present", "missing", or "off" (the engine's pipeline cache switched off: nothing to lose).
static func pipeline_cache_state(folder: String) -> String:
	if not bool(ProjectSettings.get_setting(PIPELINE_CACHE_SETTING, true)):
		return "off"
	if DirAccess.dir_exists_absolute(folder):
		for file: String in DirAccess.get_files_at(folder):
			if file.begins_with("pipelines.") and file.ends_with(".cache"):
				return "present"
	return "missing"

## Whether a start is proven warm by the stamp `saved` (the one owner of "does this start hold the world for the
## warm-up", docs/contracts/facts.json `start.warm_verdict`): the same Godot, build, device and view settings, the
## shader cache with at least the files it had, and the pipeline cache still there (or off).
static func warm_by(saved: Dictionary, now: Dictionary) -> bool:
	for key: String in ["engine", "build", "device", "view"]:
		if not saved.has(key) or str(saved[key]) != str(now.get(key, "")):
			return false
		if key != "view" and str(saved[key]).is_empty():
			return false
	var files_then: int = TypedRead.int_of(saved, "shader_cache_files", -1)
	var files_now: int = TypedRead.int_of(now, "shader_cache_files", -1)
	if files_then >= 0 and files_now < files_then:
		return false
	if files_then < 0 and files_now >= 0:
		return false
	return str(now.get("pipeline_cache", "")) in ["present", "off"] and str(saved.get("pipeline_cache", "")) == str(now["pipeline_cache"])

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
	var said: String = "Shader warm-up (%s): %d of %d kinds shown (%d shipped, %d from this machine's play, %d made of them; %d could not be made), %d pipelines in %.1f s (%.0f ms each: %s), longest frame %.0f ms" % [
		RenderPath.method(), shown, total, shipped_count, recorded_count, kinds.size() - shipped_count - recorded_count,
		skipped, pipelines, set_ms / 1000.0, each, verdict_words(), worst_frame_ms]
	if not worst_frame_in.is_empty():
		said += " (%s)" % worst_frame_in
	if capped:
		said += "; stopped by its time cap, the rest compiles when first seen"
	if held_ms > 0:
		said += "; the first view held %.1f s for its own" % (held_ms / 1000.0)
	if steps > 0:
		said += ", then let in over %d steps" % steps
	if warm_start:
		said += "; proven warm by its stamp, nothing held"
	if tail_done:
		said += "; after it, %d kinds in play (twins and the record): %d pipelines in %.1f s" % [tail_kinds,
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

## Makes the material of an id, bound to nothing: its shader starts compiling, and nothing waits for it.
func _make_material(id: String) -> void:
	if _materials.has(id):
		return
	if id.begins_with(STD):
		var plain: BaseMaterial3D = plain_from(id)
		if plain != null:
			# One of each combination stays for good (the library's own keeping), and with it the shader.
			MaterialLibrary.keep(plain)
			_held.append(plain)
			_materials[id] = plain
	elif id.begins_with("res://"):
		# The shader alone: its material comes from the provider once they are all made (_provided()).
		var shader := load(id) as Shader if ResourceLoader.exists(id) else null
		if shader != null:
			shader.get_rid()
			_held.append(shader)
	_piece = _short(id)

## The ShaderMaterials of the provider, by id, asked for once.
func _provided() -> void:
	if not materials_provider.is_valid():
		return
	var given: Array = materials_provider.call()
	materials_provider = Callable()
	for entry: Variant in given:
		var material := entry as ShaderMaterial
		if material != null:
			var id: String = id_of(material)
			if not id.is_empty() and not _materials.has(id):
				_materials[id] = material
				_held.append(material)

## A kind's name for the panel: the shader's file, or "standard material".
static func _short(id: String) -> String:
	if id.begins_with(STD):
		return "standard material"
	if id.begins_with(NODE):
		return id.trim_prefix(NODE).get_slice("|", 0)
	if id.begins_with(CODE):
		return "shader made in code"
	return id.get_file().get_basename()

## Puts a kind on the stage, hidden: null where it cannot be made (counted in `skipped`).
func _make_piece(kind: Dictionary) -> Node3D:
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
		skipped += 1
		forget(kind)
		return null
	piece.visible = false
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
	mesh.add_surface_from_arrays(primitive, arrays, shapes, {}, flags)
	if mesh.get_surface_count() != 1 or (mesh.surface_get_format(0) & FORMAT_BITS) != format:
		return null
	return mesh
