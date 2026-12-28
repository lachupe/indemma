class_name ReactionPlaces
extends RefCounted

var hud: Hud
var console: ConsolePanel
var comms: Callable = Callable()

func tell(words: String, id: String) -> void:
	var answer: Reactions.Answer = hud.reactions.answer(id)
	hud.reactions.ring(answer)
	show(answer.zone, words, answer.colour)

func show(zone: String, text: String, colour: String = "") -> void:
	var words: String = AnsiText.plain(text).strip_edges()
	if words.is_empty():
		return
	match zone:
		Reactions.LOG:
			if console != null:
				console.write_log_note(words, colour, {"plain": words, "text": words, "local": true, "route": "log",
					"source": "reaction", "tags": ["client"]})
		Reactions.INFO, Reactions.COMBAT, Reactions.GROUP:
			if console != null:
				console.write_to(zone, text, colour)
		Reactions.TRANSCRIPT:
			if console != null:
				console.write_notice(words, colour)
		Reactions.SYSTEM:
			IoQueue.log_line(words)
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
			hud.messages.add(words, HudStyle.told(colour, HudStyle.CLEAR))

func warn(zone: String, words: String, colour: String) -> void:
	show(zone, words, colour if not colour.is_empty() or zone != Reactions.TOAST
		else HudStyle.ink(hud.highlight_notice, &"warning").to_html(false))
