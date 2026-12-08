# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var report: Dictionary = SystemReport.collect({"client": "1.2.3"})
	var graphics: Dictionary = report.get("graphics", {})
	var limits: Dictionary = graphics.get("limits", {})
	var keys: Dictionary[String, int] = SystemReport.limit_keys()
	check(not keys.is_empty(), "the engine names its limits")
	check(limits.size() == keys.size(), "every limit the engine names is in the report")
	for key: String in keys:
		var value: Variant = limits.get(key)
		check(key in limits and ((value is int and int(value) >= 0) or value == SystemReport.UNKNOWN), "limits.%s is a number or unknown, got %s" % [key, value])
	for key: String in SystemReport.SHADER_LIMITS:
		check(key in keys, "%s is a limit the engine names" % key)
	check(JSON.stringify(report).to_utf8_buffer().size() < MapeditRequest.REQUEST_BUDGET / 2, "the report leaves most of a request's budget")
	for key: String in ["adapter", "vendor", "adapter_type", "video_mem_used_mb", "rendering_driver", "rendering_method"]:
		check(key in graphics, "graphics carries %s" % key)
	var video: Variant = graphics.get("video_mem_used_mb")
	check((video is int and int(video) >= 0) or video == SystemReport.UNKNOWN, "video_mem_used_mb is a number or unknown")
	var text: String = JSON.stringify(report).to_lower()
	for variable: String in ["USER", "USERNAME", "LOGNAME", "HOSTNAME"]:
		var name: String = OS.get_environment(variable).to_lower()
		if name.length() >= 3:
			check(not text.contains(name), "the report holds no %s" % variable)
	var line: String = RendererChoice.adapter_line("auto")
	for key: String in SystemReport.SHADER_LIMITS:
		check(line.contains(key + "="), "the start line names %s" % key)
	check(line.contains(RendererChoice.adapter_words()), "the start line names what RendererChoice judged")
	end_test(1 if failed else 0)
