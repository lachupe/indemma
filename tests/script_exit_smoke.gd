# tier: fast
extends "res://tests/test_support.gd"

const EXIT_WALK := "res://tests/fixtures/script_exit/exit_walk.gd"

func run() -> void:
	var printed: Array = []
	var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", EXIT_WALK], printed, true)
	var report: String = "\n".join(PackedStringArray(printed))
	check(code == 0, "The exit walk fixture exits cleanly (exit %d)\n%s" % [code, report])
	var leaked := RegEx.create_from_string("(leaked|still in use at exit)")
	check(leaked.search(report) == null, "A script extending an earlier base leaves nothing alive at exit:\n%s" % report)
	end_test(0)
