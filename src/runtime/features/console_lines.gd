class_name ConsoleLines
extends RefCounted

# One tab's lines of the console (the Transcript's Main and sorted tabs, the Log; facts row `console.line`, FEAT.485,
# Fable's UI plan owner 7): each line's text as its label shows it (BBCode), and beside it the time it arrived and its
# kind where known. Kept together, so a line and its time can never come apart: add() keeps both, trim() drops both.
# Nothing here draws; the time gutter (TimeGutter) reads the times beside the label without touching its text, and the
# label never carries a time of its own.
#
# Lines are numbered from the first ever added to the tab: `dropped` is how many fell off the top, so line `n` (that
# numbering) is at index `n - dropped` while it is kept.

## The text of each line kept, oldest first.
var lines: PackedStringArray = []
## Each line's arrival, unix seconds; 0 for a line whose time is not known.
var times: PackedFloat64Array = []
## Each line's kind where known ("" otherwise): "mud" (MUME's output), "notice" (the client's own), "echo" (a command
## the player sent), "viewed" (a text MUME sent to its viewer), or the Log entry's source.
var kinds: PackedStringArray = []
## How many lines were dropped off the top since the tab began.
var dropped: int = 0

## Keeps one line, its arrival and its kind.
func add(line: String, time: float, kind: String = "") -> void:
	lines.append(line)
	times.append(time)
	kinds.append(kind)

func size() -> int:
	return lines.size()

## Drops the oldest lines beyond `keep`; returns how many went.
func trim(keep: int) -> int:
	var over: int = lines.size() - keep
	if over <= 0:
		return 0
	lines = lines.slice(over)
	times = times.slice(over)
	kinds = kinds.slice(over)
	dropped += over
	return over

## Every line again (the Log's filter changed): the old ones count as dropped, so a label showing them knows to write
## the tab whole.
func replace(new_lines: PackedStringArray, new_times: PackedFloat64Array, new_kinds: PackedStringArray) -> void:
	dropped += lines.size()
	lines = new_lines
	times = new_times
	kinds = new_kinds

## The arrival of line `number` (counted from the tab's first line), 0 where it is no longer kept or not known.
func time_of(number: int) -> float:
	var at: int = number - dropped
	return times[at] if at >= 0 and at < times.size() else 0.0
