class_name CharNeeds
extends RefCounted

# Hunger and thirst as MMapper sends them (FIX.188, ARCH.8 slice 3): MMapper.Char.Needs {hungry, thirsty} (each left out until
# a line spoke of it), whole at each change. It is the only source: the client reads no MUME text for the needs (the Log.Line
# and Char.Command readings are deleted). GMCP Group's own member carries `hungry`/`thirsty` too, but MUME sends them at login
# and never again, and stat's `condition` comes only when the player asks. So the strip's troubles read this first
# (EffectBubbles.live()). Owned by CharSheet (CharSheet.needs), cleared with it. tests/effect_bubbles_smoke.gd.

## Emitted when a need came on or went off (`key`, `on`); not for the first word of it (after clear() or at login: a
## snapshot, not news).
signal changed_need(key: String, on: bool)

## The needs, as the effects table names them in its `flag` (data/ui/affects.json: hunger is "hungry").
const KEYS: PackedStringArray = ["hungry", "thirsty"]

## Seconds now, on the sheet's clock; a test or the owner replaces it.
var default_clock := SessionClock.new()
var clock: Callable = default_clock.seconds
## key ("hungry", "thirsty") -> {on: bool, at: seconds, line: what said it}.
var told: Dictionary = {}

func receive(package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	var data: Dictionary = payload
	if package != Protocol.MMAPPER_CHAR_NEEDS:
		return
	for key: String in KEYS:
		if data.get(key) is bool:
			_tell(key, bool(data[key]), Protocol.MMAPPER_CHAR_NEEDS)

## What the lines say of a need: 1, 0, or -1 when they have said nothing.
func state(key: String) -> int:
	if not told.has(key):
		return -1
	return 1 if bool(told[key]["on"]) else 0

## When the lines last said it, or -1.0.
func told_at(key: String) -> float:
	return float(told[key]["at"]) if told.has(key) else -1.0

func clear() -> void:
	told.clear()

func _tell(key: String, on: bool, line: String) -> void:
	var was: int = state(key)
	told[key] = {"on": on, "at": float(clock.call()), "line": line}
	if was >= 0 and was != (1 if on else 0):
		changed_need.emit(key, on)
