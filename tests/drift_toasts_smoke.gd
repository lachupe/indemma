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
	check(not notices.line_rect(0).intersects(notices.line_rect(1)) and notices.clip_contents,
		"the sliding rows stay apart and inside the notices area")
	check_eq(notices.line_at(notices.line_rect(0).get_center()), 0, "the tooltip follows the moving row")
	notices.advance(EffectNotices.DRIFT_SECONDS)
	check_eq(notices.drift(), 0.0, "until they stand in their places")

	notices.lines.clear()
	for index: int in range(EffectNotices.MOST + 2):
		moments.say(CharMoments.SECRET, MessagePlaces.GOT, "Secret found: %d" % index)
		notices.lines.back()["name"] = "secret%d" % index
	check(notices.lines.size() <= EffectNotices.MOST, "no more than the most stand: %d" % notices.lines.size())

	notices.advance(EffectNotices.LIFETIME + EffectNotices.FADE)
	check(notices.lines.is_empty(), "every toast fades by itself")
	for key: String in ["strength", "shield", "armour", "bless", "strength", "haste"]:
		notices.add(key, "gained")
	check(words(notices).has("Strength gained ×2") and not words(notices).has("Shield gained"),
		"a burst keeps a refreshed notice ahead of the oldest one")
	notices.affects.clear()
	check(notices.lines.is_empty() and not notices.is_processing(), "session changes clear the old character's notices")
	notices.free()
	end_test(1 if failed else 0)
