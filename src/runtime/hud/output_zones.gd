class_name OutputZones
extends RefCounted

const TABS: PackedStringArray = ["log", "comms", "combat", "group", "info"]
const FOR_OPTION: String = "-for"
const TO_OPTION: String = "-to"
const CLEAR_OPTION: String = "-clear"
const END_OF_OPTIONS: String = "--"
const BOLD_WORD: String = "bold"

class StyledLine:
	extends RefCounted
	var tab: String = "log"
	var colour: String = ""
	var bold: bool = false
	var seconds: float = -1.0
	var clear: bool = false
	var text: String = ""
	var error: String = ""

var console: ConsolePanel
var notice: Callable
var notice_clear: Callable
var banner: Callable
var banner_clear: Callable
var status: Callable
var status_clear: Callable
var tells: Callable
var tells_clear: Callable
var fight: Callable
var fight_clear: Callable
var gauge_set: Callable
var gauge_remove: Callable
var gauge_clear: Callable
var gauge_list: Callable

static func parse(args: String, context: Dictionary, allow_to: bool, allow_for: bool, allow_clear: bool = false) -> StyledLine:
	var out := StyledLine.new()
	var rest: String = args.strip_edges()
	var stop_words: bool = false
	while not rest.is_empty():
		var head: String = rest.get_slice(" ", 0)
		var lower: String = head.to_lower()
		if head == END_OF_OPTIONS:
			rest = rest.substr(head.length()).strip_edges()
			stop_words = true
			break
		if allow_to and lower == TO_OPTION:
			rest = rest.substr(head.length()).strip_edges()
			var tab: String = rest.get_slice(" ", 0).to_lower()
			if tab.is_empty() or tab not in TABS:
				out.error = "%s is no tab (%s)" % ["nothing" if tab.is_empty() else tab, ", ".join(TABS)]
				return out
			out.tab = tab
			rest = rest.substr(rest.get_slice(" ", 0).length()).strip_edges()
			continue
		if allow_for and lower == FOR_OPTION:
			rest = rest.substr(head.length()).strip_edges()
			var value: String = rest.get_slice(" ", 0)
			if value.is_empty() or not value.is_valid_float() or float(value) < 0.0:
				out.error = "-for wants a number of seconds (0 or more), not %s" % ("nothing" if value.is_empty() else value)
				return out
			out.seconds = float(value)
			rest = rest.substr(value.length()).strip_edges()
			continue
		if allow_clear and lower == CLEAR_OPTION:
			out.clear = true
			rest = rest.substr(head.length()).strip_edges()
			continue
		break
	if not stop_words:
		while not rest.is_empty():
			var word: String = rest.get_slice(" ", 0)
			var lower: String = word.to_lower()
			if not out.bold and lower == BOLD_WORD:
				out.bold = true
				rest = rest.substr(word.length()).strip_edges()
				continue
			if out.colour.is_empty() and LineFates.PALETTE.has(lower):
				out.colour = LineFates.PALETTE[lower]
				rest = rest.substr(word.length()).strip_edges()
				continue
			break
	out.text = rest
	if out.text.is_empty() and not out.clear:
		out.text = str(context.get("0", ""))
	return out

func run_print(args: String, context: Dictionary) -> String:
	var parsed: StyledLine = parse(args, context, true, false, false)
	if not parsed.error.is_empty():
		return parsed.error
	if parsed.text.strip_edges().is_empty():
		return "nothing to print"
	if console == null:
		return "no console"
	if parsed.tab == "log":
		var tint: String = parsed.colour if not parsed.colour.is_empty() else HudStyle.markup_colour(&"text")
		console.write_reply(parsed.text, tint, parsed.bold)
	else:
		console.write_to(parsed.tab, parsed.text, parsed.colour, parsed.bold)
	return ""

func run_notice(args: String, context: Dictionary) -> String:
	var parsed: StyledLine = parse(args, context, false, true, true)
	if not parsed.error.is_empty():
		return parsed.error
	if parsed.clear:
		if not notice_clear.is_valid():
			return "the notice is not there"
		notice_clear.call()
		return ""
	if parsed.text.strip_edges().is_empty():
		return "nothing to show"
	if not notice.is_valid():
		return "the notice is not there"
	var duration: float = parsed.seconds if parsed.seconds >= 0.0 else HighlightNotice.LIFETIME
	notice.call(parsed.text, parsed.colour, duration, parsed.bold)
	return ""

func run_banner(args: String, context: Dictionary) -> String:
	var parsed: StyledLine = parse(args, context, false, true, true)
	if not parsed.error.is_empty():
		return parsed.error
	if parsed.clear:
		if not banner_clear.is_valid():
			return "the banner is not there"
		banner_clear.call()
		return ""
	if parsed.text.strip_edges().is_empty():
		return "nothing to show"
	if not banner.is_valid():
		return "the banner is not there"
	var duration: float = parsed.seconds if parsed.seconds >= 0.0 else GroupCalls.BANNER_SECONDS
	banner.call(parsed.text, parsed.colour, duration, parsed.bold)
	return ""

func run_status(args: String, context: Dictionary) -> String:
	var parsed: StyledLine = parse(args, context, false, false, true)
	if not parsed.error.is_empty():
		return parsed.error
	if parsed.clear:
		if not status_clear.is_valid():
			return "the status is not there"
		status_clear.call()
		return ""
	if parsed.text.strip_edges().is_empty():
		return "nothing to show"
	if not status.is_valid():
		return "the status is not there"
	status.call(parsed.text, parsed.colour, parsed.bold)
	return ""

func run_tells(args: String, context: Dictionary) -> String:
	var parsed: StyledLine = parse(args, context, false, true, true)
	if not parsed.error.is_empty():
		return parsed.error
	if parsed.clear:
		if not tells_clear.is_valid():
			return "the tells area is not there"
		tells_clear.call()
		return ""
	if AnsiText.plain(parsed.text).strip_edges().is_empty():
		return "nothing to show"
	if not tells.is_valid():
		return "the tells area is not there"
	var duration: float = parsed.seconds if parsed.seconds >= 0.0 else FloatingMessages.HOLD_SECONDS
	tells.call(parsed.text, parsed.colour, duration, parsed.bold)
	return ""

func run_fight(args: String, context: Dictionary) -> String:
	var parsed: StyledLine = parse(args, context, false, true, true)
	if not parsed.error.is_empty():
		return parsed.error
	if parsed.clear:
		if not fight_clear.is_valid():
			return "the fight line is not there"
		fight_clear.call()
		return ""
	if parsed.text.strip_edges().is_empty():
		return "nothing to show"
	if not fight.is_valid():
		return "the fight line is not there"
	var duration: float = parsed.seconds if parsed.seconds >= 0.0 else GroupCalls.BANNER_SECONDS
	fight.call(parsed.text, parsed.colour, duration, parsed.bold)
	return ""

func run_gauge(args: String, _context: Dictionary, reply: Callable = Callable()) -> String:
	if args.strip_edges().is_empty():
		if not gauge_list.is_valid():
			return "gauges are not there"
		if reply.is_valid():
			reply.call(str(gauge_list.call()))
		return ""
	var parsed: StyledLine = parse(args, {}, false, true, true)
	if not parsed.error.is_empty():
		return parsed.error
	if parsed.clear:
		if not gauge_clear.is_valid():
			return "gauges are not there"
		gauge_clear.call()
		return ""
	var eq: int = parsed.text.find("=")
	if eq < 0:
		return "wants NAME=VALUE, NAME= to remove, or -clear"
	var label: String = parsed.text.substr(0, eq).strip_edges()
	var val: String = parsed.text.substr(eq + 1).strip_edges()
	if label.is_empty():
		return "wants a name before ="
	if val.is_empty():
		if not gauge_remove.is_valid():
			return "gauges are not there"
		gauge_remove.call(label)
		return ""
	if not gauge_set.is_valid():
		return "gauges are not there"
	var duration: float = parsed.seconds if parsed.seconds >= 0.0 else 0.0
	return str(gauge_set.call(label, val, parsed.colour, duration, parsed.bold))
