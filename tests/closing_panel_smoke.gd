# tier: fast
extends "res://tests/test_support.gd"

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

	var parts: Array[Node] = [ShaderWarmup.new(), ClientPort.new(), LiveCapture.new()]
	for part: Node in parts:
		check(part.is_in_group(QuitExit.LEAVERS) and part.has_method(&"leave_at_quit"),
			"%s writes at the quit that takes no tree apart" % (part.get_script() as Script).get_global_name())
		part.free()

	var panel := ClosingPanel.new()
	root.add_child(panel)
	check(not panel.visible, "the closing line is hidden in play")
	var shares: Array[float] = []
	for step: String in ClosingPanel.STEPS:
		var displayed: bool = await panel.drawn(step)
		if DisplayServer.get_name() == "headless":
			check(not displayed, "headless cannot confirm a closing frame")
		shares.append(panel.bar.share())
		check(panel.visible and panel.line.text == step, "the line names the step: %s" % step)
	check(panel.card.get_rect().get_center().distance_to(panel.size * 0.5) <= 1.0, "with no region of its own the card stands mid-screen")
	check(panel.card.size.x >= ClosingPanel.WIDTH, "the closing card keeps its minimum width")
	panel.region = func(_wanted: Vector2) -> Rect2: return Rect2(100.0, 50.0, 800.0, 400.0)
	panel.show_step(ClosingPanel.ENDING)
	check(panel.card.get_rect().get_center().distance_to(Vector2(500.0, 250.0)) <= 1.0, "the card stands in the region the HUD gives")
	for i: int in range(1, shares.size()):
		check(shares[i] > shares[i - 1], "the bar moves on with each step: %s" % [shares])
	check(is_equal_approx(shares[-1], 1.0), "the bar is full at the last step")
	panel.free()
	print("closing_panel_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
