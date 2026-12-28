class_name DataProgramDialog
extends AcceptDialog

const TITLE: String = "Data collection program"
const MENU_WORDS: String = "Data collection program…"
const ASK: String = "Please, participate in our data collection program."
const ICONS: String = ("The two icons\n" +
	"Two icons at the top right work only once you join. A click on one opens its menu: on or off, and what it may do.\n" +
	"  • Capture (the dot) keeps a log of your play on this computer, up to 1 GB: MUME's text, chat and tells included, " +
	"the commands you send and the game data. It is not sent anywhere. Your password is never written.\n" +
	"  • Auto-examine (the eye) looks by itself at exits, doors, creatures and things Indemma has no description of. " +
	"Example: it sends \"examine chest\". It never looks at players, and it waits during fights and while an enemy player is near.")
const SENT: String = ("What is sent\n" +
	"  • What you learn as you play: descriptions of creatures, items and exits, with the number of the room and the day, " +
	"without your character's name, with Indemma's version and the time. Example: \"A little dog is less than two feet in length…\", seen in room 643920.\n" +
	"  • Rooms you walk through whose name, description, area or terrain differ from our map, or that our map lacks, with " +
	"the exits you saw there. Example: room 643920 is now called \"A Burnt Yard\".\n" +
	"  • The avatar you chose for the character you play, with a scrambled form of its name, so that other players who joined " +
	"see you with it. The name cannot be read from it, but who knows your name can check it. It does not say when or where you " +
	"play. In return Indemma fetches the whole list, so our server never learns whom you meet.\n" +
	"  • Requests you write with #createticket: your words, the rooms, your character's name, Indemma's version and your " +
	"contact if you gave one. Example: \"The bridge should be north of the inn.\"\n" +
	"  • A picture of your whole screen with a request, only if you allow it. Your chat can be read in it.\n" +
	"  • With a bug ticket also the game's errors, versions, screen size and scale, and your system: operating system, " +
	"processor, memory, graphics card and driver. Example: \"Linux, 32 GB, Radeon 780M\". No user or computer name, " +
	"folder or address of your computer.\n" +
	"  • A performance report, only when you choose Send report. It asks each time and works without joining.")
const WHERE: String = ("Where it goes, and who can read it\n" +
	"  • It goes to the Indemma project's server, which runs at Cloudflare, under a random number for this installation. " +
	"To stop abuse the server keeps a scrambled form of your internet address for about two days.\n" +
	"  • The project then keeps it on its own computers, with no time limit.\n" +
	"  • Accepted requests become public tickets at github.com/lachupe/indemma: your words, the rooms, a short form of the " +
	"random number and a written description of your picture. The picture itself, your character's name and your contact " +
	"are not added, but a name you write or show in the picture can appear.\n" +
	"  • An AI service reads your request and picture to help with the work.\n" +
	"  • What you learned about creatures, items, exits and rooms is checked and can become part of the game for everyone.")
const WHEN: String = ("When\n" +
	"Nothing in this list is sent before you join, except a performance report you confirm yourself. You can leave at any time " +
	"in Settings › Profiles & Data: both icons stop, what still waits to be sent is deleted, and your avatar is taken off our server. The logs on your computer stay until you delete them. Everything else that was sent stays with the " +
	"project; ask us with a request to delete it. A public ticket may stay in the history of the project's pages.")
const PRIVATE: String = ("What stays private\n" +
	"Without joining, all of this stays on your computer: what you looked at yourself and rooms our map lacks.\n" +
	"Always only on your computer: the races of players you met and the game's own log.\n" +
	"Never sent: your password, your log, the players you met, and what you say or hear, unless it shows in a picture you allowed.")
## The page's parts in reading order, each a heading and its words; the guide shows the same.
const PARTS: Array[String] = [ICONS, SENT, WHERE, WHEN, PRIVATE]
const WORDS_HEIGHT: float = 300.0
const CONTACT_ASK: String = "How can we reach you with questions or feedback about your requests? (optional)"
const CONTACT_HINT: String = "Discord name, email or MUME character name"
const CONTACT_PROMISE: String = "Only the Indemma project sees it. It is not published, and you can change or clear it here at any time."
const CONTACT_LIMIT: int = 80
const IN: String = "You are in the program. Thank you!"
## While in: how to opt out (the user, 2026-12-02: "why leave? There should be an option to opt-out from the data
## capture"): the button says Opt out, and this line says what it does.
const OPT_OUT_LINE: String = "To opt out of data collection, press Opt out below: both icons stop, what waits to be sent is deleted, and your avatar is taken off our server."
const OPT_OUT_WORD: String = "Opt out"
const OUT: String = "You are not in the program."

## Called with true for Join, false for Opt out; Not now and Save and stay in call `answered`.
var choose: Callable = Callable()
## Called once the dialog is closed by any button (FindsShare remembers that the banner was shown).
var answered: Callable = Callable()
var contact_given: Callable = Callable()
var words := Label.new()
var scroll := ScrollContainer.new()
var contact := LineEdit.new()
var _wrapped: Array[Label] = []
var _joined: bool = false
var _not_now: Button = null

func _init() -> void:
	title = TITLE
	exclusive = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(600.0, WORDS_HEIGHT)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(words)
	column.add_child(scroll)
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
	words.text = "\n\n".join(PackedStringArray([IN if joined else OUT + " " + ASK] + PARTS))
	scroll.scroll_vertical = 0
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
