class_name SessionClock
extends RefCounted

# The session readers' one clock (ARCH.5): monotonic seconds for waits, settling and ageing, milliseconds for the doors'
# gaps, and the wall clock for what is persisted or shown as a date. SessionReaders.use_clock() hands it to every
# reader with a timing, so a test sets one clock and drives them all; the readers keep their own `clock` Callables for
# the tests that still set one by hand.

## While not null, the time every reading gives, in seconds: what a test moves with set_to() and advance().
var _fixed: float = -1.0
var _frozen: bool = false
var _wall_offset: float = 0.0

## A clock that stands still at `seconds` until moved.
static func frozen_at(seconds: float, wall_seconds: float = 1760000000.0) -> SessionClock:
	var clock := SessionClock.new()
	clock.set_to(seconds, wall_seconds)
	return clock

func set_to(seconds: float, wall_seconds: float = 1760000000.0) -> void:
	_frozen = true
	_fixed = seconds
	_wall_offset = wall_seconds - seconds

func advance(seconds: float) -> void:
	if _frozen:
		_fixed += seconds

## Monotonic seconds.
func seconds() -> float:
	return _fixed if _frozen else Time.get_ticks_msec() / 1000.0

## Monotonic milliseconds.
func msec() -> int:
	return int(round(_fixed * 1000.0)) if _frozen else Time.get_ticks_msec()

## Monotonic microseconds, for a stopwatch finer than a millisecond.
func usec() -> int:
	return int(round(_fixed * 1000000.0)) if _frozen else Time.get_ticks_usec()

## Unix seconds, for a time that is stored or shown.
func wall() -> float:
	return _fixed + _wall_offset if _frozen else Time.get_unix_time_from_system()
