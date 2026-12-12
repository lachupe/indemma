# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func words(notices: EffectNotices) -> Array:
	return notices.lines.map(func(line: Dictionary) -> String: return EffectNotices.words_of(line))

func run() -> void:
	var moments := CharMoments.new()
	var notices := EffectNotices.new()
	root.add_child(notices)
	notices.size = Vector2(400.0, 200.0)
	notices.bind(CharAffects.new(), HudIcons.new())
	notices.follow_moments(moments)

	moments.say(CharMoments.ACHIEVEMENT, MessagePlaces.GOT, "Achievement: First blood")
	moments.say(CharMoments.SECRET, MessagePlaces.GOT, "Secret found: north")
	check_eq(words(notices), ["Achievement: First blood", "Secret found: north"], "an achievement and a secret found are toasts, the newest last")

	check_eq(notices.drift(), notices.ROW, "a new toast pushes the older ones down by its row, to rise back")
	notices.advance(0.1)
	check(notices.drift() > 0.0 and notices.drift() < notices.ROW, "and they drift up over time, not at once: %s" % [notices.drift()])
	notices.advance(EffectNotices.DRIFT_SECONDS)
	check_eq(notices.drift(), 0.0, "until they stand in their places")

	notices.lines.clear()
	for index: int in range(EffectNotices.MOST + 2):
		moments.say(CharMoments.SECRET, MessagePlaces.GOT, "Secret found: %d" % index)
		notices.lines.back()["name"] = "secret%d" % index
	check(notices.lines.size() <= EffectNotices.MOST, "no more than the most stand: %d" % notices.lines.size())

	notices.advance(EffectNotices.LIFETIME + EffectNotices.FADE)
	check(notices.lines.is_empty(), "every toast fades by itself")
	notices.free()
	end_test(1 if failed else 0)
