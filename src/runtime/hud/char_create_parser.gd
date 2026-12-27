class_name CharCreateParser
extends RefCounted

const STOP_WARNING: String = "Press return again to stop creating a character."
const ERROR_LINES: PackedStringArray = [
	"Invalid input.",
	"Invalid selection.",
	"That name is taken.",
	STOP_WARNING,
]
const SUMMARY_ORDER: PackedStringArray = [
	"name",
	"sex",
	"physique",
	"hometown",
	"alignment",
	"allegiance",
	"race",
	"difficulty",
]
const SUMMARY_LABELS: Dictionary[String, String] = {
	"name": "Name",
	"sex": "Sex",
	"physique": "Physique",
	"hometown": "Hometown",
	"alignment": "Alignment",
	"allegiance": "Allegiance",
	"race": "Race",
	"difficulty": "Difficulty",
}

var creation_submitted: bool = false

var _transcript: String = ""
var _pending_text: String = ""
var _step: Dictionary = {}
var _last_summary: Dictionary = {}

var _option_re: RegEx
var _stat_re: RegEx
var _stat_line_re: RegEx
var _points_re: RegEx
var _summary_re: RegEx
var _rule_re: RegEx

func _init() -> void:
	_option_re = WordLists.compiled("^\\s*\\((\\d+)\\)\\s+(.+)$")
	_stat_re = WordLists.compiled("([A-Za-z]{3}):\\s*(\\d+)(\\*?)")
	_stat_line_re = WordLists.compiled("^(?:[A-Za-z]{3}:\\s*\\d+\\*?(?:\\s+|$))+$")
	_points_re = WordLists.compiled("(?i)^\\d+\\s+points?\\s+left$")
	_summary_re = WordLists.compiled("^(Name|Sex|Physique|Hometown|Alignment|Allegiance|Race|Difficulty):\\s*(.+)$")
	_rule_re = WordLists.compiled("^-{8,}$")
	reset()

func reset() -> void:
	_transcript = ""
	_pending_text = ""
	_step = _empty_step()
	_last_summary = {}
	creation_submitted = false

func transcript() -> String:
	return _transcript

func current_step() -> Dictionary:
	return _step.duplicate(true)

func last_summary() -> Dictionary:
	return _last_summary.duplicate(true)

func note_sent(line: String) -> void:
	var clean: String = line.replace("\r\n", " ").replace("\r", " ").replace("\n", " ")
	if not _transcript.is_empty() and not _transcript.ends_with("\n"):
		_transcript += "\n"
	_transcript += "> " + clean + "\n"
	var kind: StringName = StringName(_step.get("kind", &""))
	var trimmed: String = clean.strip_edges()
	if kind == &"confirm":
		if _is_create_choice(trimmed):
			creation_submitted = true
		elif trimmed.is_empty() or trimmed.to_lower() == "back" or _is_back_choice(trimmed):
			creation_submitted = false

func feed(raw_text: String, go_ahead: bool) -> Dictionary:
	var stripped: String = AnsiText.strip(raw_text).replace("\r\n", "\n").replace("\r", "\n")
	if not stripped.is_empty():
		_transcript += stripped
		_pending_text += stripped
	var prompt_index: int = -1
	var lines: PackedStringArray = _pending_text.split("\n")
	if not lines.is_empty():
		var tail: String = lines[lines.size() - 1].strip_edges()
		if _is_prompt_line(tail):
			prompt_index = lines.size() - 1
		elif go_ahead:
			for index: int in range(lines.size() - 1, -1, -1):
				var candidate: String = lines[index].strip_edges()
				if candidate.is_empty():
					continue
				if _is_prompt_line(candidate):
					prompt_index = index
				break
	if prompt_index < 0:
		return {}
	var prompt_line: String = lines[prompt_index].strip_edges()
	var body_lines: PackedStringArray = lines.slice(0, prompt_index)
	_pending_text = ""
	_step = _parse_block(body_lines, prompt_line)
	var step_errors: PackedStringArray = _step.get("errors", PackedStringArray())
	if StringName(_step.get("kind", &"")) != &"confirm" or not step_errors.is_empty():
		creation_submitted = false
	return _step.duplicate(true)

func _is_create_choice(trimmed: String) -> bool:
	if trimmed == "1":
		return true
	var options: Array = _step.get("options", [])
	for item: Variant in options:
		if item is Dictionary:
			var opt: Dictionary = item
			if str(opt.get("key", "")) == trimmed and str(opt.get("label", "")).begins_with("Create "):
				return true
	return false

func _is_back_choice(trimmed: String) -> bool:
	var options: Array = _step.get("options", [])
	for item: Variant in options:
		if item is Dictionary:
			var opt: Dictionary = item
			if str(opt.get("key", "")) == trimmed and str(opt.get("label", "")).strip_edges().to_lower() == "back":
				return true
	return false

static func _is_prompt_line(line: String) -> bool:
	return line.length() > 1 and line.ends_with(">") and line != "Account>" and not line.begins_with("<")

func _parse_block(lines: PackedStringArray, prompt_line: String) -> Dictionary:
	var errors: PackedStringArray = []
	var options: Array[Dictionary] = []
	var stats: Array[Dictionary] = []
	var points_left: String = ""
	var range_hint: String = ""
	var summary: Dictionary = {}
	var prose: PackedStringArray = []
	var stop_pending: bool = false
	var in_summary: bool = prompt_line.begins_with("Create character")
	for raw: String in lines:
		var trimmed: String = raw.strip_edges()
		if trimmed.is_empty():
			if not prose.is_empty() and not prose[prose.size() - 1].is_empty():
				prose.append("")
			continue
		if _rule_re.search(trimmed) != null:
			continue
		if trimmed in ERROR_LINES:
			errors.append(trimmed)
			if trimmed == STOP_WARNING:
				stop_pending = true
			continue
		if trimmed == "Your Character":
			in_summary = true
			if prose.is_empty():
				prose.append(trimmed)
			continue
		if in_summary:
			var sum_match: RegExMatch = _summary_re.search(trimmed)
			if sum_match != null:
				summary[sum_match.get_string(1).to_lower()] = sum_match.get_string(2).strip_edges()
				continue
		var opt_match: RegExMatch = _option_re.search(raw)
		if opt_match != null:
			options.append({"key": opt_match.get_string(1), "label": opt_match.get_string(2).strip_edges()})
			continue
		if _points_re.search(trimmed) != null:
			points_left = trimmed
			continue
		if trimmed.begins_with("Choose a value between"):
			range_hint = trimmed
			continue
		if _stat_line_re.search(trimmed) != null:
			var parsed_stats: Array[Dictionary] = _parse_stats(trimmed)
			if parsed_stats.size() >= 3:
				stats = parsed_stats
				if not (prompt_line.begins_with("Enter ability") or prompt_line.begins_with("Enter value")):
					prose.append(trimmed)
				continue
		prose.append(trimmed)
	while not prose.is_empty() and prose[prose.size() - 1].is_empty():
		prose.remove_at(prose.size() - 1)
	var prev_kind: StringName = StringName(_step.get("kind", &""))
	var prev_prompt: String = str(_step.get("prompt", ""))
	var has_content: bool = not prose.is_empty() or not options.is_empty() or not stats.is_empty() or not summary.is_empty() or not points_left.is_empty() or not range_hint.is_empty()
	if not has_content and not errors.is_empty() and not prev_prompt.is_empty():
		var kept: Dictionary = _step.duplicate(true)
		kept["errors"] = errors
		kept["prompt"] = prompt_line
		kept["stop_pending"] = stop_pending
		var kept_options: Array = TypedRead.arr(kept, "options")
		kept["can_back"] = _has_back(prompt_line, kept_options)
		kept["can_help"] = prompt_line.contains("?")
		return kept
	var kind: StringName = _classify_kind(prompt_line, options)
	var title: String = ""
	var body_lines: PackedStringArray = []
	if not prose.is_empty():
		if prose[0] == "Are you happy with your character? Once created, these choices are permanent." and not summary.is_empty():
			title = "Confirm Your Character"
			body_lines = prose
		else:
			title = prose[0]
			if prose.size() > 1:
				body_lines = prose.slice(1)
	while not body_lines.is_empty() and body_lines[0].is_empty():
		body_lines.remove_at(0)
	if kind == &"stats_edit":
		if title.is_empty():
			title = str(_step.get("title", "Edit Your Stats")) if prev_kind == &"stats_edit" else "Edit Your Stats"
		if stats.is_empty() and prev_kind == &"stats_edit":
			var old_stats: Array = _step.get("stats", [])
			stats.assign(old_stats)
			if points_left.is_empty():
				points_left = str(_step.get("points_left", ""))
	elif kind == &"confirm" and not summary.is_empty():
		_last_summary = summary.duplicate(true)
		if title == "Your Character":
			title = "Confirm Your Character"
	elif prompt_line == prev_prompt and options.is_empty() and summary.is_empty() and stats.is_empty() and not prev_prompt.is_empty():
		var old_options: Array = _step.get("options", [])
		options.assign(old_options)
		if not options.is_empty() and kind == &"freeform":
			kind = prev_kind
		body_lines = prose
		title = str(_step.get("title", title))
	return {
		"kind": kind,
		"title": title,
		"body": "\n".join(body_lines),
		"prompt": prompt_line,
		"options": options,
		"errors": errors,
		"stats": stats,
		"points_left": points_left,
		"range_hint": range_hint,
		"summary": summary,
		"can_back": _has_back(prompt_line, options),
		"can_help": prompt_line.contains("?"),
		"stop_pending": stop_pending,
	}

func _parse_stats(line: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for item: RegExMatch in _stat_re.search_all(line):
		var abbr: String = item.get_string(1)
		var value: String = item.get_string(2)
		var modified: bool = not item.get_string(3).is_empty()
		found.append({"abbr": abbr, "key": abbr.to_lower(), "value": value, "modified": modified})
	return found

static func _classify_kind(prompt_line: String, options: Array[Dictionary]) -> StringName:
	if prompt_line.begins_with("Enter ability") or prompt_line.begins_with("Enter value"):
		return &"stats_edit"
	if prompt_line.begins_with("Enter your name"):
		return &"name"
	if prompt_line.begins_with("Create character"):
		return &"confirm"
	if prompt_line.begins_with("Text encoding"):
		return &"encoding"
	if not options.is_empty():
		return &"choice"
	return &"freeform"

static func _has_back(prompt_line: String, options: Array) -> bool:
	if "back" in prompt_line.to_lower():
		return true
	for item: Variant in options:
		if item is Dictionary:
			var opt: Dictionary = item
			if str(opt.get("label", "")).strip_edges().to_lower() == "back":
				return true
	return false

static func _empty_step() -> Dictionary:
	var options: Array[Dictionary] = []
	var stats: Array[Dictionary] = []
	var errors: PackedStringArray = []
	return {
		"kind": &"freeform",
		"title": "",
		"body": "",
		"prompt": "",
		"options": options,
		"errors": errors,
		"stats": stats,
		"points_left": "",
		"range_hint": "",
		"summary": {},
		"can_back": false,
		"can_help": false,
		"stop_pending": false,
	}

static func parse_race_line(race_text: String, table: ProfileRaces) -> Dictionary:
	var cleaned: String = race_text.strip_edges()
	if cleaned.is_empty():
		return {"race": "", "subrace": ""}
	var wanted: String = ProfileRaces.plain(cleaned)
	if table != null:
		for entry: Dictionary in table.races:
			var race_name: String = str(entry.get("name", ""))
			if ProfileRaces.plain(race_name) == wanted:
				return {"race": cleaned, "subrace": ""}
			for mume_word: Variant in entry.get("mume", []):
				if ProfileRaces.plain(str(mume_word)) == wanted:
					return {"race": cleaned, "subrace": ""}
		for entry: Dictionary in table.races:
			var race_name: String = str(entry.get("name", ""))
			var race_words: PackedStringArray = [race_name]
			for mume_word: Variant in entry.get("mume", []):
				race_words.append(str(mume_word))
			for sub: Dictionary in table.subraces(str(entry.get("id", ""))):
				var sub_name: String = str(sub.get("name", ""))
				var sub_mume: String = str(sub.get("mume", ""))
				if not sub_mume.is_empty() and ProfileRaces.plain(sub_mume) == wanted:
					return {"race": race_name, "subrace": sub_name}
				for race_word: String in race_words:
					if not sub_name.is_empty() and ProfileRaces.plain("%s %s" % [sub_name, race_word]) == wanted:
						return {"race": race_name, "subrace": sub_name}
					if not sub_mume.is_empty() and ProfileRaces.plain("%s %s" % [sub_mume, race_word]) == wanted:
						return {"race": race_name, "subrace": sub_name}
	if table != null:
		var cut_prefix: int = cleaned.rfind(" ")
		if cut_prefix > 0:
			var prefix_plain: String = ProfileRaces.plain(cleaned.substr(0, cut_prefix).strip_edges())
			for entry: Dictionary in table.races:
				if not table.subraces(str(entry.get("id", ""))).is_empty():
					continue
				var race_name: String = str(entry.get("name", ""))
				if ProfileRaces.plain(race_name) == prefix_plain:
					return {"race": race_name, "subrace": ""}
				for mume_word: Variant in entry.get("mume", []):
					if ProfileRaces.plain(str(mume_word)) == prefix_plain:
						return {"race": race_name, "subrace": ""}
	if wanted == "black numenorean" or wanted == "black numenorean man":
		return {"race": "Black Númenórean", "subrace": ""}
	if not cleaned.contains(" "):
		return {"race": cleaned, "subrace": ""}
	var cut: int = cleaned.rfind(" ")
	return {"race": cleaned.substr(cut + 1).strip_edges(), "subrace": cleaned.substr(0, cut).strip_edges()}
