class_name OutputZones
extends RefCounted

# Where `#show ZONE TEXT` puts a line (FEAT.368; docs/tasks/client-language/spec.md, "Actions, gags and output zones"):
#
#   log      the Log (ConsolePanel's "log" tab), a line of the client's own that opens no rule
#   comms, combat, group, info   the console's sorted tabs of those names (their strip is hidden, HUD v1 §7; the full
#            reader shows them)
#   notice   beside the player frame, for a few seconds (HighlightNotice: a level-3 Highlight's place)
#   banner   over the fight band in the middle of the screen (GroupCalls.show_banner(): a leader's call's place)
#   status   the menu bar's status line (StatusNotice)
#
# `bubble` (over the speaker) is not built. A zone only shows: nothing here sends.

const ZONES: PackedStringArray = ["log", "comms", "combat", "group", "info", "notice", "banner", "status"]

var console: ConsolePanel
## Callable(text: String) -> void for each of notice, banner, status.
var notice: Callable
var banner: Callable
var status: Callable

## Shows `text` in `zone`; "" when shown, else why not.
func show(zone: String, text: String) -> String:
	var name: String = zone.strip_edges().to_lower()
	if name not in ZONES:
		return "%s is no zone (%s)" % [zone, ", ".join(ZONES)]
	if text.strip_edges().is_empty():
		return "nothing to show"
	match name:
		"notice", "banner", "status":
			var sink: Callable = {"notice": notice, "banner": banner, "status": status}[name]
			if not sink.is_valid():
				return "the %s is not there" % name
			sink.call(text)
		"log":
			if console == null:
				return "no console"
			console.write_log_note(text, HudStyle.markup_colour(&"text"), {"plain": text, "text": text, "local": true, "route": "log",
				"source": "action", "tags": ["client"]})
		_:
			if console == null:
				return "no console"
			console.write_to(name, text)
	return ""

## `#show`'s arguments: ZONE and the rest; in an action with no TEXT, the line it matched ($0 of `context`).
func run(args: String, context: Dictionary) -> String:
	var text: String = args.strip_edges()
	var space: int = text.find(" ")
	var zone: String = text if space < 0 else text.substr(0, space)
	var said: String = "" if space < 0 else text.substr(space + 1).strip_edges()
	if said.is_empty():
		said = str(context.get("0", ""))
	return show(zone, said)
