class_name LogOffController
extends RefCounted

# Log off (TODO 11.10 / 11.8, docs/current/hud-and-input.md, "Start screen, login and characters"): Character > Log off…, a clickable control (no
# letter key). At an inn -- the room's RENT flag (MapPresentation.keeper_roles()) or an innkeeper standing here
# (NotableMobs) -- the innkeeper's offer is asked first through MMapper's trade (`inn.offer`, MMapper.Inn.Offer) and
# shown in MUME's words ("It will cost you 27 copper pennies per day.", "You have enough money for five months."); Rent
# then asks `inn.rent`. Elsewhere, or where the innkeeper does not answer: Disconnect from MUME (the MMapper link is closed,
# which closes MMapper's connection to MUME), or Quit, confirmed twice with the warning that it drops all equipment;
# then `quit` goes to MUME. The start window comes back once the link or MUME goes (StartController, step 5).

## The explorer's ports (Contexts, ARCH.17): the HUD, the session, the sender, the map and where the body stands.
var ports: Contexts
var dialog: LogOffDialog
## The inn.offer request on its way, its id ("" none).
var _offer_id: String = ""
## A test's word on whether the body stands at an inn; null leaves it to the map and the room's people.
var inn_override: Variant = null

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

func setup() -> void:
	if dialog != null:
		return
	dialog = LogOffDialog.new()
	ports.ui.hud.add_popup(dialog)
	dialog.rent_pressed.connect(rent)
	dialog.drop_pressed.connect(drop_link)
	dialog.quit_confirmed.connect(quit)
	dialog.cancelled.connect(func() -> void: _offer_id = "")
	ports.ui.hud.menu.windows.add("logoff", "Log off", open, dialog.cancel, func() -> bool: return dialog.visible) \
		.when(can_log_off, "Log off needs a character of this client in the game")
	ports.ui.hud.menu.registry.add(&"character.log_off", "Game", "Log off…", ports.ui.hud.menu.windows.open.bind("logoff"), 35).when(can_log_off)
	var trade: TradeState = trade_state()
	if trade != null:
		trade.inn_offer_changed.connect(on_offer)
		trade.operation_changed.connect(on_operation)
	# The character out of the game, or the link gone: the dialog has done its part. Methods, not lambdas: a lambda
	# holds this controller, which holds the ports that hold the lifecycle, a cycle never freed.
	ports.session.lifecycle.on_session_state(SessionLifecycle.Stage.WATCHERS, on_session_state)
	ports.session.lifecycle.on_link_state(SessionLifecycle.Stage.WATCHERS, on_link_state)

func on_session_state(payload: Dictionary) -> void:
	var state: SessionState = SessionState.of(payload)
	if dialog.visible and (state.away() or state.gone()):
		dialog.cancel()

func on_link_state(state: String) -> void:
	if state == "disconnected" and dialog.visible:
		dialog.cancel()

func trade_state() -> TradeState:
	var windows: TradeWindows = ports.ui.trade_windows() as TradeWindows
	return windows.state if windows != null else null

## Whether a character of this client is in the game: the link driving, MUME there, nobody away.
func can_log_off() -> bool:
	return ports.sink().driving() and ports.session.mume_upstream() == "connected" and ports.session.game_away().is_empty()

## Whether the body stands at an inn: the room's RENT flag, or an innkeeper here.
func at_inn() -> bool:
	if inn_override is bool:
		return inn_override
	var here: String = ports.body_view.body_room
	var catalogue: MapCatalogue = ports.map.catalogue()
	if catalogue != null and not ports.map.loading() and catalogue.rooms.has(here) \
			and "innkeeper" in BakedRooms.ids(catalogue, here, "keepers"):
		return true
	var keepers: Contexts.NotableMobsScript = ports.ui.keepers()
	return keepers != null and not keepers.keeper_of("innkeeper").is_empty()

## Character > Log off…: the innkeeper's offer at an inn, the other ways elsewhere.
func open() -> void:
	setup()
	if not can_log_off():
		return
	if not at_inn():
		dialog.show_elsewhere()
		return
	var trade: TradeState = trade_state()
	var known: Dictionary = trade.offer_here() if trade != null else {}
	if not known.is_empty():
		show_offer(known)
		return
	dialog.show_asking()
	# Asked by the dialog as it opens, not by a click on Offer: said in the Log (FIX.213).
	_offer_id = trade.request("inn.offer", {}, AutoCommands.SOURCE_LOG_OFF, "offer") if trade != null else ""
	if _offer_id.is_empty():
		var why: String = trade.last_refusal if trade != null else "MMapper does not trade."
		dialog.show_elsewhere("The innkeeper could not be asked: %s" % why)

func on_offer() -> void:
	if dialog == null or dialog.step != "asking":
		return
	var offer: Dictionary = trade_state().offer_here()
	if not offer.is_empty():
		show_offer(offer)

## The offer in MUME's own words where it gave them: the price a day, and how long the money lasts.
func show_offer(offer: Dictionary) -> void:
	_offer_id = ""
	var said: Dictionary = TradeState.offer_words(offer)
	var price: String = str(said["said"]) if not str(said["said"]).is_empty() else str(said["price"])
	dialog.show_offer("It will cost you %s per day." % price if price != "—" else "The innkeeper named no price.",
		str(said["lasts"]), str(said["confiscated"]))

## An answer about the offer asked: refused or failed, the other ways are offered.
func on_operation(op: Dictionary) -> void:
	if dialog == null or _offer_id.is_empty() or str(op.get("id", "")) != _offer_id:
		return
	var status: String = str(op.get("status", ""))
	if status in ["refused", "failed", "cancelled", "stopped"]:
		_offer_id = ""
		var reason: String = str(op.get("reason", "")) if op.get("reason") != null else ""
		dialog.show_elsewhere("The innkeeper did not answer%s." % (": " + reason if not reason.is_empty() else ""))
	elif status == "done" and dialog.step == "asking":
		on_offer()

func rent() -> void:
	var trade: TradeState = trade_state()
	if trade == null or trade.request("inn.rent").is_empty():
		dialog.show_elsewhere("Renting could not be asked: %s" % (trade.last_refusal if trade != null else "MMapper does not trade."))
		return
	dialog.show_renting()

## Disconnect from MUME: the MMapper link is closed; MMapper closes its connection to MUME with it.
func drop_link() -> void:
	dialog.visible = false
	ports.session.link.close()

## Quit, confirmed twice.
func quit() -> void:
	ports.sink().send("quit")
