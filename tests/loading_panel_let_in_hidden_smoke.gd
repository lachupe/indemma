# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
var offered: bool = false
var pressed: int = 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var monitor := StartupMonitor.new()
	monitor.log_path = ""
	var panel := LoadingPanel.new()
	panel.linger = 30.0
	panel.let_in_offered = func() -> bool: return offered
	panel.let_in = func() -> void: pressed += 1
	root.add_child(panel)
	panel.bind(monitor)
	monitor.start_run("x.xml")
	monitor.begin("map")
	monitor.poll()
	await frames(3)
	check(panel.visible, "the loading panel shows while the map loads")
	never_shown(panel, "warming, nothing offered")
	offered = true
	panel.refresh()
	await frames(3)
	never_shown(panel, "warming, the warm-up offering LET ME IN")
	for stage: Dictionary in StartupMonitor.STAGES:
		if stage["part"] == StartupMonitor.LOADING:
			monitor.begin(stage["id"])
			monitor.end(stage["id"])
	monitor.note_frame()
	monitor.poll()
	var bar := Control.new()
	root.add_child(bar)
	panel.above_of = bar
	await frames(3)
	check(panel.visible and panel.in_play(), "loaded and in play, the panel still shows: %s" % panel.title.text)
	never_shown(panel, "in play, settling, the warm-up still offering LET ME IN")
	panel.toggle_details()
	await frames(2)
	never_shown(panel, "with the details open")
	panel.toggle_details()
	for stage: Dictionary in StartupMonitor.STAGES:
		monitor.skip(stage["id"], "test")
	monitor.settle_if_done()
	monitor.poll()
	await frames(3)
	check(panel.visible and panel.title.text == "Ready", "settled, the panel says so: %s" % panel.title.text)
	never_shown(panel, "settled")
	check(pressed == 0, "nothing let the player in: %d" % pressed)
	panel.queue_free()
	bar.queue_free()
	print("loading_panel_let_in_hidden_smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

func frames(count: int) -> void:
	for i: int in count:
		await process_frame

func never_shown(panel: LoadingPanel, state: String) -> void:
	var found: int = 0
	for node: Node in panel.find_children("*", "BaseButton", true, false):
		var button := node as Button
		if button == null or not button.text.to_lower().contains("let me in"):
			continue
		found += 1
		check(not button.is_visible_in_tree(), "%s: the LET ME IN button is hidden (ADR 0429)" % state)
	check(found == 1, "%s: the panel holds its one LET ME IN button, hidden (ADR 0429 keeps it): %d" % [state, found])
