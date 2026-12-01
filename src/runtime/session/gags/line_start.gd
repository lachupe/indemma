class_name LineStart
extends RefCounted

# Where a line really starts, for the Line rules (FIX.215; docs/tasks/play-readiness/spec.md, Lines). Gags match from
# a line's start, so a prompt glued to the front of a line -- MUME's prompt with no go-ahead after it, then the next
# message on the same line, `![ CW HP:Hurt Mana:Warm *X*:Fine>No way! You are fighting for your life!`
# (docs/current/session-and-protocol.md, "The combat feed") -- is taken off before they see it. The Transcript keeps the line as it
# came; only what the rules read changes.
#
# A prompt here is what MUME prints (MMapper's AbstractParser, getLightSymbol() and getTerrainSymbol()): a light mark
# (`*` lit, `o` dark, `!` artificial light, `)` moonlight), an optional terrain mark, optionally a space and the
# status words (`CW HP:Hurt Mana:Warm *X*:Fine`), and `>`. Several glued prompts in a row all go. A line that only
# looks like one in part ("*Lummó the Dwarf* panics", "orc > elf") is left alone: the mark must be followed by a
# terrain mark, a space or the `>` itself.

const PROMPT: String = "^[*o!)][\\[#.f(<%~WU+=O:]?(?: [^>\\n]{0,160})?>"

## The line as the Line rules read it: blanks at either end and any glued prompts at the front taken off. `prompt` is
## PROMPT compiled, which a caller cleaning every line keeps (LineRuleList, the actions); without it, it is compiled when a line could
## start with a prompt.
static func clean(plain: String, prompt: RegEx = null) -> String:
	var line: String = plain.replace("\r", "").strip_edges()
	if line.is_empty() or not line[0] in ["*", "o", "!", ")"]:
		return line
	if prompt == null:
		prompt = RegEx.create_from_string(PROMPT)
	var found: RegExMatch = prompt.search(line)
	while found != null and found.get_end() < line.length():
		line = line.substr(found.get_end()).strip_edges(true, false)
		found = prompt.search(line)
	return line
