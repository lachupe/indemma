extends RefCounted

# The window opened last is in front (FIX.920; the user, 2026-12-03: "bug report is hidden behind other dialogs, same
# will happen with tell and others"). DialogStack.raise() alone decides the order: every HUD window kind (found by its
# ground, tests/hud_windows.gd) is opened over all the others already open and must be drawn over them and be the top
# dialog for Close dialog; a window opened earlier and shown again comes back to the front; the prompt field (a tell,
# the bug report's question: CommandRunner.ask_ticket()) opened last stands over every window; the windows' layer
# stands over the HUD's own layers. Synthetic, no map.
#
# Run by tests/window_region_smoke.gd (the same bare windows, so the leak allowance of those is shared): run() gives
# the problems found, empty where the rule holds.

const HudWindows = preload("res://tests/hud_windows.gd")

var problems: Array[String] = []
var tree: SceneTree

func note(condition: bool, message: String) -> void:
	if not condition:
		problems.append(message)

## Opens every window kind over the others in `on` (the test's tree) and gives what breaks the rule.
func run(on: SceneTree) -> Array[String]:
	tree = on
	var root: Window = on.root
	root.size = Vector2i(UiScale.DESIGN)
	var hud := Hud.new()
	root.add_child(hud)
	hud.attach(ConsolePanel.new(), [] as Array[Control])
	await wait_frames()
	var windows: Array[Control] = HudWindows.made()
	note(windows.size() >= 18, "the window kinds are found by their ground: %d" % windows.size())
	for window: Control in windows:
		hud.add_popup(window)
		DialogStack.join(window, window.hide)
	var prompt := PromptField.new()
	hud.mount(prompt, Hud.Mount.OVERLAY, prompt.cancel)
	await wait_frames()
	for layer: CanvasLayer in [hud.base, hud.menu_layer, hud.top] as Array[CanvasLayer]:
		note(hud.popup_layer.layer > layer.layer, "the windows' layer stands over the HUD's %s" % layer.name)
	var behind: Array[String] = []
	# Each kind opened over every other open one, in the order they were taken in and then backwards, so that each kind
	# opens once over windows taken in after it.
	for order: Array[Control] in [windows, reversed(windows)]:
		for window: Control in windows:
			window.hide()
		for window: Control in order:
			window.show()
			await tree.process_frame
			if not in_front(hud, window):
				behind.append(String(window.name))
	note(behind.is_empty(), "every window kind opened over the others is in front: behind %s" % [behind])
	# One opened earlier, shown again over the rest.
	var first: Control = windows[0]
	first.hide()
	first.show()
	await tree.process_frame
	note(in_front(hud, first), "a window shown again comes back to the front")
	# The prompt field (a tell, the bug report's question) over every window open.
	prompt.ask("tell", "tell $0")
	await tree.process_frame
	note(in_front(hud, prompt), "the prompt field (a tell, the bug report) opens over every window")
	# Asked again while it is up: still in front of a window opened meanwhile.
	windows[1].hide()
	windows[1].show()
	prompt.ask("#createticket", "#createticket $0")
	await tree.process_frame
	note(in_front(hud, prompt), "the prompt asked again comes back over a window opened meanwhile")
	hud.queue_free()
	await wait_frames()
	return problems

func wait_frames(frames: int = 3) -> void:
	for i: int in range(frames):
		await tree.process_frame

## Whether `window` is drawn over every other shown window on the windows' layer and is the top dialog.
func in_front(hud: Hud, window: Control) -> bool:
	var mine: Node = DialogStack.layer_child(window)
	if mine == null:
		return false
	var last: Node = null
	for child: Node in hud.popup_layer.get_children():
		if child is CanvasItem and (child as CanvasItem).visible:
			last = child
	return last == mine and DialogStack.top(tree) == window

static func reversed(list: Array[Control]) -> Array[Control]:
	var out: Array[Control] = list.duplicate()
	out.reverse()
	return out
