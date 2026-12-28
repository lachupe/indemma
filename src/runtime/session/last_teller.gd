class_name LastTeller
extends RefCounted

enum Source { MARKUP, CHANNEL, GROUP, LOG, SENT }
enum Tier { SEEN = 1, TELL = 2 }

const DIRECT: String = "comm.tell"
const GROUP: String = "comm.gtell"
const COPY_WINDOW: float = 2.0
const MAX_RECENT: int = 64
const MAX_CANDIDATES: int = 512
const CHANNELS: PackedStringArray = ["tells", "tell"]
const GROUP_CHANNELS: PackedStringArray = ["group", "gtell"]
const SPEECH_CHANNELS: PackedStringArray = ["room", "narrate", "song", "yell", "pray", "group"]
const SPEECH_VERBS: PackedStringArray = [" says", " narrates", " sings", " yells", " shouts", " prays"]
const UNSEEN: PackedStringArray = ["someone", "something"]
const TELLS_GROUP: String = " tells the group"
const OWN_GROUP_TELL: String = "You tell the group"
const ARTICLES: PackedStringArray = ["a", "an", "the", "some"]

class Candidate:
	var name: String
	var tier: int
	var sequence: int

class Candidates:
	var _entries: Dictionary[String, Candidate] = {}
	var _sequence: int = 0

	func note(named: String, tier: int, own_name: String = "") -> void:
		var clean: String = LastTeller.teller(named)
		if clean.is_empty():
			return
		var key: String = clean.to_lower()
		if not own_name.is_empty() and key == own_name.strip_edges().to_lower():
			return
		_sequence += 1
		if _entries.has(key):
			var existing: Candidate = _entries[key]
			if tier < existing.tier:
				return
			existing.name = clean
			existing.tier = tier
			existing.sequence = _sequence
			return
		var entry := Candidate.new()
		entry.name = clean
		entry.tier = tier
		entry.sequence = _sequence
		_entries[key] = entry
		_trim()

	func ranked(own_name: String = "") -> PackedStringArray:
		var skip: String = own_name.strip_edges().to_lower()
		var list: Array[Candidate] = []
		for key: String in _entries:
			if not skip.is_empty() and key == skip:
				continue
			list.append(_entries[key])
		list.sort_custom(func(a: Candidate, b: Candidate) -> bool:
			if a.tier != b.tier:
				return a.tier > b.tier
			return a.sequence > b.sequence)
		var out: PackedStringArray = []
		for entry: Candidate in list:
			out.append(entry.name)
		return out

	func clear() -> void:
		_entries.clear()
		_sequence = 0

	func _trim() -> void:
		while _entries.size() > MAX_CANDIDATES:
			var worst_key: String = ""
			var worst_tier: int = 999
			var worst_seq: int = 2147483647
			for key: String in _entries:
				var entry: Candidate = _entries[key]
				if entry.tier < worst_tier or (entry.tier == worst_tier and entry.sequence < worst_seq):
					worst_key = key
					worst_tier = entry.tier
					worst_seq = entry.sequence
			if worst_key.is_empty():
				return
			_entries.erase(worst_key)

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

static func sent_tell_target(command: String) -> String:
	var trimmed: String = command.strip_edges()
	var parts: PackedStringArray = trimmed.replace("\t", " ").split(" ", false)
	if parts.size() < 3 or parts[0].to_lower() != "tell":
		return ""
	var target: String = parts[1].strip_edges()
	if target.to_lower() in ["group", "the", "your", "you"]:
		return ""
	return teller(target)

static func sent_from_speech(element: Dictionary) -> String:
	if XmlStream.tag(element).to_lower() not in CHANNELS:
		return ""
	var line: String = AnsiText.plain(XmlStream.text(element)).strip_edges()
	if is_group_tell(line):
		return ""
	return teller(CommsFeed.addressee_of(line))

static func sent_from_channel(payload: Dictionary) -> String:
	var channel: String = str(payload.get("channel", "")).to_lower()
	if channel not in CHANNELS:
		return ""
	var line: String = AnsiText.plain(str(payload.get("text", ""))).strip_edges()
	if is_group_tell(line):
		return ""
	var talker: String = str(payload.get("talker", "")).strip_edges().to_lower()
	if talker != "you" and not line.to_lower().begins_with("you "):
		return ""
	var dest: String = AnsiText.plain(str(payload.get("destination", ""))).strip_edges()
	if not dest.is_empty() and dest.to_lower() not in CommsFeed.GROUP_DESTINATIONS:
		return teller(dest)
	return teller(CommsFeed.addressee_of(line))

static func is_speech(channel: String) -> bool:
	return channel not in CommsFeed.EMOTE_TAGS and str(CommsFeed.TAG_TO_CHANNEL.get(channel, "")) in SPEECH_CHANNELS

static func speaker_from_speech(element: Dictionary) -> String:
	if not is_speech(XmlStream.tag(element).to_lower()):
		return ""
	if not XmlStream.find_tag(element, Protocol.XML_TAG_ENEMY).is_empty():
		return ""
	var line: String = AnsiText.plain(XmlStream.text(element)).strip_edges()
	if line.begins_with("You "):
		return ""
	var children: Variant = element.get("children", [])
	if children is Array:
		for child: Variant in children:
			if child is Dictionary and XmlStream.tag(child) in [Protocol.XML_TAG_CHARACTER, Protocol.XML_TAG_PLAYER]:
				var named: String = AnsiText.plain(XmlStream.text(child)).strip_edges()
				if not named.is_empty() and line.begins_with(named):
					return speaker(named)
	return speaker_from_line(line)

static func speaker_from_channel(payload: Dictionary) -> String:
	if not is_speech(str(payload.get("channel", "")).to_lower()):
		return ""
	var line: String = AnsiText.plain(str(payload.get("text", ""))).strip_edges()
	if line.begins_with("You "):
		return ""
	var talker: String = AnsiText.plain(str(payload.get("talker", ""))).strip_edges()
	return speaker_from_line(line) if talker.is_empty() else speaker(talker)

static func speaker_from_line(line: String) -> String:
	var plain: String = AnsiText.plain(line).strip_edges()
	var at: int = -1
	for verb: String in SPEECH_VERBS:
		var found: int = plain.find(verb)
		if found > 0 and (at < 0 or found < at):
			at = found
	return speaker(plain.left(at)) if at > 0 else ""

static func speaker(named: String) -> String:
	var bare: String = named.strip_edges()
	if bare.begins_with("*") or bare.contains(" ") or bare.to_lower() in UNSEEN:
		return ""
	return teller(bare)

static func same_side_room_player(mob: Dictionary) -> String:
	if not RoomChars.is_player(mob):
		return ""
	if RoomChars.kind(mob) == RoomChars.TYPE_ENEMY:
		return ""
	var raw: String = str(mob.get("name", "")).strip_edges().trim_prefix("*").trim_suffix("*").strip_edges()
	if raw.is_empty() or raw.contains(" "):
		return ""
	return teller(raw)

static func same_side_group_player(member: Dictionary) -> String:
	if GroupState.is_npc(member) or GroupState.is_you(member):
		return ""
	var raw: String = str(member.get("name", "")).strip_edges().trim_prefix("*").trim_suffix("*").strip_edges()
	if raw.is_empty() or raw.contains(" "):
		return ""
	return teller(raw)

static func teller(named: String) -> String:
	var bare: String = AnsiText.plain(named).strip_edges().trim_prefix("*").trim_suffix("*").strip_edges()
	var words: PackedStringArray = bare.split(" ", false)
	if words.is_empty() or words[0].to_lower() in ARTICLES or words[0].to_lower() == "you":
		return ""
	var word: String = ""
	for c: String in words[0]:
		if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or c.unicode_at(0) > 127:
			word += c
		elif not word.is_empty():
			break
	return word
