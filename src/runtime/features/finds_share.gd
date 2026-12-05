class_name FindsShare
extends Node


const WORLD_MANIFEST: String = "res://data/world/manifest.json"
const ROOT: String = "user://share"
const BATCH: int = 25
const PERIOD: float = 600.0
const SOON: float = 5.0
const SENT_FILE: String = "sent.txt"
const BACKOFF: Array[float] = [60.0, 300.0, 1800.0]
const ANSWER_LIMIT: int = 256 * 1024
const LETTERS: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
const PICTURE_ASK: String = "ask"
const PICTURE_ALWAYS: String = "always"
const PICTURE_NEVER: String = "never"
const PICTURE_SUFFIX: String = ".webp64"
const PICTURE_MENU: String = "Picture with map requests"
const PICTURE_CHOICES: Array[Array] = [["Ask each time", PICTURE_ASK], ["Always add a picture of the view", PICTURE_ALWAYS],
	["Never add a picture", PICTURE_NEVER]]

var ctx: Contexts
var root: String = ROOT
var base_url: String = ServiceAddresses.url("uploads")
var enabled: bool = false
var install_id: String = ""
var token: String = ""
var asked: bool = false
var offer_on_start: bool = DisplayServer.get_name() != "headless" and not scripted()
var offer_waiting: bool = false
var held: Array[Dictionary] = []
var dialog := DataProgramDialog.new()
var picture_mode: String = PICTURE_ASK
var grab: Callable = Callable()
var picture_dialog := RequestPictureDialog.new()
var asking: Array[Dictionary] = []
var wait: float = SOON
var _http := HTTPRequest.new()
var busy: String = ""
var batch: Array[String] = []
var batch_requests: Array[String] = []
var _failures: int = 0
var _sent: Dictionary[String, bool] = {}
var _sent_from: String = ""
var said: PackedStringArray = []
var _told_reason: String = ""

func _init() -> void:
	dialog.choose = set_joined
	dialog.answered = settle_offer
	picture_dialog.answered = answer_picture

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for made: Node in [_http, dialog, picture_dialog]:
			if is_instance_valid(made) and made.get_parent() == null:
				made.free()

func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts

func _ready() -> void:
	var given: String = OS.get_environment("INDEMMA_FINDS_URL")
	if not given.is_empty():
		base_url = given
	load_config()
	_http.timeout = 30.0
	_http.body_size_limit = ANSWER_LIMIT
	add_child(_http)
	_http.request_completed.connect(took_answer)
	if ctx != null and ctx.ui.hud != null:
		ctx.ui.hud.add_child(dialog)
		ctx.ui.hud.add_child(picture_dialog)
		ctx.ui.hud.menu.registry.add(&"game.data_program", "Game", DataProgramDialog.MENU_WORDS, open_program, 30)
		register_picture_settings(ctx.ui.hud.menu.registry)
	else:
		add_child(dialog)
		add_child(picture_dialog)
	offer_waiting = offer_on_start and should_offer()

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

static func scripted() -> bool:
	var loop: MainLoop = Engine.get_main_loop()
	return loop != null and loop.get_script() != null

func should_offer() -> bool:
	return not enabled and not asked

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
	dialog.open(enabled)

func set_joined(join: bool) -> void:
	enabled = join
	asked = true
	wait = SOON
	save_config()
	tell("Data collection program: %s." % ("joined, thank you; your tickets go to the Indemma project" if join else "left; nothing more is sent"))
	var waiting: Array[Dictionary] = held.duplicate()
	held.clear()
	if join:
		for entry: Dictionary in waiting:
			route(entry, false)

func settle_offer() -> void:
	if not asked:
		asked = true
		save_config()
	if not held.is_empty():
		tell("%d mapedit request(s) not sent: map requests go to the Indemma project only from players in the data collection program." % held.size())
		held.clear()

func tell(text: String) -> void:
	said.append(text)
	if ctx != null:
		ctx.ui.tell(text)

func load_config() -> void:
	var config := ConfigFile.new()
	if config.load(root.path_join("install.cfg")) != OK:
		return
	enabled = bool(config.get_value("share", "enabled", false))
	asked = bool(config.get_value("share", "asked", false))
	install_id = str(config.get_value("share", "install_id", ""))
	token = str(config.get_value("share", "token", ""))
	var mode: String = str(config.get_value("share", "picture", PICTURE_ASK))
	picture_mode = mode if mode in [PICTURE_ASK, PICTURE_ALWAYS, PICTURE_NEVER] else PICTURE_ASK

func save_config() -> void:
	DirAccess.make_dir_recursive_absolute(root)
	var config := ConfigFile.new()
	config.set_value("share", "enabled", enabled)
	config.set_value("share", "asked", asked)
	config.set_value("share", "install_id", install_id)
	config.set_value("share", "token", token)
	config.set_value("share", "picture", picture_mode)
	config.save(root.path_join("install.cfg"))

func queue_request(request: Dictionary) -> Dictionary:
	var entry: Dictionary = new_entry(request)
	if not enabled:
		held.append(entry)
		open_program()
		return {"ok": true, "message": "mapedit request %s waits: map requests go to the Indemma project, so join the data collection program to send it." % str(request["request_id"])}
	return route(entry, true)

func new_entry(request: Dictionary) -> Dictionary:
	var entry: Dictionary = {"request": request, "image": null, "grabbed": false, "choice": "", "done": false, "sync": false}
	if picture_mode == PICTURE_NEVER:
		entry["grabbed"] = true
		entry["camera"] = {}
		return entry
	entry["camera"] = RequestPicture.camera_facts(get_viewport().get_camera_3d()) if is_inside_tree() else {}
	take_picture(entry)
	return entry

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
		return {"ok": true, "message": "mapedit request %s: taking a picture of the view; it is queued in a moment." % id}
	return {"ok": true, "message": "mapedit request %s: add a picture of this view? It is queued once you answer." % id}

func take_picture(entry: Dictionary) -> void:
	var image: Variant = null
	if grab.is_valid():
		image = await grab.call()
	elif is_inside_tree():
		image = await RequestPicture.grab(get_viewport(), self)
	entry["image"] = image if image is Image else null
	entry["grabbed"] = true
	finish_entry(entry)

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
	if not picture.is_empty() and not (entry.get("camera", {}) as Dictionary).is_empty():
		picture["camera"] = entry["camera"]
	var answer: Dictionary = file_request(entry["request"], picture)
	var message: String = str(answer["message"])
	if entry["choice"] == RequestPictureDialog.YES and picture.is_empty():
		message += " (no picture of the view could be taken)"
	entry["message"] = message
	if not entry.get("sync", false):
		tell(message)

func listen_store(store: String, learned: Signal, base_version: Callable) -> void:
	learned.connect(func(key: String, entry: Dictionary) -> void: queue_update(store, key, entry, str(base_version.call())))

func queue_update(store: String, key: String, entry: Dictionary, base_version: String) -> bool:
	if not enabled or key.is_empty():
		return false
	var payload: Dictionary = {"store": store, "key": key, "entry": entry, "base_version": base_version}
	var id: String = content_id(store, key, entry)
	if was_sent("update", id):
		return false
	var record: Dictionary = {"id": id, "kind": "update", "created_at": Time.get_datetime_string_from_system(true) + "Z",
		"character": "", "client_version": client_version(), "map_sha256": "", "world_key": world_key(), "payload": payload}
	var folder: String = root.path_join("outbox")
	DirAccess.make_dir_recursive_absolute(folder)
	if JsonFile.write(folder.path_join(id + ".json"), record) != OK:
		return false
	send_soon()
	return true

func was_sent(kind: String, id: String) -> bool:
	read_sent()
	return _sent.has(kind + ":" + id)

func mark_sent(kind: String, id: String) -> void:
	read_sent()
	var line: String = kind + ":" + id
	if id.is_empty() or _sent.has(line):
		return
	_sent[line] = true
	DirAccess.make_dir_recursive_absolute(root)
	AtomicFile.write_text(root.path_join(SENT_FILE), "\n".join(PackedStringArray(_sent.keys())) + "\n")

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
	DirAccess.make_dir_recursive_absolute(folder)
	request = request.duplicate(true)
	if not picture.is_empty():
		var bytes: PackedByteArray = picture["bytes"]
		if AtomicFile.write_text(folder.path_join(id + PICTURE_SUFFIX), Marshalls.raw_to_base64(bytes)) == OK:
			request["picture"] = {"format": "webp", "width": int(picture["width"]), "height": int(picture["height"]),
				"bytes": bytes.size()}
			if picture.has("camera"):
				request["picture"]["camera"] = picture["camera"]
		else:
			picture = {}
	var map: Dictionary = request.get("map", {})
	var record: Dictionary = {"id": str(request["request_id"]), "kind": "request", "created_at": str(request["created_at"]),
		"character": character_name(), "client_version": client_version(), "map_sha256": str(map.get("sha256", "")),
		"world_key": "", "payload": request}
	if JsonFile.write(folder.path_join(record["id"] + ".json"), record) != OK:
		DirAccess.remove_absolute(folder.path_join(id + PICTURE_SUFFIX))
		return {"ok": false, "message": "could not queue mapedit request %s in %s." % [id, folder]}
	send_soon()
	return {"ok": true, "message": "mapedit request %s queued%s; it goes to the Indemma project in a few seconds." % [
		id, " with a picture of the view" if not picture.is_empty() else ""]}

func character_name() -> String:
	if ctx == null or ctx.session.vitals == null:
		return ""
	var vitals: CharVitals = ctx.session.vitals
	var name: String = vitals.character if not vitals.character.is_empty() else str(vitals.status.get("name", ""))
	if name.is_empty():
		var profile: Dictionary = ctx.session.profile()
		name = str(profile.get("character", "")) if not str(profile.get("character", "")).is_empty() else str(profile.get("name", ""))
	return name if name.length() <= 20 and only_of(name, LETTERS) else ""

func send_soon() -> void:
	if _failures == 0:
		wait = minf(wait, SOON)

static func client_version() -> String:
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	return version if version.length() <= 128 and only_of(version, LETTERS + "0123456789_.+:-") else ""

static func only_of(text: String, allowed: String) -> bool:
	for character: String in text:
		if not allowed.contains(character):
			return false
	return true

func outbox() -> Array[String]:
	var folder: String = root.path_join("outbox")
	var files: Array[String] = []
	if not DirAccess.dir_exists_absolute(folder):
		return files
	for name: String in DirAccess.get_files_at(folder):
		if name.ends_with(".json"):
			files.append(folder.path_join(name))
	files.sort()
	return files

func pictures() -> Array[String]:
	var folder: String = root.path_join("outbox")
	var files: Array[String] = []
	if not DirAccess.dir_exists_absolute(folder):
		return files
	for name: String in DirAccess.get_files_at(folder):
		if name.ends_with(PICTURE_SUFFIX) and not FileAccess.file_exists(folder.path_join(name.get_basename() + ".json")):
			files.append(folder.path_join(name))
	files.sort()
	return files

func _process(delta: float) -> void:
	FrameBudget.begin(&"features.finds_share")
	process_frame_work(delta)
	FrameBudget.end(&"features.finds_share")

func process_frame_work(delta: float) -> void:
	offer_when_quiet()
	if not enabled or not busy.is_empty():
		return
	wait -= delta
	if wait > 0.0:
		return
	wait = PERIOD
	send_next()

func send_next() -> void:
	var files: Array[String] = outbox()
	if files.is_empty():
		var waiting: Array[String] = pictures()
		if not waiting.is_empty() and not install_id.is_empty() and not token.is_empty():
			send_picture(waiting[0])
		return
	batch = files.slice(0, BATCH)
	batch_requests.clear()
	var records: Array = []
	for path: String in batch:
		var record: Variant = JsonFile.read(path)
		records.append(record)
		if record is Dictionary and str(record.get("kind", "")) == "request":
			batch_requests.append(str(record.get("id", "")))
	if install_id.is_empty() or token.is_empty():
		batch.clear()
		_post("register", "/v1/register", {"client_version": client_version()}, PackedStringArray())
		return
	_post("records", "/v1/records", {"records": records}, PackedStringArray(["authorization: Bearer %s.%s" % [install_id, token]]))

func send_picture(path: String) -> void:
	batch = [path]
	batch_requests.clear()
	busy = "picture"
	var headers := PackedStringArray(["authorization: Bearer %s.%s" % [install_id, token], "content-type: image/webp"])
	var url: String = base_url.path_join("/v1/pictures/%s" % path.get_file().get_basename())
	var bytes: PackedByteArray = Marshalls.base64_to_raw(FileAccess.get_file_as_string(path))
	if _http.request_raw(url, headers, HTTPClient.METHOD_PUT, bytes) != OK:
		busy = ""
		batch.clear()
		back_off("the picture could not be sent from this computer")

func _post(kind: String, path: String, body: Dictionary, headers: PackedStringArray) -> void:
	headers.append("content-type: application/json")
	busy = kind
	if _http.request(base_url.path_join(path), headers, HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		busy = ""
		back_off("the request could not be started on this computer")

func took_answer(result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	var kind: String = busy
	busy = ""
	var answer: Dictionary = read_answer(result, code, headers, body)
	if answer.has("problem"):
		batch.clear()
		back_off(str(answer["problem"]))
		return
	var fields: Dictionary = answer["fields"]
	if kind == "register":
		took_registration(code, fields)
	elif kind == "picture":
		took_picture(code)
	else:
		took_records(code, fields)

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
	return {"fields": fields}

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
		install_id = ""
		token = ""
		save_config()
		back_off("")
		return
	if not (code == 200 or code == 429):
		batch.clear()
		back_off(server_problem(code))
		return
	var done: PackedStringArray = TypedRead.strings(answer, "accepted") + TypedRead.strings(answer, "duplicate")
	var refused: Dictionary[String, String] = {}
	for entry: Variant in TypedRead.arr(answer, "rejected"):
		var fields: Dictionary = TypedRead.dict_of(entry)
		if not fields.is_empty() and not TypedRead.flag(fields, "retry"):
			refused[TypedRead.text(fields, "id")] = TypedRead.text(fields, "reason")
	var rejected_folder: String = root.path_join("rejected")
	var settled: int = 0
	for path: String in batch:
		var id: String = path.get_file().get_basename()
		if id in done or refused.has(id):
			settled += 1
		if id in done:
			mark_sent("request" if id in batch_requests else "update", id)
			DirAccess.remove_absolute(path)
			if id in batch_requests:
				tell("mapedit request %s sent to the Indemma project." % id)
		elif refused.has(id):
			if id in batch_requests:
				tell("mapedit request %s refused by the project's server: %s." % [id, refused[id]])
			DirAccess.make_dir_recursive_absolute(rejected_folder)
			var kept: Variant = JsonFile.read(path)
			JsonFile.write(rejected_folder.path_join(id + ".json"), {"reason": refused[id], "record": kept})
			DirAccess.remove_absolute(path)
			var picture: String = path.get_basename() + PICTURE_SUFFIX
			if FileAccess.file_exists(picture):
				DirAccess.rename_absolute(picture, rejected_folder.path_join(id + PICTURE_SUFFIX))
	batch.clear()
	if code == 429:
		back_off(server_problem(code))
		return
	if settled == 0:
		back_off(unreadable(code, "application/json, no word on the records sent"))
		return
	sending_works()
	if not outbox().is_empty() or not pictures().is_empty():
		wait = SOON

func took_picture(code: int) -> void:
	var path: String = batch[0] if not batch.is_empty() else ""
	batch.clear()
	if path.is_empty():
		return
	var id: String = path.get_file().get_basename()
	match code:
		200:
			DirAccess.remove_absolute(path)
			tell("picture of mapedit request %s sent to the Indemma project." % id)
		401:
			install_id = ""
			token = ""
			save_config()
			back_off("")
			return
		404:
			DirAccess.remove_absolute(path)
			tell("picture of mapedit request %s not sent: the project's server no longer has the request." % id)
		413, 415, 507:
			var rejected_folder: String = root.path_join("rejected")
			DirAccess.make_dir_recursive_absolute(rejected_folder)
			DirAccess.rename_absolute(path, rejected_folder.path_join(id + PICTURE_SUFFIX))
			tell("picture of mapedit request %s refused by the project's server (HTTP %d)." % [id, code])
		_:
			back_off(server_problem(code))
			return
	sending_works()
	if not outbox().is_empty() or not pictures().is_empty():
		wait = SOON

func back_off(reason: String) -> void:
	wait = BACKOFF[mini(_failures, BACKOFF.size() - 1)]
	_failures += 1
	if reason.is_empty() or reason == _told_reason:
		return
	var counts: Vector2i = waiting_counts()
	if counts == Vector2i.ZERO:
		return
	_told_reason = reason
	tell("not sent to the Indemma project yet: %s. Waiting in the outbox: %s; tried again in %d minute(s), also after a restart."
		% [reason, waiting_words(counts), maxi(1, roundi(wait / 60.0))])


func sending_works() -> void:
	if not _told_reason.is_empty():
		var counts: Vector2i = waiting_counts()
		var left: String = "" if counts == Vector2i.ZERO else "; still to send: " + waiting_words(counts)
		tell("the Indemma project answers again%s." % left)
	_told_reason = ""
	_failures = 0


func waiting_counts() -> Vector2i:
	var counts := Vector2i.ZERO
	for path: String in outbox():
		var record: Variant = JsonFile.read(path)
		var kind: String = ""
		if record is Dictionary:
			var fields: Dictionary = record
			kind = str(fields.get("kind", ""))
		if kind == "request":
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


static func server_problem(code: int) -> String:
	if code == 429:
		return "the project's server is busy (too many records at once)"
	if code >= 500:
		return "the project's server had an error (HTTP %d)" % code
	return "the project's server answered HTTP %d" % code
