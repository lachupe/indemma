class_name DataProgramDialog
extends AcceptDialog

const TITLE: String = "Data collection program"
const MENU_WORDS: String = "Data collection program…"
const INTRO: String = ("Indemma grows with what its players find. You decide what you share: tick what you like, or nothing. " +
	"You can change it at any time under Settings, Profiles & Data, Data collection program.")
const FINDS_TITLE: String = "What I discover"
const FINDS_ID: String = "finds"
const FINDS_WORDS: String = ("Send: when you look at one, what MUME writes about it goes to the project, with the room's number, the time and Indemma's version. " +
	"For an item also its name and where it is worn, for a room its text where our map differs, for a missing room also where its exits lead. " +
	"Never your character's name.\n" +
	"Example: \"A little dog is less than two feet in length…\", seen in room 643920.\n" +
	"Examine: Indemma examines new ones by itself, as if you had typed it. Never players, and not during fights. It stays off until you tick it here, " +
	"and Share everything does not tick it.\n" +
	"The eye at the top right holds the same switches.")
const TICKETS_WORDS: String = ("Sent only when you write one with #createticket: your words, the rooms, your character's name, Indemma's version and a contact, if you give one on the settings page.\n" +
	"A bug report also carries the game's recent errors and your system, for example \"Linux, 32 GB, Radeon 780M\".\n" +
	"A picture of your whole screen goes along only if you allow it. Your chat can be read in it.\n" +
	"An AI service reads the ticket and the picture. Accepted tickets are public at github.com/lachupe/indemma: your words, the rooms, a " +
	"description of the picture, the first 8 signs of your installation's random number and, in a bug report, the errors and your system. " +
	"Not public: the picture, your character's name and your contact, unless you write or show them.")
const LOOK_WORDS: String = ("Sent: the avatar of the character you play and a scrambled form of its name, no place and no time.\n" +
	"Example: \"dwarf with a red beard\" and \"9f3c07…\" in place of the name.\n" +
	"Players who share theirs see you with your avatar, and you see them with theirs. Someone who knows or guesses your character's name can check it against the list.")
const WHERE: String = ("Where it goes\n" +
	"To the Indemma project's server at Cloudflare, under a random number for this installation. The server keeps a scrambled form of your " +
	"internet address for about two days, against abuse. The project keeps the rest with no time limit. What you discover can become part of the game for everyone.")
const STOP: String = ("If you change your mind\n" +
	"Untick it under Settings, Profiles & Data, Data collection program. What still waits to be sent is deleted, and your avatar is taken off the server. " +
	"What was already sent stays until you ask us in a ticket to delete it. A public ticket may stay in the history of our pages.")
const PRIVATE: String = ("What stays on your computer\n" +
	"Your password, the players you meet and what you say or hear are never sent, unless they show in a picture you allow.\n" +
	"While you share anything, Capture in Settings › Profiles & Data can keep a log of your play on this computer, up to 1 GB, chat and tells included. It is never sent.\n" +
	"A performance report goes only when you choose Send report and confirm it, whatever you ticked.")
const CHOICES: Array[Array] = [
	[FindsShare.TICKETS, "Share my tickets and bug reports", TICKETS_WORDS],
	[FindsShare.LOOK, "Share my avatar with other players", LOOK_WORDS],
]
const FACTS: Array[String] = [WHERE, STOP, PRIVATE]
const NOTHING: String = "Share nothing"
const EVERYTHING: String = "Share everything"
const CHOSEN: String = "Share what I ticked"
const WORDS_HEIGHT: float = 460.0
const CONTACT_ASK: String = "How can we reach you about your tickets? (optional)"
const CONTACT_HINT: String = "Discord name, email or MUME character name"
const CONTACT_PROMISE: String = "Only the Indemma project sees it. It is not published, and you can change or clear it here at any time."
const CONTACT_LIMIT: int = 80

var choose: Callable = Callable()
var answered: Callable = Callable()
var contact_given: Callable = Callable()
var examine: Callable = Callable()
var table := ShareTable.new()
var scroll := ScrollContainer.new()
var ticks: Dictionary[String, CheckBox] = {}
var contact := LineEdit.new()
var nothing_button: Button = null
var everything_button: Button = null
var _wrapped: Array[Label] = []

func _init() -> void:
	title = TITLE
	exclusive = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(580.0, WORDS_HEIGHT)
	scroll.add_child(column)
	add_child(scroll)
	_say(column, INTRO)
	column.add_child(HudStyle.rule())
	column.add_child(HudStyle.text(FINDS_TITLE, HudStyle.BODY_SIZE, &"accent"))
	column.add_child(table)
	ticks.merge(table.sends)
	_say(column, FINDS_WORDS)
	for choice: Array in CHOICES:
		var part: String = choice[0]
		var tick := CheckBox.new()
		tick.name = part.capitalize()
		tick.text = choice[1]
		column.add_child(HudStyle.rule())
		column.add_child(tick)
		ticks[part] = tick
		var words: String = choice[2]
		_say(column, words)
		if part == FindsShare.TICKETS:
			_say(column, CONTACT_ASK)
			contact.name = "Contact"
			contact.placeholder_text = CONTACT_HINT
			contact.max_length = CONTACT_LIMIT
			column.add_child(contact)
			_say(column, CONTACT_PROMISE)
			tick.toggled.connect(func(on: bool) -> void: contact.editable = on)
	column.add_child(HudStyle.rule())
	for fact: String in FACTS:
		column.add_child(HudStyle.text(fact.get_slice("\n", 0), HudStyle.BODY_SIZE, &"accent"))
		_say(column, fact.substr(fact.find("\n") + 1))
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

func open(shares: Dictionary[String, bool], known_contact: String = "", examined: Dictionary[String, bool] = {}) -> void:
	for part: String in ticks:
		ticks[part].button_pressed = shares.get(part, false)
	table.show_examined(examined)
	contact.editable = ticks[FindsShare.TICKETS].button_pressed
	contact.text = known_contact
	scroll.scroll_vertical = 0
	for label: Label in _wrapped:
		label.reset_size()
		label.update_minimum_size()
	if is_inside_tree():
		WindowPlace.popup(self, Vector2i(620, 0), "DataProgramDialog")

func close() -> void:
	hide()
	_closed()

func chosen() -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	for part: String in ticks:
		out[part] = ticks[part].button_pressed
	return out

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

func _say(column: VBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 560.0
	column.add_child(label)
	_wrapped.append(label)
