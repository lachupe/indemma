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
}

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
	var channel: String = channel_of(tag_name, plain)
	var self_spoken: bool = _is_self_spoken(plain)
	var speaker: String = "" if channel == "group" and self_spoken else _speaker_from_element(element, plain)
	if channel == "group" and _is_recent_duplicate("group", "you" if self_spoken else speaker, group_tell_body(plain)):
		return
	var enemy: bool = not XmlStream.find_tag(element, Protocol.XML_TAG_ENEMY).is_empty() \
		or tag_name == Protocol.XML_TAG_ENEMY
	var emote: bool = tag_name in ["emote", "social"]
	var bbcode: String = AnsiText.coloured(AnsiText.trim(raw_text.replace("\r", "")))
	_record_entry(channel, tag_name, speaker, plain, bbcode, enemy, emote, self_spoken)

func on_group_tell(payload: Dictionary) -> void:
	var speaker: String = TypedRead.text(payload, "speaker").strip_edges()
	var text: String = TypedRead.text(payload, "text").replace("\r", "").strip_edges()
	if text.is_empty():
		return
	var plain: String = "%s tells the group '%s'" % [speaker if not speaker.is_empty() else "Someone", text]
	var self_spoken: bool = speaker.to_lower() == "you"
	if self_spoken:
		plain = "You tell the group '%s'" % text
	if _is_recent_duplicate("group", speaker, text):
		return
	_record_entry("group", "group", "" if self_spoken else speaker, plain, AnsiText.escape(plain), false, false, self_spoken)

func on_channel_text(payload: Dictionary) -> void:
	var raw_chan: String = TypedRead.text(payload, "channel").to_lower()
	var channel: String = str(TAG_TO_CHANNEL.get(raw_chan, raw_chan))
	if not channel in CHANNELS or channel == "all":
		channel = "room"
	var talker: String = TypedRead.text(payload, "talker").strip_edges()
	var text: String = TypedRead.text(payload, "text").replace("\r", "").strip_edges()
	if text.is_empty():
		return
	if channel == "tell" and is_group_tell_line(text):
		channel = "group"
	var self_spoken: bool = talker.to_lower() == "you" or _is_self_spoken(text)
	var dedup_body: String = group_tell_body(text) if channel == "group" else text
	if _is_recent_duplicate(channel, "you" if self_spoken else talker, dedup_body):
		return
	var plain: String = "%s (%s): %s" % [talker if not talker.is_empty() else "Someone", raw_chan, text]
	var destination: String = TypedRead.text(payload, "destination").strip_edges() if self_spoken else ""
	_record_entry(channel, raw_chan, "" if channel == "group" and self_spoken else talker, plain, AnsiText.escape(plain), false, false, self_spoken, destination)

func on_watch_line(watch: String, entry: Dictionary) -> void:
	var raw_text: String = str(entry.get("text", entry.get("plain", "")))
	var plain: String = AnsiText.strip(raw_text).replace("\r", "").strip_edges()
	if plain.is_empty():
		return
	var speaker: String = watch.strip_edges()
	var bbcode: String = AnsiText.coloured(AnsiText.trim(raw_text.replace("\r", "")))
	_record_entry("watched", "watch", speaker, plain, bbcode, false, false, false)

func on_placed(words: String) -> void:
	_push("watched", "reaction", "", words, AnsiText.escape(words), false, false, false)

static func kind_of(channel: String, tag_name: String) -> String:
	match channel:
		"group":
			return "comm.gtell"
		"yell":
			return "comm.shout" if tag_name == "shout" else "comm.yell"
		"room":
			return "comm." + tag_name if tag_name in ROOM_KINDS else "comm.say"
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

func _record_entry(channel: String, tag_name: String, speaker: String, plain: String, bbcode: String,
		enemy: bool, emote: bool, self_spoken: bool, destination: String = "") -> void:
	if not self_spoken and not speaker.is_empty():
		if channel == "watched":
			last_watched_speaker = speaker
		elif channel == "tell":
			last_tell_speaker = speaker
	if reactions.answer(kind_of(channel, tag_name)).zone == Reactions.COMMS:
		_push(channel, tag_name, speaker, plain, bbcode, enemy, emote, self_spoken, destination)

func _push(channel: String, tag_name: String, speaker: String, plain: String, bbcode: String,
		enemy: bool, emote: bool, self_spoken: bool, destination: String = "") -> void:
	var stamp: float = float(clock.call()) if clock.is_valid() else 0.0
	var to: String = ""
	if self_spoken:
		to = destination if not destination.is_empty() else addressee_of(plain)
	var count_unread: bool = not drawer_open and not self_spoken
	var entry: Dictionary = feed.push({
		"channel": channel,
		"tag": tag_name,
		"speaker": speaker,
		"plain": plain,
		"bbcode": bbcode,
		"enemy": enemy,
		"emote": emote,
		"self": self_spoken,
		"to": to,
		"received": stamp,
		"hhmm": format_hhmm(stamp),
	}, count_unread)
	if count_unread:
		unread_by_channel[channel] = int(unread_by_channel.get(channel, 0)) + 1
		unread_changed.emit(feed.unread, unread_by_channel.duplicate())
	message_added.emit(entry)

func _is_recent_duplicate(channel: String, speaker: String, text: String) -> bool:
	var now_t: float = float(clock.call()) if clock.is_valid() else 0.0
	var start: int = maxi(feed.entries.size() - 4, 0)
	for i: int in range(start, feed.entries.size()):
		var prev: Dictionary = feed.entries[i]
		if now_t - float(prev.get("received", 0.0)) > 2.0:
			continue
		if str(prev.get("channel", "")) == channel:
			var prev_plain: String = str(prev.get("plain", "")).to_lower()
			if prev_plain.contains(text.to_lower()) and (speaker.is_empty() or prev_plain.contains(speaker.to_lower())):
				return true
	return false

static func _speaker_from_element(element: Dictionary, plain: String) -> String:
	for part: Dictionary in XmlStream.participants(element):
		var named: String = AnsiText.strip(str(part.get("text", ""))).strip_edges()
		if not named.is_empty():
			return _first_word_cleaned(named)
	var trimmed: String = plain.strip_edges()
	for verb: String in [" tells the group", " tells your group", " tells you", " says", " narrates", " sings", " yells", " shouts", " prays", " asks you"]:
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

static func group_tell_body(plain: String) -> String:
	var trimmed: String = plain.strip_edges()
	var open_at: int = trimmed.find("'")
	var close_at: int = trimmed.rfind("'")
	if open_at >= 0 and close_at > open_at:
		return trimmed.substr(open_at + 1, close_at - open_at - 1)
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
