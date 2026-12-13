class_name MapRequestsPage
extends AcceptDialog

# The guide's page on map requests (FEAT.463; the user, 2026-12-02: "Add wizard page explaining how it works"). The
# newcomer guide itself (FEAT.442: a wizard on the logo screen, pages with an illustration) is not built yet; this is its
# first page, a plain window with the page's words, opened from Game › How map requests work…. When FEAT.442 builds the
# wizard it takes this page's words in as one of its pages.
#
# The words say what the request path does (the report flag and `#createticket`: SessionController.create_ticket(),
# MapeditRequest, FindsShare); they own none of it.

const TITLE: String = "Map requests"
const MENU_WORDS: String = "How map requests work…"
const WHAT: String = ("What a map request is\n" +
	"A map request tells the Indemma project that something in the 3D world is wrong or missing. " +
	"It is about the room you stand in or look at. Say in a few words what is wrong: a wall in the way, " +
	"a missing door, a house that should be a hall.")
const HOW: String = ("How to file one\n" +
	"Press the flag at the top right, beside the magnifier, and type what is wrong. " +
	"Or type #createticket and your words on the command line. Both do the same.")
const WHERE: String = ("Where it goes\n" +
	"A request goes only to the Indemma project, and only while you are in the data collection program " +
	"(Game › Data collection program…). Out of it, you are asked to join first.")
const PICTURE: String = ("The picture\n" +
	"You may add a picture of the 3D view as it was when you filed it. It shows no windows, chat or log text. " +
	"You are asked each time, or choose Always or Never in Settings › Profiles & Data.")
const OUTBOX: String = ("When it is sent\n" +
	"The request waits in an outbox on this computer and is sent soon after. " +
	"If you are offline, it waits and is sent later. If sending fails, the log says why.")

func _init() -> void:
	title = TITLE
	dialog_autowrap = true
	exclusive = false
	dialog_text = text()

## The page's words, its parts in order.
static func text() -> String:
	return "\n\n".join(PackedStringArray([WHAT, HOW, WHERE, PICTURE, OUTBOX]))

func open() -> void:
	if is_inside_tree():
		WindowPlace.popup(self, Vector2i(560, 0))
