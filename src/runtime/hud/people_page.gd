class_name PeoplePage
extends VBoxContainer

signal command_requested(command: String)
signal tell_requested(named: String)

const NAME_WIDTH: float = 96.0
const WHOIS_HEIGHT: float = 84.0
const ASKING: String = "Asking MUME…"

var source: String = ""
var unasked: String = ""
var own_name: Callable = Callable()
var ask_button := Button.new()
var note := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var rows := VBoxContainer.new()
var whois_view := RichTextLabel.new()

func _init(command: String, words: String, hint: String) -> void:
	source = command
	name = words + "Page"
	visible = false
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", HudStyle.GAP_ROW)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(head)
	HudStyle.window_button(ask_button, "Refresh", &"primary")
	ask_button.tooltip_text = hint
	ask_button.pressed.connect(func() -> void: command_requested.emit(source))
	head.add_child(ask_button)
	unasked = "Press Refresh: " + hint.to_lower()
	note.text = unasked
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(note)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(220.0, 96.0)
	add_child(scroll)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	scroll.add_child(rows)
	whois_view.name = "Whois"
	whois_view.visible = false
	whois_view.bbcode_enabled = true
	whois_view.selection_enabled = true
	whois_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	whois_view.custom_minimum_size.y = WHOIS_HEIGHT
	whois_view.add_theme_font_size_override("normal_font_size", HudStyle.SMALL_SIZE)
	whois_view.add_theme_font_override("normal_font", ShippedFonts.BOOK)
	add_child(whois_view)

func show_people(list: PlayerList) -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	note.text = unasked if list == null else list.note
	if list == null:
		return
	var own: String = str(own_name.call()).to_lower() if own_name.is_valid() else ""
	for person: PlayerList.Person in list.people:
		rows.add_child(_row(person, person.name.to_lower() == own))

func set_asking(on: bool) -> void:
	HudStyle.pending(ask_button, on)
	if note.text in [unasked, ASKING]:
		note.text = ASKING if on else unasked

func show_whois(lines: PackedStringArray, card: WhoisCard) -> void:
	whois_view.visible = card != null or not lines.is_empty()
	whois_view.size_flags_vertical = Control.SIZE_FILL if card == null else Control.SIZE_EXPAND_FILL
	whois_view.text = whois_text(lines, card, whois_view)

static func whois_text(lines: PackedStringArray, card: WhoisCard, on: Control) -> String:
	if card == null:
		return AnsiText.escape("\n".join(lines))
	var dim: String = HudStyle.ink(on, &"text_dim").to_html(false)
	var out: String = "[color=#%s]%s[/color]\n%s" % [HudStyle.ink(on, &"title").to_html(false), AnsiText.escape(card.full_name), AnsiText.escape(card.about)]
	if not card.facts.is_empty():
		out += "\n[table=2]"
		for fact: PackedStringArray in card.facts:
			out += "[cell padding=0,0,%d,0][color=#%s]%s[/color][/cell][cell expand=1]%s[/cell]" % [HudStyle.GAP_GROUP, dim, AnsiText.escape(fact[0]), AnsiText.escape(fact[1])]
		out += "[/table]"
	if not card.text.is_empty():
		out += "\n" + AnsiText.escape(card.text)
	return out

func repaint() -> void:
	HudStyle.tint(note, &"text_dim")
	whois_view.add_theme_color_override("default_color", HudStyle.ink(whois_view, &"text"))

func _row(person: PlayerList.Person, own: bool) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.name = person.name.validate_node_name()
	line.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	var named := HudStyle.text(person.name, HudStyle.SMALL_SIZE, &"title")
	named.custom_minimum_size.x = NAME_WIDTH
	line.add_child(named)
	var words: PackedStringArray = []
	if not person.mark.is_empty():
		words.append("[%s]" % person.mark)
	if not person.about.is_empty():
		words.append(person.about)
	if not person.state.is_empty():
		words.append("(%s)" % person.state.to_lower())
	var about := HudStyle.text(" ".join(words), HudStyle.SMALL_SIZE, &"text_dim")
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.clip_text = true
	about.tooltip_text = about.text
	about.mouse_filter = Control.MOUSE_FILTER_PASS
	line.add_child(about)
	if own:
		return line
	var tell := HudStyle.window_button(null, "Tell", &"", tell_requested.emit.bind(person.name))
	tell.name = "Tell"
	tell.tooltip_text = "Write a tell to " + person.name
	line.add_child(tell)
	var whois := HudStyle.window_button(null, "Whois", &"", command_requested.emit.bind("whois " + person.name))
	whois.name = "Whois"
	whois.tooltip_text = "Ask the game about " + person.name
	line.add_child(whois)
	return line
