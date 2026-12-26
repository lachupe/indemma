# tier: fast
extends "res://tests/test_support.gd"

const WRITES_AS_IT_LEAVES: PackedStringArray = ["src/runtime/render/shader_warmup.gd", "src/runtime/core/gpu_telemetry.gd",
	"src/runtime/session/client_port.gd", "src/runtime/features/console_panel.gd", "src/runtime/hud/live_capture.gd",
	"src/runtime/world/map_window.gd"]

class Leaver extends Node:
	var left: int = 0
	func _init() -> void:
		add_to_group(QuitExit.LEAVERS)
	func leave_at_quit() -> void:
		left += 1

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var deep := Node.new()
	var inside := Leaver.new()
	var outside := Leaver.new()
	deep.add_child(inside)
	root.add_child(deep)
	var others: int = get_nodes_in_group(QuitExit.LEAVERS).size() - 1
	check(QuitExit.leave_all(self) == others + 1 and inside.left == 1 and outside.left == 0,
		"every part in the tree is asked once at the quit, one outside it is not")
	deep.free()
	outside.free()

	for path: String in WRITES_AS_IT_LEAVES:
		var body: String = FileAccess.get_file_as_string("res://" + path)
		check(body.contains("add_to_group(QuitExit.LEAVERS)") and body.contains("func leave_at_quit() -> void:"),
			"%s writes at the quit that takes no tree apart" % path.get_file())

	var panel := ClosingPanel.new()
	root.add_child(panel)
	check(not panel.visible, "the closing line is hidden in play")
	var shares: Array[float] = []
	for step: String in ClosingPanel.STEPS:
		await panel.drawn(step)
		shares.append(panel.bar.share())
		check(panel.visible and panel.line.text == step, "the line names the step: %s" % step)
	for i: int in range(1, shares.size()):
		check(shares[i] > shares[i - 1], "the bar moves on with each step: %s" % [shares])
	check(is_equal_approx(shares[-1], 1.0), "the bar is full at the last step")
	panel.free()
	print("closing_panel_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
