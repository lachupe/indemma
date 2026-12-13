class_name ItemFeedback
extends VBoxContainer

signal open_requested(container: String)

const KEPT: int = 6
const SHOWN: int = 4
const INFO: StringName = &"info"
const REFUSED: StringName = &"refused"
const CLOSED: StringName = &"closed"
const TOKENS: Dictionary[StringName, StringName] = {INFO: &"text_dim", REFUSED: &"warning", CLOSED: &"warning"}

var can_open: Callable
var lines: Array[Dictionary] = []
var rows := VBoxContainer.new()
var heading := HudStyle.label("Item replies", HudStyle.TINY_SIZE, &"text_dim")
var clear_button := Button.new()

func _init() -> void:
	name = "ItemFeedback"
	visible = false
	var head := HBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(heading)
	HudStyle.soft_button(clear_button, "Clear", HudStyle.TINY_SIZE)
	HudStyle.keep_keys_away(clear_button)
	clear_button.pressed.connect(clear)
	head.add_child(clear_button)
	add_child(head)
	rows.add_theme_constant_override("separation", 2)
	add_child(rows)

func add(text: String, kind: StringName = INFO, container: String = "") -> void:
	var said: String = text.strip_edges()
	if said.is_empty():
		return
	if not lines.is_empty() and lines[-1]["text"] == said and lines[-1]["kind"] == kind and lines[-1]["container"] == container:
		lines[-1]["count"] = int(lines[-1]["count"]) + 1
	else:
		lines.append({"text": said, "kind": kind, "container": container, "count": 1})
		while lines.size() > KEPT:
			lines.pop_front()
	render()

func clear() -> void:
	lines.clear()
	render()

func shown_text(line: Dictionary) -> String:
	return "%s (×%d)" % [line["text"], line["count"]] if int(line["count"]) > 1 else str(line["text"])

func render() -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	visible = not lines.is_empty()
	for line: Dictionary in lines.slice(maxi(0, lines.size() - SHOWN)):
		var row := HBoxContainer.new()
		var words := HudStyle.label(shown_text(line), HudStyle.TINY_SIZE, TOKENS.get(line["kind"], &"text_dim"))
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		if line["kind"] == CLOSED and not str(line["container"]).is_empty():
			var open := Button.new()
			HudStyle.soft_button(open, "Open", HudStyle.TINY_SIZE)
			HudStyle.keep_keys_away(open)
			HudStyle.hit_floor(open)
			open.disabled = can_open.is_valid() and not bool(can_open.call())
			open.pressed.connect(open_requested.emit.bind(str(line["container"])))
			row.add_child(open)
		rows.add_child(row)
