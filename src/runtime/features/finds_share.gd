class_name FindsShare
extends Node

# FEAT.125 stage 2: what this install shares with the project's Worker (services/requests-worker/), off as shipped.
# The switch is the data collection program (FEAT.281): a player not in it is asked once, with DataProgramDialog (the
# banner, after the first login once the session is quiet: FIX.721), and Settings › Profiles & Data › Data collection program… opens it again. What is shared is one choice per kind (`shares`, PARTS: rooms, exits, items, creatures, objects, tickets, the avatar). A #createticket goes only to the Worker
# (FEAT.280; MapeditRequest.send is queue_request()): while tickets are shared it becomes one record in an outbox,
# <root>/outbox/<id>.json; else the request waits in memory while the program is offered, and goes if the player
# shares tickets. The outbox is sent over HTTPS in batches: on start, a few seconds after a new record and every ten minutes. The
# first send registers this install once (its id and token in <root>/install.cfg, beside the switch and whether the
# banner was shown); nothing leaves the machine while the switch is off. A 2xx answer removes the
# records taken or already there; a record the Worker refuses moves to <root>/rejected/ with its reason; a 429 or no
# network keeps them and waits longer (1, 5, 30 minutes), so play offline just grows the outbox. Requests go before
# updates in every batch (FIX.2345); a 429 that refused only updates holds the updates back, not the requests.
# A record carries the request as saved, the character's name, the client version and the map's hash
# (docs/tasks/backlog/features/FEAT.125.md, Stage 2 plan). A choice taken back deletes what waited of its kind; a kind not
# sent is not examined either (Collector.set_allowed()), without any choice the capture (consent_changed, FEAT.865). INDEMMA_FINDS_URL names another Worker (test/local_server.js).
# FEAT.363, FEAT.686: a request may carry a picture of the whole screen at the moment #createticket was typed
# (RequestPicture: HUD windows, chat and log text included). The player's choice is kept in install.cfg: ask (RequestPictureDialog: Yes, No, Always, Never), always or
# never, changeable in Settings › Data and logs › Picture with map requests. The picture waits beside its record as
# <root>/outbox/<id>.webp64 (base64); once the record is taken it is uploaded on its own (PUT /v1/pictures/<id>) and leaves the
# outbox only when that succeeds (or the Worker no longer has the request). A request held for the program takes the view when typed and asks on joining, as any other (FIX.919).

## The world pack's bake key, a record's `world_key` (FEAT.125: the manifest's `key`, bake/shared/manifest.py).
const WORLD_MANIFEST: String = "res://data/world/manifest.json"
const ROOT: String = "user://share"
const BATCH: int = 25
const PERIOD: float = 600.0
const SOON: float = 5.0
## The ids this machine has handed to the Worker and the Worker took (accepted or already held), one "<kind>:<id>" a
## line, under `root`: an update learned again (the same content, another day) is not queued again. Agreed with the
## release build's update design (the user, 2026-11-30: "a local file, which tracks, if this specific examine, or other
## update already was pushed to cloudflare by this machine ... a hash over the new data"). The id is that hash
## (content_id()). Read once; kept across packs (an id names the content, not the pack).
const SENT_FILE: String = "sent.txt"
const BACKOFF: Array[float] = [60.0, 300.0, 1800.0]
## The most a Worker's answer may hold (its answers are a few hundred bytes; a bigger one is a proxy's page or worse).
const ANSWER_LIMIT: int = 256 * 1024
const DIAL_MS: int = 10000
const REASON_LIMIT: int = 200
const NOT_SHARED_LEAD: String = ("ticket not sent: tickets go to the Indemma project only while you share them "
	+ "(Settings, Profiles & Data, Data collection program).")
const UNCONFIRMED_LEAD: String = ("ticket not confirmed as sent: you stopped sharing tickets while it was on its way, "
	+ "and the project's server did not confirm it.")
const REFUSED_LEAD: String = "ticket not sent: the project's server refused it: %s."
const CLOSED_LEAD: String = "ticket not sent: the game closed while it still waited for your answer."
## The texts of the tickets still waiting for an answer or a picture, on this computer only, under `root`: a quit
## loses none, and the next start tells them.
const WAITING_FILE: String = "waiting.json"
const LETTERS: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
const PICTURE_ASK: String = "ask"
const PICTURE_ALWAYS: String = "always"
const PICTURE_NEVER: String = "never"
## A picture in the outbox: its WebP bytes as base64 text, <id>.webp64 beside <id>.json.
const PICTURE_SUFFIX: String = ".webp64"
const TELEMETRY_SUFFIX: String = ".gz64"
const ATTACHED: Array[String] = [PICTURE_SUFFIX, TELEMETRY_SUFFIX]
const PICTURE_MENU: String = "Picture with map requests"
const PICTURE_CHOICES: Array[Array] = [["Ask each time", PICTURE_ASK], ["Always add a picture of the screen", PICTURE_ALWAYS],
	["Never add a picture", PICTURE_NEVER]]

const ROOMS: String = "rooms"
const EXITS: String = "exits"
const ITEMS: String = "items"
const MOBS: String = "mobs"
const OBJECTS: String = "objects"
const TICKETS: String = "tickets"
const LOOK: String = "look"
const FINDS: Array[String] = [ROOMS, EXITS, ITEMS, MOBS, OBJECTS]
const PARTS: Array[String] = [ROOMS, EXITS, ITEMS, MOBS, OBJECTS, TICKETS, LOOK]
const FIND_WORDS: Dictionary[String, String] = {ROOMS: "Rooms that differ from our map", EXITS: "Exits you look along",
	ITEMS: "Items you carry or wear", MOBS: "Creatures, never players", OBJECTS: "Objects in rooms: chests, fountains…"}
const FIND_NAMES: Dictionary[String, String] = {ROOMS: "Rooms", EXITS: "Exits", ITEMS: "Items", MOBS: "Creatures", OBJECTS: "Objects"}
const PART_WORDS: Dictionary[String, String] = {ROOMS: "rooms", EXITS: "exits", ITEMS: "items",
	MOBS: "creatures", OBJECTS: "objects", TICKETS: "your tickets and bug reports", LOOK: "your avatar"}

signal consent_changed

## The version of the program's words a player agreed to (`terms` in install.cfg); an older one is asked again, once.
const TERMS: int = 5

var ctx: Contexts
var root: String = ROOT
var base_url: String = ServiceAddresses.url("uploads")
var report_dialog: ConfirmationDialog
var shares: Dictionary[String, bool] = DataProgramDialog.all_of(false)
var enabled: bool:
	get:
		return true in shares.values()
var install_id: String = ""
var token: String = ""
var contact: String = ""
## Whether the player has answered or closed the program's banner: it is shown once.
var asked: bool = false
## Whether to offer the program to a player not in it and not yet asked: only in the game itself, never in a headless
## run nor under a tool's or test's `--script` main loop (an off-screen capture's fresh user:// would show the banner over
## its pictures, 2026-11-14).
var offer_on_start: bool = DisplayServer.get_name() != "headless" and not scripted()
## Whether the offer waits to be made: it is made once the character is in the game and the session is quiet (FIX.721:
## never over the start panel or the account menu; quiet as FIX.714 means it, no fight and a few seconds after the
## player's last command, SessionGate.auto_wait()), and the start has settled (FIX.730, MapContext.starting()).
var offer_waiting: bool = false
## #createticket requests filed while tickets are not shared, waiting for the player's answer to the offer.
var held: Array[Dictionary] = []
var exchange: LookExchange = null
var collector: Collector = null
var looks_given: Dictionary = {}
var dialog := DataProgramDialog.new()
## Whether a request carries a picture of the screen: PICTURE_ASK, PICTURE_ALWAYS or PICTURE_NEVER (kept in install.cfg).
var picture_mode: String = PICTURE_ASK
## () -> Image (or a coroutine giving one; null when none can be taken): the screen at this moment. Unset, RequestPicture.grab().
var grab: Callable = Callable()
var picture_dialog := RequestPictureDialog.new()
## Requests waiting for the picture question, oldest first: {request, image, grabbed, choice, done}.
var asking: Array[Dictionary] = []
## Every request entry not yet filed or dropped, held, asking or waiting for its picture.
var pending: Array[Dictionary] = []
## Texts an earlier run left waiting, not told yet.
var left: Array = []
## Seconds until the next send; _process() counts it down while the switch is on.
var wait: float = SOON
var _world_key: String = ""
var _world_key_read: bool = false
var _http := HTTPRequest.new()
var dialer := HttpsDialer.new()
## "register", "records" or "picture" while a request is out (the smokes set it to hand took_answer() an answer).
var busy: String = ""
var on_wire: bool = false
var _taken_back: Dictionary[String, Dictionary] = {}
## The outbox files of the batch out (took_records() settles them).
var batch: Array[String] = []
## The ids of the batch's map requests, whose fate the console tells (sent, refused, not yet).
var batch_requests: Array[String] = []
var _failures: int = 0
## Seconds the learned updates are held back after the Worker refused only them (FIX.2345): requests go on meanwhile.
var updates_wait: float = 0.0
var _update_refusals: int = 0
var _kinds: Dictionary[String, String] = {}
## The ids in SENT_FILE, as a set, and the file they were read from ("" before the first read).
var _sent: Dictionary[String, bool] = {}
var _sent_from: String = ""
var _leaving: Dictionary[String, bool] = {}
var _choice: int = 0
## What this told the log, oldest first (its smoke reads it).
var said: PackedStringArray = []
## The reason the log last heard for a failed send; empty once sending works (FEAT.464).
var _told_reason: String = ""

func _init() -> void:
	HeldNodes.own(self)
	dialog.choose = set_shares
	dialog.contact_given = set_contact
	dialog.examine = set_examined
	dialog.answered = settle_offer
	picture_dialog.answered = answer_picture

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _ready() -> void:
	var given: String = OS.get_environment("INDEMMA_FINDS_URL")
	if not given.is_empty():
		base_url = given
	load_config()
	load_waiting()
	consent_changed.emit()
	IoQueue.ask(FindsShare.world_key, "", keep_world_key)
	_http.timeout = 30.0
	_http.body_size_limit = ANSWER_LIMIT
	add_child(_http)
	_http.request_completed.connect(took_answer)
	if ctx != null and ctx.ui.hud != null:
		ctx.ui.hud.add_child(dialog)
		ctx.ui.hud.add_child(picture_dialog)
		ctx.ui.hud.menu.windows.add("data", DataProgramDialog.TITLE, open_program, dialog.close, func() -> bool: return dialog.visible)
		ctx.ui.hud.menu.registry.add(&"game.data_program", SettingsWindow.PATH + "/" + SettingsWindow.DATA, DataProgramDialog.MENU_WORDS, ctx.ui.hud.menu.windows.open.bind("data"), 22)
		ctx.ui.hud.menu.registry.add(&"game.run_report", SettingsWindow.PATH + "/" + SettingsWindow.DATA,
			"Send performance report…", ask_run_report, 25)
		register_picture_settings(ctx.ui.hud.menu.registry)
		if collector != null:
			ShareSwitches.register(ctx.ui.hud.menu.registry, self)
			CollectorPill.attach(ctx.ui.hud, self)
	else:
		add_child(dialog)
		add_child(picture_dialog)
	offer_waiting = offer_on_start and should_offer()

func ask_run_report() -> void:
	if report_dialog == null:
		report_dialog = ConfirmationDialog.new()
		report_dialog.title = "Send a performance report?"
		report_dialog.dialog_text = ("Send your system details (operating system, processor, memory, graphics card, driver,\n"
			+ "screen and window size), graphics settings and versions, and the frame records of this\n"
			+ "run and the last ones: frame times, what slow frames spent them on, memory use, dates\n"
			+ "and times, room numbers, where the camera was and whether there was a fight?\n"
			+ "No character name, chat, commands or screenshots are included.\n"
			+ "The report uses your installation ID and retries if offline.\n"
			+ "Your sharing preferences stay unchanged.")
		report_dialog.ok_button_text = "Send report"
		report_dialog.confirmed.connect(queue_run_report)
		if ctx != null and ctx.ui.hud != null:
			ctx.ui.hud.add_child(report_dialog)
		else:
			add_child(report_dialog)
	WindowPlace.popup(report_dialog)

func queue_run_report() -> void:
	var budget: FrameBudget = FrameBudget.shared()
	if budget == null or budget.run_report.count == 0:
		tell("No frames recorded yet. Try again after the game has started.")
		return
	budget.flush_in_background()
	IoQueue.ask(RunTelemetry.packed.bind(budget.log_path, ErrorRing.redactions()), budget.log_path, file_run_report.bind(budget.run_report))

func file_run_report(telemetry: PackedByteArray, run: FrameBudget.RunReport) -> void:
	var record: Dictionary = run.record(get_viewport(), client_version(), world_key(), telemetry.size())
	if record.is_empty():
		tell("Could not prepare the performance report. Nothing sent.")
		return
	var path: String = root.path_join("reports").path_join(str(record["id"]))
	put(path + ".json", JsonFile.text(record))
	if not telemetry.is_empty():
		put(path + TELEMETRY_SUFFIX, Marshalls.raw_to_base64(telemetry))
	send_soon()
	tell("Performance report queued for the Indemma project.")

## Settings › Data and logs › Picture with map requests: ask, always or never (FEAT.363).
func register_picture_settings(registry: MenuRegistry) -> void:
	var data: String = SettingsWindow.PATH + "/" + SettingsWindow.DATA
	registry.add_submenu(data, PICTURE_MENU, 15)
	for entry: Array in PICTURE_CHOICES:
		var mode: String = entry[1]
		registry.add_radio(StringName("game.request_picture." + mode), data + "/" + PICTURE_MENU, entry[0],
			func() -> void: set_picture_mode(mode), func() -> bool: return picture_mode == mode)

func set_picture_mode(mode: String) -> void:
	if not mode in [PICTURE_ASK, PICTURE_ALWAYS, PICTURE_NEVER]:
		return
	picture_mode = mode
	save_config()

## Whether this process runs a script's own main loop (`--script`: tools, probes, captures, tests), not the game's.
static func scripted() -> bool:
	var loop: MainLoop = Engine.get_main_loop()
	return loop != null and loop.get_script() != null

## The banner's rule: a player not in the program who has not answered it yet.
func should_offer() -> bool:
	return not enabled and not asked

## Makes the waiting offer once the character is in the game, the gate is quiet (FIX.721) and the start has settled
## (FIX.730: never over the loading card); true when it was made.
func offer_when_quiet() -> bool:
	if not offer_waiting or not should_offer():
		offer_waiting = false
		return false
	var gate: SessionGate = ctx.session.gate if ctx != null else null
	if gate == null or not gate.in_game or not gate.auto_wait().is_empty() or ctx.map.starting():
		return false
	offer_waiting = false
	open_program()
	return true

func open_program() -> void:
	dialog.open(shares if asked else DataProgramDialog.default_shares(), contact, examined())

func examined() -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	for kind: String in Collector.KINDS:
		out[kind] = collector != null and collector.kind_on(kind)
	return out

func set_examined(wanted: Dictionary[String, bool]) -> void:
	if collector != null:
		collector.set_kinds(wanted)

func switch_part(part: String) -> void:
	if not enabled:
		open_program()
		return
	var wanted: Dictionary[String, bool] = shares.duplicate()
	wanted[part] = not shares[part]
	set_shares(wanted)
	dialog.ticks[part].set_pressed(shares[part])

func switch_examine(kind: String) -> void:
	collector.switch_kind(kind)
	dialog.table.looks[kind].set_pressed(collector.kind_on(kind))

static func part_of(store: String, key: String) -> String:
	if store == ITEMS and ItemDatabase.is_object(key):
		return OBJECTS
	return store if store in FINDS else ""

func set_contact(text: String) -> void:
	contact = text
	save_config()

func set_shares(wanted: Dictionary[String, bool]) -> void:
	for part: String in PARTS:
		shares[part] = wanted.get(part, false)
	for kind: String in Collector.KINDS:
		if collector != null and not shares[kind]:
			collector.clear_kind(kind)
	_choice += 1
	asked = true
	wait = SOON
	if not shares[TICKETS]:
		contact = ""
	save_config()
	drop_unshared()
	consent_changed.emit()
	tell("Data collection program: %s" % shares_words())
	if shares[TICKETS]:
		var waiting: Array[Dictionary] = held.duplicate()
		held.clear()
		for entry: Dictionary in waiting:
			route(entry, false)
	else:
		drop_asking()
		drop_held()

func shares_words() -> String:
	var given: PackedStringArray = []
	for part: String in PARTS:
		if shares[part]:
			given.append(PART_WORDS[part])
	if given.is_empty():
		return "you share nothing. What waited to be sent is deleted; only a performance report you confirm can be sent."
	return "you share %s. Thank you!" % ", ".join(given)

func drop_unshared() -> void:
	IoQueue.flush_shared()
	var dropped: PackedStringArray = []
	for path: String in outbox():
		var record: Variant = JsonFile.read(path)
		if may_go(record):
			continue
		dropped.append(path)
		var fields: Dictionary = TypedRead.dict_of(record)
		if TypedRead.text(fields, "kind") != "request":
			continue
		if busy == "records" and on_wire and path in batch:
			_taken_back[path] = TypedRead.dict(fields, "payload")
		else:
			drop_ticket(TypedRead.dict(fields, "payload"), NOT_SHARED_LEAD)
	leave(dropped, {})
	if not shares[TICKETS]:
		leave(PackedStringArray(pictures()), {})

func may_go(record: Variant) -> bool:
	var fields: Dictionary = TypedRead.dict_of(record)
	if TypedRead.text(fields, "kind") == "request":
		return shares[TICKETS]
	var payload: Dictionary = TypedRead.dict(fields, "payload")
	var store: String = TypedRead.text(payload, "store")
	var key: String = TypedRead.text(payload, "key")
	return shares.get(part_of(store, key), false) and not spent(record) \
		and not (store == ITEMS and ThingWords.private(key, TypedRead.dict(payload, "entry")))

static func outdated(record: Variant) -> bool:
	var payload: Dictionary = TypedRead.dict(TypedRead.dict_of(record), "payload")
	var entry: Dictionary = TypedRead.dict(payload, "entry")
	return TypedRead.text(payload, "store") == MOBS and MobDatabase.update_of(entry).get("sources") != entry.get("sources")

static func current(record: Variant) -> Variant:
	if not outdated(record):
		return record
	var made: Dictionary = (record as Dictionary).duplicate(true)
	var payload: Dictionary = made["payload"]
	payload["entry"] = MobDatabase.lasting(str(payload.get("key", "")), payload["entry"] as Dictionary)
	return made

static func spent(record: Variant) -> bool:
	return outdated(record) and (TypedRead.dict(TypedRead.dict_of(current(record)), "payload").get("entry", {}) as Dictionary).is_empty()

func settle_offer() -> void:
	if not asked:
		asked = true
		save_config()
	drop_unshared()
	drop_held()

func drop_held() -> void:
	for entry: Dictionary in held:
		pending.erase(entry)
		drop_ticket(entry["request"], NOT_SHARED_LEAD)
	held.clear()
	keep_waiting()

func drop_asking() -> void:
	for entry: Dictionary in asking:
		entry["done"] = true
		entry["image"] = null
		pending.erase(entry)
		drop_ticket(entry["request"], NOT_SHARED_LEAD)
	asking.clear()
	keep_waiting()
	picture_dialog.hide()

func drop_taken_back() -> void:
	for request: Dictionary in _taken_back.values():
		drop_ticket(request, UNCONFIRMED_LEAD)
	_taken_back.clear()

func keep_waiting() -> void:
	var texts: Array = left + pending.map(func(entry: Dictionary) -> String: return str(entry["request"].get("description", "")))
	IoQueue.replace(root.path_join(WAITING_FILE), JsonFile.text({"texts": texts}))

func load_waiting() -> void:
	var path: String = root.path_join(WAITING_FILE)
	IoQueue.settle(path)
	if not FileAccess.file_exists(path):
		return
	var texts: Variant = TypedRead.dict_of(JsonFile.read(path)).get("texts")
	left = texts if texts is Array else []

## Tells each ticket an earlier run left waiting, with its text; nothing is filed or sent.
func tell_waiting() -> void:
	for text: Variant in left:
		drop_ticket({"description": text}, CLOSED_LEAD)
	left.clear()
	keep_waiting()

func drop_ticket(request: Dictionary, lead: String) -> void:
	var line: String = "%s Its text, to send it again: #createticket %s" % [lead, str(request.get("description", ""))]
	said.append(line)
	if ctx != null and ctx.ui.console != null:
		ctx.ui.console.write_reply(line, "#c4a000")

func tell(text: String) -> void:
	said.append(text)
	if ctx != null:
		ctx.ui.tell(text)

func load_config() -> void:
	var config := ConfigFile.new()
	if config.load(root.path_join("install.cfg")) != OK:
		return
	var agreed: bool = int(config.get_value("share", "terms", 1)) >= TERMS
	for part: String in PARTS:
		var on: Variant = config.get_value("share", part, false)
		shares[part] = agreed and on is bool and on
	asked = agreed and bool(config.get_value("share", "asked", false))
	install_id = str(config.get_value("share", "install_id", ""))
	token = str(config.get_value("share", "token", ""))
	var given: Variant = config.get_value("share", "looks_given", {})
	looks_given = given if given is Dictionary else {}
	contact = str(config.get_value("share", "contact", "")).left(DataProgramDialog.CONTACT_LIMIT)
	var mode: String = str(config.get_value("share", "picture", PICTURE_ASK))
	picture_mode = mode if mode in [PICTURE_ASK, PICTURE_ALWAYS, PICTURE_NEVER] else PICTURE_ASK

func save_config() -> void:
	var config := ConfigFile.new()
	config.set_value("share", "terms", TERMS)
	for part: String in PARTS:
		config.set_value("share", part, shares[part])
	config.set_value("share", "asked", asked)
	config.set_value("share", "install_id", install_id)
	config.set_value("share", "token", token)
	config.set_value("share", "contact", contact)
	config.set_value("share", "looks_given", looks_given)
	config.set_value("share", "picture", picture_mode)
	IoQueue.replace(root.path_join("install.cfg"), config.encode_to_text())

func registered() -> bool:
	return not install_id.is_empty() and not token.is_empty()

func keep_look_given(scrambled: String, avatar: String) -> void:
	looks_given[scrambled] = avatar
	save_config()

func doubt_looks_given() -> void:
	for scrambled: String in looks_given:
		looks_given[scrambled] = ""
	save_config()

func forget_looks_given() -> void:
	looks_given = {}
	save_config()

## MapeditRequest.send: one request into the outbox while tickets are shared; else held while the program is offered.
## Either way the view is taken now, as the command is typed. What to tell the player: {ok, message}.
func queue_request(request: Dictionary) -> Dictionary:
	var entry: Dictionary = new_entry(request)
	pending.append(entry)
	keep_waiting()
	if not shares[TICKETS]:
		held.append(entry)
		open_program()
		return {"ok": true, "message": "mapedit request %s waits: tick \"Share my tickets and bug reports\" to send it to the Indemma project." % str(request["request_id"])}
	return route(entry, true)

## A request's waiting entry, {request, image, grabbed, choice, done, sync, camera}: the view is taken now (a coroutine
## finishing on its own), unless the player never adds one.
func new_entry(request: Dictionary) -> Dictionary:
	var entry: Dictionary = {"request": request, "image": null, "grabbed": false, "choice": "", "done": false, "sync": false}
	if picture_mode == PICTURE_NEVER:
		entry["grabbed"] = true
		entry["camera"] = {}
		return entry
	entry["camera"] = RequestPicture.camera_facts(get_viewport().get_camera_3d()) if is_inside_tree() else {}
	take_picture(entry)
	return entry

## The one way an entry goes to the outbox: never, no question; always, no question; ask, the picture question first.
## `sync`: the caller tells the answer (queue_request()'s message); else finish_entry() tells it.
func route(entry: Dictionary, sync: bool) -> Dictionary:
	var id: String = str(entry["request"]["request_id"])
	entry["sync"] = sync
	if picture_mode == PICTURE_NEVER:
		entry["choice"] = RequestPictureDialog.NO
	elif picture_mode == PICTURE_ALWAYS:
		entry["choice"] = RequestPictureDialog.YES
	else:
		asking.append(entry)
		if asking.size() == 1:
			picture_dialog.open()
	finish_entry(entry)
	entry["sync"] = false
	if entry["done"]:
		return {"ok": true, "message": str(entry.get("message", ""))}
	if picture_mode == PICTURE_ALWAYS:
		return {"ok": true, "message": "mapedit request %s: taking a picture of the screen; it is queued in a moment." % id}
	return {"ok": true, "message": "mapedit request %s: add a picture of your screen? It is queued once you answer." % id}

## Takes the view for one waiting request (a coroutine: the frame that draws it), then files it if it was answered.
func take_picture(entry: Dictionary) -> void:
	var image: Variant = null
	if grab.is_valid():
		image = await grab.call()
	elif is_inside_tree():
		image = RequestPicture.grab(get_tree().root)
	entry["image"] = image if image is Image else null
	entry["grabbed"] = true
	finish_entry(entry)

## The picture question's answer for the oldest waiting request; Always and Never are kept and answer the rest too.
func answer_picture(choice: String) -> void:
	if asking.is_empty():
		return
	var lasting: bool = choice in [RequestPictureDialog.ALWAYS, RequestPictureDialog.NEVER]
	if lasting:
		set_picture_mode(PICTURE_ALWAYS if choice == RequestPictureDialog.ALWAYS else PICTURE_NEVER)
	var yes: bool = choice in [RequestPictureDialog.YES, RequestPictureDialog.ALWAYS]
	var answered: Array[Dictionary] = []
	if lasting:
		answered.assign(asking)
	else:
		answered.append(asking[0])
	for entry: Dictionary in answered:
		asking.erase(entry)
		entry["choice"] = RequestPictureDialog.YES if yes else RequestPictureDialog.NO
		finish_entry(entry)
	if not asking.is_empty():
		picture_dialog.open()

## Files a waiting request once both its answer and (on Yes) its picture are there; tells what became of it.
func finish_entry(entry: Dictionary) -> void:
	if entry["done"] or str(entry["choice"]).is_empty():
		return
	var picture: Dictionary = {}
	if entry["choice"] == RequestPictureDialog.YES:
		if not entry["grabbed"]:
			return
		picture = RequestPicture.encode(entry["image"]) if entry["image"] != null else {}
	entry["done"] = true
	entry["image"] = null
	pending.erase(entry)
	if not shares[TICKETS]:
		keep_waiting()
		drop_ticket(entry["request"], NOT_SHARED_LEAD)
		return
	if not picture.is_empty() and not (entry.get("camera", {}) as Dictionary).is_empty():
		picture["camera"] = entry["camera"]
	var answer: Dictionary = file_request(entry["request"], picture)
	keep_waiting()
	var message: String = str(answer["message"])
	if entry["choice"] == RequestPictureDialog.YES and picture.is_empty():
		message += " (no picture of the screen could be taken)"
	entry["message"] = message
	if not entry.get("sync", false):
		tell(message)

## One request into the outbox, with its picture (`picture`: RequestPicture.encode()'s answer) beside it when given.
## What play learned (FEAT.417, ADR 0175): each entry a store saved in its own file (`learned`) goes as one `update`
## record, only while the player shares its kind (part_of()); else nothing is kept for later (the store's own file keeps it). Never a
## whole file, never a character's name.
func listen_store(store: String, learned: Signal, base_version: Callable) -> void:
	learned.connect(func(key: String, entry: Dictionary) -> void: queue_update(store, key, entry, str(base_version.call())))

func queue_update(store: String, key: String, entry: Dictionary, base_version: String) -> bool:
	if key.is_empty() or not shares.get(part_of(store, key), false):
		return false
	var payload: Dictionary = {"store": store, "key": key, "entry": entry, "base_version": base_version}
	var id: String = content_id(store, key, entry)
	if was_sent("update", id):
		return false
	var record: Dictionary = {"id": id, "kind": "update", "created_at": Time.get_datetime_string_from_system(true) + "Z",
		"character": "", "client_version": client_version(), "map_sha256": "", "world_key": own_world_key(), "payload": payload}
	put(root.path_join("outbox").path_join(id + ".json"), JsonFile.text(record))
	send_soon()
	return true

func own_world_key() -> String:
	if not _world_key_read:
		keep_world_key(world_key())
	return _world_key

func keep_world_key(key: String) -> void:
	_world_key = key
	_world_key_read = true

func put(path: String, text: String) -> void:
	_leaving.erase(path)
	IoQueue.replace(path, text)

func leave(dropped: PackedStringArray, refused: Dictionary[String, String]) -> void:
	for path: String in dropped:
		_leaving[path] = true
	for path: String in refused:
		_leaving[path] = true
		for suffix: String in ATTACHED:
			_leaving[path.get_basename() + suffix] = true
	if not (dropped.is_empty() and refused.is_empty()):
		IoQueue.in_order(FindsShare.clear_out.bind(dropped, refused, root.path_join("rejected")), root)

static func clear_out(dropped: PackedStringArray, refused: Dictionary[String, String], rejected_folder: String) -> void:
	for path: String in dropped:
		DirAccess.remove_absolute(path)
	if refused.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(rejected_folder)
	for path: String in refused:
		var id: String = path.get_file().get_basename()
		if "." + path.get_extension() in ATTACHED:
			DirAccess.rename_absolute(path, rejected_folder.path_join(path.get_file()))
			continue
		var kept: Variant = JsonFile.read(path)
		IoQueue.write_replace(rejected_folder.path_join(id + ".json"), JsonFile.text({"reason": refused[path], "record": kept}))
		DirAccess.remove_absolute(path)
		for suffix: String in ATTACHED:
			var attached: String = path.get_basename() + suffix
			if FileAccess.file_exists(attached):
				DirAccess.rename_absolute(attached, rejected_folder.path_join(id + suffix))

func was_sent(kind: String, id: String) -> bool:
	read_sent()
	return _sent.has(kind + ":" + id)

func mark_sent(kind: String, ids: PackedStringArray) -> void:
	read_sent()
	var before: int = _sent.size()
	for id: String in ids:
		if not id.is_empty():
			_sent[kind + ":" + id] = true
	if _sent.size() != before:
		IoQueue.replace(root.path_join(SENT_FILE), "\n".join(PackedStringArray(_sent.keys())) + "\n")

## SENT_FILE read into `_sent`, once for each `root`.
func read_sent() -> void:
	var path: String = root.path_join(SENT_FILE)
	if _sent_from == path:
		return
	_sent_from = path
	_sent.clear()
	if not FileAccess.file_exists(path):
		return
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		if not line.strip_edges().is_empty():
			_sent[line.strip_edges()] = true

## An update's id: its content's, the day stamps aside (JsonStore.VOLATILE), so two installs that learned the same send
## the same id, and the Worker, which keeps the ids it has taken, stores it once (the user, 2026-11-29: "the cloudflare
## should actually not receive update, that was already pushed by someone").
static func content_id(store: String, key: String, entry: Dictionary) -> String:
	var known: Variant = JsonFile.whole_numbers(JsonStore.without_volatile(entry))
	return ("%s|%s|%s" % [store, key, JSON.stringify(known, "", true)]).sha1_text().left(32)

static func world_key() -> String:
	var manifest: Variant = JsonFile.read_if_exists(WORLD_MANIFEST)
	var key: String = str((manifest as Dictionary).get("key", "")) if manifest is Dictionary else ""
	return key if key.length() <= 128 and only_of(key, LETTERS + "0123456789_.+:-") else ""

func file_request(request: Dictionary, picture: Dictionary = {}) -> Dictionary:
	var id: String = str(request["request_id"])
	var folder: String = root.path_join("outbox")
	request = request.duplicate(true)
	if not contact.is_empty():
		request["contact"] = contact
	if not picture.is_empty():
		var bytes: PackedByteArray = picture["bytes"]
		put(folder.path_join(id + PICTURE_SUFFIX), Marshalls.raw_to_base64(bytes))
		request["picture"] = {"format": "webp", "width": int(picture["width"]), "height": int(picture["height"]),
			"bytes": bytes.size()}
		if picture.has("camera"):
			request["picture"]["camera"] = picture["camera"]
	var map: Dictionary = request.get("map", {})
	var record: Dictionary = {"id": str(request["request_id"]), "kind": "request", "created_at": str(request["created_at"]),
		"character": character_name(), "client_version": client_version(), "map_sha256": str(map.get("sha256", "")),
		"world_key": "", "payload": request}
	put(folder.path_join(id + ".json"), JsonFile.text(record))
	send_soon()
	return {"ok": true, "message": "mapedit request %s queued%s; it goes to the Indemma project in a few seconds." % [
		id, " with a picture of the screen" if not picture.is_empty() else ""]}

## Letters only, as the Worker takes it: the character MUME named, else the name in its status, else (playing offline)
## the character the active profile plays; "" when none is known.
func character_name() -> String:
	if ctx == null or ctx.session.vitals == null:
		return ""
	var vitals: CharVitals = ctx.session.vitals
	var name: String = vitals.character if not vitals.character.is_empty() else str(vitals.status.get("name", ""))
	if name.is_empty():
		name = str(ctx.session.profile().get("name", ""))
	return name if name.length() <= 20 and only_of(name, LETTERS) else ""

## A new record goes in a few seconds, unless a send is backing off: then it waits with the rest (FIX.822: every learned
## entry cut the back-off to five seconds, so a failing server was asked again and again).
func send_soon() -> void:
	if _failures == 0:
		wait = minf(wait, SOON)

static func client_version() -> String:
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	return version if version.length() <= 128 and only_of(version, LETTERS + "0123456789_.+:-") else ""

## Whether every character of `text` is one of `allowed` (the Worker's checks, without a pattern).
static func only_of(text: String, allowed: String) -> bool:
	for character: String in text:
		if not allowed.contains(character):
			return false
	return true

func outbox(directory: String = "outbox") -> Array[String]:
	var folder: String = root.path_join(directory)
	var files: Array[String] = []
	if not DirAccess.dir_exists_absolute(folder):
		return files
	for name: String in DirAccess.get_files_at(folder):
		if name.ends_with(".json") and not _leaving.has(folder.path_join(name)):
			files.append(folder.path_join(name))
	files.sort()
	return files

func pictures() -> Array[String]:
	return attached("outbox", PICTURE_SUFFIX)

func telemetry_files() -> Array[String]:
	return attached("reports", TELEMETRY_SUFFIX)

func attached(directory: String, suffix: String) -> Array[String]:
	var folder: String = root.path_join(directory)
	var files: Array[String] = []
	if not DirAccess.dir_exists_absolute(folder):
		return files
	for name: String in DirAccess.get_files_at(folder):
		var record: String = folder.path_join(name.get_basename() + ".json")
		if name.ends_with(suffix) and not _leaving.has(folder.path_join(name)) \
				and (_leaving.has(record) or not FileAccess.file_exists(record)):
			files.append(folder.path_join(name))
	files.sort()
	return files

func report_waits() -> bool:
	return not outbox("reports").is_empty() or not telemetry_files().is_empty()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"features.finds_share")
	process_frame_work(delta)
	FrameBudget.end(&"features.finds_share")

func process_frame_work(delta: float) -> void:
	offer_when_quiet()
	if not left.is_empty() and ctx != null and ctx.ui.console != null and ctx.session.gate != null and ctx.session.gate.in_game and not ctx.map.starting():
		tell_waiting()
	if updates_wait > 0.0:
		updates_wait -= delta
		if updates_wait <= 0.0:
			send_soon()
	if not busy.is_empty():
		return
	wait -= delta
	if wait > 0.0:
		return
	wait = PERIOD
	send_next()

func send_next() -> void:
	var files: Array[String] = outbox("reports").slice(0, 1)
	if files.is_empty():
		var telemetry: Array[String] = telemetry_files()
		if not telemetry.is_empty():
			if registered():
				send_attached(telemetry[0])
			else:
				_post("register", "/v1/register", {"client_version": client_version()}, PackedStringArray())
			return
		if send_look() or not enabled:
			return
		files = shared_batch()
	if files.is_empty():
		var waiting: Array[String] = []
		if shares[TICKETS]:
			waiting = pictures()
		if not waiting.is_empty() and not install_id.is_empty() and not token.is_empty():
			send_attached(waiting[0])
		return
	batch = files.slice(0, BATCH)
	batch_requests.clear()
	var records: Array = []
	for path: String in batch:
		var record: Variant = JsonFile.read(path)
		records.append(current(record))
		if record is Dictionary and str(record.get("kind", "")) == "request":
			batch_requests.append(str(record.get("id", "")))
	if install_id.is_empty() or token.is_empty():
		batch.clear()
		_post("register", "/v1/register", {"client_version": client_version()}, PackedStringArray())
		return
	_post("records", "/v1/records", {"records": records}, PackedStringArray(["authorization: Bearer %s.%s" % [install_id, token]]))

func shared_batch() -> Array[String]:
	var requests: Array[String] = []
	var updates: Array[String] = []
	for path: String in outbox():
		if kind_of(path) == "request":
			requests.append(path)
		elif updates_wait <= 0.0:
			updates.append(path)
	var files: Array[String] = []
	var stale: PackedStringArray = []
	for path: String in requests + updates:
		var record: Variant = JsonFile.read(path)
		if spent(record):
			stale.append(path)
		elif may_go(record):
			files.append(path)
			if files.size() == BATCH:
				break
	leave(stale, {})
	return files

func kind_of(path: String) -> String:
	if _kinds.has(path):
		return _kinds[path]
	var record: Variant = JsonFile.read(path)
	if not record is Dictionary:
		return ""
	var fields: Dictionary = record
	_kinds[path] = str(fields.get("kind", ""))
	return _kinds[path]

func send_look() -> bool:
	var job: Dictionary = exchange.next_job() if exchange != null else {}
	if job.is_empty():
		return false
	if not registered():
		_post("register", "/v1/register", {"client_version": client_version()}, PackedStringArray())
		return true
	exchange.sending(job)
	batch.clear()
	busy = "look"
	var method: HTTPClient.Method = job["method"]
	var headers := PackedStringArray(["authorization: Bearer %s.%s" % [install_id, token], "content-type: application/json"])
	_request(base_url.path_join(LookExchange.PATH), headers, method,
		PackedByteArray() if method == HTTPClient.METHOD_GET else JSON.stringify(job["body"]).to_utf8_buffer(), "the avatar could not be sent from this computer")
	return true

func took_look(code: int, fields: Dictionary) -> void:
	if code == 401:
		forget_install()
		return
	exchange.took(code, fields)
	if code == 200:
		sending_works("")
	wait = SOON

func forget_install() -> void:
	install_id = ""
	token = ""
	looks_given = {}
	save_config()
	back_off("")

func send_attached(path: String) -> void:
	batch = [path]
	batch_requests.clear()
	busy = "picture"
	var headers := PackedStringArray(["authorization: Bearer %s.%s" % [install_id, token], "content-type: " + ("application/gzip" if path.ends_with(TELEMETRY_SUFFIX) else "image/webp")])
	var url: String = base_url.path_join("/v1/pictures/%s" % path.get_file().get_basename())
	var bytes: PackedByteArray = Marshalls.base64_to_raw(FileAccess.get_file_as_string(path))
	_request(url, headers, HTTPClient.METHOD_PUT, bytes, "the %s could not be sent from this computer" % ("frame records" if path.ends_with(TELEMETRY_SUFFIX) else "picture"))

static func attached_words(path: String) -> String:
	if path.ends_with(TELEMETRY_SUFFIX):
		return "frame records of performance report %s" % path.get_file().get_basename()
	return "picture of mapedit request %s" % path.get_file().get_basename()

func _post(kind: String, path: String, body: Dictionary, headers: PackedStringArray) -> void:
	headers.append("content-type: application/json")
	busy = kind
	_request(base_url.path_join(path), headers, HTTPClient.METHOD_POST, JSON.stringify(body).to_utf8_buffer(),
		"the request could not be started on this computer")

func _request(url: String, headers: PackedStringArray, method: HTTPClient.Method, bytes: PackedByteArray, failure: String) -> void:
	on_wire = false
	var reporting: bool = report_waits()
	var choice: int = _choice
	var parts: PackedStringArray = HttpsDialer.split_url(url)
	var error: Error = ERR_INVALID_PARAMETER
	if not parts.is_empty():
		var route: HttpsDialer.Route = await dialer.dial(parts[0], parts[1], parts[2].to_int(), Time.get_ticks_msec() + DIAL_MS)
		if not is_inside_tree():
			return
		if _choice != choice and not reporting and method != HTTPClient.METHOD_DELETE:
			busy = ""
			batch.clear()
			return
		headers.append(route.host_header())
		if route.tls != null:
			_http.set_tls_options(route.tls)
		error = _http.request_raw(route.url(parts[3]), headers, method, bytes)
		on_wire = error == OK
	if error != OK:
		busy = ""
		batch.clear()
		back_off(failure)

## HTTPRequest finished (public: the smokes drive it). FIX.822, ADR 0223: the one reader of the Worker's answers.
## read_answer() checks the result, the status and the content type, and parses quietly; anything unexpected is a
## named send state through back_off(), never an engine error; only a typed answer reaches the reader of its kind.
func took_answer(result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	var kind: String = busy
	busy = ""
	on_wire = false
	var answer: Dictionary = read_answer(result, code, headers, body)
	if answer.has("problem"):
		batch.clear()
		if kind == "look":
			exchange.took(0, {})
		drop_taken_back()
		back_off(str(answer["problem"]))
		return
	var fields: Dictionary = answer["fields"]
	if kind == "register":
		took_registration(code, fields)
	elif kind == "picture":
		took_picture(code)
	elif kind == "look":
		took_look(code, fields)
	else:
		took_records(code, fields)

## One HTTP answer of the Worker read: {"fields": Dictionary} for a JSON object (whatever its status: the Worker's
## errors are JSON too; a 2xx one says ok), else {"problem": the reason in the player's words}. Never prints an engine error: the body is
## parsed by a JSON instance, whose failure is a value (JSON.parse_string() prints one for each bad body).
static func read_answer(result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> Dictionary:
	if result != HTTPRequest.RESULT_SUCCESS:
		return {"problem": connection_problem(result)}
	var type: String = content_type(headers)
	if body.is_empty():
		return {"problem": "the project's server answered with nothing (HTTP %d%s)" % [code, ", " + type if not type.is_empty() else ""]}
	if type != "application/json" or body.size() > ANSWER_LIMIT:
		return {"problem": unreadable(code, type if not type.is_empty() else "no type")}
	if not utf8_valid(body):
		return {"problem": unreadable(code, type + ", not UTF-8")}
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return {"problem": unreadable(code, type)}
	var fields: Dictionary = json.data
	var said_ok: Variant = fields.get("ok", null)
	if code >= 200 and code < 300 and not (said_ok is bool and said_ok):
		return {"problem": unreadable(code, type + ", not ok")}
	return {"fields": fields}

## Whether `bytes` are well-formed UTF-8, checked before decoding (get_string_from_utf8() prints a "Unicode parsing
## error" line for each bad byte).
static func utf8_valid(bytes: PackedByteArray) -> bool:
	var at: int = 0
	var size: int = bytes.size()
	while at < size:
		var lead: int = bytes[at]
		var more: int = 0
		var low: int = 0x80
		var high: int = 0xBF
		if lead < 0x80:
			at += 1
			continue
		elif lead >= 0xC2 and lead <= 0xDF:
			more = 1
		elif lead >= 0xE0 and lead <= 0xEF:
			more = 2
			low = 0xA0 if lead == 0xE0 else 0x80
			high = 0x9F if lead == 0xED else 0xBF
		elif lead >= 0xF0 and lead <= 0xF4:
			more = 3
			low = 0x90 if lead == 0xF0 else 0x80
			high = 0x8F if lead == 0xF4 else 0xBF
		else:
			return false
		if at + more >= size:
			return false
		for step: int in range(1, more + 1):
			var next: int = bytes[at + step]
			if step == 1 and (next < low or next > high):
				return false
			if step > 1 and (next < 0x80 or next > 0xBF):
				return false
		at += more + 1
	return true

static func unreadable(code: int, type: String) -> String:
	return "the project's server answered something unreadable (HTTP %d, %s)" % [code, type]

## The media type of an answer's Content-Type header, lower case without its parameters ("" when there is none).
static func content_type(headers: PackedStringArray) -> String:
	for header: String in headers:
		var colon: int = header.find(":")
		if colon > 0 and header.left(colon).strip_edges().to_lower() == "content-type":
			return header.substr(colon + 1).get_slice(";", 0).strip_edges().to_lower()
	return ""

func took_registration(code: int, answer: Dictionary) -> void:
	var id: String = TypedRead.text(answer, "install_id")
	var key: String = TypedRead.text(answer, "token")
	if code != 200:
		back_off(server_problem(code))
		return
	if id.length() != 32 or not only_of(id, "0123456789abcdef") or key.is_empty() or key.length() > 256:
		back_off(unreadable(code, "application/json, no install id"))
		return
	install_id = id
	token = key
	save_config()
	wait = 0.0

func took_records(code: int, answer: Dictionary) -> void:
	if code == 401:
		drop_taken_back()
		forget_install()
		return
	if not (code == 200 or code == 429):
		drop_taken_back()
		batch.clear()
		back_off(server_problem(code))
		return
	var done: PackedStringArray = TypedRead.strings(answer, "accepted") + TypedRead.strings(answer, "duplicate")
	var refused: Dictionary[String, String] = {}
	var again: PackedStringArray = []
	for entry: Variant in TypedRead.arr(answer, "rejected"):
		var fields: Dictionary = TypedRead.dict_of(entry)
		if TypedRead.flag(fields, "retry"):
			again.append(TypedRead.text(fields, "id"))
		elif not fields.is_empty():
			refused[TypedRead.text(fields, "id")] = TypedRead.text(fields, "reason").left(REASON_LIMIT)
	var dropped: PackedStringArray = []
	var turned_away: Dictionary[String, String] = {}
	var requests: PackedStringArray = []
	var updates: PackedStringArray = []
	for path: String in batch:
		var id: String = path.get_file().get_basename()
		var report: bool = path.get_base_dir() == root.path_join("reports")
		var label: String = "Performance report" if report else "mapedit request"
		if id in done:
			dropped.append(path)
			_taken_back.erase(path)
			if id in batch_requests:
				requests.append(id)
				tell("%s %s sent to the Indemma project." % [label, id])
		elif refused.has(id):
			if id in batch_requests:
				if report:
					tell("%s %s refused by the project's server: %s." % [label, id, refused[id]])
				else:
					drop_ticket(sent_request(path), REFUSED_LEAD % refused[id])
			if _taken_back.erase(path):
				dropped.append(path)
			else:
				turned_away[path] = refused[id]
		if id in done and not id in batch_requests:
			updates.append(id)
	drop_taken_back()
	var settled: int = dropped.size() + turned_away.size()
	mark_sent("request", requests)
	mark_sent("update", updates)
	leave(dropped, turned_away)
	var limited_updates: bool = code == 429 and only_updates(again)
	batch.clear()
	if code == 429 and not limited_updates:
		back_off(server_problem(code))
		return
	if not limited_updates and not updates.is_empty():
		updates_wait = 0.0
		_update_refusals = 0
	if settled == 0 and not limited_updates:
		back_off(unreadable(code, "application/json, no word on the records sent"))
		return
	var sent_report: bool = not dropped.is_empty() and dropped[0].get_base_dir() == root.path_join("reports")
	sending_works("performance report" if sent_report else waiting_words(Vector2i(requests.size(), updates.size())))
	if limited_updates:
		hold_updates()
	if report_waits() or (enabled and (not shared_batch().is_empty() or not pictures().is_empty())):
		wait = SOON

func sent_request(path: String) -> Dictionary:
	if _taken_back.has(path):
		return _taken_back[path]
	return TypedRead.dict(TypedRead.dict_of(JsonFile.read(path)), "payload")

## Whether `again` (the ids the Worker asked to have again) names records of the batch, none of them a request.
func only_updates(again: PackedStringArray) -> bool:
	var found: bool = false
	for path: String in batch:
		var id: String = path.get_file().get_basename()
		if id in again:
			if kind_of(path) == "request":
				return false
			found = true
	return found

func hold_updates() -> void:
	updates_wait = BACKOFF[mini(_update_refusals, BACKOFF.size() - 1)]
	wait = updates_wait
	_update_refusals += 1
	if _update_refusals > 1:
		return
	var counts: Vector2i = waiting_counts()
	tell("not sent to the Indemma project yet: %s for automatic finds. Waiting in the outbox: %d find(s), tried again in %d minute(s). Your reports waiting: %d."
		% [server_problem(429), counts.y, maxi(1, roundi(updates_wait / 60.0)), counts.x])

func took_picture(code: int) -> void:
	var path: String = batch[0] if not batch.is_empty() else ""
	batch.clear()
	if path.is_empty():
		return
	var words: String = attached_words(path)
	var went: String = ""
	match code:
		200:
			leave(PackedStringArray([path]), {})
			went = "1 picture" if path.ends_with(PICTURE_SUFFIX) else "performance report"
			tell("%s sent to the Indemma project." % words)
		401:
			forget_install()
			return
		404:
			leave(PackedStringArray([path]), {})
			tell("%s not sent: the project's server no longer has it." % words)
		413, 415, 507:
			leave(PackedStringArray(), {path: ""})
			tell("%s refused by the project's server (HTTP %d)." % [words, code])
		_:
			back_off(server_problem(code))
			return
	sending_works(went)
	if report_waits() or (enabled and (not outbox().is_empty() or not pictures().is_empty())):
		wait = SOON

## Waits longer before the next try. `reason` says why the send failed (empty for a step that is not a failure the
## player needs to hear of: a token the server no longer knows, which registers anew). The log hears it once per run of
## failures, and again when the reason changes, with what waits in the outbox (FEAT.464).
func back_off(reason: String) -> void:
	wait = BACKOFF[mini(_failures, BACKOFF.size() - 1)]
	_failures += 1
	if reason.is_empty() or reason == _told_reason:
		return
	if report_waits():
		_told_reason = reason
		tell("Performance report pending (%s). Retrying in %d minute(s)." % [reason, maxi(1, roundi(wait / 60.0))])
		return
	var counts: Vector2i = waiting_counts()
	if counts == Vector2i.ZERO:
		return
	_told_reason = reason
	tell("not sent to the Indemma project yet: %s. Waiting in the outbox: %s; tried again in %d minute(s), also after a restart."
		% [reason, waiting_words(counts), maxi(1, roundi(wait / 60.0))])


func sending_works(went: String) -> void:
	if not _told_reason.is_empty():
		var counts: Vector2i = waiting_counts()
		var sent: String = "" if went.is_empty() else ": %s sent" % went
		var left: String = "" if counts == Vector2i.ZERO else "; still to send: " + waiting_words(counts)
		tell("the Indemma project answers again%s%s." % [sent, left])
	_told_reason = ""
	_failures = 0


## The map requests (x) and the finds (y) waiting in the outbox.
func waiting_counts() -> Vector2i:
	var counts := Vector2i.ZERO
	for path: String in outbox():
		if kind_of(path) == "request":
			counts.x += 1
		else:
			counts.y += 1
	return counts


static func waiting_words(counts: Vector2i) -> String:
	var parts: PackedStringArray = []
	if counts.x > 0:
		parts.append("%d map request(s)" % counts.x)
	if counts.y > 0:
		parts.append("%d find(s)" % counts.y)
	return " and ".join(parts)


## Why a request did not reach the server (HTTPRequest's result), in the player's words.
static func connection_problem(result: int) -> String:
	match result:
		HTTPRequest.RESULT_CANT_RESOLVE:
			return "the project's address cannot be found (offline, or the address changed)"
		HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CONNECTION_ERROR:
			return "no connection to the project's server (offline?)"
		HTTPRequest.RESULT_TIMEOUT:
			return "the project's server did not answer in time"
		HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return "the secure connection to the project's server failed"
		HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:
			return "the project's server answered far too much (over %d KB)" % roundi(ANSWER_LIMIT / 1024.0)
	return "the connection failed (code %d)" % result


## Why the server's answer was not taken, in the player's words.
static func server_problem(code: int) -> String:
	if code == 429:
		return "a limit of the project's server was reached"
	if code >= 500:
		return "the project's server had an error (HTTP %d)" % code
	return "the project's server answered HTTP %d" % code
