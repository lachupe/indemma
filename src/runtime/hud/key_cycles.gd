class_name KeyCycles
extends RefCounted

# A key that cycles through a list of options (FEAT.478 slice 2; facts row input.cycle, part of the bindings owner with
# InputBindings and KeyPresses). The user, 2026-12-03:
#
#   "Holding CTRL and then pressing T cycles through the modes. Ctrl + T both released switches between the world and
#   previous or "selected" mode. [...] This would be also interesting for mood, alertness and spellcasting modes -
#   anywhere where we have this list of options and toggling between two variants"
#
# Written `#list view = log, transcript` (the options, in a bindings file) and `Ctrl+L = #cycle view` (the key):
#   - a quick tap of the chord (its keys let go, no second tap) toggles between the current option and its partner,
#     the last other one chosen;
#   - holding the modifier and tapping the key again steps through the whole list: the strip shows it, the candidate
#     marked (`shown`), the first step the one after the partner;
#   - letting the modifier go commits the candidate, and the option it left becomes the partner;
#   - Escape while the strip shows cancels; so does anything that cuts the keys off (KeyPresses.cancel()).
#
# A list is owned by its setting: the owner registers (own()) how to read its current option and which command applies
# one (mood: `#change mood X`, through ModeBadges, which sends MUME's `change mood X`). This class decides only which
# option; it never applies one itself: commit returns the owner's command line, which KeyPresses hands to the runner.
# Pure: told the presses and releases, so a test drives it with made-up ones.

signal shown(list_name: String, options: PackedStringArray, candidate: String)
signal hidden()

## A list's owner: current: Callable() -> String (its option now, "" while unknown); command: Callable(option) ->
## String (the command line that applies it); anchor: Callable() -> Rect2 (where the setting shows, global; the strip
## stands beside it).
class Owner extends RefCounted:
	var current: Callable
	var command: Callable
	var anchor: Callable

## The options by list name, as the bindings files give them (InputBindings.lay(): `#list NAME = a, b, c`).
var lists: Dictionary[String, PackedStringArray] = {}
var _owners: Dictionary[String, Owner] = {}
## The partner of each list: the option it last left.
var _partners: Dictionary[String, String] = {}
## The option each list was left at by the last commit: a change made elsewhere (a click on the mood) since makes the
## option it left the partner.
var _left_at: Dictionary[String, String] = {}

## The cycle being held now: its list, the options, where it began, the candidate, the modifiers whose release commits
## (none: its key's own release does), and whether a second tap has stepped it (the strip shows).
var session: Dictionary = {}

## An owner takes a list: its current option, the command that applies one, where it shows.
func own(list_name: String, current: Callable, command: Callable, anchor: Callable = Callable()) -> void:
	var owner := Owner.new()
	owner.current = current
	owner.command = command
	owner.anchor = anchor
	_owners[list_name] = owner

func owned(list_name: String) -> bool:
	return _owners.has(list_name)

## Where a list's setting shows, global; an empty Rect2 when its owner says nothing.
func anchor_of(list_name: String) -> Rect2:
	var owner: Owner = _owners.get(list_name)
	if owner == null or not owner.anchor.is_valid():
		return Rect2()
	var rect: Variant = owner.anchor.call()
	return rect if rect is Rect2 else Rect2()

## Why `#cycle NAME` cannot run, "" when it can.
func refusal(list_name: String) -> String:
	if not lists.has(list_name) or lists[list_name].size() < 2:
		return "no list %s with two options or more (#list %s = a, b)" % [list_name, list_name]
	if not _owners.has(list_name):
		return "no setting owns the list %s (owned: %s)" % [list_name, ", ".join(_owners.keys())]
	return ""

func current_of(list_name: String) -> String:
	var owner: Owner = _owners.get(list_name)
	return str(owner.current.call()) if owner != null and owner.current.is_valid() else ""

## The option a tap would go to: the partner, else the option after the current one.
func partner_of(list_name: String) -> String:
	var options: PackedStringArray = lists.get(list_name, PackedStringArray())
	var now: String = current_of(list_name)
	var left: String = str(_left_at.get(list_name, ""))
	if not left.is_empty() and left != now and left in options:
		return left
	var partner: String = str(_partners.get(list_name, ""))
	if not partner.is_empty() and partner != now and partner in options:
		return partner
	return step_from(options, now)

## The option after `from` in `options`, wrapping; the first when `from` is none of them.
static func step_from(options: PackedStringArray, from: String) -> String:
	if options.is_empty():
		return ""
	var at: int = options.find(from)
	return options[(at + 1) % options.size()] if at >= 0 else options[0]

## The chord of `#cycle NAME` pressed (its Hold: its modifiers commit when let go). Returns why it did nothing ("").
func press(list_name: String, modifiers: Array[Key], key: Key) -> String:
	var why: String = refusal(list_name)
	if not why.is_empty():
		return why
	if not session.is_empty() and session["name"] == list_name:
		session["candidate"] = step_from(session["options"], str(session["candidate"]))
		session["stepped"] = true
		shown.emit(list_name, session["options"], str(session["candidate"]))
		return ""
	cancel()
	session = {"name": list_name, "options": lists[list_name], "from": current_of(list_name),
		"candidate": partner_of(list_name), "modifiers": modifiers.duplicate(), "key": key, "stepped": false}
	return ""

## A key let go: when it ends the cycle (a modifier of its chord, or the key itself where the chord has none), the
## owner's command for the candidate (nothing when it is the option already chosen).
func release(key: Key) -> Array[String]:
	if session.is_empty():
		return []
	var mods: Array = session["modifiers"]
	var modifier: Key = InputBindings.Chord.modifier_of(key)
	if (mods.is_empty() and key == session["key"]) or (modifier != KEY_NONE and modifier in mods):
		return commit()
	return []

## Ends the cycle on its candidate: the owner's command, [] when nothing changes.
func commit() -> Array[String]:
	var run: Array[String] = []
	if session.is_empty():
		return run
	var list_name: String = session["name"]
	var candidate: String = session["candidate"]
	var from: String = session["from"]
	var was_shown: bool = session["stepped"]
	session = {}
	if was_shown:
		hidden.emit()
	if candidate.is_empty() or candidate == from:
		return run
	if not from.is_empty():
		_partners[list_name] = from
	_left_at[list_name] = candidate
	var owner: Owner = _owners.get(list_name)
	var line: String = str(owner.command.call(candidate)) if owner != null and owner.command.is_valid() else ""
	if not line.is_empty():
		run.append(line)
	return run

## Escape while the strip shows: the cycle ends with nothing chosen. Whether it was showing (Escape is then taken).
func escape() -> bool:
	if session.is_empty() or not session["stepped"]:
		return false
	cancel()
	return true

## The keys cut off (focus lost, a dialog took the keyboard): nothing chosen.
func cancel() -> void:
	if session.is_empty():
		return
	print("Key cycle %s: cut off before its key was let go; stays at %s." % [session["name"], session["from"]])
	var was_shown: bool = session["stepped"]
	session = {}
	if was_shown:
		hidden.emit()

func showing() -> bool:
	return not session.is_empty() and session["stepped"] == true
