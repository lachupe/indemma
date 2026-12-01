extends "res://src/runtime/hud/trade_window.gd"

# The inn's small dialog (docs/current/session-and-protocol.md, "The inn dialog and the trophies window"). Offer asks for `inn.offer`
# and shows the daily cost and MUME's "enough money for" line (MMapper.Inn.Offer); Rent asks first,
# since renting takes the character out of the game, then asks for `inn.rent`; Retire explains what
# retiring is and, confirmed, asks for `inn.retire`, which MMapper sends as MUME wants it, `rent
# retire` twice. Confiscated gear is shown as MMapper gives it; the Pay button waits until its
# words have been seen live.
#
# The design says Retire "explains the seven days"; help `retire.txt` says retiring costs thirty
# days of rent, so the explanation follows the help.

const RENT_WARNING: String = "Renting stores what you carry and takes the character out of the game."
const RETIRE_WARNING: String = ("Retiring costs thirty days of rent at once and then nothing more; it keeps the "
	+ "character from being deleted and allows a reroll, a practice reset or an age reset, which must be taken "
	+ "before leaving retirement (help retire).")

## Retiring costs thirty days of rent at once (help retire).
const RETIRE_DAYS: int = 30
var keeper: String = ""
var offer_button := small_button("Offer")
## Named for its outcome (FEAT.431): renting ends the session, as Log off's does.
var rent_button := small_button("Rent and log off", HudStyle.SMALL_SIZE, &"primary")
var retire_button := small_button("Retire")
var quote := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.TEXT)
## The rent per day as coins (FEAT.185), right under the quote's words.
var rent_money := MoneyView.new()
var lasts := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.DIM)
var confiscated := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.WARNING)
var confirm := VBoxContainer.new()
var confirm_text := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.WARNING)
var confirm_yes := small_button("", HudStyle.SMALL_SIZE, &"primary")
var confirm_no := small_button("Not now")
## The foot [Retire][Offer][Rent], Rent the primary once the price is here (FEAT.239, decided by Fable 2026-11-12);
## before it [Retire][Rent][Offer], Offer the primary (FEAT.435, the review page 5: "Bring Rent forward once the price
## arrives"). Hidden while the confirmation's own foot [Not now][Rent now] stands in its place.
var action_foot: HBoxContainer
## The action the confirmation is for: "inn.rent" or "inn.retire", or "".
var confirming: String = ""
## The receipt in the action foot, left of its buttons (FEAT.433): Offer's answer is a quote, never "done"; Rent and Retire
## wait there for MUME, MUME's refusal in their place.
var inn_receipt: ActionReceipt = add_receipt(["inn.offer", "inn.rent", "inn.retire"])

func _init() -> void:
	super()
	name = "InnDialog"
	custom_minimum_size = Vector2(440, 0)
	for label: Label in [quote, lasts, confiscated]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(420, 0)
		column.add_child(label)
		if label == quote:
			column.add_child(rent_money)
	rent_money.visible = false
	confiscated.visible = false
	offer_button.name = "OfferButton"
	offer_button.pressed.connect(func() -> void: ask("inn.offer"))
	rent_button.name = "RentButton"
	rent_button.pressed.connect(func() -> void: ask_first("inn.rent"))
	retire_button.name = "RetireButton"
	retire_button.pressed.connect(func() -> void: ask_first("inn.retire"))
	action_foot = HudStyle.window_foot([retire_button, offer_button, rent_button] as Array[Button])
	action_foot.add_child(inn_receipt)
	action_foot.move_child(inn_receipt, 0)
	column.add_child(action_foot)
	confirm.add_theme_constant_override("separation", 4)
	confirm.visible = false
	confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_text.custom_minimum_size = Vector2(420, 0)
	confirm.add_child(confirm_text)
	confirm_yes.name = "ConfirmButton"
	confirm_yes.pressed.connect(confirmed)
	confirm_no.pressed.connect(func() -> void:
		confirm.visible = false
		confirming = "")
	confirm.add_child(HudStyle.window_foot([confirm_no, confirm_yes] as Array[Button]))
	confirm.visibility_changed.connect(func() -> void: action_foot.visible = not confirm.visible)
	column.add_child(confirm)
	add_footer()

func bind(trade_state: TradeState) -> void:
	super(trade_state)
	state.inn_offer_changed.connect(func() -> void:
		if visible:
			show_offer())

func open_for(who: String) -> void:
	keeper = who
	confirming = ""
	confirm.visible = false
	reset_footer()
	title.text = who if not who.is_empty() else "Inn"
	visible = true
	show_offer()
	say_support()

func show_offer() -> void:
	# The offer made in this room this visit: the last inn's is not this one's (TradeState.offer_here()).
	var offer: Dictionary = state.offer_here() if state != null else {}
	set_primary(offer_button if offer.is_empty() else rent_button)
	if offer.is_empty():
		quote.text = "Offer asks the innkeeper what a day's rent costs."
		quote.add_theme_color_override("font_color", HudStyle.DIM)
		rent_money.visible = false
		lasts.text = ""
		confiscated.visible = false
		return
	# The words the keeper's card shows too (TradeState.offer_words()).
	var said: Dictionary = TradeState.offer_words(offer)
	# With a number the coins carry the price; without one MUME's own words stand (offer_words()).
	var per_day: int = int(offer.get("per_day_copper", -1))
	rent_money.visible = per_day >= 0
	rent_money.set_copper(per_day)
	quote.text = "Rent per day:" if per_day >= 0 else "Rent per day: %s" % said["price"]
	if not str(said["said"]).is_empty():
		quote.text += "  (%s)" % said["said"]
	quote.add_theme_color_override("font_color", HudStyle.TEXT)
	lasts.text = str(said["lasts"])
	confiscated.visible = not str(said["confiscated"]).is_empty()
	confiscated.text = "Confiscated: %s" % said["confiscated"]
	var keeper_name: String = str(offer.get("keeper", ""))
	if not keeper_name.is_empty() and keeper.is_empty():
		title.text = keeper_name

## The foot's primary, rightmost: Offer until the price is here, then Rent.
func set_primary(primary: Button) -> void:
	var other: Button = rent_button if primary == offer_button else offer_button
	HudStyle.set_role(primary, &"primary")
	HudStyle.set_role(other, &"")
	action_foot.move_child(other, action_foot.get_child_count() - 1)
	action_foot.move_child(primary, action_foot.get_child_count() - 1)

## What retiring costs at this inn, thirty days of its rent, or -1 while the price is not known (help retire).
func retire_copper() -> int:
	var offer: Dictionary = state.offer_here() if state != null else {}
	var per_day: int = int(offer.get("per_day_copper", -1))
	return per_day * RETIRE_DAYS if per_day >= 0 else -1

## Rent and Retire ask the player first, each with its own consequence; Retire's names its cost where the price is here
## (FEAT.435: "Give Retire an explicit consequence and its own confirmation").
func ask_first(action: String) -> void:
	confirming = action
	confirm_text.text = RENT_WARNING
	if action == "inn.retire":
		var cost: int = retire_copper()
		confirm_text.text = RETIRE_WARNING + ("\nHere that is %s, taken now." % TradeState.money(cost) if cost >= 0
			else "\nOffer first to see what that is here.")
	confirm_yes.text = "Rent now" if action == "inn.rent" else ("Retire for %s" % TradeState.money(retire_copper()) if retire_copper() >= 0 else "Retire")
	confirm.visible = true
	update_buttons()

func confirmed() -> String:
	var action: String = confirming
	confirming = ""
	confirm.visible = false
	return ask(action) if not action.is_empty() else ""

func update_buttons() -> void:
	enable(offer_button, "inn.offer")
	enable(rent_button, "inn.rent", confirming.is_empty())
	enable(retire_button, "inn.retire", confirming.is_empty())
	if not confirming.is_empty():
		enable(confirm_yes, confirming)
