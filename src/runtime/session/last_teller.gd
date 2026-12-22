class_name LastTeller
extends RefCounted

enum Source { MARKUP, CHANNEL, GROUP, LOG, SENT }

const DIRECT: String = "comm.tell"
const GROUP: String = "comm.gtell"
const COPY_WINDOW: float = 2.0
const MAX_RECENT: int = 64
const CHANNELS: PackedStringArray = ["tells", "tell"]
const GROUP_CHANNELS: PackedStringArray = ["group", "gtell"]
const TELLS_GROUP: String = " tells the group"
const OWN_GROUP_TELL: String = "You tell the group"
const ARTICLES: PackedStringArray = ["a", "an", "the", "some"]

class Receipt:
	var kind: String
	var speaker: String
	var words: String
	var stamp: float
	var sources: Array[Source] = []

var _recent: Array[Receipt] = []

func first_copy(kind: String, speaker: String, words: String, source: Source, now: float) -> bool:
	while not _recent.is_empty() and now - _recent[0].stamp > COPY_WINDOW:
		_recent.pop_front()
	var said: String = comparable(words)
	for receipt: Receipt in _recent:
		if receipt.kind == kind and receipt.words == said and source not in receipt.sources and same_speaker(receipt.speaker, speaker):
			receipt.sources.append(source)
			if receipt.speaker.is_empty():
				receipt.speaker = speaker
			return false
	var fresh := Receipt.new()
	fresh.kind = kind
	fresh.speaker = speaker
	fresh.words = said
	fresh.stamp = now
	fresh.sources.append(source)
	_recent.append(fresh)
	if _recent.size() > MAX_RECENT:
		_recent.pop_front()
	return true

static func comparable(words: String) -> String:
	return " ".join(AnsiText.folded(words).replace("\r", "").replace("\n", " ").replace("\t", " ").split(" ", false))

static func same_speaker(one: String, other: String) -> bool:
	var first: String = one.to_lower()
	var second: String = other.to_lower()
	if first == second:
		return true
	return "you" not in [first, second] and (first.is_empty() or second.is_empty())

func forget() -> void:
	_recent.clear()

static func is_group_tell(line: String) -> bool:
	var plain: String = AnsiText.folded(line).strip_edges()
	var head: String = plain.left(maxi(plain.find(" '"), 0))
	return head == OWN_GROUP_TELL or head.ends_with(TELLS_GROUP)

static func kind_of(channel: String, line: String) -> String:
	if channel in GROUP_CHANNELS:
		return GROUP
	if channel in CHANNELS:
		return GROUP if is_group_tell(line) else DIRECT
	return ""

static func from_speech(element: Dictionary, kind: String = DIRECT) -> String:
	var line: String = AnsiText.plain(XmlStream.text(element)).strip_edges()
	if kind_of(XmlStream.tag(element), line) != kind:
		return ""
	if line.begins_with("You "):
		return ""
	var children: Variant = element.get("children", [])
	if not children is Array:
		return ""
	for child: Variant in children:
		if child is Dictionary and XmlStream.tag(child) in [Protocol.XML_TAG_CHARACTER, Protocol.XML_TAG_PLAYER]:
			var named: String = AnsiText.plain(XmlStream.text(child)).strip_edges()
			return teller(named) if not named.is_empty() and line.begins_with(named) else ""
	return ""

static func from_channel(payload: Dictionary, kind: String = DIRECT) -> String:
	var line: String = AnsiText.plain(str(payload.get("text", ""))).strip_edges()
	if kind_of(str(payload.get("channel", "")).to_lower(), line) != kind or line.begins_with("You "):
		return ""
	return teller(str(payload.get("talker", "")).strip_edges())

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
