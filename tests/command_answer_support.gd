extends RefCounted

static func enrol(text: String) -> bool:
	var press: CommandPress = CommandPress.under_way()
	if press != null:
		press.lines.append(CommandLine.of("test-%d" % press.lines.size(), text))
	return true

static func answer(within: Node, state: String = CommandLine.DONE, said: String = "") -> int:
	var ended: int = 0
	for press: CommandPress in presses(within):
		if not press.waits():
			continue
		end(press, state, said)
		ended += 1
	return ended

static func end(press: CommandPress, state: String = CommandLine.DONE, said: String = "") -> void:
	for line: CommandLine in press.lines:
		line.take({"state": state, "ground": "words", "answer": [said] if not said.is_empty() else []})
	press.changed.emit()

static func presses(within: Node) -> Array[CommandPress]:
	var found: Array[CommandPress] = []
	var button: CommandButton = within as CommandButton
	if button != null and button.press != null:
		found.append(button.press)
	for child: Node in within.get_children(true):
		found.append_array(presses(child))
	return found
