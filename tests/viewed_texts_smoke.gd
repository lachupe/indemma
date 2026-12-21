# tier: fast
extends "res://tests/test_support.gd"

# MUME's viewer in the Transcript (FIX.847; ViewedTexts, the spec's section 34.5). Synthetic: a link that is never opened
# and is handed MMapper's frames as text (through its decoder, as the WebSocket's come), a real ConsolePanel under the
# root, the terminal's chunks and the viewed texts written to Main as SessionController wires them. No map, no MUME, no
# MMapper.
#   - a viewed text (a board note, a help page) lands in Main whole, once, under its title, in order with the terminal
#     lines around it; several in a row are all there, each in its place; blank lines inside are kept;
#   - one without a title gets the reader's header; the Log has a short line saying it came;
#   - a body over the link's limit (LinkLimits.MAX_MESSAGE_BYTES) is the decoder's to drop: the reader sees none of it and
#     Main is unchanged; one that fits is never cut by the reader;
#
#   ./run.sh --headless --script tests/viewed_texts_smoke.gd

var failed: bool = false
var link: MumeLink
var viewed: ViewedTexts
var console: ConsolePanel

const NOTE: String = "Note 12 by Gandalf: A meeting\nWe meet at the Prancing Pony at dawn.\n\nBring your own ale.\n"
const HELP: String = "RESCUE\n\nUsage: rescue <character>\n\nIf a friend is being attacked, you may try to rescue them.\n"

func build() -> void:
	link = MumeLink.new()
	console = ConsolePanel.new()
	console.show_boards = true
	root.add_child(console)
	viewed = ViewedTexts.new()
	# As SessionController wires them: the terminal to Main, every viewed text to Main through write_viewed().
	PackageRouter.of(link).on_terminal(func(text: String, _source: String, go_ahead: bool) -> void:
		console.write(text, go_ahead))
	viewed.viewed.connect(console.write_viewed)
	viewed.listen(link)

func frame(package: String, body: Variant) -> void:
	link.receive("%s %s" % [package, JSON.stringify(body)])

func terminal(text: String, go_ahead: bool = false) -> void:
	frame(Protocol.MMAPPER_TERMINAL_OUTPUT, {"text": text, "source": "mud", "goAhead": go_ahead})

func view(title: String, text: String) -> void:
	frame(Protocol.MMAPPER_VIEW_TEXT, {"title": title, "text": text})

## Main's lines as they read, without markup.
func main_lines() -> PackedStringArray:
	return plain(console.lines_of("main"))

func plain(lines: PackedStringArray) -> PackedStringArray:
	var strip := RegEx.create_from_string("\\[/?(color|url|b)[^\\]]*\\]")
	var out := PackedStringArray()
	for line: String in lines:
		out.append(strip.sub(line, "", true).replace("[lb]", "["))
	return out

func count_of(lines: PackedStringArray, line: String) -> int:
	var found: int = 0
	for each: String in lines:
		if each == line:
			found += 1
	return found

func run() -> void:
	root.size = Vector2i(1280, 720)
	build()
	await settle(3)
	in_order()
	no_title()
	the_limits()
	console.queue_free()
	link.free()
	await settle(2)
	if not failed:
		print("PASS: every viewed text lands in the Transcript whole, once, under its title and in order; the decoder alone caps its size")
	end_test(1 if failed else 0)

func in_order() -> void:
	terminal("You look at the board.\n")
	view("Board: note 12", NOTE)
	view("Help: rescue", HELP)
	terminal("o W C HP:Fine>", true)
	var expected := PackedStringArray(["You look at the board.", "── Board: note 12 ──", "Note 12 by Gandalf: A meeting",
		"We meet at the Prancing Pony at dawn.", "", "Bring your own ale.", "── Help: rescue ──", "RESCUE", "",
		"Usage: rescue <character>", "", "If a friend is being attacked, you may try to rescue them.", "o W C HP:Fine>"])
	var lines: PackedStringArray = main_lines()
	check(lines == expected, "the note and the help page are in Main whole, under their titles, between the lines around them: %s" % [lines])
	check(count_of(lines, "── Board: note 12 ──") == 1 and count_of(lines, "Bring your own ale.") == 1, "each once")
	check(viewed.count == 2 and viewed.last == {"title": "Help: rescue", "text": HELP}, "the reader counted both and keeps the last: %s" % [viewed.last])
	var log: PackedStringArray = plain(console.lines_of("log"))
	check(log.has("· viewed: Board: note 12 (whole in the Transcript)") and log.has("· viewed: Help: rescue (whole in the Transcript)"),
		"the Log says each came: %s" % [log])

func no_title() -> void:
	var before: int = main_lines().size()
	view("", "A plain map.")
	var lines: PackedStringArray = main_lines()
	check(lines.slice(before) == PackedStringArray(["── %s ──" % ViewedTexts.HEADER, "A plain map."]),
		"a text without a title stands under the reader's header: %s" % [lines.slice(before)])
	frame(Protocol.MMAPPER_VIEW_TEXT, {"title": 12, "text": "x"})
	check(main_lines().size() == lines.size(), "a body of the wrong shape is the decoder's to drop")

func the_limits() -> void:
	# One that fits, longer than a screen: never cut by the reader.
	var long_lines := PackedStringArray()
	for i: int in 400:
		long_lines.append("Line %d of a long book." % i)
	var before: int = main_lines().size()
	view("A long book", "\n".join(long_lines))
	var lines: PackedStringArray = main_lines()
	check(lines.size() - before == 401 and lines[before + 1] == long_lines[0] and lines[-1] == long_lines[-1],
		"a long text arrives whole: %d lines" % (lines.size() - before))
	# One over the link's limit: dropped by the decoder, before any reader.
	var count: int = viewed.count
	var size: int = lines.size()
	var dropped: int = link.decoder.drops.get(ProtocolDecoder.DROP_TOO_BIG, 0)
	view("Too big", "y".repeat(LinkLimits.MAX_MESSAGE_BYTES + 1))
	check(viewed.count == count and main_lines().size() == size, "a body over the link's limit never reaches the reader")
	check(link.decoder.drops.get(ProtocolDecoder.DROP_TOO_BIG, 0) == dropped + 1, "the decoder counted it: %s" % [link.decoder.drops])
