class_name Peeks
extends Node

# What a held key shows (FEAT.478 slice 2; facts row hud.peek; Fable's plan 1.1, owner 2). A peek is a row:
#
#   {name, show_after, min_show, max_show, spoiled_by_other_key, show(), hide()}
#
# shown once its key has been held `show_after` seconds, for at least `min_show` seconds and at most `max_show` (0: as
# long as the key is held), and not at all when `spoiled_by_other_key` and another key came while it was down. A key
# asks with `#peek NAME` as its press binding: the runner hands its Hold here (HeldKeys knows when it ends, cut off
# included). NAME is a peek, or a group of peeks shown by one key, each with its own delay: `reveal` is what Alt shows
# (the lines' times at 0.2 s, FEAT.485; the key hints at 3 s). Nothing here reads a key.
#
# Only the left Alt with no Ctrl counts for a peek held on Alt: AltGr, on European layouts, arrives as Ctrl+Alt or as
# the right Alt, and typing a character with it must show nothing.
#
# The rows registered: `keys` (the key hints, KeyHints; its delay the setting Game › Key hints) and `times` (the times at
# the left of the Transcript's and the Log's lines, TimeGutter.peek(); FEAT.485).

class Peek extends RefCounted:
	var name: String = ""
	## Seconds held before it shows; below 0 never. `delay` (Callable() -> float), when given, is read instead: a setting.
	var show_after: float = 0.0
	var delay: Callable = Callable()
	## Seconds it stays at least once shown, though the key is let go sooner.
	var min_show: float = 0.0
	## Seconds it stays at most, the key still held; 0 for no limit.
	var max_show: float = 0.0
	var spoiled_by_other_key: bool = true
	var show: Callable = Callable()
	var hide: Callable = Callable()

	func after() -> float:
		return float(delay.call()) if delay.is_valid() else show_after

## One peek asked for by one hold: how long held, whether shown and for how long.
class Watch extends RefCounted:
	var peek: Peek
	var hold: HeldKeys.Hold
	var held: float = 0.0
	var shown: bool = false
	var shown_for: float = 0.0

var rows: Dictionary[String, Peek] = {}
## A group's name -> the peeks it shows.
var groups: Dictionary[String, PackedStringArray] = {}
var _watching: Array[Watch] = []

func _init() -> void:
	name = "Peeks"
	groups["reveal"] = PackedStringArray(["times", "keys"])

## Registers a peek; returns it, for the owner to keep.
func add(peek: Peek) -> Peek:
	rows[peek.name] = peek
	return peek

## Why `#peek NAME` would do nothing, "" when it shows something.
func refusal(peek_name: String) -> String:
	if rows.has(peek_name) or groups.has(peek_name):
		return ""
	return "no peek %s (%s)" % [peek_name, ", ".join(rows.keys() + groups.keys())]

## A held key asks for a peek or a group (`#peek NAME`). Returns why nothing was asked, "".
func watch(peek_name: String, hold: HeldKeys.Hold) -> String:
	if hold == null:
		return "bind it to a key (Alt=#peek reveal): it shows while the key is held"
	var why: String = refusal(peek_name)
	if not why.is_empty():
		return why
	if altgr(hold):
		return ""
	var names: PackedStringArray = groups.get(peek_name, PackedStringArray([peek_name]))
	for named: String in names:
		if rows.has(named):
			var asked := Watch.new()
			asked.peek = rows[named]
			asked.hold = hold
			_watching.append(asked)
	return ""

## Whether a hold is AltGr's rather than the left Alt's: Alt with Ctrl, or the right Alt.
static func altgr(hold: HeldKeys.Hold) -> bool:
	var press: InputEventKey = hold.press
	return press.alt_pressed and (press.ctrl_pressed or press.location == KEY_LOCATION_RIGHT)

## The peeks showing now, by name.
func showing() -> PackedStringArray:
	var out: PackedStringArray = []
	for asked: Watch in _watching:
		if asked.shown and asked.peek.name not in out:
			out.append(asked.peek.name)
	return out

func _process(delta: float) -> void:
	tick(delta)

## Time passes: each peek asked for shows, stays or goes by its row.
func tick(delta: float) -> void:
	for asked: Watch in _watching.duplicate():
		var peek: Peek = asked.peek
		var spoiled: bool = peek.spoiled_by_other_key and asked.hold.spoiled
		if not asked.shown:
			var after: float = peek.after()
			if asked.hold.ended or spoiled or after < 0.0:
				_watching.erase(asked)
				continue
			asked.held += delta
			if asked.held >= after:
				asked.shown = true
				if peek.show.is_valid():
					peek.show.call()
			continue
		asked.shown_for += delta
		var over: bool = peek.max_show > 0.0 and asked.shown_for >= peek.max_show
		if over or ((asked.hold.ended or spoiled) and asked.shown_for >= peek.min_show):
			_watching.erase(asked)
			if peek.name not in showing() and peek.hide.is_valid():
				peek.hide.call()
