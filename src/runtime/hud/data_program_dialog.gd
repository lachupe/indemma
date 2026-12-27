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
	"  • with each map request and bug ticket, your character's name and the client's version.")
const WHEN: String = ("When\n" +
	"Nothing is sent before you join, and you can leave at any time in Settings › Profiles & Data.")
const PRIVATE: String = ("What stays private\n" +
	"It never sends your password, or anything you type other than the words of your requests and tickets. " +
	"What you say or hear in the game leaves this computer only as far as it shows in a picture you allowed.")
const IN: String = "You are in the program. Thank you!"
## While in: how to opt out (the user, 2026-12-02: "why leave? There should be an option to opt-out from the data
## capture"): the button says Opt out, and this line says what it does.
const OPT_OUT_LINE: String = "To opt out of data collection, press Opt out below: nothing more is sent from this install."
const OPT_OUT_WORD: String = "Opt out"
const OUT: String = "You are not in the program."

## Called with true for Join, false for Opt out; Not now and Stay in call `answered` with nothing changed.
var choose: Callable = Callable()
## Called once the dialog is closed by any button (FindsShare remembers that the banner was shown).
var answered: Callable = Callable()
var _joined: bool = false
var _not_now: Button = null

func _init() -> void:
	title = TITLE
	dialog_autowrap = true
	exclusive = false
	_not_now = add_cancel_button("Not now")
	confirmed.connect(func() -> void:
		if choose.is_valid():
			choose.call(not _joined)
		_closed())
	canceled.connect(_closed)

## Shows the program's words and the button the state calls for: Join while out, Opt out while in.
func open(joined: bool) -> void:
	_joined = joined
	dialog_text = "%s\n\n%s\n\n%s\n\n%s" % [IN if joined else OUT + " " + ASK, SENT, WHEN, PRIVATE]
	if joined:
		dialog_text += "\n\n" + OPT_OUT_LINE
	ok_button_text = OPT_OUT_WORD if joined else "Join"
	_not_now.text = "Stay in" if joined else "Not now"
	if is_inside_tree():
		WindowPlace.popup(self, Vector2i(620, 0), "DataProgramDialog")

func close() -> void:
	hide()
	_closed()

func _closed() -> void:
	if answered.is_valid():
		answered.call()
