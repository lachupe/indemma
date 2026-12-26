class_name FloatingMessages
extends VBoxContainer

signal told(words: String, colour: String)

# Important messages, free-floating on the left over the world (TODO 11.7 second pass). The user,
# 2026-09-30: "Some very important messages may be displayed on the left side, free floating, like
# important tells."
#
# A line stays HOLD_SECONDS, fades over FADE_SECONDS and goes; at most MAX_LINES at once, the oldest
# dropped first. No ground, a soft outline for reading over the world, and it takes no clicks.
#
# Fed by the explorer from MUME's XML markup (MMapper.Xml.Element, tag `tell`): the tells the player
# receives -- the same element the Comms tab copies -- less the player's own ("You tell ..."). The
# GMCP Comm.Channel.Text copy of the same speech is left to its stub, so a tell does not show twice.

const HOLD_SECONDS: float = 12.0
const FADE_SECONDS: float = 2.0
const MAX_LINES: int = 5
## A tell's colour: the palette's `title`, the most important text floating over the world (FIX.453; decided by
## Fable, 2026-11-12, user asleep), outlined in `shadow`.
const TELL: StringName = &"title"

## The line -> seconds it has been shown.
var ages: Dictionary = {}
var holds: Dictionary = {}
var reactions: Reactions = ReactionRules.shipped()

func _init() -> void:
	name = "FloatingMessages"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)
	alignment = BoxContainer.ALIGNMENT_END

func add(text: String, colour: Color = HudStyle.CLEAR, hold: float = HOLD_SECONDS, bold: bool = false) -> void:
	var clean: String = AnsiText.plain(text).strip_edges()
	if clean.is_empty():
		return
	var markup: String = AnsiText.escape(clean)
	if bold:
		markup = "[b]%s[/b]" % markup
	add_marked(markup, colour, hold)

func add_marked(markup: String, colour: Color = HudStyle.CLEAR, hold: float = HOLD_SECONDS) -> void:
	if colour.a <= 0.0:
		colour = HudStyle.ink(self, TELL)
	var line := RichTextLabel.new()
	line.bbcode_enabled = true
	line.fit_content = true
	line.scroll_active = false
	line.selection_enabled = false
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_override("bold_font", ShippedFonts.UI_BOLD)
	for size_name: String in ["normal_font_size", "bold_font_size"]:
		line.add_theme_font_size_override(size_name, HudStyle.BODY_SIZE)
	line.add_theme_color_override("default_color", colour)
	line.add_theme_constant_override("outline_size", 4)
	line.add_theme_color_override("font_outline_color", HudStyle.ink(self, &"shadow"))
	line.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	line.text = markup
	add_child(line)
	told.emit(line.get_parsed_text(), colour.to_html(false))
	ages[line] = 0.0
	holds[line] = hold
	while get_child_count() > MAX_LINES:
		drop(get_child(0) as RichTextLabel)

## A MUME XML element: shown when it is a tell the player received, in the colours it has in the terminal
## (AnsiText.coloured(): the same palette, bold picking the bright colour) and never with the codes themselves.
func speech(element: Dictionary) -> void:
	if XmlStream.tag(element) != "tell":
		return
	var text: String = AnsiText.plain(XmlStream.text(element)).strip_edges()
	if text.is_empty() or text.begins_with("You "):
		return
	var answer: Reactions.Answer = reactions.answer(Reactions.GROUP_TELL_FLOATING if LastTeller.is_group_tell(text) else Reactions.TELL_FLOATING)
	if answer.zone != Reactions.FLOAT:
		return
	if answer.colour.is_empty():
		add_marked(AnsiText.coloured(AnsiText.trim(XmlStream.text(element).replace("\r", ""))))
	else:
		add(text, HudStyle.told(answer.colour, HudStyle.CLEAR))

## The lines' words, without their colours.
func lines() -> PackedStringArray:
	var out: PackedStringArray = []
	for child: Node in get_children():
		if child is RichTextLabel and ages.has(child):
			out.append((child as RichTextLabel).get_parsed_text())
	return out

## The lines as BBCode: their words and their colours.
func markup() -> PackedStringArray:
	var out: PackedStringArray = []
	for child: Node in get_children():
		if child is RichTextLabel and ages.has(child):
			out.append((child as RichTextLabel).text)
	return out

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.floating_messages")
	process_frame_work(delta)
	FrameBudget.end(&"hud.floating_messages")

func process_frame_work(delta: float) -> void:
	for line: RichTextLabel in ages.keys():
		var hold: float = float(holds.get(line, HOLD_SECONDS))
		if hold <= 0.0:
			continue
		var age: float = float(ages[line]) + delta
		ages[line] = age
		if age >= hold + FADE_SECONDS:
			drop(line)
		elif age > hold:
			line.modulate.a = 1.0 - (age - hold) / FADE_SECONDS

func drop(line: RichTextLabel) -> void:
	ages.erase(line)
	holds.erase(line)
	remove_child(line)
	line.queue_free()

## Every line goes at once: the character has left the game, and what floated is stale (it stays in the Log).
func clear() -> void:
	for line: RichTextLabel in ages.keys():
		drop(line)
