class_name ViewedTexts
extends RefCounted

# MUME's viewer, as MMapper hands it on (the spec's section 34.5, FIX.847): with `change viewer external` MUME sends each
# viewed text whole (`view <n>` at a board, `help -v <topic>`, a book or a mail read with `view`, `view` of a map) as
# GMCP MUME.Client.View, and while this client drives and subscribes to MMapper.View, MMapper opens no window of its own
# and passes the text on as
#
#     MMapper.View.Text            title, text (MMapper writes "View text..." where MUME gave no title)
#
# This is the one reader of it (docs/contracts/facts.json, "view.text"). Every text is announced whole, once, in the order
# it came (`viewed`): the session writes it into the Transcript under its title (ConsolePanel.write_viewed()), so that
# nothing MUME showed is lost, and the long-text reader of FEAT.467 opens it from the same signal once it exists. Nothing
# is cut here: a text too big for the link is the decoder's to drop (LinkLimits.MAX_MESSAGE_BYTES), and the Transcript's
# scrollback is its own. Before 2026-12-03 TradeState kept the last one as a stub and nothing showed it.
#
# tests/viewed_texts_smoke.gd

## A viewed text, whole: its header (`title`, or HEADER where it came without one) and its text as MUME sent it.
signal viewed(title: String, text: String)

## The header of a text that came without a title.
const HEADER: String = "Viewed text"

## The last text, {title, text}; {} before any and after forget().
var last: Dictionary = {}
## How many came this session.
var count: int = 0

func listen(link: Object) -> void:
	PackageRouter.of(link).on(Protocol.MMAPPER_VIEW_TEXT, receive)

func receive(package: String, payload: Variant) -> void:
	if package != Protocol.MMAPPER_VIEW_TEXT:
		return
	var fields: Dictionary = payload if payload is Dictionary else {}
	var title: String = str(fields.get("title", "")).strip_edges()
	last = {"title": title if not title.is_empty() else HEADER, "text": str(fields.get("text", ""))}
	count += 1
	viewed.emit(last["title"], last["text"])

func forget() -> void:
	last = {}
