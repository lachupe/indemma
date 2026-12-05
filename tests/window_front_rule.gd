extends RefCounted


const HudWindows = preload("res://tests/hud_windows.gd")

var problems: Array[String] = []
var tree: SceneTree

func note(condition: bool, message: String) -> void:
	if not condition:
		problems.append(message)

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
	for order: Array[Control] in [windows, reversed(windows)]:
		for window: Control in windows:
			window.hide()
		for window: Control in order:
			window.show()
			await tree.process_frame
			if not in_front(hud, window):
				behind.append(String(window.name))
	note(behind.is_empty(), "every window kind opened over the others is in front: behind %s" % [behind])
	var first: Control = windows[0]
	first.hide()
	first.show()
	await tree.process_frame
	note(in_front(hud, first), "a window shown again comes back to the front")
	prompt.ask("tell", "tell $0")
	await tree.process_frame
	note(in_front(hud, prompt), "the prompt field (a tell, the bug report) opens over every window")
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
