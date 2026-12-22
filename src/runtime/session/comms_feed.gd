class_name CommsFeed
extends Node

signal message_added(entry: Dictionary)
signal unread_changed(total: int, by_channel: Dictionary)
signal cleared
signal shown_changed(channels: PackedStringArray)

const CHANNELS: PackedStringArray = ["all", "tell", "group", "room", "narrate", "song", "yell", "pray", "watched"]
const CHANNEL_LABELS: Dictionary = {
	"all": "All",
	"tell": "Tells",
	"group": "Group",
	"room": "Room",
	"narrate": "Tales",
	"song": "Songs",
	"yell": "Yells",
	"pray": "Prayers",
	"watched": "Watched",
}
const SHOWN_CHANNELS: PackedStringArray = ["tell", "group", "room", "narrate", "song", "yell", "pray", "watched"]
const SHOWN_PREF: String = "comms_channels"
const CHANNEL_WORDS: Dictionary = {
	"tells": "tell", "tales": "narrate", "narrates": "narrate", "songs": "song", "sing": "song",
	"yells": "yell", "shout": "yell", "prayers": "pray", "prays": "pray", "say": "room", "watch": "watched",
}
const TAG_TO_CHANNEL: Dictionary = {
	"tell": "tell",
	"tells": "tell",
	"gtell": "group",
	"group": "group",
	"say": "room",
	"emote": "room",
	"social": "room",
	"narrate": "narrate",
	"song": "song",
	"yell": "yell",
	"shout": "yell",
	"pray": "pray",
	"says": "room",
	"emotes": "room",
	"socials": "room",
	"tales": "narrate",
	"narrates": "narrate",
	"songs": "song",
	"sings": "song",
	"yells": "yell",
	"shouts": "yell",
	"prayers": "pray",
	"prays": "pray",
	"whisper": "tell",
	"whispers": "tell",
	"question": "tell",
	"questions": "tell",
}
const EMOTE_TAGS: PackedStringArray = ["emote", "emotes", "social", "socials"]
const GROUP_DESTINATIONS: PackedStringArray = ["group", "the group", "your group"]
const COPY_WINDOW: float = 2.0
const COPY_REACH: int = 8

enum Source { MARKUP, CHANNEL, GROUP, WATCH, ECHO }

const KINDS: PackedStringArray = ["comm.tell", "comm.gtell", "comm.say", "comm.yell", "comm.shout", "comm.narrate",
	"comm.song", "comm.pray", "comm.emote", "comm.social", "comm.watched"]
const ROOM_KINDS: PackedStringArray = ["emote", "social"]

var reactions: Reactions
var feed := TextFeed.new()
var default_clock := SessionClock.new()
var clock: Callable = default_clock.wall:
	set(value):
		clock = value
		feed.clock = value

var shown: PackedStringArray = SHOWN_CHANNELS.duplicate()
var drawer_open: bool = false
var unread_by_channel: Dictionary = {}
var last_watched_speaker: String = ""
var last_tell_speaker: String = ""

class Heard:
	var source: Source
	var channel: String
	var tag: String
	var speaker: String = ""
	var words: String = ""
	var plain: String = ""
	var bbcode: String = ""
	var destination: String = ""
	var enemy: bool = false
	var emote: bool = false
	var self_spoken: bool = false

	func _init(from: Source, on_channel: String, with_tag: String) -> void:
		source = from
		channel = on_channel
		tag = with_tag

func _init(table: Reactions) -> void:
	name = "CommsFeed"
	reactions = table
	feed.clock = clock

func set_drawer_open(open: bool) -> void:
	drawer_open = open
	if open:
		unread_by_channel.clear()
		feed.mark_read()
		unread_changed.emit(0, {})

func total_unread() -> int:
	return feed.unread

func forget() -> void:
	unread_by_channel.clear()
	last_watched_speaker = ""
	last_tell_speaker = ""
	feed.clear()
	cleared.emit()
	unread_changed.emit(0, {})

func on_speech(element: Dictionary) -> void:
	var tag_name: String = XmlStream.tag(element).to_lower()
	var raw_text: String = XmlStream.text(element)
	var plain: String = AnsiText.strip(raw_text).replace("\r", "").strip_edges()
	if plain.is_empty():
		return
	var heard := Heard.new(Source.MARKUP, channel_of(tag_name, plain), tag_name)
	heard.plain = plain
	heard.self_spoken = _is_self_spoken(plain)
	heard.speaker = "" if heard.channel == "group" and heard.self_spoken else _speaker_from_element(element, plain)
	heard.emote = tag_name in EMOTE_TAGS
	heard.words = plain if heard.emote else spoken_words(plain)
	if _is_other_copy(heard):
		return
	heard.enemy = not XmlStream.find_tag(element, Protocol.XML_TAG_ENEMY).is_empty() \
		or tag_name == Protocol.XML_TAG_ENEMY
	heard.bbcode = AnsiText.coloured(AnsiText.trim(raw_text.replace("\r", "")))
	_record_entry(heard)

func on_group_tell_sent(text: String) -> void:
	_hear_group_tell(Source.ECHO, "you", text)

func on_group_tell(payload: Dictionary) -> void:
	var speaker: String = TypedRead.text(payload, "speaker").strip_edges()
	var text: String = TypedRead.text(payload, "text").replace("\r", "").strip_edges()
	_hear_group_tell(Source.GROUP, speaker, text)

func _hear_group_tell(source: Source, speaker: String, text: String) -> void:
	if text.is_empty():
		return
	var heard := Heard.new(source, "group", "group")
	heard.words = text
	heard.self_spoken = speaker.to_lower() == "you"
	if heard.self_spoken:
		heard.plain = "You tell the group '%s'" % text
	else:
		heard.speaker = speaker
		heard.plain = "%s tells the group '%s'" % [speaker if not speaker.is_empty() else "Someone", text]
	if _is_other_copy(heard):
		return
	heard.bbcode = AnsiText.escape(heard.plain)
	_record_entry(heard)

func on_channel_text(payload: Dictionary) -> void:
	var raw_chan: String = TypedRead.text(payload, "channel").to_lower()
	var channel: String = str(TAG_TO_CHANNEL.get(raw_chan, raw_chan))
	if not channel in CHANNELS or channel == "all":
		channel = "room"
	var talker: String = AnsiText.strip(TypedRead.text(payload, "talker")).strip_edges()
	var raw_text: String = AnsiText.trim(TypedRead.text(payload, "text").replace("\r", ""))
	var text: String = AnsiText.strip(raw_text).strip_edges()
	if text.is_empty():
		return
	var destination: String = AnsiText.strip(TypedRead.text(payload, "destination")).strip_edges()
	if channel == "tell" and (is_group_tell_line(text) or destination.to_lower() in GROUP_DESTINATIONS):
		channel = "group"
	var heard := Heard.new(Source.CHANNEL, channel, raw_chan)
	heard.self_spoken = talker.to_lower() == "you" or _is_self_spoken(text)
	heard.speaker = "" if channel == "group" and heard.self_spoken else _first_word_cleaned(talker)
	heard.emote = raw_chan in EMOTE_TAGS
	var whole_line: bool = heard.emote or _is_told_line(text, talker)
	heard.words = spoken_words(text) if whole_line and not heard.emote else text
	if _is_other_copy(heard):
		return
	var lead: String = "" if whole_line else "%s (%s): " % [talker if not talker.is_empty() else "Someone", raw_chan]
	heard.plain = lead + text
	heard.bbcode = AnsiText.escape(lead) + AnsiText.coloured(raw_text)
	heard.enemy = talker.begins_with("*")
	heard.destination = destination
	_record_entry(heard)

func on_watch_line(watch: String, entry: Dictionary) -> void:
	var raw_text: String = str(entry.get("text", entry.get("plain", "")))
	var plain: String = AnsiText.strip(raw_text).replace("\r", "").strip_edges()
	if plain.is_empty():
		return
	var heard := Heard.new(Source.WATCH, "watched", "watch")
	heard.speaker = watch.strip_edges()
	heard.words = plain
	heard.plain = plain
	heard.bbcode = AnsiText.coloured(AnsiText.trim(raw_text.replace("\r", "")))
	_record_entry(heard)

func on_placed(words: String) -> void:
	var heard := Heard.new(Source.WATCH, "watched", "reaction")
	heard.words = words
	heard.plain = words
	heard.bbcode = AnsiText.escape(words)
	_push(heard)

static func kind_of(channel: String, tag_name: String) -> String:
	var one: String = tag_name.trim_suffix("s")
	match channel:
		"group":
			return "comm.gtell"
		"yell":
			return "comm.shout" if one == "shout" else "comm.yell"
		"room":
			return "comm." + one if one in ROOM_KINDS else "comm.say"
	return "comm." + channel

static func channel_of(tag_name: String, plain: String) -> String:
	if tag_name == "tell" and is_group_tell_line(plain):
		return "group"
	return str(TAG_TO_CHANNEL.get(tag_name, "room"))

static func kind_of_element(element: Dictionary) -> String:
	var tag_name: String = XmlStream.tag(element).to_lower()
	return kind_of(channel_of(tag_name, AnsiText.strip(XmlStream.text(element))), tag_name)

static func channel_named(word: String) -> String:
	var clean: String = word.strip_edges().to_lower()
	clean = str(CHANNEL_WORDS.get(clean, clean))
	return clean if clean in SHOWN_CHANNELS else ""

func is_shown(channel: String) -> bool:
	return channel in shown

func all_shown() -> bool:
	for channel: String in SHOWN_CHANNELS:
		if not channel in shown:
			return false
	return true

func set_shown(channels: PackedStringArray) -> void:
	var next := PackedStringArray()
	for channel: String in SHOWN_CHANNELS:
		if channel in channels:
			next.append(channel)
	if next == shown:
		return
	shown = next
	shown_changed.emit(shown.duplicate())

func show_command(args: String) -> String:
	var words: PackedStringArray = args.strip_edges().to_lower().split(" ", false)
	if words.is_empty():
		return "name a channel: all, only CHANNEL or one of " + ", ".join(SHOWN_CHANNELS)
	if words[0] == "all" and words.size() == 1:
		set_shown(SHOWN_CHANNELS)
		return ""
	var only: bool = words[0] == "only"
	var channel: String = channel_named(words[1] if only and words.size() > 1 else words[0])
	if channel.is_empty() or words.size() > (2 if only else 1):
		return "no channel '%s': all, only CHANNEL or one of %s" % [args.strip_edges(), ", ".join(SHOWN_CHANNELS)]
	if only:
		set_shown(PackedStringArray([channel]))
	elif channel in shown:
		var next: PackedStringArray = shown.duplicate()
		next.remove_at(next.find(channel))
		set_shown(next)
	else:
		var next: PackedStringArray = shown.duplicate()
		next.append(channel)
		set_shown(next)
	return ""

func shown_settings() -> Dictionary:
	return {SHOWN_PREF: Array(shown)}

func restore_shown(kept: Dictionary) -> void:
	var raw: Variant = kept.get(SHOWN_PREF, null)
	if not raw is Array:
		set_shown(SHOWN_CHANNELS)
		return
	var named := PackedStringArray()
	for item: Variant in raw:
		var channel: String = channel_named(str(item))
		if not channel.is_empty():
			named.append(channel)
	set_shown(named)

func messages_shown(include_emotes: bool = true, speaker_filter: String = "") -> Array[Dictionary]:
	return _messages(func(channel: String) -> bool: return channel in shown, include_emotes, speaker_filter)

func messages_for(channel: String, include_emotes: bool = true, speaker_filter: String = "") -> Array[Dictionary]:
	return _messages(func(of: String) -> bool: return channel == "all" or of == channel, include_emotes, speaker_filter)

func _messages(channel_ok: Callable, include_emotes: bool, speaker_filter: String) -> Array[Dictionary]:
	var clean_filter: String = speaker_filter.strip_edges().to_lower()
	return feed.filtered(func(item: Dictionary) -> bool:
		if not include_emotes and bool(item.get("emote", false)):
			return false
		if not bool(channel_ok.call(str(item.get("channel", "")))):
			return false
		if not clean_filter.is_empty() and str(item.get("speaker", "")).to_lower() != clean_filter \
				and not (bool(item.get("self", false)) and str(item.get("to", "")).to_lower() == clean_filter):
			return false
		return true)

func _record_entry(heard: Heard) -> void:
	if not heard.self_spoken and not heard.speaker.is_empty():
		if heard.channel == "watched":
			last_watched_speaker = heard.speaker
		elif heard.channel == "tell":
			last_tell_speaker = heard.speaker
	if reactions.answer(kind_of(heard.channel, heard.tag)).zone == Reactions.COMMS:
		_push(heard)

func _push(heard: Heard) -> void:
	var stamp: float = float(clock.call()) if clock.is_valid() else 0.0
	var to: String = ""
	if heard.self_spoken:
		to = heard.destination if not heard.destination.is_empty() else addressee_of(heard.plain)
	var count_unread: bool = not drawer_open and not heard.self_spoken
	var entry: Dictionary = feed.push({
		"channel": heard.channel,
		"tag": heard.tag,
		"speaker": heard.speaker,
		"plain": heard.plain,
		"bbcode": heard.bbcode,
		"enemy": heard.enemy,
		"emote": heard.emote,
		"self": heard.self_spoken,
		"to": to,
		"words": _comparable(heard.words),
		"sources": [heard.source],
		"received": stamp,
		"hhmm": format_hhmm(stamp),
	}, count_unread)
	if count_unread:
		unread_by_channel[heard.channel] = int(unread_by_channel.get(heard.channel, 0)) + 1
		unread_changed.emit(feed.unread, unread_by_channel.duplicate())
	message_added.emit(entry)

func _is_other_copy(heard: Heard) -> bool:
	var now_t: float = float(clock.call()) if clock.is_valid() else 0.0
	var words: String = _comparable(heard.words)
	for index: int in range(maxi(feed.entries.size() - COPY_REACH, 0), feed.entries.size()):
		var prev: Dictionary = feed.entries[index]
		var sources: Array = prev["sources"]
		if heard.source in sources or Source.WATCH in sources or bool(prev["emote"]) != heard.emote:
			continue
		if (str(prev["channel"]) == "group") != (heard.channel == "group"):
			continue
		if now_t - float(prev["received"]) > COPY_WINDOW or str(prev["words"]) != words:
			continue
		if not heard.emote and not _same_speaker(prev, heard.speaker, heard.self_spoken):
			continue
		sources.append(heard.source)
		return true
	return false

static func _comparable(words: String) -> String:
	return " ".join(AnsiText.folded(words).replace("\n", " ").replace("\t", " ").split(" ", false))

static func _same_speaker(entry: Dictionary, speaker: String, self_spoken: bool) -> bool:
	if self_spoken or bool(entry["self"]):
		return self_spoken == bool(entry["self"])
	var known: String = _first_word_cleaned(str(entry["speaker"])).to_lower()
	var other: String = _first_word_cleaned(speaker).to_lower()
	return known == other or known.is_empty() or other.is_empty()

static func _is_told_line(text: String, talker: String) -> bool:
	if talker.is_empty() or talker.to_lower() == "you":
		return _is_self_spoken(text) and spoken_words(text) != text.strip_edges()
	return text.to_lower().begins_with(talker.to_lower())

static func _speaker_from_element(element: Dictionary, plain: String) -> String:
	for part: Dictionary in XmlStream.participants(element):
		var named: String = AnsiText.strip(str(part.get("text", ""))).strip_edges()
		if not named.is_empty():
			return _first_word_cleaned(named)
	var trimmed: String = plain.strip_edges()
	for verb: String in [" tells the group", " tells your group", " tells you", " says", " narrates", " sings", " yells", " shouts", " prays", " asks you", " whispers"]:
		var at: int = trimmed.to_lower().find(verb)
		if at > 0:
			return _first_word_cleaned(trimmed.left(at))
	return ""

static func is_group_tell_line(plain: String) -> bool:
	var lower: String = plain.strip_edges().to_lower()
	return lower.contains(" tells the group '") \
		or lower.contains(" tells your group '") \
		or lower.begins_with("you tell the group '") \
		or lower.begins_with("you tell your group '")

static func spoken_words(plain: String) -> String:
	var trimmed: String = plain.strip_edges()
	var readable: String = AnsiText.folded(trimmed)
	var open_at: int = readable.find(" '")
	var close_at: int = readable.rfind("'")
	if open_at >= 0 and close_at > open_at + 1:
		return trimmed.substr(open_at + 2, close_at - open_at - 2)
	return trimmed

static func group_tell_command_text(command: String) -> String:
	var trimmed: String = command.strip_edges()
	if trimmed.is_empty():
		return ""
	var space: int = trimmed.find(" ")
	if space < 0:
		space = trimmed.find("\t")
	if space < 0:
		return ""
	var verb: String = trimmed.left(space).to_lower()
	var rest: String = trimmed.substr(space + 1).strip_edges()
	if rest.is_empty():
		return ""
	if verb == "gtell" or verb == "tg":
		return rest
	if verb == "tell":
		var rest_lower: String = rest.to_lower()
		if rest_lower.begins_with("group ") or rest_lower.begins_with("group\t"):
			return rest.substr(5).strip_edges()
	return ""

static func _first_word_cleaned(raw: String) -> String:
	var clean: String = raw.strip_edges().trim_prefix("*").trim_suffix("*").strip_edges()
	var lower: String = clean.to_lower()
	for article: String in ["a ", "an ", "the "]:
		if lower.begins_with(article):
			clean = clean.substr(article.length()).strip_edges()
			break
	var parts: PackedStringArray = clean.split(" ", false)
	return parts[0] if not parts.is_empty() else ""

static func addressee_of(plain: String) -> String:
	var trimmed: String = plain.strip_edges()
	var lower: String = trimmed.to_lower()
	for lead: String in ["you tell ", "you ask ", "you reply to "]:
		if not lower.begins_with(lead):
			continue
		var rest: String = trimmed.substr(lead.length())
		var quote: int = rest.find("'")
		var name_part: String = rest.left(quote) if quote > 0 else rest
		var parts: PackedStringArray = name_part.strip_edges().split(" ", false)
		if parts.is_empty():
			return ""
		var named: String = parts[0].trim_suffix(",")
		return "" if named.to_lower() in ["the", "your", "group"] else named
	return ""

static func _is_self_spoken(plain: String) -> bool:
	var lower: String = plain.strip_edges().to_lower()
	return lower.begins_with("you ")

static func format_hhmm(wall_seconds: float) -> String:
	if wall_seconds <= 0.0:
		return "00:00"
	var parts: Dictionary = Time.get_datetime_dict_from_unix_time(int(wall_seconds))
	return "%02d:%02d" % [int(parts.get("hour", 0)), int(parts.get("minute", 0))]

func reply_channel(speaker_filter: String) -> String:
	if shown.size() == 1:
		return shown[0]
	var clean: String = speaker_filter.strip_edges().to_lower()
	if clean.is_empty():
		return "all"
	var rows: Array[Dictionary] = messages_shown(true, speaker_filter)
	for index: int in range(rows.size() - 1, -1, -1):
		var row: Dictionary = rows[index]
		if str(row.get("speaker", "")).to_lower() == clean:
			var channel: String = str(row.get("channel", ""))
			return channel if channel in ["tell", "watched"] else "all"
	return "all"

func reply_speaker(channel: String, selected: String) -> String:
	if channel != "tell" and channel != "watched":
		return ""
	if not selected.is_empty():
		return selected
	return last_tell_speaker if channel == "tell" else last_watched_speaker

static func reply_prefix(channel: String, speaker: String) -> String:
	match channel:
		"tell", "watched":
			return "" if speaker.is_empty() else "tell " + speaker
		"group":
			return "tell group"
		"narrate", "yell", "pray":
			return channel
		"song":
			return "sing"
		_:
			return "say"

static func reply_command(channel: String, speaker: String, text: String) -> String:
	var body: String = text.strip_edges()
	var prefix: String = reply_prefix(channel, speaker)
	return "" if body.is_empty() or prefix.is_empty() else prefix + " " + body
