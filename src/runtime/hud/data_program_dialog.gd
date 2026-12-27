class_name DataProgramDialog
extends AcceptDialog

const TITLE: String = "Data collection program"
const MENU_WORDS: String = "Data collection program…"
const ASK: String = "Please, participate in our data collection program."
const SENT: String = ("What is sent\n" +
	"Indemma's map is built from what players find. If you join, this install sends to the Indemma project:\n" +
	"  • the map requests you file with #createticket: your words, the rooms they are about and the map's version;\n" +
	"  • if you allow it (asked each time, or Always), a picture of your whole screen as it was when you typed " +
	"#createticket, your windows, chat and log text included;\n" +
	"  • a bug ticket, once you file one, also carries the game's errors and warnings before it (with the script file and " +
	"line), the game's and the setup's versions, and your system: operating system, processor, memory, display server, " +
	"screen and window size and scale, graphics card, its driver and API version, and the renderer; no user or computer " +
	"name, folders or addresses of your computer;\n" +
	"  • the items, exits and mobs this install learns as you play, with the version of the data they add to;\n" +
	"  • with each map request and bug ticket, your character's name, the client's version and, if you gave one, your " +
	"contact for questions.")
const WHEN: String = ("When\n" +
	"Nothing is sent before you join, and you can leave at any time in Settings › Profiles & Data.")
const PRIVATE: String = ("What stays private\n" +
	"It never sends your password, or anything you type other than the words of your requests and tickets and the contact you give. " +
	"What you say or hear in the game leaves this computer only as far as it shows in a picture you allowed.")
const CONTACT_ASK: String = "How can we reach you with questions or feedback about your requests? (optional)"
const CONTACT_HINT: String = "Discord name, email or MUME character name"
const CONTACT_PROMISE: String = "Only the Indemma project sees it. It is never published, and you can change or clear it here at any time."
const CONTACT_LIMIT: int = 80
const IN: String = "You are in the program. Thank you!"
## While in: how to opt out (the user, 2026-12-02: "why leave? There should be an option to opt-out from the data
## capture"): the button says Opt out, and this line says what it does.
const OPT_OUT_LINE: String = "To opt out of data collection, press Opt out below: nothing more is sent from this install."
const OPT_OUT_WORD: String = "Opt out"
const OUT: String = "You are not in the program."

## Called with true for Join, false for Opt out; Not now and Save and stay in call `answered`.
var choose: Callable = Callable()
## Called once the dialog is closed by any button (FindsShare remembers that the banner was shown).
var answered: Callable = Callable()
var contact_given: Callable = Callable()
var words := Label.new()
var contact := LineEdit.new()
var _wrapped: Array[Label] = []
var _joined: bool = false
var _not_now: Button = null

func _init() -> void:
	title = TITLE
	exclusive = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.add_child(words)
	var ask := Label.new()
	ask.text = CONTACT_ASK
	column.add_child(ask)
	contact.name = "Contact"
	contact.placeholder_text = CONTACT_HINT
	contact.max_length = CONTACT_LIMIT
	column.add_child(contact)
	var promise := Label.new()
	promise.text = CONTACT_PROMISE
	column.add_child(promise)
	_wrapped = [words, ask, promise]
	for label: Label in _wrapped:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 580.0
	add_child(column)
	_not_now = add_cancel_button("Not now")
	confirmed.connect(func() -> void:
		_give_contact("" if _joined else contact.text)
		if choose.is_valid():
			choose.call(not _joined)
		_closed())
	canceled.connect(func() -> void:
		if _joined:
			_give_contact(contact.text)
		_closed())

## Shows the program's words and the button the state calls for: Join while out, Opt out while in.
func open(joined: bool, known_contact: String = "") -> void:
	_joined = joined
	contact.text = known_contact
	words.text = "%s\n\n%s\n\n%s\n\n%s" % [IN if joined else OUT + " " + ASK, SENT, WHEN, PRIVATE]
	if joined:
		words.text += "\n\n" + OPT_OUT_LINE
	ok_button_text = OPT_OUT_WORD if joined else "Join"
	_not_now.text = "Save and stay in" if joined else "Not now"
	for label: Label in _wrapped:
		label.reset_size()
		label.update_minimum_size()
	if is_inside_tree():
		WindowPlace.popup(self, Vector2i(620, 0), "DataProgramDialog")

func close() -> void:
	hide()
	_closed()

func _give_contact(text: String) -> void:
	if contact_given.is_valid():
		contact_given.call(text.strip_edges())

func _closed() -> void:
	if answered.is_valid():
		answered.call()
