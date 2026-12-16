class_name FeatureWarm
extends Node

signal through(groups: PackedStringArray)

const NORMAL_ROUGHNESS: String = "normal_roughness"
const SDFGI: String = "sdfgi"
const GROUPS: Array[String] = [NORMAL_ROUGHNESS, SDFGI]
const NAMES: Dictionary[String, String] = {NORMAL_ROUGHNESS: "ambient occlusion and reflections", SDFGI: "global illumination"}
const SCOPES: Array[String] = ["minimum", "laptop", "full"]
const AT_START_ONLY: Array[String] = [SDFGI]
const VIEW_SIZE := Vector2i(64, 64)
const MARK_AFTER_FRAMES: int = 2

static var seen: Dictionary[String, bool] = {}

var _view: SubViewport = null
var _groups: PackedStringArray = []
var _wait := CompileWait.new()
var _frames: int = 0
var _started_ms: int = 0
var _asked_since: int = 0


static func rows_of(group: String) -> PackedStringArray:
	match group:
		NORMAL_ROUGHNESS:
			return PackedStringArray(["ssao", "ssr", "ssil"])
		SDFGI:
			return PackedStringArray(["sdfgi"])
	return PackedStringArray()


static func scope_groups(scope: String) -> PackedStringArray:
	match scope:
		"laptop":
			return PackedStringArray([NORMAL_ROUGHNESS])
		"full":
			return PackedStringArray([NORMAL_ROUGHNESS, SDFGI])
	return PackedStringArray()


static func groups_of(lighting: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	for group: String in GROUPS:
		for row: String in rows_of(group):
			if bool(lighting.get(row, false)):
				found.append(group)
				break
	return found


static func without(lighting: Dictionary, groups: PackedStringArray) -> Dictionary:
	var kept: Dictionary = lighting.duplicate()
	for group: String in groups:
		for row: String in rows_of(group):
			if kept.has(row):
				kept[row] = false
	return kept


static func live(groups: PackedStringArray) -> PackedStringArray:
	var found: PackedStringArray = []
	for group: String in groups:
		if not group in AT_START_ONLY:
			found.append(group)
	return found


static func unseen(groups: PackedStringArray) -> PackedStringArray:
	var found: PackedStringArray = []
	for group: String in groups:
		if not seen.get(group, false):
			found.append(group)
	return found


static func see(groups: PackedStringArray) -> void:
	for group: String in groups:
		seen[group] = true


static func words(groups: PackedStringArray) -> String:
	var said: PackedStringArray = []
	for group: String in groups:
		said.append(NAMES.get(group, group))
	return " and ".join(said)


static func with_groups(base: Environment, groups: PackedStringArray) -> Environment:
	var made: Environment = base.duplicate() as Environment if base != null else Environment.new()
	if NORMAL_ROUGHNESS in groups:
		made.ssao_enabled = true
	if SDFGI in groups:
		made.sdfgi_enabled = true
	return made


func running() -> bool:
	return _view != null


func groups() -> PackedStringArray:
	return _groups if running() else PackedStringArray()


func elapsed_ms() -> int:
	return Time.get_ticks_msec() - _started_ms if running() else 0


func begin(groups: PackedStringArray, base: Environment) -> void:
	if running():
		return
	_groups = groups
	_frames = 0
	_started_ms = Time.get_ticks_msec()
	_asked_since = CompileWait.pipelines_asked()
	_view = SubViewport.new()
	_view.name = "FeatureWarmView"
	_view.size = VIEW_SIZE
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var eye := Camera3D.new()
	eye.cull_mask = 0
	eye.environment = with_groups(base, groups)
	_view.add_child(eye)
	eye.current = true
	set_process(true)


func _ready() -> void:
	set_process(running())


func _exit_tree() -> void:
	_wait.finish()


func _process(_delta: float) -> void:
	if not running():
		set_process(false)
		return
	_frames += 1
	if _frames == MARK_AFTER_FRAMES:
		_wait.begin(_started_ms, _asked_since, Time.get_ticks_msec(), true, false, false)
		return
	if _frames < MARK_AFTER_FRAMES or not _wait.through():
		return
	see(_groups)
	_view.queue_free()
	_view = null
	set_process(false)
	print("FeatureWarm: %s compiled in %d ms." % [words(_groups), Time.get_ticks_msec() - _started_ms])
	through.emit(_groups)
