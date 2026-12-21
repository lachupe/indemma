# tier: fast
extends "res://tests/test_support.gd"

# FEAT.433: the windows' one set of action states (ActionReceipt), on its own. Pending disables the controls it guards
# and gives them back as they were; each state shows in its palette token, a quote apart from a done action; a pending
# action with no answer is given up after PENDING_SECONDS; the empty state is a short line with the list's frame hidden.
#
#   ./run.sh --headless --script tests/action_receipt_smoke.gd

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var receipt := ActionReceipt.new()
	var go := Button.new()
	var already_off := Button.new()
	already_off.disabled = true
	var field := LineEdit.new()
	for control: Control in [receipt, go, already_off, field]:
		root.add_child(control)
	receipt.guard([go, already_off, field] as Array[Control])
	check(not receipt.visible and receipt.state == ActionReceipt.IDLE, "nothing shows to begin with")
	var settled: Array[int] = [0]
	receipt.settled.connect(func() -> void: settled[0] += 1)

	receipt.pending("Grab all: asked MUME…")
	check(receipt.visible and receipt.is_pending() and go.disabled and already_off.disabled and not field.editable,
		"pending: shown, the guarded controls wait")
	check(receipt.theme_type_variation == &"HudDim", "pending is dim: %s" % receipt.theme_type_variation)
	receipt.hold_again()
	go.disabled = false
	receipt.hold_again()
	check(go.disabled, "a window setting a guarded button anew while pending does not let it through")

	receipt.partial("Took 2 of 3; 1 left (marked).")
	check(not go.disabled and already_off.disabled and field.editable, "settled: the controls are as they were, an off one stays off")
	check(settled[0] == 1 and receipt.theme_type_variation == &"HudPartial", "settled once, partial in its own token")

	receipt.pending("Offer: asked MMapper…")
	receipt.quote("Offer: quoted; nothing is rented yet.")
	check(receipt.state == ActionReceipt.QUOTE and receipt.theme_type_variation == &"HudAccent",
		"a quote is a state of its own, never done")
	receipt.done("Gave a long sword to Bob.")
	check(receipt.theme_type_variation == &"HudGood" and settled[0] == 2, "done in `good`; leaving a non-pending state is no settle")
	receipt.refused("Bob can't carry that much weight.")
	check(receipt.theme_type_variation == &"HudWarning" and receipt.text == "Bob can't carry that much weight.", "a refusal in MUME's words, in `warning`")
	receipt.sent("Sent: give sword bob")
	check(not receipt.is_pending() and not go.disabled, "sent: nothing waits for an answer that will not come")

	receipt.unclear("No clear answer.")
	check(receipt.state == ActionReceipt.UNCLEAR and receipt.theme_type_variation == &"HudPartial", "unclear is a state of its own, never a refusal")
	receipt.pending("Buy: asked MMapper…", false)
	receipt.wait(ActionReceipt.PENDING_SECONDS * 2.0)
	check(receipt.is_pending() and go.disabled, "a receipt its window settles is never given up by its own clock")
	receipt.unclear("No clear answer.")
	check(settled[0] == 3, "and settles when told")

	# Given up: no answer in PENDING_SECONDS.
	receipt.pending("Taking a torch…")
	receipt.wait(ActionReceipt.PENDING_SECONDS + 0.1)
	check(receipt.state == ActionReceipt.REFUSED and receipt.text == ActionReceipt.GIVEN_UP and not go.disabled and settled[0] == 4,
		"a pending action with no answer is given up, and its controls come back")
	receipt.clear()
	check(not receipt.visible and receipt.state == ActionReceipt.IDLE, "clear() hides it")

	# The empty state.
	var frame := ScrollContainer.new()
	var note := Label.new()
	ActionReceipt.show_empty(frame, note, true, "Nothing here.")
	check(not frame.visible and note.visible and note.text == "Nothing here.", "empty: a short line, no empty frame")
	ActionReceipt.show_empty(frame, note, false, "Nothing here.")
	check(frame.visible and not note.visible, "with rows: the frame, no line")
	for control: Node in [receipt, go, already_off, field]:
		control.free()
	frame.free()
	note.free()
	end_test(0)
