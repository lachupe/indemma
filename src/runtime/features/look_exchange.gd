class_name LookExchange
extends Node

const PATH: String = "/v1/looks"
const TICK: float = 5.0
const FETCH_MS: int = 60 * 60 * 1000
const REFUSED_MS: int = 30 * 60 * 1000

var share: FindsShare
var looks: PlayerLooks
var own_look: Callable
var active: bool = DisplayServer.get_name() != "headless" and not FindsShare.scripted()
var clock: Callable = Time.get_ticks_msec
var _fetch_at: int = 0
var _quiet_until: int = 0
var _told: Dictionary = {}
var _given: bool = false

func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = TICK
	timer.autostart = true
	timer.timeout.connect(ask_for_a_send)
	add_child(timer)

func ask_for_a_send() -> void:
	if not next_job().is_empty():
		share.send_soon()

func consent(given: bool) -> void:
	if given == _given:
		return
	_given = given
	_fetch_at = 0
	_quiet_until = 0
	if not given:
		looks.take_shared({})

func now() -> int:
	return int(clock.call())

func next_job() -> Dictionary:
	if not active or now() < _quiet_until:
		return {}
	if not share.shares[FindsShare.LOOK]:
		return {"method": HTTPClient.METHOD_DELETE, "body": {}} if not share.looks_given.is_empty() and share.registered() else {}
	var mine: Dictionary = own_look.call()
	if mine.is_empty():
		return {}
	if now() >= _fetch_at:
		return {"method": HTTPClient.METHOD_GET, "body": {}}
	var scrambled: String = PlayerLooks.scrambled(str(mine["name"]))
	if share.looks_given.get(scrambled, "") != mine["avatar"]:
		return {"method": HTTPClient.METHOD_PUT, "body": {"name": scrambled, "avatar": mine["avatar"]}}
	return {}

func sending(job: Dictionary) -> void:
	_told = job
	if job["method"] == HTTPClient.METHOD_PUT:
		var body: Dictionary = job["body"]
		share.keep_look_given(str(body["name"]), "")
	elif job["method"] == HTTPClient.METHOD_DELETE:
		share.doubt_looks_given()

func took(code: int, fields: Dictionary) -> void:
	var method: int = _told.get("method", HTTPClient.METHOD_GET)
	if code != 200:
		_quiet_until = now() + REFUSED_MS
	elif method == HTTPClient.METHOD_DELETE:
		share.forget_looks_given()
	elif not share.shares[FindsShare.LOOK]:
		return
	elif method == HTTPClient.METHOD_GET:
		_fetch_at = now() + FETCH_MS
		looks.take_shared(TypedRead.dict(fields, "looks"))
	else:
		var body: Dictionary = _told["body"]
		share.keep_look_given(str(body["name"]), str(body["avatar"]))
