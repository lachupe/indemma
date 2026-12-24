# tier: fast
extends "res://tests/test_support.gd"

const CaptureConsoleScript = preload("res://tools/capture_console.gd")

var failed: bool = false

func run() -> void:
	var refusal: Dictionary = {"ok": false, "error": "no layer figurez"}
	var accepted: Dictionary = {"ok": true}
	for verb: String in ["hour", "season", "weather", "hud", "open", "close", "mobs", "ground", "discovery", "doors",
			"grid", "hide", "profile", "feed", "cam"]:
		var line: String = "#%s value" % verb
		check(CaptureConsoleScript.setup_stops_run(line, refusal, false, false),
			"%s is a set-up line and stops the run before the first #view when refused" % line)
		check(not CaptureConsoleScript.setup_stops_run(line, accepted, false, false),
			"%s accepted leaves the run going" % line)
		check(not CaptureConsoleScript.setup_stops_run(line, refusal, true, false),
			"%s refused after the first #view is an error reply, not a stop" % line)
		check(not CaptureConsoleScript.setup_stops_run(line, refusal, false, true),
			"%s replayed at the top of a later split run is tolerated" % line)
	var others: Array[String] = ["#goto 7", "#shot smoke-shot", "#wait rooms_ready", "#view smoke:7:orbit:0:1:1:12",
		"#on rooms_ready #echo x", "#echo hi", "#stats 10", "#dump near 0 0 1 1", "#bogus"]
	for line: String in others:
		check(not CaptureConsoleScript.setup_stops_run(line, refusal, false, false),
			"%s is not a set-up line: a refused reply before the first #view goes on" % line)
	check(CaptureConsoleScript.REFUSED_SETUP_EXIT_CODE == 6, "the refused set-up exit code is its own code")
	print("capture setup smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)
