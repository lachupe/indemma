class_name TradeState
extends Node

# What MMapper says of the trades this client asked for -- a shop's stock, a deal, a teacher's
# table, a practice, the inn's quote, the trophies -- and the one request of this client that is
# on its way (docs/current/session-and-protocol.md, "The protocol"). MMapper holds the conversation with MUME:
# it sends the commands, reads the replies, continues the pager and runs the steps; this only asks
# and keeps what comes back, for the windows (src/runtime/hud/trade_windows.gd) to draw.
#
#     MMapper.Shop.List            keeper, query, rows [{number, count, name, singular, condition,
#                                  age, price_copper, price_text, group}], paged, complete; for
#                                  `list <number>`, pieces [{condition, age, price_copper,
#                                  price_text}] under that number
#     MMapper.Shop.Deal            kind (buy, sell, value, mend, resize, miss, closed, refused),
#                                  keeper, amount_copper, amount_text, items, said; a reply to
#                                  shop.value, shop.mend or shop.resize also item and request (the
#                                  request's id), a value at an artisan mend_copper and mend_said
#     MMapper.Guild.Teacher        teacher, kind, sessions_left, rows [{name, used, most,
#                                  knowledge_pct, difficulty, advice}]
#     MMapper.Guild.Practised      name, used, most, knowledge_pct, or refused
#     MMapper.Inn.Offer            keeper, per_day_copper, per_day_text, lasts_text, confiscated; kept with
#                                  the room it was made in (`room`) and dropped on leaving it: offer_here()
#     MMapper.Trade.Operation      id, action, status, step, steps, reason, text
#     MMapper.Char.Skills          sessions_left, rows [{name, knowledge, trained, difficulty,
#                                  class, mana, casting}] (the general `prac` table; a stub here)
#     MMapper.Char.Trophies        rows [{name, kills, knowledge_pct, player}], paged, complete
#
# The names follow MMapper's module rule, the module being everything before the last dot (the main
# session's decision, 2026-09-30): MMapper.Shop, .Guild, .Inn, .Trade (MMapper.View is read by
# ViewedTexts, FIX.847), which the link subscribes to. Every field may be missing (an MMapper that does not send them leaves all so), and a missing one is
# left unknown (-1 or "") rather than guessed.
#
# MMapper says it can trade with `trade: 1` in MMapper.Session.State (`supported`); until it does,
# nothing is asked and the windows hide their buttons. Its first version runs shop.list, shop.buy,
# shop.sell, guild.list, guild.practise, inn.offer, inn.rent, inn.retire and char.trophies (shop.value,
# shop.mend and shop.resize since 2026-11-11); an
# action it does not run yet comes back refused "unsupported", and is remembered in `unsupported`
# so that its button is disabled. `viewer` keeps what it says of MUME's viewer setting.
#
# request() sends `MMapper.Trade.Request {id, action, ...}` and cancel() `MMapper.Trade.Cancel
# {id}`. One request is out at a time, as MMapper runs one operation per frontend; nothing is
# asked while the link is down, while this client only observes, or while `gate` says no (a
# password being typed, a fight: TradeWindows sets it).

signal shop_list_changed
signal deal_seen(deal: Dictionary)
signal teacher_changed
signal practised(result: Dictionary)
signal inn_offer_changed
signal trophies_changed
signal skills_changed
signal operation_changed(op: Dictionary)
## MMapper said whether it trades (`supported`), or refused an action as unsupported.
signal support_changed
## A reply named its keeper, or a keeper refused: `role` is "shopkeeper", "guildmaster" or
## "innkeeper"; `words` what the keeper said, where the reply gave it.
signal keeper_answered(keeper: String, role: String, refused: bool, words: String)

const PACKAGES: Dictionary = {
	Protocol.MMAPPER_SHOP_LIST: "shop_list",
	Protocol.MMAPPER_SHOP_DEAL: "deal",
	Protocol.MMAPPER_GUILD_TEACHER: "teacher",
	Protocol.MMAPPER_GUILD_PRACTISED: "practised",
	Protocol.MMAPPER_INN_OFFER: "inn_offer",
	Protocol.MMAPPER_TRADE_OPERATION: "operation",
	Protocol.MMAPPER_CHAR_SKILLS: "skills",
	Protocol.MMAPPER_CHAR_TROPHIES: "trophies",
}
const REQUEST: String = Protocol.MMAPPER_TRADE_REQUEST
const CANCEL: String = Protocol.MMAPPER_TRADE_CANCEL
## The statuses after which an operation is over.
const UNREAD_REASONS: PackedStringArray = ["timeout", "no reply"]
const FINISHED: PackedStringArray = ["done", "refused", "stopped", "failed", "cancelled"]
const PAGED: PackedStringArray = ["shop.list", "shop.pieces", "guild.list", "char.trophies"]
const COSTLY: PackedStringArray = ["shop.buy", "shop.sell", "shop.mend", "shop.resize", "guild.practise", "inn.rent", "inn.retire"]
const SERIES: PackedStringArray = ["shop.sell", "guild.practise"]
## The automatic sources whose request waits for the session to be free rather than being refused (FIX.714, FIX.1645):
## a trade window's opening list, which the window shows nothing without. The innkeeper card's click and the log off
## dialog ask once and say why when they may not.
const HELD_SOURCES: PackedStringArray = [AutoCommands.SOURCE_SHOP, AutoCommands.SOURCE_GUILD, AutoCommands.SOURCE_TROPHIES]
const CLEAR_STOPS: PackedStringArray = ["closed", "no such thing", "refused", "limit reached"]
const UNCLEAR_WORDS: Dictionary[String, String] = {
	"shop.buy": "It may have been bought. Check your purse and inventory.",
	"shop.sell": "It may have been sold. Check your purse and inventory.",
	"shop.mend": "It may have been mended. Check your purse and inventory.",
	"shop.resize": "It may have been resized. Check your purse and inventory.",
	"guild.practise": "It may have been practised. Check your practice sessions.",
	"inn.rent": "You may have rented. Check whether you are still in the game.",
	"inn.retire": "You may have retired. Check whether you are still in the game.",
}
## How many finished operations are kept.
const OPERATIONS_KEPT: int = 24
## The mend's times (help `mend.txt`): ready after about two minutes, sold ten minutes after that.
const MEND_READY_S: float = 120.0
const MEND_GRACE_S: float = 600.0
## The money: 1 gold = 20 silver = 2,000 copper (help `coins.txt`).
const SILVER: int = 100
const GOLD: int = 2000

## Says why nothing may be asked now, or "" when it may; set by TradeWindows.
var gate: Callable = Callable()
## Whether MMapper said `trade` in its session state, the actions it refused as unsupported
## (action -> true), and its `viewer` ("external", "simple", "off", "unknown"; "" before it said).
var supported: bool = false
var dialog_markers: bool = false
var reads: QuietRead
var unsupported: Dictionary = {}
var viewer: String = ""

## The shop: its keeper as the last reply named it, the last answer per `list` query ("" the
## plain list), the query last answered, the pieces per stock number, whether the keeper said it
## is closed, the last deal, the last value per item asked about and the mend receipts.
var shop_keeper: String = ""
var lists: Dictionary = {}
var last_query: String = ""
var pieces: Dictionary = {}
var closed: bool = false
var last_deal: Dictionary = {}
var values: Dictionary = {}
var receipts: Array[Dictionary] = []
## The guild: each teacher's table by the teacher's name, in the order they came, and the last.
var teachers: Dictionary = {}
var last_teacher: String = ""
var last_practised: Dictionary = {}
## The inn's last offer, with the room it was made in (`room`); read through offer_here(), which gives it only in
## that room. Before 2026-10-03 it had no room and went only with the link, so the next inn showed the last inn's
## price.
var inn_offer: Dictionary = {}
## The room the character is in, as TradeWindows says it (its position key: MMapper.Map.Position's server or
## external id; "" before any), and how many rooms were entered since: what an inn offered, and a price asked
## there, belong to one visit of one room.
var room: String = ""
var visit: int = 0
var trophies: Dictionary = {}
var skills: Dictionary = {}
## Operations by id, the one not yet finished ("" for none) and why the last request was refused
## here.
var operations: Dictionary = {}
var current: String = ""
## The ids of the requests owed (status `waiting`, oldest first): automatic ones not sent yet (owe()).
var owed: Array[String] = []
var last_refusal: String = ""
## Every request payload sent, for the tests; and how many of each package arrived.
var sent: Array[Dictionary] = []
var received: Dictionary = {}

var _link: MumeLink = null
## The one sender to MMapper (ARCH.1); set by TradeWindows beside listen().
var sink: CommandSink = null
var _serial: int = 0
## Seconds from anywhere: the session's clock where SessionReaders.use_clock() gave one (ARCH.5); a test may override now().
var clock: Callable = Callable()

func listen(link: MumeLink) -> void:
	if _link == link:
		return
	if _link != null:
		PackageRouter.of(_link).off(receive)
		PackageRouter.of(_link).off(on_session_state)
	_link = link
	var router: PackageRouter = PackageRouter.of(link)
	router.on_each(PACKAGES.keys(), receive)
	router.on_session_state(on_session_state)

## MMapper.Session.State: whether MMapper trades, and MUME's viewer setting.
func on_session_state(fields: Dictionary) -> void:
	var state: SessionState = SessionState.of(fields)
	var trades: bool = state.capability("trade") >= 1
	dialog_markers = trades and state.capability("quiet") >= 5
	if fields.has("viewer"):
		viewer = str(fields["viewer"])
	if trades != supported:
		supported = trades
		support_changed.emit()

## A payload with its fields named as this file reads them. MMapper names a field of two words in camelCase
## (`perDayCopper`, `priceText`, `knowledgePct`, `sessionsLeft`; the protocol spec's tables), and everything here
## reads snake_case, as the windows' own records are named: before 2026-10-02 nothing joined the two, so a price,
## an amount, a rent or a teacher's sessions came and were not seen ("Rent per day: —" after the innkeeper's
## quote, the user). Names of one word, and names already in snake_case, pass as they are.
static func named(value: Variant) -> Variant:
	if value is Dictionary:
		var out: Dictionary = {}
		for key: Variant in value:
			out[str(key).to_snake_case() if key is String else key] = named(value[key])
		return out
	if value is Array:
		return (value as Array).map(named)
	return value

func receive(package: String, payload: Variant) -> void:
	if not PACKAGES.has(package) or not payload is Dictionary:
		return
	var kind: String = PACKAGES[package]
	received[kind] = int(received.get(kind, 0)) + 1
	var fields: Dictionary = named(payload)
	match kind:
		"shop_list": on_shop_list(fields)
		"deal": on_deal(fields)
		"teacher": on_teacher(fields)
		"practised": on_practised(fields)
		"inn_offer": on_inn_offer(fields)
		"operation": on_operation(fields)
		"skills": on_skills(fields)
		"trophies": on_trophies(fields)

# -- Asking MMapper -------------------------------------------------------------------------------

## Asks MMapper for `action` with `args` and returns the request's id, or "" when it may not be
## asked now (last_refusal says why, and operation_changed carries it as a local refusal). With an `auto_source` (one of
## AutoCommands' SOURCE_* words) the client asked by itself, not at a click for it: when the request went the Log says
## so, "· list (auto: shop window)", `said` being the words for it (CommandSink.note_auto()). A request of a
## HELD_SOURCES source is owed (FIX.714 hold-and-retry, FIX.1645): while another request runs or the gate is shut it
## waits, status `waiting`, and goes when the session is free (send_owed()); the same request asked again while it
## waits is that one. Any other automatic request is refused while the session's automatic gate is shut (drop).
func request(action: String, args: Dictionary = {}, auto_source: String = "", said: String = "") -> String:
	if auto_source in HELD_SOURCES:
		return owe(action, args, auto_source, said)
	var reason: String = refusal()
	if reason.is_empty() and busy():
		reason = "Waiting for MMapper to finish %s." % label_of(str((operations[current] as Dictionary).get("action", "")))
	if reason.is_empty() and not auto_source.is_empty() and not sink.auto_refusal().is_empty():
		reason = "Not now: the room is not quiet (%s)." % sink.auto_refusal()
	if not reason.is_empty():
		return refuse(action, reason)
	return go(next_op(action, args, auto_source, said))

func refuse(action: String, reason: String) -> String:
	last_refusal = reason
	operation_changed.emit({"id": "", "action": action, "status": "refused", "reason": reason, "local": true})
	return ""

func next_op(action: String, args: Dictionary, auto_source: String, said: String) -> Dictionary:
	_serial += 1
	return {"id": "m3d-%d" % _serial, "action": action, "args": args.duplicate(true), "status": "sent", "room": room, "visit": visit, "serial": _serial, "source": auto_source, "said": said}

func go(op: Dictionary) -> String:
	var id: String = str(op["id"])
	var payload: Dictionary = {"id": id, "action": op["action"]}
	payload.merge((op["args"] as Dictionary).duplicate(true))
	payload.erase("bracket")
	var read_only: bool = op["action"] in PAGED or op["action"] in ["shop.value", "inn.offer"]
	if dialog_markers and read_only and (reads == null or reads.can_bracket()):
		payload["bracket"] = true
		op["bounded_read"] = true
	var auto_source: String = str(op["source"])
	var accepted: bool
	var states: CommandStates = CommandStates.of(sink.link())
	op["press"] = states.follow_request(id)
	(op["press"] as CommandPress).changed.connect(on_lines.bind(id))
	if auto_source.is_empty():
		accepted = sink.send_package(REQUEST, payload)
	else:
		accepted = sink.send_auto_by(str(op["said"]), auto_source, func() -> bool: return sink.send_package(REQUEST, payload))
	if not accepted:
		states.forget_request(id)
		owed.erase(id)
		last_refusal = "Not connected to MMapper."
		op.merge({"status": "refused", "reason": last_refusal, "local": true}, true)
		operation_changed.emit(op)
		return ""
	owed.erase(id)
	last_refusal = ""
	sent.append(payload)
	if payload.has("bracket"):
		if reads != null:
			reads.note_slots(2)
		if _link != null:
			_link.hold_dialog(id, op.action, str(payload.get("number", 0)))
	op["status"] = "sent"
	operations[id] = op
	current = id
	_trim_operations()
	operation_changed.emit(op)
	return id

func owe(action: String, args: Dictionary, auto_source: String, said: String) -> String:
	var reason: String = hard_refusal()
	if not reason.is_empty():
		return refuse(action, reason)
	for id: String in owed:
		var waiting: Dictionary = operations[id]
		if str(waiting["action"]) == action and waiting["args"] == args:
			operation_changed.emit(waiting)
			return id
	var op: Dictionary = next_op(action, args, auto_source, said)
	op["status"] = "waiting"
	operations[str(op["id"])] = op
	owed.append(str(op["id"]))
	if not ready_to_send():
		_trim_operations()
		operation_changed.emit(op)
		return str(op["id"])
	return go(op)

## Whether an owed request may go now: none running, and the gate and the session's automatic gate open.
func ready_to_send() -> bool:
	return not busy() and refusal().is_empty() and sink.auto_refusal().is_empty()

## The first owed request goes once the session is free; asked each frame, as the gate opens with time.
func send_owed() -> void:
	if owed.is_empty() or not ready_to_send():
		return
	go(operations[owed[0]])

func cancel(id: String) -> void:
	if not operations.has(id):
		return
	var op: Dictionary = operations[id]
	if str(op.get("status", "")) in FINISHED:
		return
	if owed.has(id):
		owed.erase(id)
		op["status"] = "cancelled"
		op["reason"] = "Cancelled before it was asked."
		operation_changed.emit(op)
		return
	if sink != null and sink.send_package(CANCEL, {"id": id}):
		sent.append({"cancel": id})
	elif sink != null and sink.link() != null and sink.link().is_open():
		return
	if str(op.get("status", "")) == "sent" or sink == null or sink.link() == null or not sink.link().is_open():
		finish(op, "cancelled", "Cancelled before MMapper answered.")
	else:
		op["cancelling"] = true
		operation_changed.emit(op)

## Why nothing may be asked now, or "".
func refusal() -> String:
	var reason: String = hard_refusal()
	if reason.is_empty() and gate.is_valid():
		reason = str(gate.call())
	return reason

## Why nothing may be asked while this lasts, owed or not: no link, observing, or an MMapper that does not trade.
func hard_refusal() -> String:
	if sink == null or sink.link() == null or not sink.link().is_open():
		return "Not connected to MMapper."
	if not sink.driving():
		return "Observing: another client drives this session, so nothing is asked from here."
	if not supported:
		return "MMapper does not trade yet (no `trade` in its session state)."
	return ""

## Whether a request of this client is still on its way.
func busy() -> bool:
	return not current.is_empty() and operations.has(current)

## The operation `id`, or an empty Dictionary.
func operation(id: String) -> Dictionary:
	return operations.get(id, {})

func on_operation(fields: Dictionary) -> void:
	var id: String = str(fields.get("id", ""))
	if id.is_empty():
		return
	var op: Dictionary = operations.get(id, {"id": id})
	if str(op.get("status", "")) in FINISHED and not str(fields.get("status", "")) in FINISHED:
		return
	op.merge(fields, true)
	if current == id and op.get("bounded_read") == true and op.get("status") in FINISHED:
		var valid: bool = op.status == "done" and op.visit == visit and (op.get("processed") != true or op.get("complete") == true)
		if _link != null:
			valid = _link.finish_dialog(id, valid)
		if op.status == "done" and not valid:
			op["status"] = "failed"
			op["reason"] = "Unconfirmed dialog reply"
	operations[id] = op
	if str(op.get("status", "")) == "refused" and is_unsupported(op):
		unsupported[str(op.get("action", ""))] = true
		support_changed.emit()
	if str(op.get("status", "")) in FINISHED:
		if _link != null:
			CommandStates.of(_link).forget_request(id)
		if current == id:
			current = ""
	tell_operation(op)

func on_lines(id: String) -> void:
	var op: Dictionary = operations.get(id, {})
	if op.is_empty() or not str(op["status"]) in FINISHED or lines_open(op):
		return
	if may_have_gone_through(op) or (op["status"] == "done" and turned_down(op["press"])):
		correct(op)
	if op.get("told") != told_of(op):
		tell_operation(op)

func tell_operation(op: Dictionary) -> void:
	op["told"] = told_of(op)
	operation_changed.emit(op)

static func told_of(op: Dictionary) -> Array:
	var press: CommandPress = op.get("press")
	var states: Array = press.lines.map(func(line: CommandLine) -> String: return line.state) if press != null else []
	return [op.get("status"), op.get("step"), states]

func correct(op: Dictionary) -> void:
	var press: CommandPress = op["press"]
	if press.count_of(CommandLine.UNCLEAR) > 0 or press.lines.is_empty():
		return
	var done: int = press.lines.filter(func(line: CommandLine) -> bool: return line.state == CommandLine.DONE or line.asks_to_repeat()).size()
	var steps: int = maxi(whole(op.get("steps", 1)), 1)
	op["unanswered"] = false
	if turned_down(press):
		op.merge({"status": "refused", "step": done + 1, "reason": "refused", "text": [press.answer()]}, true)
	elif done >= steps:
		op.merge({"status": "done", "reason": ""}, true)
	elif done > 0:
		op.merge({"status": "stopped", "step": done + 1, "reason": "the rest was not sent"}, true)
	else:
		op.merge({"status": "cancelled", "reason": press.words()}, true)

static func turned_down(press: CommandPress) -> bool:
	return press != null and press.lines.any(func(line: CommandLine) -> bool: return line.turned_down())

static func lines_open(op: Dictionary) -> bool:
	var press: CommandPress = op.get("press")
	return press != null and press.waits()

func buy_unclear(args: Dictionary) -> bool:
	var newest: Dictionary = {}
	for op: Dictionary in operations.values():
		if str(op.get("action", "")) == "shop.buy" and op.has("args") and int(op["visit"]) == visit and not never_sent(op) \
				and (args.is_empty() or piece_asked(op["args"]) == piece_asked(args)) \
				and (newest.is_empty() or int(op["serial"]) > int(newest["serial"])):
			newest = op
	return may_have_gone_through(newest)

static func piece_asked(args: Dictionary) -> Dictionary:
	return {"number": int(args["number"]), "piece": int(args.get("piece", 0))}

static func may_have_gone_through(op: Dictionary) -> bool:
	var status: String = str(op.get("status", ""))
	if not str(op.get("action", "")) in COSTLY or not status in FINISHED or bool(op.get("local", false)):
		return false
	if status == "done":
		var press: CommandPress = op.get("press")
		return press != null and press.count_of(CommandLine.UNCLEAR) > 0
	if op.get("unanswered") is bool:
		return op["unanswered"]
	return status != "refused" and not (status == "stopped" and reason_of(op) in CLEAR_STOPS)

static func never_sent(op: Dictionary) -> bool:
	if op.get("unanswered") is bool and op["unanswered"]:
		return false
	var status: String = str(op.get("status", ""))
	return (status == "refused" and whole(op.get("step", 0)) <= 0) or _expired_unsent(op) or _nothing_left(op)

static func _nothing_left(op: Dictionary) -> bool:
	var press: CommandPress = op.get("press")
	return press != null and not press.lines.is_empty() and press.count_of(CommandLine.DROPPED) == press.lines.size()

static func _expired_unsent(op: Dictionary) -> bool:
	return op.get("unanswered") is bool and not op["unanswered"] and str(op.get("status", "")) == "failed" and reason_of(op) == "timeout" \
		and last_line(op).is_empty()

static func unread_answer(op: Dictionary) -> String:
	if str(op.get("status", "")) != "failed" or str(op.get("action", "")) in PAGED or not reason_of(op) in UNREAD_REASONS:
		return ""
	return last_line(op)

static func unclear_words(op: Dictionary) -> String:
	var action: String = str(op.get("action", ""))
	var words: String = UNCLEAR_WORDS.get(action, "")
	var went: int = whole(op.get("step", 0)) - 1
	if not action in SERIES or went < 1:
		return "No clear answer. " + words
	var steps: int = whole(op.get("steps", 0))
	return "%d%s %s. No clear answer for the next one. %s" % [went, (" of %d" % steps) if steps > 0 else "",
		"sold" if action == "shop.sell" else "practised", words]

static func reason_of(op: Dictionary) -> String:
	return str(op["reason"]) if op.get("reason") != null else ""

static func reason_words(op: Dictionary) -> String:
	return "not sent to MUME" if _expired_unsent(op) else reason_of(op)

static func last_line(op: Dictionary) -> String:
	var lines: Variant = op.get("text")
	return str((lines as Array).back()).strip_edges() if lines is Array and not (lines as Array).is_empty() else ""

static func partial_words(op: Dictionary) -> String:
	var step: int = whole(op.get("step", -1))
	var steps: int = whole(op.get("steps", -1))
	var press: CommandPress = op.get("press")
	var asked_again: int = press.lines.filter(func(line: CommandLine) -> bool: return line.asks_to_repeat()).size() if press != null else 0
	var went: int = step - 1 - asked_again
	if went <= 0 or steps <= 1:
		return ""
	var reason: String = why(op)
	return "%d of %d went; stopped%s" % [went, steps - asked_again, (" — " + reason) if not reason.is_empty() else "."]

static func mume_refused(op: Dictionary) -> bool:
	var press: CommandPress = op.get("press")
	if press != null and not press.lines.is_empty():
		return turned_down(press)
	var status: String = str(op.get("status", ""))
	return status == "refused" or (status == "stopped" and reason_of(op) in CLEAR_STOPS)

static func why(op: Dictionary) -> String:
	var line: String = last_line(op) if mume_refused(op) else unread_answer(op)
	return line if not line.is_empty() else reason_words(op)

## Whether MMapper refused `op` because it does not run that action yet.
static func is_unsupported(op: Dictionary) -> bool:
	return str(op.get("reason", "")).to_lower().contains("unsupported")

## Whether a button for `action` may be pressed: MMapper trades and has not refused it as
## unsupported.
func offers(action: String) -> bool:
	return supported and not unsupported.has(action)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"session.trade_state")
	process_frame_work(_delta)
	FrameBudget.end(&"session.trade_state")

func process_frame_work(_delta: float) -> void:
	send_owed()

func finish(op: Dictionary, status: String, reason: String) -> void:
	op["status"] = status
	op["reason"] = reason
	op["unanswered"] = true
	if _link != null:
		_link.finish_dialog(op.id, false)
	if current == str(op.get("id", "")):
		current = ""
	tell_operation(op)

func _trim_operations() -> void:
	while operations.size() > OPERATIONS_KEPT:
		var oldest: Variant = operations.keys()[0]
		if str(oldest) == current or owed.has(str(oldest)):
			break
		operations.erase(oldest)

## The words an action goes by in a status line.
static func label_of(action: String) -> String:
	const LABELS: Dictionary = {
		"shop.list": "the list", "shop.pieces": "the pieces", "shop.show": "Show", "shop.buy": "Buy",
		"shop.sell": "Sell", "shop.value": "Offer", "shop.mend": "Mend", "shop.resize": "Resize",
		"guild.list": "the practice table", "guild.practise": "Practise", "inn.offer": "Offer",
		"inn.rent": "Rent", "inn.retire": "Retire", "char.trophies": "the trophies",
	}
	return str(LABELS.get(action, action))

# -- The shop -------------------------------------------------------------------------------------

func on_shop_list(fields: Dictionary) -> void:
	var keeper: String = str(fields.get("keeper", ""))
	if not keeper.is_empty():
		shop_keeper = keeper
	var query: String = str(fields.get("query", ""))
	var rows: Array[Dictionary] = []
	var listed: Variant = fields.get("rows")
	if listed is Array:
		for row: Variant in listed:
			if row is Dictionary:
				var shaped: Dictionary = shop_row(row)
				rows.append(shaped)
				if (row as Dictionary).get("pieces") is Array:
					pieces[shaped["number"]] = pieces_of((row as Dictionary)["pieces"])
	# `list <number>`: the pieces under that number, which leave the listing as it was.
	if fields.get("pieces") is Array:
		var number: int = whole(fields.get("number", query if query.is_valid_int() else -1))
		if number >= 0:
			pieces[number] = pieces_of(fields["pieces"])
	if listed is Array and not (fields.get("pieces") is Array and rows.is_empty()):
		lists[query] = {"keeper": keeper, "query": query, "rows": rows,
			"paged": bool(fields.get("paged", false)), "complete": bool(fields.get("complete", true))}
		last_query = query
	answered(keeper, "shopkeeper", fields)
	shop_list_changed.emit()

static func shop_row(row: Dictionary) -> Dictionary:
	var name: String = str(row.get("name", ""))
	var singular: String = str(row.get("singular", ""))
	return {
		"number": whole(row.get("number", -1)),
		"count": whole(row.get("count", 1)),
		"name": name,
		"singular": singular if not singular.is_empty() else name,
		"condition": words(row.get("condition")),
		"age": words(row.get("age")),
		"price_copper": whole(row.get("price_copper", -1)),
		"price_text": words(row.get("price_text")),
		"price_exact": bool(row.get("price_exact", false)),
		"group": whole(row.get("group", 0)),
	}

static func pieces_of(listed: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for piece: Variant in listed:
		if piece is Dictionary:
			var shaped: Dictionary = {
				"condition": words(piece.get("condition")),
				"age": words(piece.get("age")),
				"price_copper": whole(piece.get("price_copper", -1)),
				"price_text": words(piece.get("price_text")),
				"price_exact": true,
			}
			if (piece as Dictionary).has("number"):
				shaped["number"] = whole(piece["number"])
			result.append(shaped)
	return result

## The rows of the answer to `query`, or of the last answer when it never came.
func rows_of(query: String) -> Array:
	var answer: Dictionary = lists.get(query, lists.get(last_query, {}))
	return answer.get("rows", [])

func on_deal(fields: Dictionary) -> void:
	var deal: Dictionary = {
		"kind": str(fields.get("kind", "")),
		"keeper": str(fields.get("keeper", "")),
		"amount_copper": whole(fields.get("amount_copper", -1)),
		"amount_text": words(fields.get("amount_text")),
		"items": fields.get("items", []) if fields.get("items") is Array else [],
		"said": words(fields.get("said")),
		"text": words(fields.get("text")),
		"request": str(fields.get("request", "")),
		"mend_copper": whole(fields.get("mend_copper", -1)),
	}
	if not deal["keeper"].is_empty():
		shop_keeper = deal["keeper"]
	var kind: String = deal["kind"]
	# The item a value, mend or resize was asked about, as MMapper matched the reply to its request (FIX.351): never
	# guessed from the newest request.
	var item: String = str(fields.get("item", ""))
	deal["item"] = item
	if kind == "closed":
		closed = true
	elif kind == "value" and not item.is_empty():
		values[item] = deal
	elif kind == "mend" and int(deal["amount_copper"]) >= 0:
		# A mend paid in advance (help mend.txt): the keeper named what it cost. Words without money took nothing.
		receipts.append({"item": item, "at": now(), "amount_copper": deal["amount_copper"], "amount_text": deal["amount_text"]})
	last_deal = deal
	answered(deal["keeper"], "shopkeeper", fields, kind == "refused")
	deal_seen.emit(deal)

## How a mend receipt stands: "waiting" (with the seconds until ready), "ready" (with the seconds
## left to collect it) or "gone".
func receipt_state(receipt: Dictionary) -> Dictionary:
	var since: float = now() - float(receipt.get("at", now()))
	if since < MEND_READY_S:
		return {"state": "waiting", "seconds": MEND_READY_S - since}
	if since < MEND_READY_S + MEND_GRACE_S:
		return {"state": "ready", "seconds": MEND_READY_S + MEND_GRACE_S - since}
	return {"state": "gone", "seconds": 0.0}

## A new shop, or the same one after the player left: nothing it said is kept.
func reset_shop() -> void:
	shop_keeper = ""
	lists.clear()
	last_query = ""
	pieces.clear()
	closed = false
	last_deal = {}
	values.clear()

# -- The guild ------------------------------------------------------------------------------------

## A teacher's table. One who teaches skills and spells answers a table of each (MMapper reads "can teach you the
## skills below" and "the spells below" apart): the rows of the kind that came replace that kind's and keep the
## other's, each row carrying its `kind`, and the table's `kind` names them all ("skills and spells"), so that the
## guild window groups them (FIX.32) instead of the second table hiding the first.
func on_teacher(fields: Dictionary) -> void:
	var teacher: String = str(fields.get("teacher", ""))
	var kind: String = words(fields.get("kind"))
	var rows: Array[Dictionary] = []
	var before: Dictionary = teachers.get(teacher, {})
	var kinds: Array[String] = []
	for row: Dictionary in before.get("rows", []):
		if str(row.get("kind", "")) != kind:
			rows.append(row)
			if str(row.get("kind", "")) not in kinds:
				kinds.append(str(row.get("kind", "")))
	if fields.get("rows") is Array:
		for row: Variant in fields["rows"]:
			if row is Dictionary:
				rows.append({
					"name": str(row.get("name", "")),
					"kind": kind,
					"used": whole(row.get("used", -1)),
					"most": whole(row.get("most", -1)),
					"knowledge_pct": whole(row.get("knowledge_pct", -1)),
					"difficulty": words(row.get("difficulty")),
					"advice": words(row.get("advice")),
				})
	kinds.append(kind)
	kinds.sort()
	var named_kinds: PackedStringArray = []
	for one: String in kinds:
		if not one.is_empty():
			named_kinds.append(one)
	teachers[teacher] = {"teacher": teacher, "kind": " and ".join(named_kinds),
		"sessions_left": whole(fields.get("sessions_left", -1)), "rows": rows}
	last_teacher = teacher
	answered(teacher, "guildmaster", fields)
	teacher_changed.emit()

## A practice's outcome updates its row in place, and the sessions left: the row of the teacher
## last shown first, else of any teacher who teaches it. Emits `practised` with the teacher's name
## added, or the refusal.
func on_practised(fields: Dictionary) -> void:
	var result: Dictionary = fields.duplicate(true)
	var refused: String = words(fields.get("refused"))
	if not refused.is_empty():
		result = {"refused": refused}
		last_practised = result
		practised.emit(result)
		return
	var name: String = str(fields.get("name", ""))
	var order: Array = [last_teacher]
	order.append_array(teachers.keys())
	for teacher: Variant in order:
		var table: Dictionary = teachers.get(teacher, {})
		for row: Dictionary in table.get("rows", []):
			if str(row["name"]).to_lower() != name.to_lower():
				continue
			var used_before: int = int(row["used"])
			for key: String in ["used", "most", "knowledge_pct"]:
				if fields.has(key):
					row[key] = whole(fields[key])
			if fields.has("sessions_left"):
				table["sessions_left"] = whole(fields["sessions_left"])
			elif used_before >= 0 and int(row["used"]) > used_before and int(table["sessions_left"]) >= 0:
				table["sessions_left"] = maxi(0, int(table["sessions_left"]) - (int(row["used"]) - used_before))
			result["teacher"] = str(teacher)
			result["sessions_left"] = table["sessions_left"]
			last_practised = result
			practised.emit(result)
			return
	last_practised = result
	practised.emit(result)

## The advice words that say this teacher has no more to give (docs/current/session-and-protocol.md, "The guild window").
const DONE_ADVICE: PackedStringArray = ["you know as much as i do", "you reached your current limit"]

## Whether a teacher's row is done: used has reached most, or the advice says so.
static func row_done(row: Dictionary) -> bool:
	var most: int = int(row.get("most", -1))
	if most > 0 and int(row.get("used", -1)) >= most:
		return true
	return str(row.get("advice", "")).to_lower().strip_edges().trim_suffix(".") in DONE_ADVICE

# -- The inn, the trophies and the skills -------------------------------------------------

func reset_guild() -> void:
	var had: bool = not teachers.is_empty() or not last_teacher.is_empty()
	teachers.clear()
	last_teacher = ""
	last_practised = {}
	if had:
		teacher_changed.emit()

func entered(key: String) -> void:
	if key == room:
		return
	room = key
	visit += 1
	reset_guild()
	if not inn_offer.is_empty():
		inn_offer = {}
		inn_offer_changed.emit()

func on_inn_offer(fields: Dictionary) -> void:
	# The room it was asked in, where this client asked: an answer that comes after the character walked on is
	# the room's left behind, and is not kept.
	var made_in: String = room
	if busy() and str((operations[current] as Dictionary).get("action", "")) == "inn.offer":
		made_in = str((operations[current] as Dictionary).get("room", room))
	answered(str(fields.get("keeper", "")), "innkeeper", fields)
	if made_in != room:
		return
	inn_offer = {
		"keeper": str(fields.get("keeper", "")),
		"per_day_copper": whole(fields.get("per_day_copper", -1)),
		"per_day_text": words(fields.get("per_day_text")),
		"lasts_text": words(fields.get("lasts_text")),
		"confiscated": fields.get("confiscated"),
		"room": made_in,
	}
	inn_offer_changed.emit()

## The inn's offer made in the room the character is in, this visit, or {}: the one reader of `inn_offer`, for the
## inn's dialog and the keeper's card.
func offer_here() -> Dictionary:
	return inn_offer if not inn_offer.is_empty() and str(inn_offer.get("room", "")) == room else {}

## MUME's line on how long the purse pays the rent begins with this.
const LASTS_PREFIX: String = "you have enough money for "

## What an inn's offer says, for the two places that show it (the inn's dialog and the keeper's card), in MUME's
## own words where it gave them: `price`, the rent a day as money ("26c"), or MUME's words for it where MMapper
## read no number, or "—"; `said`, MUME's words for the price where there is a number too ("26 copper pennies");
## `lasts`, MUME's line on how long the purse lasts; `confiscated`, what the inn holds back, in one line.
static func offer_words(offer: Dictionary) -> Dictionary:
	var copper: int = int(offer.get("per_day_copper", -1))
	var text: String = str(offer.get("per_day_text", ""))
	var taken: Variant = offer.get("confiscated")
	var things: PackedStringArray = []
	if taken is Array:
		for thing: Variant in taken:
			things.append(str(thing))
	elif taken is String or taken is Dictionary:
		things.append(str(taken))
	return {
		"price": money(copper) if copper >= 0 else (text if not text.is_empty() else "—"),
		"said": text if copper >= 0 else "",
		"lasts": str(offer.get("lasts_text", "")),
		"confiscated": ", ".join(things) if not things.is_empty() and not things[0].is_empty() else "",
	}

## An offer in one line, for the keeper's card: "26 copper a day · enough for seven months". MUME's words for the
## price without their "pennies" and "coins", and its line on how long the purse lasts without its beginning;
## either part is left out where MUME did not say it.
static func offer_line(offer: Dictionary) -> String:
	var said: Dictionary = offer_words(offer)
	var price: String = str(said["said"]) if not str(said["said"]).is_empty() else str(said["price"])
	for coin: String in [" pennies", " penny", " coins", " coin"]:
		price = price.replace(coin, "")
	var parts: PackedStringArray = []
	if price != "—":
		parts.append(price + " a day")
	var lasts: String = str(said["lasts"]).strip_edges()
	if lasts.to_lower().begins_with(LASTS_PREFIX):
		lasts = "enough for " + lasts.substr(LASTS_PREFIX.length()).rstrip(".!")
	if not lasts.is_empty():
		parts.append(lasts)
	return " · ".join(parts)

func on_trophies(fields: Dictionary) -> void:
	var rows: Array[Dictionary] = []
	if fields.get("rows") is Array:
		for row: Variant in fields["rows"]:
			if row is Dictionary:
				rows.append({"name": str(row.get("name", "")), "kills": whole(row.get("kills", 0)),
					"knowledge_pct": whole(row.get("knowledge_pct", -1)), "player": bool(row.get("player", false))})
	trophies = {"rows": rows, "paged": bool(fields.get("paged", false)),
		"complete": bool(fields.get("complete", true)), "at": now()}
	trophies_changed.emit()

## Stub: the general `prac` table is kept for the character sheet's "Language and skills" part,
## which does not read it yet.
func on_skills(fields: Dictionary) -> void:
	skills = fields.duplicate(true)
	skills_changed.emit()

## keeper_answered for a reply that names its keeper or carries a refusal.
func answered(keeper: String, role: String, fields: Dictionary, refused: bool = false) -> void:
	var refusal_words: String = words(fields.get("refused")) if fields.get("refused") is String else ""
	refused = refused or not refusal_words.is_empty() or fields.get("refused") == true
	var said: String = refusal_words if not refusal_words.is_empty() else words(fields.get("said"))
	if keeper.is_empty() and not refused:
		return
	keeper_answered.emit(keeper, role, refused, said)

# -- Money and small readers ------------------------------------------------------------------------

## The one breaking of copper into coins (1 gold = 20 silver = 2000 copper, 1 silver = 100 copper): [{coin: "gold"|"silver"|"copper",
## count, letter: "g"|"s"|"c"}] with the parts that are zero left out; a single copper part of 0 for nothing; empty when unknown
## (negative). Both the text below and the coin widget (src/runtime/hud/money_view.gd) read this, nothing else breaks copper.
static func coin_parts(copper: int) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	if copper < 0:
		return parts
	if copper == 0:
		parts.append({"coin": "copper", "count": 0, "letter": "c"})
		return parts
	var gold: int = copper / GOLD
	var silver: int = (copper % GOLD) / SILVER
	var rest: int = copper % SILVER
	if gold > 0:
		parts.append({"coin": "gold", "count": gold, "letter": "g"})
	if silver > 0:
		parts.append({"coin": "silver", "count": silver, "letter": "s"})
	if rest > 0:
		parts.append({"coin": "copper", "count": rest, "letter": "c"})
	return parts

## Copper as "4g 17s 3c", with the parts that are zero left out; "0c" for nothing, "—" when unknown
## (negative). The one money text.
static func money(copper: int) -> String:
	if copper < 0:
		return "—"
	var words: PackedStringArray = []
	for part: Dictionary in coin_parts(copper):
		words.append("%d%s" % [part["count"], part["letter"]])
	return " ".join(words)

## Gold, silver and copper coins as copper; a part not known counts as none.
static func copper_of(gold: Variant, silver: Variant, copper: Variant) -> int:
	return whole(gold, 0) * GOLD + whole(silver, 0) * SILVER + whole(copper, 0)

## A number from JSON (a float), a digit string, or `fallback`.
static func whole(value: Variant, fallback: int = -1) -> int:
	if value is int or value is float:
		return int(value)
	if value is String and (value as String).strip_edges().is_valid_int():
		return int(value)
	return fallback

static func words(value: Variant) -> String:
	return "" if value == null or value is bool else str(value)

func clear() -> void:
	reset_shop()
	receipts.clear()
	reset_guild()
	if not inn_offer.is_empty():
		inn_offer = {}
		inn_offer_changed.emit()
	trophies = {}
	skills = {}
	if busy():
		finish(operations[current], "stopped", "The link to MMapper went away.")
	for id: String in owed.duplicate():
		owed.erase(id)
		var op: Dictionary = operations[id]
		op["status"] = "stopped"
		op["reason"] = "The link to MMapper went away."
		operation_changed.emit(op)
	current = ""
	supported = false
	dialog_markers = false
	unsupported.clear()
	viewer = ""
	support_changed.emit()

func now() -> float:
	return float(clock.call()) if clock.is_valid() else Time.get_ticks_msec() / 1000.0
