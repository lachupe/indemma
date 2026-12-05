class_name BuildClock
extends RefCounted
## A room build's finer clock (the user, 2026-10-09: "what really takes the time when a room is built the first time"):
## named laps inside the sides (lap()) and the time spent in the map's data accessors (enter()/leave()), the outermost
## of those summed as `data`. Off unless a probe sets `on` (tools/bake_probe.gd --clock); off, each mark is one check.
## Main thread only: a worker's calls while `on` would be counted too, so the probe turns the window's workers off.

static var on: bool = false
## Microseconds and calls by name.
static var usec: Dictionary[StringName, int] = {}
static var calls: Dictionary[StringName, int] = {}
## The outermost data accessors' time, and how deep the accessors are nested now.
static var data_usec: int = 0
static var _depth: int = 0

static func clear() -> void:
	usec.clear()
	calls.clear()
	data_usec = 0
	_depth = 0

static func now() -> int:
	return Time.get_ticks_usec() if on else 0

## What ran since `since` was `name`; returns the time now, the next lap's start.
static func lap(name: StringName, since: int) -> int:
	if not on:
		return 0
	var at: int = Time.get_ticks_usec()
	usec[name] = usec.get(name, 0) + at - since
	calls[name] = calls.get(name, 0) + 1
	return at

static func enter() -> int:
	_depth += 1
	return Time.get_ticks_usec()

static func leave(name: StringName, since: int) -> void:
	var took: int = Time.get_ticks_usec() - since
	_depth -= 1
	usec[name] = usec.get(name, 0) + took
	calls[name] = calls.get(name, 0) + 1
	if _depth == 0:
		data_usec += took
