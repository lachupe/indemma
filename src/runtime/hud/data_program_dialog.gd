class_name DataProgramDialog
extends AcceptDialog

const TITLE: String = "Data collection program"
const MENU_WORDS: String = "Data collection program…"
const INTRO: String = ("Indemma grows with what its players find. You decide what you share — click any item on the left to read what it sends. " +
	"You can change this at any time under Settings › Profiles & Data › Data collection program.")
const FINDS_TITLE: String = "What I discover"
const FINDS_ID: String = "finds"
const FINDS_WORDS: String = ("Send: when you look at one, what MUME writes about it goes to the project, with the room's number, the time and Indemma's version. " +
	"For an item also its name and where it is worn, for a room its text where our map differs, for a missing room also where its exits lead. " +
	"Never your character's name.\n\n" +
	"Example: \"A little dog is less than two feet in length…\", seen in room 643920.\n\n" +
	"Examine: Indemma examines new ones by itself, as if you had typed it. Never players, and not during fights. It stays off until you tick it here, " +
	"and Share everything does not tick it.\n" +
	"The eye at the top right holds the same switches.")
const TICKETS_WORDS: String = ("Sent only when you write one with #createticket: your words, the rooms, your character's name, Indemma's version and a contact, if you give one.\n\n" +
	"A bug report also carries the game's recent errors and your system, for example \"Linux, 32 GB, Radeon 780M\".\n" +
	"A picture of your whole screen goes along only if you allow it. Your chat can be read in it.\n\n" +
	"An AI service reads the ticket and the picture. Accepted tickets are public at github.com/lachupe/indemma: your words, the rooms, a " +
	"description of the picture, the first 8 signs of your installation's random number and, in a bug report, the errors and your system. " +
	"Not public: the picture, your character's name and your contact, unless you write or show them.")
const LOOK_WORDS: String = ("Sent: the avatar of the character you play and a scrambled form of its name, no place and no time.\n\n" +
	"Example: \"dwarf with a red beard\" and \"9f3c07…\" in place of the name.\n\n" +
	"Players who share theirs see you with your avatar, and you see them with theirs. Someone who knows or guesses your character's name can check it against the list.")
const WHERE: String = ("Where it goes\n" +
	"To the Indemma project's server at Cloudflare, under a random number for this installation. The server keeps a scrambled form of your " +
	"internet address for about two days, against abuse. The project keeps the rest with no time limit. What you discover can become part of the game for everyone.")
const STOP: String = ("If you change your mind\n" +
	"Untick it under Settings › Profiles & Data › Data collection program. What still waits to be sent is deleted, and your avatar is taken off the server. " +
	"What was already sent stays until you ask us in a ticket to delete it. A public ticket may stay in the history of our pages.")
const PRIVATE: String = ("What stays on your computer\n" +
	"Your password, the players you meet and what you say or hear are never sent, unless they show in a picture you allow.\n\n" +
	"While you share anything, the dot at the top right can keep a log of your play on this computer, up to 1 GB, chat and tells included. It is never sent.\n" +
	"A performance report goes only when you choose Send report and confirm it, whatever you ticked.")
const CHOICES: Array[Array] = [
	[FindsShare.TICKETS, "Share my tickets and bug reports", TICKETS_WORDS],
	[FindsShare.LOOK, "Share my avatar & profile with other players", LOOK_WORDS],
]
const FACTS: Array[String] = [WHERE, STOP, PRIVATE]
const NOTHING: String = "Share nothing"
const EVERYTHING: String = "Share everything"
const CHOSEN: String = "Share what I ticked"
const DIALOG_WIDTH: int = 840
const PANE_HEIGHT: float = 420.0
const CONTACT_ASK: String = "Contact for your tickets (optional):"
const CONTACT_HINT: String = "Discord name, email or MUME character name"
const CONTACT_PROMISE: String = "Only the Indemma project sees it — never published."
const CONTACT_LIMIT: int = 80


class ConsentPane extends VBoxContainer:
	var intro_label := Label.new()
	var split := HBoxContainer.new()
	var left_scroll := ScrollContainer.new()
	var left_col := VBoxContainer.new()
	var right_panel := PanelContainer.new()
	var right_scroll := ScrollContainer.new()
	var right_col := VBoxContainer.new()
	var table := ShareTable.new()
	var ticks: Dictionary[String, CheckBox] = {}
	var contact: LineEdit = null
	var explanation_title := Label.new()
	var explanation_body := Label.new()
	var active_topic: String = ""
	var topic_buttons: Dictionary[String, Button] = {}
	var _topics: Dictionary[String, Array] = {}
	var _topic_group := ButtonGroup.new()
	var _contact_box: VBoxContainer = null
	var _headings: Array[Label] = []

	func _init(show_contact: bool = true, guide_style: bool = false) -> void:
		add_theme_constant_override("separation", 10)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

		intro_label.text = INTRO
		intro_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		intro_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if guide_style:
			intro_label.add_theme_color_override("font_color", LogoScreen.TEXT_COLOUR)
		add_child(intro_label)
		add_child(HudStyle.rule())

		split.add_theme_constant_override("separation", 16)
		split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		split.size_flags_vertical = Control.SIZE_EXPAND_FILL
		add_child(split)

		left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		left_scroll.size_flags_stretch_ratio = 1.08
		left_col.add_theme_constant_override("separation", 6)
		left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_scroll.add_child(left_col)
		split.add_child(left_scroll)

		_add_topic_button(FINDS_ID, FINDS_TITLE, FINDS_WORDS, left_col, guide_style)
		left_col.add_child(table)
		ticks.merge(table.sends)
		for part: String in table.sends:
			table.sends[part].pressed.connect(select_topic.bind(FINDS_ID))
		for kind: String in table.looks:
			table.looks[kind].pressed.connect(select_topic.bind(FINDS_ID))

		left_col.add_child(HudStyle.rule())
		for choice: Array in CHOICES:
			var part: String = choice[0]
			var label: String = choice[1]
			var words: String = choice[2]
			_topics[part] = [label, words]
			var row_box := HBoxContainer.new()
			row_box.add_theme_constant_override("separation", 6)
			row_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var tick := CheckBox.new()
			tick.name = part.capitalize()
			tick.text = label
			tick.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tick.focus_mode = Control.FOCUS_NONE
			tick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if guide_style:
				tick.add_theme_color_override("font_color", LogoScreen.TEXT_COLOUR)
			tick.pressed.connect(select_topic.bind(part))
			row_box.add_child(tick)
			var info_btn := _info_button(part, guide_style)
			row_box.add_child(info_btn)
			left_col.add_child(row_box)
			ticks[part] = tick
			if part == FindsShare.TICKETS and show_contact:
				_contact_box = VBoxContainer.new()
				_contact_box.add_theme_constant_override("separation", 3)
				var ask := HudStyle.text(CONTACT_ASK, HudStyle.SMALL_SIZE, &"text_dim")
				_contact_box.add_child(ask)
				contact = LineEdit.new()
				contact.name = "Contact"
				contact.placeholder_text = CONTACT_HINT
				contact.max_length = CONTACT_LIMIT
				contact.focus_entered.connect(select_topic.bind(part))
				_contact_box.add_child(contact)
				var promise := HudStyle.text(CONTACT_PROMISE, HudStyle.TINY_SIZE, &"text_dim")
				promise.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_contact_box.add_child(promise)
				left_col.add_child(_contact_box)
				tick.toggled.connect(func(on: bool) -> void: contact.editable = on)

		left_col.add_child(HudStyle.rule())
		var more_head := HudStyle.text("Details", HudStyle.SMALL_SIZE, &"accent")
		if guide_style:
			more_head.add_theme_color_override("font_color", LogoScreen.ACCENT)
		_headings.append(more_head)
		left_col.add_child(more_head)
		for index: int in range(FACTS.size()):
			var fact: String = FACTS[index]
			var head: String = fact.get_slice("\n", 0)
			var body_text: String = fact.substr(fact.find("\n") + 1)
			_add_topic_button("fact_%d" % index, head, body_text, left_col, guide_style)

		var panel_style := StyleBoxFlat.new()
		panel_style.bg_color = Color(LogoScreen.INNER, 0.55) if guide_style else Color(0.08, 0.08, 0.09, 0.55)
		panel_style.border_color = Color(LogoScreen.ACCENT, 0.35) if guide_style else Color(0.45, 0.42, 0.36, 0.45)
		panel_style.set_border_width_all(1)
		panel_style.set_corner_radius_all(6)
		panel_style.set_content_margin_all(14)
		right_panel.add_theme_stylebox_override("panel", panel_style)
		right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		right_panel.size_flags_stretch_ratio = 0.92
		split.add_child(right_panel)

		right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		right_col.add_theme_constant_override("separation", 8)
		right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right_scroll.add_child(right_col)
		right_panel.add_child(right_scroll)

		explanation_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		explanation_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if guide_style:
			explanation_title.add_theme_color_override("font_color", LogoScreen.ACCENT)
		else:
			HudStyle.tint(explanation_title, &"accent")
		_headings.append(explanation_title)
		right_col.add_child(explanation_title)

		explanation_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		explanation_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if guide_style:
			explanation_body.add_theme_color_override("font_color", LogoScreen.TEXT_COLOUR)
		right_col.add_child(explanation_body)

		select_topic(FINDS_ID)

	func _add_topic_button(id: String, label: String, words: String, parent: VBoxContainer, guide_style: bool) -> void:
		_topics[id] = [label, words]
		var button := Button.new()
		button.name = "Topic_" + id
		button.text = label
		button.flat = true
		button.toggle_mode = true
		button.button_group = _topic_group
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if guide_style:
			button.add_theme_color_override("font_color", LogoScreen.TEXT_COLOUR)
			button.add_theme_color_override("font_pressed_color", LogoScreen.ACCENT)
			button.add_theme_color_override("font_hover_color", LogoScreen.TITLE_COLOUR)
		button.pressed.connect(select_topic.bind(id))
		parent.add_child(button)
		topic_buttons[id] = button

	func _info_button(id: String, guide_style: bool) -> Button:
		var button := Button.new()
		button.name = "Info_" + id
		button.text = "Info ›"
		button.flat = true
		button.toggle_mode = true
		button.button_group = _topic_group
		button.focus_mode = Control.FOCUS_NONE
		if guide_style:
			button.add_theme_color_override("font_color", Color(LogoScreen.ACCENT, 0.85))
			button.add_theme_color_override("font_pressed_color", LogoScreen.TITLE_COLOUR)
		button.pressed.connect(select_topic.bind(id))
		topic_buttons[id] = button
		return button

	func select_topic(id: String) -> void:
		if not _topics.has(id):
			return
		active_topic = id
		var entry: Array = _topics[id]
		explanation_title.text = str(entry[0])
		explanation_body.text = str(entry[1])
		if topic_buttons.has(id):
			topic_buttons[id].set_pressed_no_signal(true)
		right_scroll.scroll_vertical = 0

	func apply_state(shares: Dictionary[String, bool], known_contact: String = "", examined: Dictionary[String, bool] = {}) -> void:
		for part: String in ticks:
			ticks[part].button_pressed = shares.get(part, false)
		table.show_examined(examined)
		if contact != null:
			contact.editable = ticks[FindsShare.TICKETS].button_pressed
			contact.text = known_contact
		left_scroll.scroll_vertical = 0
		select_topic(FINDS_ID)

	func chosen() -> Dictionary[String, bool]:
		var out: Dictionary[String, bool] = {}
		for part: String in ticks:
			out[part] = ticks[part].button_pressed
		return out

	func apply_scale(body_px: int, head_px: int, text_colour: Color) -> void:
		intro_label.add_theme_font_size_override("font_size", body_px)
		explanation_title.add_theme_font_size_override("font_size", head_px)
		explanation_body.add_theme_font_size_override("font_size", body_px)
		table.set_words(body_px, text_colour)
		for part: String in ticks:
			if not part in table.sends:
				ticks[part].add_theme_font_size_override("font_size", body_px)
		for id: String in topic_buttons:
			topic_buttons[id].add_theme_font_size_override("font_size", head_px if id == FINDS_ID else body_px)
		for label: Label in _headings:
			label.add_theme_font_size_override("font_size", head_px)


var choose: Callable = Callable()
var answered: Callable = Callable()
var contact_given: Callable = Callable()
var examine: Callable = Callable()
var pane := ConsentPane.new(true, false)
var table: ShareTable
var ticks: Dictionary[String, CheckBox]
var contact: LineEdit
var nothing_button: Button = null
var everything_button: Button = null


func _init() -> void:
	title = TITLE
	exclusive = false
	table = pane.table
	ticks = pane.ticks
	contact = pane.contact
	pane.custom_minimum_size = Vector2(0.0, PANE_HEIGHT)
	add_child(pane)
	ok_button_text = CHOSEN
	nothing_button = add_button(NOTHING)
	everything_button = add_button(EVERYTHING)
	nothing_button.pressed.connect(_choose_all.bind(false))
	everything_button.pressed.connect(_choose_all.bind(true))
	confirmed.connect(_give)
	canceled.connect(_closed)


static func all_of(on: bool) -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	for part: String in FindsShare.PARTS:
		out[part] = on
	return out


static func default_shares() -> Dictionary[String, bool]:
	return all_of(true)


func select_topic(id: String) -> void:
	pane.select_topic(id)


func open(shares: Dictionary[String, bool], known_contact: String = "", examined: Dictionary[String, bool] = {}) -> void:
	pane.apply_state(shares, known_contact, examined)
	if is_inside_tree():
		WindowPlace.popup(self, Vector2i(DIALOG_WIDTH, 0), "DataProgramDialog")


func close() -> void:
	hide()
	_closed()


func chosen() -> Dictionary[String, bool]:
	return pane.chosen()


func _choose_all(on: bool) -> void:
	for part: String in ticks:
		ticks[part].button_pressed = on
	hide()
	_give()


func _give() -> void:
	if contact_given.is_valid():
		contact_given.call(contact.text.strip_edges() if ticks[FindsShare.TICKETS].button_pressed else "")
	if choose.is_valid():
		choose.call(chosen())
	if examine.is_valid():
		examine.call(table.examined())
	_closed()


func _closed() -> void:
	if answered.is_valid():
		answered.call()
