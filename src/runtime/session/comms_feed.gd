class_name CommsFeed
extends Node

signal message_added(entry: Dictionary)
signal message_recoloured(entry: Dictionary)
signal unread_changed(total: int, by_channel: Dictionary)
signal cleared
signal shown_changed(channels: PackedStringArray)

const CHANNELS: PackedStringArray = ["all", "tell", "group", "room", "narrate", "song", "yell", "pray", "watched"]
const SYSTEM: String = "system"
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
	SYSTEM: "System",
}
const SHOWN_CHANNELS: PackedStringArray = ["tell", "group", "room", "narrate", "song", "yell", "pray", "watched", SYSTEM]
const SHOWN_PREF: String = "comms_channels"
const SWITCHED_OFF: String = "-"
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

const KINDS: PackedStringArray = ["comm.tell", "comm.gtell", "comm.say", "comm.yell", "comm.shout", "comm.narrate",
	"comm.song", "comm.pray", "comm.emote", "comm.social", "comm.watched"]
const ROOM_KINDS: PackedStringArray = ["emote", "social"]

var reactions: Reactions
var feed := TextFeed.new()
var system_feed := TextFeed.new()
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
var receipts := LastTeller.new()
var _pushed: int = 0

class Heard:
	var source: LastTeller.Source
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

	func _init(from: LastTeller.Source, on_channel: String, with_tag: String) -> void:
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

func system_unread() -> int:
	return TypedRead.int_of(unread_by_channel, SYSTEM)

func forget() -> void:
	var told: int = system_unread()
	unread_by_channel.clear()
	if told > 0:
		unread_by_channel[SYSTEM] = told
	last_watched_speaker = ""
	last_tell_speaker = ""
	receipts.forget()
	feed.clear()
	cleared.emit()
	unread_changed.emit(0, unread_by_channel.duplicate())

func on_speech(element: Dictionary) -> void:
	var tag_name: String = XmlStream.tag(element).to_lower()
	var raw_text: String = AnsiText.one_line(XmlStream.text(element))
	var plain: String = AnsiText.strip(raw_text).strip_edges()
	if plain.is_empty():
		return
	var heard := Heard.new(LastTeller.Source.MARKUP, channel_of(tag_name, plain), tag_name)
	heard.plain = plain
	heard.self_spoken = _is_self_spoken(plain)
	heard.speaker = "" if heard.channel == "group" and heard.self_spoken else _speaker_from_element(element, plain)
	heard.emote = tag_name in EMOTE_TAGS
	heard.words = plain if heard.emote else spoken_words(plain)
	if _is_other_copy(heard):
		_take_colour(heard, raw_text)
		return
	heard.enemy = not XmlStream.find_tag(element, Protocol.XML_TAG_ENEMY).is_empty() \
		or tag_name == Protocol.XML_TAG_ENEMY
	heard.bbcode = AnsiText.coloured(raw_text)
	_record_entry(heard)

func on_group_tell_sent(text: String, shown: String = "") -> void:
	_hear_group_tell(LastTeller.Source.SENT, "you", text, shown)

func on_group_tell(payload: Dictionary) -> void:
	var speaker: String = TypedRead.text(payload, "speaker").strip_edges()
	var text: String = AnsiText.one_line(TypedRead.text(payload, "text"))
	_hear_group_tell(LastTeller.Source.GROUP, speaker, text)

func _hear_group_tell(source: LastTeller.Source, speaker: String, text: String, shown: String = "") -> void:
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
	heard.bbcode = AnsiText.coloured(heard.plain if shown.is_empty() else shown)
	_record_entry(heard)

func on_channel_text(payload: Dictionary) -> void:
	var raw_chan: String = TypedRead.text(payload, "channel").to_lower()
	var channel: String = str(TAG_TO_CHANNEL.get(raw_chan, raw_chan))
	if not channel in CHANNELS or channel == "all":
		channel = "room"
	var talker: String = AnsiText.strip(TypedRead.text(payload, "talker")).strip_edges()
	var raw_text: String = AnsiText.one_line(TypedRead.text(payload, "text"))
	var text: String = AnsiText.strip(raw_text).strip_edges()
	if text.is_empty():
		return
	var destination: String = AnsiText.strip(TypedRead.text(payload, "destination")).strip_edges()
	if channel == "tell" and (LastTeller.is_group_tell(text) or destination.to_lower() in GROUP_DESTINATIONS):
		channel = "group"
	var heard := Heard.new(LastTeller.Source.CHANNEL, channel, raw_chan)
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
	var raw_text: String = AnsiText.one_line(str(entry.get("text", entry.get("plain", ""))))
	var plain: String = AnsiText.strip(raw_text).strip_edges()
	if plain.is_empty():
		return
	var heard := Heard.new(LastTeller.Source.LOG, "watched", "watch")
	heard.speaker = watch.strip_edges()
	heard.words = plain
	heard.plain = plain
	heard.bbcode = AnsiText.coloured(raw_text)
	_record_entry(heard)

func on_placed(words: String) -> void:
	var heard := Heard.new(LastTeller.Source.LOG, "watched", "reaction")
	heard.words = words
	heard.plain = words
	heard.bbcode = AnsiText.escape(words)
	_push(heard)

func on_system(words: String, colour: String = "", bold: bool = false) -> void:
	var plain: String = AnsiText.plain(AnsiText.one_line(words)).strip_edges()
	if plain.is_empty():
		return
	var line: String = AnsiText.escape(plain)
	if bold:
		line = "[b]%s[/b]" % line
	if not colour.is_empty():
		line = "[color=%s]%s[/color]" % [colour, line]
	var heard := Heard.new(LastTeller.Source.LOG, SYSTEM, SYSTEM)
	heard.words = plain
	heard.plain = plain
	heard.bbcode = line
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
	if tag_name == "tell" and LastTeller.is_group_tell(plain):
		return "group"
	return str(TAG_TO_CHANNEL.get(tag_name, "room"))

static func kind_of_element(element: Dictionary) -> String:
	var tag_name: String = XmlStream.tag(element).to_lower()
	return kind_of(channel_of(tag_name, AnsiText.strip(AnsiText.one_line(XmlStream.text(element)))), tag_name)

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
	if not is_shown(SYSTEM) and unread_by_channel.erase(SYSTEM):
		unread_changed.emit(feed.unread, unread_by_channel.duplicate())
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
	var kept: Array = Array(shown)
	if not is_shown(SYSTEM):
		kept.append(SWITCHED_OFF + SYSTEM)
	return {SHOWN_PREF: kept}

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
	if not (raw as Array).has(SWITCHED_OFF + SYSTEM):
		named.append(SYSTEM)
	set_shown(named)

func messages_shown(include_emotes: bool = true, speaker_filter: String = "") -> Array[Dictionary]:
	return _messages(func(channel: String) -> bool: return channel in shown, include_emotes, speaker_filter)

func messages_for(channel: String, include_emotes: bool = true, speaker_filter: String = "") -> Array[Dictionary]:
	return _messages(func(of: String) -> bool: return channel == "all" or of == channel, include_emotes, speaker_filter)

func _messages(channel_ok: Callable, include_emotes: bool, speaker_filter: String) -> Array[Dictionary]:
	var clean_filter: String = speaker_filter.strip_edges().to_lower()
	var wanted := func(item: Dictionary) -> bool:
		if not include_emotes and bool(item.get("emote", false)):
			return false
		if not bool(channel_ok.call(str(item.get("channel", "")))):
			return false
		if not clean_filter.is_empty() and str(item.get("speaker", "")).to_lower() != clean_filter \
				and not (bool(item.get("self", false)) and str(item.get("to", "")).to_lower() == clean_filter):
			return false
		return true
	return _in_order(feed.filtered(wanted), system_feed.filtered(wanted))

static func _in_order(said: Array[Dictionary], told: Array[Dictionary]) -> Array[Dictionary]:
	if told.is_empty():
		return said
	var out: Array[Dictionary] = []
	var at: int = 0
	for row: Dictionary in said:
		while at < told.size() and TypedRead.int_of(told[at], "order") < TypedRead.int_of(row, "order"):
			out.append(told[at])
			at += 1
		out.append(row)
	out.append_array(told.slice(at))
	return out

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
	var system: bool = heard.channel == SYSTEM
	var count_unread: bool = not drawer_open and not heard.self_spoken and (not system or is_shown(SYSTEM))
	_pushed += 1
	var entry: Dictionary = (system_feed if system else feed).push({
		"order": _pushed,
		"channel": heard.channel,
		"tag": heard.tag,
		"speaker": heard.speaker,
		"plain": heard.plain,
		"bbcode": heard.bbcode,
		"enemy": heard.enemy,
		"emote": heard.emote,
		"self": heard.self_spoken,
		"to": to,
		"words": LastTeller.comparable(heard.words),
		"received": stamp,
		"hhmm": format_hhmm(stamp),
	}, count_unread and not system)
	if count_unread:
		unread_by_channel[heard.channel] = int(unread_by_channel.get(heard.channel, 0)) + 1
		unread_changed.emit(feed.unread, unread_by_channel.duplicate())
	message_added.emit(entry)

func _take_colour(copy: Heard, raw_text: String) -> void:
	if AnsiText.dominant(raw_text).is_empty():
		return
	var now_t: float = float(clock.call()) if clock.is_valid() else 0.0
	for kept: Dictionary in feed.entries:
		if str(kept["bbcode"]).contains("[color=") or now_t - float(kept["received"]) > LastTeller.COPY_WINDOW \
				or not _is_copy_of(kept, copy):
			continue
		kept["plain"] = copy.plain
		kept["bbcode"] = AnsiText.coloured(raw_text)
		message_recoloured.emit(kept)
		return

static func _is_copy_of(kept: Dictionary, copy: Heard) -> bool:
	if str(kept["channel"]) != copy.channel or bool(kept["self"]) != copy.self_spoken \
			or str(kept["words"]) != LastTeller.comparable(copy.words):
		return false
	if not copy.self_spoken:
		return LastTeller.same_speaker(str(kept["speaker"]), _first_word_cleaned(copy.speaker))
	return copy.channel == "group" or str(kept["to"]).nocasecmp_to(addressee_of(copy.plain)) == 0

func _is_other_copy(heard: Heard) -> bool:
	var now_t: float = float(clock.call()) if clock.is_valid() else 0.0
	if heard.emote:
		return not receipts.first_copy("emote", "", heard.words, heard.source, now_t)
	return not receipts.first_copy("group" if heard.channel == "group" else "speech",
		"you" if heard.self_spoken else _first_word_cleaned(heard.speaker), heard.words, heard.source, now_t)

static func _is_told_line(text: String, talker: String) -> bool:
	if talker.is_empty() or talker.to_lower() == "you":
		return _is_self_spoken(text) and spoken_words(text) != text.strip_edges()
	return text.to_lower().begins_with(talker.to_lower())

static func _speaker_from_element(element: Dictionary, plain: String) -> String:
	for part: Dictionary in XmlStream.participants(element):
		var named: String = AnsiText.strip(AnsiText.one_line(str(part.get("text", "")))).strip_edges()
		if not named.is_empty():
			return _first_word_cleaned(named)
	var trimmed: String = plain.strip_edges()
	for verb: String in [LastTeller.TELLS_GROUP, " tells you", " says", " narrates", " sings", " yells", " shouts", " prays", " asks you", " whispers"]:
		var at: int = trimmed.to_lower().find(verb)
		if at > 0:
			return _first_word_cleaned(trimmed.left(at))
	return ""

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
	var spoken: PackedStringArray = shown.duplicate()
	spoken.erase(SYSTEM)
	if spoken.size() == 1:
		return spoken[0]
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
