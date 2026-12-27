# tier: fast
extends "res://tests/test_support.gd"

# MUME's colour codes never reach a label outside the terminal (the user's screenshot of 2026-10-02: an innkeeper's
# tell floating over the world as "[32mThe [1minnkeeper[0;32m tells you ... per day.'[0m"). Synthetic: no map, no
# link, no HUD.
#
#   - AnsiText.plain(): CSI, OSC and a lone ESC go, and so does a colour code whose ESC byte was lost ("[32m",
#     "[0;32m", "[0m"); ordinary bracketed text ("[2] A Dunadan gateguard", "[West]") stays;
#   - AnsiText.coloured(): the same line as BBCode in the terminal's own colours (the table ConsolePanel draws Main
#     with: one AnsiText, one palette), bold picking the bright colour, brackets escaped, nothing else left;
#   - AnsiText.dominant(): the one colour for a widget that shows only one;
#   - through the path: a tell arriving as MMapper.Xml.Element with colour codes floats (FloatingMessages) in the
#     terminal's green with the bold word in the bright green and no bracket code; XmlStream.text() keeps the codes
#     for the terminal's tabs; the group's calls read the speaker and the words without them.
#
#   ./run.sh --headless --script tests/ansi_strip_smoke.gd

const ESC: String = "\u001b"
const GREEN: String = "#4e9a06"
const BRIGHT_GREEN: String = "#8ae234"
const WORDS: String = "The innkeeper tells you 'It will cost you 26 copper pennies per day.'"

var failed: bool = false

func run() -> void:
	var prefix: String = ESC + "[38;5;196;48;2;1;31;0m"
	var expected: String = "[bgcolor=#011f00][color=#ff0000]X[/color][/bgcolor]"
	for split_at: int in range(1, prefix.length() + 1):
		var stream := AnsiText.new()
		check(stream.to_bbcode(prefix.left(split_at)).is_empty()
			and stream.to_bbcode(prefix.substr(split_at) + "X") == expected
			and stream.to_bbcode(ESC + "[0m[2]") == "[lb]2]", "split extended SGR at %d" % split_at)
	var tell: String = ESC + "[32mThe " + ESC + "[1minnkeeper" + ESC + "[0;32m tells you 'It will cost you 26 copper pennies per day.'" + ESC + "[0m"
	var bare: String = tell.replace(ESC, "")

	# -- plain() --
	check(AnsiText.plain(tell) == WORDS, "the screenshot's tell, plain: %s" % AnsiText.plain(tell))
	check(AnsiText.plain(bare) == WORDS, "the same with every ESC byte already lost: %s" % AnsiText.plain(bare))
	check(AnsiText.plain("[2] A Dunadan gateguard") == "[2] A Dunadan gateguard", "\"[2] A Dunadan gateguard\" is untouched")
	check(AnsiText.plain("[West]") == "[West]", "\"[West]\" is untouched")
	check(AnsiText.plain("Exits: [north] (east) [m]") == "Exits: [north] (east) [m]", "brackets with no digits before an m stay")
	check(AnsiText.plain(ESC + "[1m" + ESC + "[31m" + ESC + "[4mA" + ESC + "[0m" + ESC + "[0mB[0;1;32mC[0m") == "ABC",
		"several codes in a row, with and without their ESC")
	check(AnsiText.plain("") == "", "an empty string")
	check(AnsiText.plain(ESC + "[32m" + ESC + "[0m[1m[0m") == "", "a string that is only codes")
	check(AnsiText.plain(ESC + "[2J" + ESC + "[10;5Hhere" + ESC + "[K") == "here", "cursor moves and erases go")
	check(AnsiText.plain(ESC + "]0;a title" + char(7) + "after") == "after", "an OSC ended by the bell goes")
	check(AnsiText.plain(ESC + "]0;a title" + ESC + "\\after") == "after", "an OSC ended by ESC \\ goes")
	for ending: String in [char(7), ESC + "\\"]:
		var link: String = "see " + ESC + "[34m" + ESC + "]8;;https://mume.org/help" + ending + "the help" + ESC + "]8;;" + ending + ESC + "[0m now"
		check(AnsiText.strip(link) == "see the help now", "strip() takes a hyperlink's address out: %s" % AnsiText.strip(link))
		check(AnsiText.plain(link) == "see the help now", "plain() takes a hyperlink's address out: %s" % AnsiText.plain(link))
		check(AnsiText.new().to_bbcode(link) == "see [color=%s]the help[/color] now" % AnsiText.NORMAL[4],
			"the terminal shows a hyperlink's words in their colour: %s" % AnsiText.new().to_bbcode(link))
		check(AnsiText.strip(AnsiText.trim(" " + link + " ")) == "see the help now", "trim() keeps a hyperlink whole")
	check(AnsiText.folded("\u201cdon\u2019t\u201d \u2013 caf\u00e9") == "\"don't\" - caf\u00e9", "folded() turns typography into ASCII and keeps letters")
	check(AnsiText.plain("a" + ESC + "b" + ESC) == "ab", "a lone ESC goes, the text after it stays")
	check(AnsiText.plain(ESC + "(Bword") == "word", "a character set goes")
	check(AnsiText.plain("two\nlines " + ESC + "[33mhere") == "two\nlines here", "line breaks stay")
	var bs: String = char(8)
	check(AnsiText.plain("-" + bs + "\\" + bs + "|" + bs + "/" + bs) == "", "plain() strips spinner backspaces")
	check(AnsiText.plain("abc" + bs + "d") == "abd", "plain() applies backspace")
	check(AnsiText.plain(bs + bs + "hi") == "hi", "plain() ignores leading backspaces")
	check(AnsiText.plain("a\n" + bs + "b") == "a\nb", "plain() does not erase across newlines")
	check(AnsiText.coloured(ESC + "[32mabc" + bs + "d" + ESC + "[0m") == "[color=%s]abd[/color]" % GREEN, "coloured() applies backspace inside sgr")
	check(not AnsiText.coloured(ESC + "[32ma" + ESC + "[0m" + bs + "d").contains(bs), "coloured() handles backspace after sgr reset")

	# -- coloured() and dominant(): the terminal's palette --
	var console := AnsiText.new()
	check(AnsiText.coloured(tell) == console.to_bbcode(tell), "coloured() is what the terminal draws: %s" % AnsiText.coloured(tell))
	check(AnsiText.coloured(tell) == "[color=%s]The [/color][color=%s]innkeeper[/color][color=%s] tells you 'It will cost you 26 copper pennies per day.'[/color]" % [GREEN, BRIGHT_GREEN, GREEN],
		"green, the bold word in the bright green, green again")
	check(GREEN == AnsiText.NORMAL[2] and BRIGHT_GREEN == AnsiText.BRIGHT[2], "which are the terminal's table")
	check(not AnsiText.coloured(tell).contains("[32m") and not AnsiText.coloured(tell).contains(ESC), "and no code is left")
	check(AnsiText.coloured(ESC + "[2J" + ESC + "]0;t" + char(7) + "[0m[2] a guard") == "[lb]2] a guard",
		"what cannot be shown goes, and a bracket of the text is escaped: %s" % AnsiText.coloured(ESC + "[2J" + ESC + "]0;t" + char(7) + "[0m[2] a guard"))
	check(AnsiText.coloured(ESC + "[1mloud" + ESC + "[0m and " + ESC + "[39;91mred") == "[b]loud[/b] and [color=%s]red[/color]" % AnsiText.BRIGHT[1],
		"bold without a colour is bold; 91 is the bright red: %s" % AnsiText.coloured(ESC + "[1mloud" + ESC + "[0m and " + ESC + "[39;91mred"))
	check(AnsiText.dominant(tell) == GREEN, "the tell's one colour is the green of its first word: %s" % AnsiText.dominant(tell))
	check(AnsiText.dominant(ESC + "[0m  plain, then " + ESC + "[1;36mcyan") == AnsiText.BRIGHT[6], "the first words that have a colour")
	check(AnsiText.dominant("no colour at all") == "" and AnsiText.dominant("") == "", "none where MUME gave none")

	# -- Through the path: MMapper.Xml.Element -> XmlStream -> the floating tell --
	var xml := XmlStream.new()
	var messages := FloatingMessages.new()
	root.add_child(xml)
	root.add_child(messages)
	messages.size = Vector2(480.0, 300.0)
	var heard: Array[Dictionary] = []
	xml.speech_heard.connect(func(element: Dictionary) -> void:
		heard.append(element)
		messages.speech(element))
	xml.receive("MMapper.Xml.Element", {"tag": "tell", "category": "communication", "text": tell + "\r\n"})
	xml.receive("MMapper.Xml.Element", {"tag": "tell", "category": "communication", "text": ESC + "[32mYou tell Bob 'hi'" + ESC + "[0m"})
	xml.receive("MMapper.Xml.Element", {"tag": "say", "category": "communication", "text": ESC + "[36mBob says 'hi'" + ESC + "[0m"})
	await process_frame
	check(heard.size() == 3 and XmlStream.text(heard[0]).contains(ESC + "[32m"), "XmlStream.text() keeps the codes, for the terminal's tabs")
	check(AnsiText.plain(XmlStream.text(heard[0])).strip_edges() == WORDS, "AnsiText.plain(XmlStream.text()) is the words alone")
	check(messages.lines() == PackedStringArray([WORDS]), "the tell floats as its words, the player's own and a say do not: %s" % messages.lines())
	var markup: String = messages.markup()[0] if messages.markup().size() == 1 else ""
	check(markup.begins_with("[color=%s]The [/color][color=%s]innkeeper[/color]" % [GREEN, BRIGHT_GREEN]),
		"in the terminal's green, the bold word brighter: %s" % markup)
	check(not markup.contains(ESC) and not markup.contains("[32m") and not markup.contains("[0m") and not markup.contains("[1m"),
		"with no bracket code in it")
	messages.add("[0;32mA note [2] with a bracket[0m")
	check(messages.lines()[messages.lines().size() - 1] == "A note [2] with a bracket", "a plain line added keeps its brackets and loses the codes: %s" % messages.lines())

	# -- The group's calls read the line without the codes --
	var call: Dictionary = GroupCalls.split_line(AnsiText.plain(XmlStream.text({"text": ESC + "[32mGandalf tells the group '" + ESC + "[1mall west" + ESC + "[0;32m'" + ESC + "[0m"})))
	check(str(call.get("who", "")) == "Gandalf" and str(call.get("said", "")) == "all west", "who called and what: %s" % call)

	xml.queue_free()
	messages.queue_free()
	end_test(1 if failed else 0)
