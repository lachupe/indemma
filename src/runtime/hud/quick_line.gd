class_name QuickLine
extends RefCounted

const ROOM: String = "-room"
const MOB: String = "-mob"
const ITEM: String = "-item"
const PLACES: PackedStringArray = ["-room", "-mob", "-item"]
const LAYERS: PackedStringArray = ["-char", "-core"]
const FOR_OPTION: String = "-for"
const PRIORITY_OPTION: String = "-pri"
const HERE: String = "here"
const ROOM_PREFIXES: PackedStringArray = [RoomKey.SERVER_PREFIX, RoomKey.LINEAGE_PREFIX, RoomKey.LOCAL_PREFIX]

var layer: String = ""
var place: String = ""
var word: String = ""
var priority: int = QuickButtons.PRIORITY_USUAL
var seconds: float = INF
var rest: String = ""
var label: String = ""
var command: String = ""
var error: String = ""

static func head_of(args: String) -> QuickLine:
	var out := QuickLine.new()
	out.rest = args.strip_edges()
	while out.error.is_empty() and out.take_option():
		pass
	return out

static func read(args: String) -> QuickLine:
	var out: QuickLine = head_of(args)
	if not out.error.is_empty():
		return out
	var parts: Array[String] = CommandEngine.split_assignment(out.rest)
	out.label = parts[0]
	out.command = parts[1] if parts.size() > 1 else ""
	if parts.size() < 2:
		out.error = "#quick wants LABEL=COMMAND (#unquick LABEL takes it away)."
	elif not QuickButtons.valid_label(out.label):
		out.error = "#quick: %s is no label (at most %d letters, no = ; or braces)." % [out.label, QuickButtons.LABEL_LETTERS]
	elif out.place.is_empty() and not out.layer.is_empty():
		out.error = "#quick %s goes with -room, -mob or -item, the saved buttons." % out.layer
	elif not out.place.is_empty() and not is_inf(out.seconds):
		out.error = "#quick %s: a saved button stands as long as its place does, so -for does not go with it." % out.place
	return out

static func is_room(text: String) -> bool:
	if "=" in text:
		return false
	for prefix: String in ROOM_PREFIXES:
		if text.begins_with(prefix) and text.length() > prefix.length():
			return true
	return text == HERE or (text.is_valid_int() and text[0] >= "0" and text[0] <= "9")

func take_option() -> bool:
	var option: String = rest.get_slice(" ", 0)
	var after: String = rest.substr(option.length()).strip_edges()
	if option in LAYERS:
		layer = option
		rest = after
		return true
	if option not in PLACES and option != FOR_OPTION and option != PRIORITY_OPTION:
		return false
	var value: String = after.get_slice(" ", 0)
	if option in PLACES:
		if not place.is_empty():
			error = "#quick takes one of -room, -mob and -item."
			return false
		place = option
		if option == ROOM and not is_room(value):
			word = HERE
			rest = after
			return true
		word = value.to_lower()
		if option != ROOM and CreatureCatalogue.split_words(value) != PackedStringArray([word]):
			error = "#quick %s wants one word of the name, not %s." % [option, "nothing" if value.is_empty() else value]
			return false
	elif option == FOR_OPTION:
		if not value.is_valid_float() or value.to_float() <= 0.0:
			error = "#quick -for wants a number of seconds over 0, not %s." % ("nothing" if value.is_empty() else value)
			return false
		seconds = value.to_float()
	else:
		if not value.is_valid_int() or value.to_int() < QuickButtons.PRIORITY_LEAST or value.to_int() > QuickButtons.PRIORITY_MOST:
			error = "#quick -pri wants %d to %d, not %s." % [QuickButtons.PRIORITY_LEAST, QuickButtons.PRIORITY_MOST,
				"nothing" if value.is_empty() else value]
			return false
		priority = value.to_int()
	rest = after.substr(value.length()).strip_edges()
	return true

func is_off() -> bool:
	return command.strip_edges().is_empty()

func where() -> String:
	return place + " " + word

func key() -> String:
	return where() + " " + label

func line() -> String:
	return "#quick %s %s%s=%s" % [where(), "-pri %d " % priority if priority != QuickButtons.PRIORITY_USUAL else "", label,
		InputProfile.written_body(command)]
