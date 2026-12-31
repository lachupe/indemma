class_name AwayWords
extends RefCounted

# The words for a character out of its room with the session up (SessionController.leave_game(), the explorer's
# show_away()): the room panel's title and the one dim line under it, and the status pill's word. One notice style for
# every such state (FEAT.195, FEAT.237; decided by Fable, 2026-11-12, user asleep): the room panel's card, title and one
# line, for the states in the game or at MUME's menu; the start window's notice for a link that is down. No banner. The card itself has one writer, MapExplorer.update_room_details()
# (FIX.862).

## game_away -> [title, line].
const WORDS: Dictionary = {
	"rented": ["Rented", "The character has rented and left the game. MUME is at its account menu."],
	"quit": ["Quit", "The character has quit the game. MUME is at its account menu."],
	"menu": ["At the menu", "No character is in the game. MUME is at its account menu."],
	"gone": ["Disconnected", "The connection to MUME is closed. No character is in the game."],
	# Idle too long (FEAT.195): out of its room, still in the game; the next command brings it back.
	"void": ["In the void", "Idle too long. Any command brings you back."],
}

## [title, line] for `why`; an unknown one is its own word, capitalised, with no line.
static func of(why: String) -> Array:
	return WORDS.get(why, [why.capitalize(), ""])

static func closed(why: String) -> String:
	var said: String = why.trim_suffix(".") if not why.is_empty() else "MUME closed the connection"
	return said.left(1).to_upper() + said.substr(1) + "."

## The status pill's word for MMapper's `game`: "" while playing or unsaid, else the title in lower case ("in the void").
static func pill(game: String) -> String:
	return "" if game.is_empty() or game == "playing" else str(of(game)[0]).to_lower()
