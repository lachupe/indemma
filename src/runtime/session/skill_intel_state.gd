class_name SkillIntelState
extends Node

signal track_room_updated(tracks: Array[Dictionary], raw_lines: PackedStringArray)
signal hunting_changed(active: bool, info: Dictionary)
signal locate_updated(rows: Array[Dictionary], disc_text: String)
signal scout_updated(direction: String, lines: PackedStringArray)
signal people_read(list: PlayerList, source: String)
signal whois_read(lines: PackedStringArray)
signal whois_card_read(card: WhoisCard)
signal quests_read(lines: PackedStringArray)
signal achievements_read(lines: PackedStringArray)
signal custom_line_added(entry: Dictionary)
signal cleared
signal reply_started(tab: String)
signal reply_finished(mode: String, ok: bool, owner: DialogQuery)
signal asking_changed

const DIRECTIONS: PackedStringArray = ["north", "east", "south", "west", "up", "down"]
const UNCLAIMED_TAG: String = "text"
const SKILL_TAG: String = "combat.skill"
const QUESTS: String = "quests"
const ACHIEVEMENTS: String = "achievements"
const RAW_MODES: PackedStringArray = ["locate_obj", PlayerList.WHO, PlayerList.WHERE, QUESTS, ACHIEVEMENTS]
const REPLY_WAIT: float = 5.0
const SHORT_DIRS: Dictionary = {"n": "north", "e": "east", "s": "south", "w": "west", "u": "up", "d": "down"}

var default_clock := SessionClock.new()
var clock: Callable = default_clock.wall:
	set(value):
		clock = value
		custom_feed.clock = value
var wait_clock: Callable = default_clock.seconds

var room_tracks: Array[Dictionary] = []
var track_raw: PackedStringArray = []
var hunting: Dictionary = {"active": false, "target": "", "direction": "", "note": "", "lost": false, "arrived": false}
var locate_rows: Array[Dictionary] = []
var locate_disc: String = ""
var scout_direction: String = ""
var scout_lines: PackedStringArray = []
var people: Dictionary[String, PlayerList] = {}
var whois_lines: PackedStringArray = []
var whois_card: WhoisCard = null
var _whois_asked: PackedStringArray = []
var _whois_answered: String = ""
var _card_is_old: bool = false
var quests_lines: PackedStringArray = []
var achievements_lines: PackedStringArray = []
var custom_pattern: String = ""
var custom_feed := TextFeed.new()

var dismissed: bool = false
var commands: InfoCommands = InfoCommands.shipped()
var shown: Callable = Callable()
var _asked_at: float = 0.0
var _last_asked: Dictionary[String, float] = {}
var _mode: String = "":
	set(value):
		var was: String = _mode
		_mode = value
		if value.is_empty():
			_from_dialog = false
			_owner_query = null
			_origin = DialogQuery.Origin.PLAYER_TYPED
		if was != value:
			asking_changed.emit()
var _from_dialog: bool = false
var _owner_query: DialogQuery = null
var _origin: DialogQuery.Origin = DialogQuery.Origin.PLAYER_TYPED
var _asked_tab: String = ""
var queued_tab: String = "":
	set(value):
		var was: String = queued_tab
		queued_tab = value
		if was != value:
			asking_changed.emit()
var _mode_arg: String = ""
var _buf: PackedStringArray = []

func _init() -> void:
	name = "SkillIntelState"
	custom_feed.clock = clock

func listen(link: MumeLink) -> void:
	var router: PackageRouter = PackageRouter.of(link)
	router.on(Protocol.MMAPPER_CHAR_WHOIS, _on_whois)
	router.on(Protocol.MMAPPER_CHAR_TRACK, _on_track)

func _on_track(_package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	if TypedRead.text(payload as Dictionary, "kind").strip_edges().to_lower() == "none":
		room_tracks = []
		track_raw = PackedStringArray()
		track_room_updated.emit([] as Array[Dictionary], track_raw)

func _on_whois(_package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	var card: WhoisCard = WhoisCard.read(payload)
	if card == null or not _still_asked(card.asked):
		return
	whois_card = card
	_card_is_old = false
	whois_card_read.emit(card)

func _still_asked(asked: String) -> bool:
	return asked.is_empty() or _whois_answered.is_empty() or asked == _whois_answered or _whois_asked.has(asked)

func forget() -> void:
	dismissed = false
	_asked_at = 0.0
	_last_asked.clear()
	var was_hunting: bool = bool(hunting.get("active", false))
	room_tracks.clear()
	track_raw.clear()
	hunting = {"active": false, "target": "", "direction": "", "note": "", "lost": false, "arrived": false}
	locate_rows.clear()
	locate_disc = ""
	scout_direction = ""
	scout_lines.clear()
	people.clear()
	whois_lines.clear()
	whois_card = null
	_whois_asked.clear()
	_whois_answered = ""
	_card_is_old = false
	quests_lines.clear()
	achievements_lines.clear()
	queued_tab = ""
	_mode = ""
	_mode_arg = ""
	_buf.clear()
	custom_feed.clear()
	if was_hunting:
		hunting_changed.emit(false, hunting.duplicate())
	cleared.emit()

func set_custom_pattern(pattern: String) -> void:
	custom_pattern = pattern.strip_edges()

func stop_hunting() -> void:
	var was: bool = bool(hunting.get("active", false))
	hunting = {"active": false, "target": "", "direction": "", "note": "", "lost": false, "arrived": false}
	if was:
		hunting_changed.emit(false, hunting.duplicate())

func asking_whois() -> bool:
	return _mode == "whois"

func whois_answered() -> String:
	return _whois_answered

func whois_pending_name() -> String:
	if not _whois_asked.is_empty():
		return _whois_asked[-1]
	return _whois_answered

func awaiting_reply() -> bool:
	_drop_unanswered()
	return not _mode.is_empty()

func _drop_unanswered() -> void:
	if _mode.is_empty() or not _buf.is_empty():
		return
	if float(wait_clock.call()) - _asked_at > REPLY_WAIT:
		var expired_mode: String = _mode
		var expired_owner: DialogQuery = _owner_query
		_whois_asked.clear()
		_mode = ""
		reply_finished.emit(expired_mode, false, expired_owner)

func since_asked(tab: String) -> float:
	return float(wait_clock.call()) - _last_asked[tab] if _last_asked.has(tab) else INF

func asking(tab: String) -> bool:
	return queued_tab == tab or (awaiting_reply() and _asked_tab == tab)

func scouting() -> String:
	return _mode_arg if _mode == "scout" else ""

func owner_query() -> DialogQuery:
	return _owner_query

func reply_origin() -> DialogQuery.Origin:
	return _origin

func note_command(raw_command: String, from_dialog: bool = false, query: DialogQuery = null) -> void:
	var hit: InfoCommands.Hit = commands.match_line(raw_command)
	if hit == null:
		# Never clear dialog ownership when an unrelated typed command arrives mid-reply.
		return
	var trimmed: String = raw_command.strip_edges()
	var rest: String = trimmed.substr(trimmed.find(" ") + 1).strip_edges() if trimmed.find(" ") >= 0 else ""
	dismissed = false
	_from_dialog = from_dialog or (query != null and query.is_dialog())
	_owner_query = query
	_origin = query.origin if query != null else (DialogQuery.Origin.DIALOG_EXPLICIT if _from_dialog else DialogQuery.Origin.PLAYER_TYPED)
	_buf.clear()
	_asked_at = float(wait_clock.call())
	_asked_tab = hit.tab
	_last_asked[hit.tab] = _asked_at
	if hit.mode != "whois":
		_whois_asked.clear()
	match hit.mode:
		"track":
			if hit.words.size() == 1:
				_mode = "track_room"
				_mode_arg = ""
			else:
				_mode = "track_hunt"
				_mode_arg = rest
				hunting["active"] = true
				hunting["target"] = rest
				hunting["lost"] = false
				hunting["arrived"] = false
		"pursue":
			_mode = "track_hunt"
			if hit.words.size() > 1:
				_mode_arg = rest
				hunting["target"] = rest
			elif str(hunting.get("target", "")).is_empty():
				hunting["target"] = _mode_arg
			hunting["active"] = true
		"locate":
			_mode = "locate_life" if trimmed.to_lower().begins_with("locate life") else "locate_obj"
			_mode_arg = rest
		"scout":
			var dir: String = hit.words[1] if hit.words.size() > 1 else ""
			_mode_arg = str(SHORT_DIRS.get(dir, dir))
			_mode = "scout"
		"locate_life", "locate_obj":
			_mode = hit.mode
			_mode_arg = hit.rest
		_:
			_mode = hit.mode
			_mode_arg = ""
			if _mode == "whois":
				var named: String = rest.to_lower().get_slice(" ", 0)
				_whois_asked.append(named)
				_card_is_old = _card_is_old or (whois_card != null and whois_card.asked == named)
	if _mode != "track_hunt":
		reply_started.emit(hit.tab)

func holds(entry: Dictionary) -> bool:
	if _mode.is_empty():
		return false
	if not _from_dialog and (dismissed or not (shown.is_valid() and bool(shown.call()))):
		return false
	var about: String = str(entry.get("about", ""))
	if about in ["comm", "group", "combat", "fight", "move"]:
		return false
	var plain: String = str(entry.get("plain", ""))
	if DialogQueries.is_unrelated_event_line(plain):
		return false
	var tags: Array = TypedRead.arr_of(entry.get("tags", []))
	if tags.is_empty() or (tags.size() == 1 and str(tags[0]) == UNCLAIMED_TAG):
		return true
	return _from_dialog and _mode == "track_room" and tags.size() == 1 and str(tags[0]) == SKILL_TAG \
		and plain.strip_edges().to_lower().begins_with("you carefully examine the ground around you")

func hides_transcript() -> bool:
	return not _mode.is_empty() and _from_dialog

func feed_terminal(text: String, go_ahead: bool = false) -> void:
	var clean: String = AnsiText.strip(text).replace("\r", "")
	if clean.is_empty() and not go_ahead:
		return
	var lines: PackedStringArray = clean.split("\n", true)
	var prompt_at: int = lines.size() - 1 if go_ahead and ExamineCapture.is_prompt(clean) else -1
	for index: int in range(lines.size()):
		var raw: String = lines[index]
		var trimmed: String = raw.strip_edges()
		if trimmed.is_empty():
			if _mode in [QUESTS, ACHIEVEMENTS] and index < lines.size() - 1:
				_buf.append(raw)
			continue
		if not custom_pattern.is_empty() and trimmed.to_lower().contains(custom_pattern.to_lower()):
			var custom_entry: Dictionary = custom_feed.push({
				"plain": trimmed,
				"bbcode": AnsiText.escape(trimmed),
				"pattern": custom_pattern,
			}, false)
			custom_line_added.emit(custom_entry)
		if index == prompt_at:
			continue
		var track_hit: Dictionary = parse_track_line(trimmed)
		if not track_hit.is_empty():
			if _mode == "track_room":
				_buf.append(trimmed)
				continue
			if _mode == "track_hunt":
				_apply_hunt_track(track_hit, trimmed)
				continue
		if _mode == "track_hunt" and _try_hunt_status_line(trimmed):
			continue
		if not _mode.is_empty():
			_buf.append(raw if _mode in RAW_MODES else trimmed)
	if go_ahead and not _mode.is_empty():
		_flush_mode()

func _flush_mode() -> void:
	if _mode in [PlayerList.WHO, PlayerList.WHERE, "whois", QUESTS, ACHIEVEMENTS] and "".join(_buf).strip_edges().is_empty():
		_buf.clear()
		return
	if _mode == "track_room":
		var parsed: Array[Dictionary] = []
		var raw_copy: PackedStringArray = _buf.duplicate()
		for line: String in raw_copy:
			var row: Dictionary = parse_track_line(line)
			if not row.is_empty():
				parsed.append(row)
		if not parsed.is_empty() or _said_no_tracks(raw_copy):
			room_tracks = parsed
			track_raw = raw_copy
			track_room_updated.emit(room_tracks.duplicate(), track_raw)
	elif _mode == "track_hunt":
		for line: String in _buf:
			var hit: Dictionary = parse_track_line(line)
			if not hit.is_empty():
				_apply_hunt_track(hit, line)
			else:
				_try_hunt_status_line(line)
	elif _mode == "locate_life":
		var rows: Array[Dictionary] = []
		for line: String in _buf:
			var row: Dictionary = parse_locate_life_line(line)
			if not row.is_empty():
				rows.append(row)
		if not rows.is_empty():
			locate_rows = rows
			locate_updated.emit(locate_rows.duplicate(), locate_disc)
	elif _mode == "locate_obj":
		if not _buf.is_empty():
			locate_disc = "\n".join(_buf)
			locate_updated.emit(locate_rows.duplicate(), locate_disc)
	elif _mode in [PlayerList.WHO, PlayerList.WHERE]:
		if not _buf.is_empty():
			people[_mode] = PlayerList.read(_buf, _mode)
			people_read.emit(people[_mode], _mode)
	elif _mode == "whois":
		if not _buf.is_empty():
			whois_lines = _buf.duplicate()
			_whois_answered = "" if _whois_asked.is_empty() else _whois_asked[0]
			if whois_card != null and (_card_is_old or whois_card.asked != _whois_answered):
				whois_card = null
			_card_is_old = false
			whois_read.emit(whois_lines)
	elif _mode == QUESTS:
		if not _buf.is_empty():
			quests_lines = _buf.duplicate()
			quests_read.emit(quests_lines)
	elif _mode == ACHIEVEMENTS:
		if not _buf.is_empty():
			achievements_lines = _buf.duplicate()
			achievements_read.emit(achievements_lines)
	elif _mode == "scout":
		if not _buf.is_empty():
			scout_direction = _mode_arg
			scout_lines = _buf.duplicate()
			scout_updated.emit(scout_direction, scout_lines)
	_buf.clear()
	if _mode == "whois" and not dismissed and _whois_asked.size() > 1:
		_whois_asked.remove_at(0)
		return
	var done_mode: String = _mode
	var done_owner: DialogQuery = _owner_query
	_whois_asked.clear()
	_mode = ""
	reply_finished.emit(done_mode, true, done_owner)

func _apply_hunt_track(track_hit: Dictionary, raw: String) -> void:
	var target_name: String = _mode_arg if not _mode_arg.is_empty() else str(track_hit.get("target", ""))
	hunting = {
		"active": true,
		"target": target_name,
		"direction": str(track_hit.get("direction", "")),
		"note": raw,
		"lost": false,
		"arrived": false,
	}
	hunting_changed.emit(true, hunting.duplicate())

func _try_hunt_status_line(trimmed: String) -> bool:
	var lower: String = trimmed.to_lower()
	if lower.contains("lost the trail") or lower.contains("find no tracks") or lower.contains("no tracks of"):
		hunting["active"] = true
		hunting["lost"] = true
		hunting["arrived"] = false
		hunting["direction"] = ""
		hunting["note"] = trimmed
		hunting_changed.emit(true, hunting.duplicate())
		return true
	if lower.contains("right here") or lower.contains("same room") or lower.contains("ends here"):
		hunting["active"] = true
		hunting["lost"] = false
		hunting["arrived"] = true
		hunting["direction"] = ""
		hunting["note"] = trimmed
		hunting_changed.emit(true, hunting.duplicate())
		return true
	var dir: String = _extract_direction(lower)
	if not dir.is_empty() and (lower.contains("trail") or lower.contains("tracks") or lower.contains("leading") or lower.contains("lead")):
		hunting["active"] = true
		hunting["lost"] = false
		hunting["arrived"] = false
		hunting["direction"] = dir
		hunting["note"] = trimmed
		hunting_changed.emit(true, hunting.duplicate())
		return true
	return false

static func _said_no_tracks(lines: PackedStringArray) -> bool:
	for line: String in lines:
		var lower: String = line.to_lower()
		if lower.contains("no tracks") or lower.contains("can't track") or lower.contains("cannot track"):
			return true
	return false

static func parse_track_line(line: String) -> Dictionary:
	var trimmed: String = line.strip_edges()
	var lower: String = trimmed.to_lower()
	var smell: bool = lower.contains("smell")
	var target: String = ""
	for marker: String in ["you smell some tracks of ", "you smell tracks of ", "you see some tracks of ", "you see tracks of ", "tracks of "]:
		var idx: int = lower.find(marker)
		if idx >= 0:
			var rest: String = trimmed.substr(idx + marker.length())
			target = _cut_before_leading(rest)
			break
	if target.is_empty() and lower.contains("sense a trail"):
		target = "quarry"
	if target.is_empty():
		return {}
	var dir: String = _extract_direction(lower)
	if dir.is_empty():
		return {}
	var freshness: String = ""
	var open_p: int = trimmed.find("(")
	var close_p: int = trimmed.find(")", open_p + 1) if open_p >= 0 else -1
	if open_p >= 0 and close_p > open_p:
		freshness = trimmed.substr(open_p + 1, close_p - open_p - 1).strip_edges()
	return {
		"target": target,
		"keyword": extract_keyword(target),
		"direction": dir,
		"freshness": freshness,
		"smell": smell,
		"raw": trimmed,
	}

static func parse_locate_life_line(line: String) -> Dictionary:
	var trimmed: String = line.strip_edges()
	if trimmed.is_empty():
		return {}
	var lower: String = trimmed.to_lower()
	if lower.begins_with("you feel") or lower.begins_with("you concentrate"):
		return {}
	var sep: int = trimmed.find(" - ")
	var name_part: String = ""
	var loc_part: String = ""
	if sep > 0:
		name_part = trimmed.left(sep).strip_edges()
		loc_part = trimmed.substr(sep + 3).strip_edges()
	else:
		for connector: String in [" is at ", " is in ", " at ", " in "]:
			var at: int = lower.find(connector)
			if at > 0:
				name_part = trimmed.left(at).strip_edges()
				loc_part = trimmed.substr(at + connector.length()).strip_edges().trim_suffix(".")
				break
	if name_part.is_empty() or loc_part.is_empty():
		return {}
	return {
		"name": name_part,
		"keyword": extract_keyword(name_part),
		"location": loc_part,
		"raw": trimmed,
	}

static func extract_keyword(phrase: String) -> String:
	var clean: String = phrase.strip_edges().to_lower()
	for article: String in ["some ", "a ", "an ", "the "]:
		if clean.begins_with(article):
			clean = clean.substr(article.length()).strip_edges()
			break
	var paren: int = clean.find("(")
	if paren >= 0:
		clean = clean.left(paren).strip_edges()
	var parts: PackedStringArray = clean.split(" ", false)
	if parts.is_empty():
		return ""
	var last_word: String = parts[-1].trim_suffix(".").trim_suffix(",").trim_suffix("!")
	return last_word

static func _cut_before_leading(text: String) -> String:
	var lower: String = text.to_lower()
	var best: int = text.length()
	for marker: String in [" leading ", " lead ", " heading ", " head ", " going "]:
		var idx: int = lower.find(marker)
		if idx >= 0 and idx < best:
			best = idx
	return text.left(best).strip_edges()

static func _extract_direction(lower: String) -> String:
	for dir: String in DIRECTIONS:
		if lower.contains(" " + dir) or lower.begins_with(dir + " "):
			return dir
	return ""
