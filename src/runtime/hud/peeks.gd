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
# (the lines' times at 0.2 s, FEAT.485; the key hints at 3 s; the room's usable things at 0.3 s). Nothing here reads a key.
#
# Only the left Alt with no Ctrl counts for a peek held on Alt: AltGr, on European layouts, arrives as Ctrl+Alt or as
# the right Alt, and typing a character with it must show nothing.
#
# A peek shown at once (`show_after` 0) shows at the press itself, so a tap shorter than a frame still shows it its least.
# A screen button holds a peek as a key does (watch_button(): its press, its release); a peek with a most (`max_show`)
# may be asked with no key at all (a typed `#peek stat`, a menu): it then shows until that most.
#
# The rows registered: `keys` (the key hints, KeyHints; its delay the setting Game › Key hints), `times` (the times at
# the left of the Transcript's and the Log's lines, TimeGutter.peek(); FEAT.485) `stat` (StatPeek, FEAT.479: MUME's
# `stat` in the lower right, at least 3 s, at most its timeout; Keypad Enter and the figures) and `things` (the silhouettes
# and words of what can be used in the room, ThingOutlines, FEAT.909; another key, so the Alt+W look ahead, takes them away).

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
	groups["reveal"] = PackedStringArray(["times", "keys", "things"])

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
	var why: String = refusal(peek_name)
	if not why.is_empty():
		return why
	var names: PackedStringArray = groups.get(peek_name, PackedStringArray([peek_name]))
	if hold == null:
		for named: String in names:
			if rows.has(named) and rows[named].max_show <= 0.0:
				return "bind it to a key (Alt=#peek reveal): it shows while the key is held"
		hold = unheld()
	if altgr(hold):
		return ""
	for named: String in names:
		if rows.has(named):
			var asked := Watch.new()
			asked.peek = rows[named]
			asked.hold = hold
			_watching.append(asked)
			# Shown at once: at the press itself, so that a release in the same frame still leaves it its least.
			if asked.peek.after() == 0.0:
				show_now(asked)
	return ""

## A screen button holds `peek_name` as a key does: from now to the button's release (its button_up, or the mouse let go
## over it: a button that turned disabled while pressed, as the figures do while `stat` is answered, says no button_up).
func watch_button(peek_name: String, button: BaseButton) -> String:
	var hold: HeldKeys.Hold = unheld()
	var why: String = watch(peek_name, hold)
	if not why.is_empty():
		return why
	var up: Callable = func() -> void: hold.finish(false)
	var mouse_up: Callable = func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and not click.pressed:
			hold.finish(false)
	button.button_up.connect(up)
	button.gui_input.connect(mouse_up)
	hold.on_end(func(_ended: HeldKeys.Hold) -> void:
		if is_instance_valid(button):
			button.button_up.disconnect(up)
			button.gui_input.disconnect(mouse_up))
	return ""

## A hold no key makes: a button's, or none (a peek with a most then shows until it).
static func unheld() -> HeldKeys.Hold:
	var hold := HeldKeys.Hold.new()
	hold.press = InputEventKey.new()
	hold.since = Time.get_ticks_msec()
	return hold

func show_now(asked: Watch) -> void:
	asked.shown = true
	if asked.peek.show.is_valid():
		asked.peek.show.call()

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

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.peeks")
	process_frame_work(delta)
	FrameBudget.end(&"hud.peeks")

func process_frame_work(delta: float) -> void:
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
				show_now(asked)
			continue
		asked.shown_for += delta
		var over: bool = peek.max_show > 0.0 and asked.shown_for >= peek.max_show
		if over or ((asked.hold.ended or spoiled) and asked.shown_for >= peek.min_show):
			_watching.erase(asked)
			if peek.name not in showing() and peek.hide.is_valid():
				peek.hide.call()
