class_name LastTeller
extends RefCounted

# Who last told the player something (FEAT.41; the user's Powwow `te`, 2026-10-15): the variable $tell, set as each
# tell comes in, so that the Core profile's `#alias te=tell $tell $0` and Alt+R (the Prompted binding labelled
# "tell <name>:", data/profiles/default/bindings.txt) answer them.
#
# Two of MUME's own structured sources name the teller; neither is the client reading MUME's prose:
#   - GMCP Comm.Channel.Text on the "tells" channel (Comm.Channel.List names it so), whose `talker` is who spoke;
#   - MUME's XML markup of the tell (MMapper.Xml.Element, tag "tell"), whose <character> child names them:
#       {"tag": "tell", "children": [{"tag": "character", "text": "Kili"}], "text": "Kili tells you 'hi'"}
# MUME marks a keeper's quote up as a tell as well ("The innkeeper tells you 'It will cost you ...'", a live capture of
# 2026-10-11): a talker named with an article is a mob and is left alone, as is the player's own ("You tell ...").
# MMapper's MMapper.Log.Line tags the line comm.tell but carries no name, so it is not read here.
#
# MUME's own `reply` is the boards' (storage/logs-survey: the 2006 board news "If you reply to a message on a board,
# you can now automatically quote ... > reply quoted 1234"), not an answer to a tell; so Alt+R tells $tell.

const VAR_NAME: String = "tell"
## Comm.Channel.List's name for the channel of tells.
const CHANNELS: PackedStringArray = ["tells", "tell"]
const ARTICLES: PackedStringArray = ["a", "an", "the", "some"]

## The teller of a tell the player received, from MUME's markup of it (XmlStream.speech_heard); "" for anything else.
static func from_speech(element: Dictionary) -> String:
	if XmlStream.tag(element) != "tell":
		return ""
	var line: String = AnsiText.plain(XmlStream.text(element)).strip_edges()
	if line.begins_with("You "):
		return ""
	var children: Variant = element.get("children", [])
	if not children is Array:
		return ""
	for child: Variant in children:
		if child is Dictionary and XmlStream.tag(child) in [Protocol.XML_TAG_CHARACTER, Protocol.XML_TAG_PLAYER]:
			var named: String = AnsiText.plain(XmlStream.text(child)).strip_edges()
			# The talker stands first in a tell the player received; a mob's has its article before it.
			return teller(named) if not named.is_empty() and line.begins_with(named) else ""
	return ""

## The teller of a GMCP Comm.Channel.Text on the channel of tells; "" for any other channel or the player's own.
static func from_channel(payload: Dictionary) -> String:
	if not str(payload.get("channel", "")).to_lower() in CHANNELS:
		return ""
	if AnsiText.plain(str(payload.get("text", ""))).strip_edges().begins_with("You "):
		return ""
	return teller(AnsiText.plain(str(payload.get("talker", ""))).strip_edges())

## The word `tell` takes for a talker: the first run of letters of the name; "" for nobody, the player or a mob.
static func teller(named: String) -> String:
	var words: PackedStringArray = named.split(" ", false)
	if words.is_empty() or words[0].to_lower() in ARTICLES or words[0].to_lower() == "you":
		return ""
	var word: String = ""
	for c: String in words[0]:
		if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or c.unicode_at(0) > 127:
			word += c
		elif not word.is_empty():
			break
	return word
