class_name HighlightRule
extends RefCounted

# One line of highlights.txt (FEAT.43; CONTEXT.md: Highlight): a Gag's rule (GagRule has the syntax), then " => " and
# what the Highlight does:
#
#   RULE [@ CONDITION] => [PART:] STYLE...
#
#   PART    the part of the line drawn so: `$1` (the first placeholder), a word or words of the rule's text, or in a
#           `re:` rule a named group; none for the whole line.
#   STYLE   a colour of PALETTE, `bold`, and the attention: nothing (level 1: colour and bold in the Log), `pulse`
#           (level 2: the Log line also glows for a moment and keeps a faint ground), `notice` (level 3: also a short
#           notice beside the player's frame; implies pulse).
#
#   %w tells you * => $1: green bold notice
#   You are hungry. => yellow
#   * is in awful condition. => awful: yellow bold
#
# A tail after " => " that does not read as a style is an error, said like a broken Gag (the rule is skipped).

const SEPARATOR: String = " => "
## The Highlights' colours by the names MUME's own colours have (and Powwow's #mark used), muted and earthy so the Log
## stays readable on its dark ground: moss, brick, ochre, slate, heather, sea-green, parchment, amber.
const PALETTE: Dictionary[String, String] = {
	"green": "#93b77a", "red": "#d36b52", "yellow": "#dcb862", "blue": "#86a4c8",
	"magenta": "#bd8fb3", "cyan": "#7fb4ad", "white": "#ece4d0", "orange": "#d88f4f",
}
const LEVEL_WORDS: Dictionary[String, int] = {"pulse": 2, "notice": 3}

## The rule's text before " => ", the part marked ("" the whole line), the style.
var pattern: String = ""
var mark: String = ""
var colour: String = ""
var bold: bool = false
var level: int = 1
var error: String = ""
## The compiled rule (GagRule.compile with the part as its mark); null where the line is not valid.
var rule: GagRule

static func compile(text: String) -> HighlightRule:
	var out := HighlightRule.new()
	var body: String = text.strip_edges()
	var cut: int = body.rfind(SEPARATOR)
	if cut <= 0:
		out.error = "no \"=> style\" after the rule"
		return out
	out.pattern = body.substr(0, cut).strip_edges()
	out.error = out.parse_style(body.substr(cut + SEPARATOR.length()).strip_edges())
	if not out.error.is_empty():
		return out
	out.rule = GagRule.compile(out.pattern, out.mark)
	out.error = out.rule.error
	return out

## Reads "[PART:] STYLE..."; "" when it reads, else why not.
func parse_style(tail: String) -> String:
	var words: String = tail
	var colon: int = tail.rfind(":")
	if colon >= 0:
		mark = tail.substr(0, colon).strip_edges()
		words = tail.substr(colon + 1)
		if mark.is_empty():
			return "an empty part before \":\""
	for word: String in words.to_lower().split(" ", false):
		if PALETTE.has(word):
			if not colour.is_empty():
				return "two colours (%s, %s)" % [colour, word]
			colour = word
		elif word == "bold":
			bold = true
		elif LEVEL_WORDS.has(word):
			level = maxi(level, LEVEL_WORDS[word])
		else:
			return "\"%s\" is not a style (%s, bold, pulse, notice)" % [word, ", ".join(PALETTE.keys())]
	if colour.is_empty() and not bold:
		return "no colour and not bold"
	return ""

## The style as the line writes it after " => ": "$1: green bold notice".
static func style_text(part: String, colour_name: String, is_bold: bool, attention: int) -> String:
	var words: PackedStringArray = []
	if not colour_name.is_empty():
		words.append(colour_name)
	if is_bold:
		words.append("bold")
	if attention >= 3:
		words.append("notice")
	elif attention == 2:
		words.append("pulse")
	var style: String = " ".join(words)
	return style if part.is_empty() else "%s: %s" % [part, style]

## The colour a name stands for, the Log's own text colour where there is none.
static func shade(colour_name: String) -> String:
	return PALETTE.get(colour_name, "")
