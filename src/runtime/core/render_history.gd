class_name RenderHistory
extends RefCounted

const PERIOD_US: int = 10000000
const LIMIT_BYTES: int = 4 << 20

var source: Callable
var run: String = ""
var meter := HeldMeter.new()
var began_us: int = -1
var drawn: int = 0
var worst_us: int = 0
var stalls: int = 0
var work_times := PackedInt64Array()
var draw_times := PackedInt64Array()

func begin(key: String) -> void:
	run = key
	began_us = -1
	worst_us = 0
	stalls = 0
	meter = HeldMeter.new()
	work_times.clear()
	draw_times.clear()

func sample(now: int, elapsed: int, held: int, gpu: int, root: Window, frame_log: String, work: int = -1) -> void:
	if run.is_empty() or not source.is_valid() or frame_log.is_empty() or root == null:
		return
	if began_us < 0:
		began_us = now
		drawn = Engine.get_frames_drawn()
	meter.add(held, now, gpu)
	if work >= 0:
		work_times.append(work)
		draw_times.append(maxi(0, elapsed - work))
	worst_us = maxi(worst_us, elapsed)
	if elapsed >= 100000:
		stalls += 1
	if now - began_us < PERIOD_US:
		return
	var context: Dictionary = source.call()
	var record: Dictionary = interval(now, Engine.get_frames_drawn())
	record["run"] = run
	record.merge(context)
	record.merge(display(root))
	record.merge(workload())
	record["time"] = Time.get_datetime_string_from_system(true)
	var path: String = frame_log.get_basename() + ".history.jsonl"
	IoQueue.in_order(FrameBudget.write_lines.bind(path, path.get_basename() + ".1.jsonl",
		LIMIT_BYTES, PackedStringArray([JSON.stringify(record)])), path)

func interval(now: int, count: int) -> Dictionary:
	var record: Dictionary = meter.take(now)
	record.erase("minute")
	if not work_times.is_empty():
		work_times.sort()
		draw_times.sort()
		record["work_median_ms"] = HeldMeter.ms_at(work_times, 0.5)
		record["work_p99_ms"] = HeldMeter.ms_at(work_times, 0.99)
		record["draw_median_ms"] = HeldMeter.ms_at(draw_times, 0.5)
		record["draw_p99_ms"] = HeldMeter.ms_at(draw_times, 0.99)
		work_times.clear()
		draw_times.clear()
	var seconds: float = (now - began_us) / 1000000.0
	record["span_s"] = seconds
	record["at_us"] = now
	record["drawn"] = count - drawn
	record["drawn_fps"] = snappedf((count - drawn) / seconds, 0.01)
	record["worst_frame_ms"] = worst_us / 1000.0
	record["frames_ge_100ms"] = stalls
	began_us = now
	drawn = count
	worst_us = 0
	stalls = 0
	return record

static func display(root: Window) -> Dictionary:
	var owner: RenderScale = RenderScale.owner_of(root)
	var view: Vector2i = Vector2i(root.get_visible_rect().size)
	var result: Dictionary = {"renderer": RenderingServer.get_current_rendering_method(),
		"display": DisplayServer.get_name(), "window_mode": root.mode,
		"window_name": GraphicsSettings.mode_word(root.mode) if root.mode in GraphicsSettings.WINDOW_MODES.values() else str(root.mode),
		"window_px": [root.size.x, root.size.y], "viewport_px": [view.x, view.y],
		"scaling_mode": root.scaling_3d_mode,
		"msaa_3d": root.msaa_3d, "taa": root.use_taa, "scale": root.scaling_3d_scale, "dynamic": owner != null and owner.dynamic,
		"fps_cap": Engine.max_fps, "vsync_requested": RendererChoice.requested_vsync,
		"vsync_mode": -1, "refresh_hz": -1.0, "focused": root.has_focus(),
		"drawing": RenderingServer.render_loop_enabled}
	if DisplayServer.get_name() != "headless":
		result["vsync_mode"] = DisplayServer.window_get_vsync_mode()
		var hz: float = DisplayServer.screen_get_refresh_rate(root.current_screen)
		if is_finite(hz) and hz > 0.0:
			result["refresh_hz"] = hz
	var camera: Camera3D = root.get_camera_3d()
	if camera != null:
		result["camera"] = [camera.global_position.snappedf(0.1), camera.global_rotation_degrees.snappedf(0.1),
			camera.projection, camera.fov, camera.size]
	return result

static func scene_settings(environment: Environment, sun: DirectionalLight3D) -> Dictionary:
	return {"chosen_words": FeatureGroups.live_words(false), "shown_words": FeatureGroups.live_words(),
		"lighting": GraphicsSettings.live_lighting(), "shadows": GraphicsSettings.live_shadows(),
		"model_textures": GraphicsSettings.live_model_textures(), "character_textures": GraphicsSettings.live_character_textures(),
		"full_textures": GraphicsSettings.live_full_textures(), "land_mesh": GraphicsSettings.live_land_mesh(),
		"applied": {"ssao": environment.ssao_enabled, "ssil": environment.ssil_enabled,
			"ssr": environment.ssr_enabled, "sdfgi": environment.sdfgi_enabled,
			"shadows": sun.shadow_enabled, "shadow_mode": sun.directional_shadow_mode}}

static func workload() -> Dictionary:
	var switches: Dictionary = {}
	for row: Dictionary in PerformanceSwitches.SWITCHES:
		var key: String = row["key"]
		switches[key] = PerformanceSwitches.live(key)
	var compiled: Dictionary = {}
	var counts: PackedInt64Array = FrameBudget.pipelines()
	for i: int in counts.size():
		compiled[FrameBudget.PIPELINE_NAMES[i]] = counts[i]
	return {"switches": switches, "draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"objects_drawn": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphan_nodes": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"texture_mb": roundi(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0),
		"buffer_mb": roundi(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0),
		"pipelines_total": compiled}
