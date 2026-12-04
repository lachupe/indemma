# tier: fast
extends "res://tests/test_support.gd"

# The palette picker (LookCards, src/runtime/hud/look_cards.gd; FEAT.493 slice 4), synthetic, no map:
#   - one card for each palette offered, Westmarch first and chosen with no settings (the user, 2026-12-04: "remove
#     claude. make westmarch default offer 3 for selection"); each card has a size and its palette's name and line;
#   - a click on a card applies its palette at once (the project theme shows it) and says `chosen`; the chosen card is
#     the only one picked, and follows a change made elsewhere;
#   - a kept "claude" (or "classic", "charcoal") comes back as Westmarch and is kept so: the settings store's section
#     "hud" restores it (Hud.restore_settings()), its next save writes "westmarch";
#   - the first start's look step (LookWindow) stands with the cards and a primary Continue that says `done`; a run
#     whose settings keep a palette has chosen (Hud.look_chosen), one with none has not.
#
#   ./run.sh --headless --script tests/look_cards_smoke.gd

var failed: bool = false

## A left click in the middle of `card`, through the window's input as a player's would come.
func click(card: Control) -> void:
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.position = card.get_global_rect().get_center()
		press.global_position = press.position
		root.push_input(press)

func run() -> void:
	root.size = Vector2i(1600, 900)
	var hud := Hud.new()
	root.add_child(hud)
	await settle()
	# -- Three cards, Westmarch first and chosen --
	var cards := LookCards.new()
	cards.bind(hud.palette)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	cards.position = Vector2(40.0, 40.0)
	cards.size = Vector2(900.0, 320.0)
	layer.add_child(cards)
	await settle()
	check(cards.cards.keys() == [&"westmarch", &"imladris", &"gondor"], "three cards, Westmarch first: %s" % [cards.cards.keys()])
	check(hud.palette.preset == &"westmarch" and cards.current() == &"westmarch", "Westmarch is chosen with no settings")
	var picked: Array[StringName] = []
	for which: StringName in cards.cards:
		var card: LookCards.Card = cards.cards[which]
		check(card.size.x > 100.0 and card.size.y > 100.0, "%s's card has room: %s" % [which, card.size])
		check(not UiTheme.label(which).is_empty() and not UiTheme.line(which).is_empty(), "%s's card has its name and line" % which)
		if card.picked:
			picked.append(which)
	check(picked == [&"westmarch"], "only Westmarch's card is ringed: %s" % [picked])
	var lefts: Array[float] = []
	for which: StringName in cards.cards:
		lefts.append(cards.cards[which].global_position.x)
	check(lefts[0] < lefts[1] and lefts[1] < lefts[2] and is_equal_approx(cards.cards[&"westmarch"].global_position.y,
		cards.cards[&"gondor"].global_position.y), "side by side: %s" % [lefts])

	# -- A click applies at once --
	var said: Array[StringName] = []
	cards.chosen.connect(func(which: StringName) -> void: said.append(which))
	click(cards.cards[&"gondor"])
	await settle()
	check(said == [&"gondor"] and hud.palette.preset == &"gondor", "a click on Gondor chooses it and says so: %s" % [said])
	check(UiTheme.live(&"surface_window").is_equal_approx(UiTheme.colour(&"gondor", &"surface_window"))
		and UiTheme.live(&"text").is_equal_approx(UiTheme.colour(&"gondor", &"text")), "and the interface shows Gondor at once")
	check(cards.cards[&"gondor"].picked and not cards.cards[&"westmarch"].picked, "the ring moves to Gondor")
	hud.palette.set_preset(&"imladris")
	await settle()
	check(cards.cards[&"imladris"].picked and not cards.cards[&"gondor"].picked, "the cards follow a choice made elsewhere")

	# -- A kept "claude" becomes Westmarch, once --
	for former: String in ["claude", "classic", "charcoal"]:
		hud.palette.set_preset(&"gondor")
		hud.restore_settings({"palette": {"preset": former, "overrides": {}}})
		await settle(1)
		var kept: Dictionary = hud.settings()
		check(hud.palette.preset == &"westmarch" and (kept["palette"] as Dictionary)["preset"] == "westmarch"
			and cards.cards[&"westmarch"].picked, "a kept \"%s\" comes back as Westmarch and is kept so" % former)
	check(hud.look_chosen, "settings that keep a palette have chosen the look")
	hud.restore_settings({})
	check(not hud.look_chosen and hud.palette.preset == &"westmarch", "a first start (no palette kept) has not, and shows Westmarch")
	layer.queue_free()

	# -- The first start's look step --
	var step := LookWindow.new()
	hud.add_popup(step, true)
	step.open(hud.palette)
	await settle()
	check(step.visible and step.cards.cards.size() == 3 and step.cards.cards[&"westmarch"].picked,
		"the look step shows the three cards, Westmarch ringed")
	check(step.continue_button.get_meta(HudStyle.ROLE, &"") == &"primary" and step.continue_button.is_visible_in_tree(),
		"its Continue is the primary")
	click(step.cards.cards[&"imladris"])
	await settle()
	check(hud.palette.preset == &"imladris", "a click in the step applies at once")
	var done: Array[int] = [0]
	step.done.connect(func() -> void: done[0] += 1)
	step.continue_button.pressed.emit()
	await settle()
	check(done[0] == 1 and not step.visible, "Continue closes the step and says so")
	hud.palette.reset()
	hud.queue_free()
	await settle()
	if not failed:
		print("PASS: the palette picker: three cards, Westmarch first and chosen, a click applies, a kept claude is Westmarch, the look step")
	end_test(1 if failed else 0)
