class_name HighlightList
extends LineRuleList

# The Highlight list (FEAT.43; CONTEXT.md: Highlight): `highlights.txt` in Godot's user folder, one
# client-wide file read, matched and kept up to date by LineRuleList (groups, `# comments`, hit
# counts and groups switched off in `highlights-state.json`, reloaded when the file changes), by an engine of its own.
# Each rule line carries what the Highlight does after " => " (HighlightRule has the syntax).
#
# Why not an action: a Gag (a `#gag` action, FEAT.368) drops a line and a Highlight shows it louder, so one line can be
# both looked for and never both applied (a gagged line is gone); a Highlight needs the line's colours and the marked
# part's place, which this rule syntax (GagRule) carries and powwow's patterns do not.
#
# On the Log (ImportantLog.highlight): the first rule (file order) of a group that is on matching a line kept in the Log
# (the Gags have had it first) gives the line its style; the console draws it (HighlightStyle) and a level-3 rule says
# it beside the player's frame too (`highlighted`). The Transcript (Main) is not touched.
#
# A new highlights.txt is the starter list (HighlightStarter), from the user's Powwow marks.

## A line was highlighted: the rule (an entry of rules()), the line's text, and its style (highlight()).
signal highlighted(rule: Dictionary, line: String, style: Dictionary)

const HIGHLIGHTS_NAME: String = "highlights.txt"
const HIGHLIGHTS_STATE: String = "highlights-state.json"

## id -> the rule's RegEx, for the marked part's place (compiled the first time it is needed).
var _marks: Dictionary[int, RegEx] = {}

func _init() -> void:
	name = "HighlightList"
	file_name = HIGHLIGHTS_NAME
	state_name = HIGHLIGHTS_STATE

func new_file_text() -> String:
	return HighlightStarter.TEXT

func compile_line(body: String) -> Dictionary:
	var compiled: HighlightRule = HighlightRule.compile(body)
	var gag: GagRule = compiled.rule
	return {"regex": gag.regex if gag != null and compiled.error.is_empty() else "",
		"colour": gag.colour if gag != null else [], "error": compiled.error,
		"mark_group": gag.mark_group if gag != null else "", "style": compiled.colour, "bold": compiled.bold,
		"level": compiled.level}

func rebuild() -> void:
	_marks.clear()
	super.rebuild()

## The style of an ImportantLog entry ({text (ANSI), plain}) or {} where no Highlight matches; counts the rule's hit.
## {rule (its text), colour (a "#rrggbb", "" for the Log's own), bold, level (1-3), start, end (the part's place in the
## shown text: the ANSI's characters with the escapes and carriage returns out; -1, -1 for the whole line), line}.
func highlight(entry: Dictionary) -> Dictionary:
	var ansi: String = str(entry.get("text", ""))
	var plain: String = str(entry.get("plain", AnsiText.strip(ansi)))
	var rule: Dictionary = match_text(plain, ansi)
	if rule.is_empty():
		return {}
	hit(rule)
	var line: String = LineStart.clean(plain, _prompt)
	var found: Dictionary = {"rule": str(rule["text"]), "colour": HighlightRule.shade(str(rule["style"])),
		"bold": bool(rule["bold"]), "level": int(rule["level"]), "start": -1, "end": -1, "line": line}
	var group: String = str(rule.get("mark_group", ""))
	if not group.is_empty():
		var span: Vector2i = part_of(rule, line, group)
		var shown: String = str(LineRuleList.attributes_of(ansi)[0]) if not ansi.is_empty() else plain.replace("\r", "")
		var offset: int = shown.find(line)
		if span.x >= 0 and offset >= 0:
			found["start"] = offset + span.x
			found["end"] = offset + span.y
	highlighted.emit(rule, line, found)
	return found

## The place of `group` in `line` by the rule's regex, (-1, -1) where it is not there.
func part_of(rule: Dictionary, line: String, group: String) -> Vector2i:
	var id: int = int(rule["id"])
	if not _marks.has(id):
		_marks[id] = RegEx.create_from_string(str(rule["regex"]))
	var found: RegExMatch = _marks[id].search(line) if _marks[id].is_valid() else null
	if found == null or found.get_start(group) < 0 or found.get_end(group) <= found.get_start(group):
		return Vector2i(-1, -1)
	return Vector2i(found.get_start(group), found.get_end(group))
