class_name ReactionPlaces
extends RefCounted

var hud: Hud
var console: ConsolePanel
var comms: Callable = Callable()

func show(zone: String, words: String, colour: String = "") -> void:
	if words.strip_edges().is_empty():
		return
	match zone:
		Reactions.LOG:
			if console != null:
				console.write_log_note(words, colour, {"plain": words, "text": words, "local": true, "route": "log",
					"source": "reaction", "tags": ["client"]})
		Reactions.INFO:
			if console != null:
				console.write_to(Reactions.INFO, words, colour)
		Reactions.COMMS:
			if comms.is_valid():
				comms.call(words)
		Reactions.TOAST, Reactions.CARD:
			hud.highlight_notice.add(words, colour)
		Reactions.CHANGE:
			hud.notices.add_words(words, colour)
		Reactions.BANNER:
			hud.group_calls().show_banner(words, colour)
		Reactions.LINE:
			hud.group_calls().show_line(words, colour)
		Reactions.FLOAT:
			hud.messages.add(words, Color.from_string(colour, HudStyle.CLEAR))

func warn(zone: String, words: String, colour: String) -> void:
	show(zone, words, colour if not colour.is_empty() or zone != Reactions.TOAST
		else HudStyle.ink(hud.highlight_notice, &"warning").to_html(false))
