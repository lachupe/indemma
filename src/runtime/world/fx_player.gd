class_name FxPlayer
extends Node3D

signal settings_changed

const TABLE: JSON = preload("res://data/fx/effects.json")
const MODES: PackedStringArray = ["full", "reduced", "off"]
const MODE_SIZE: Dictionary[String, float] = {"full": 1.0, "reduced": 0.7, "off": 0.0}
const MODE_DOTS: Dictionary[String, float] = {"full": 1.0, "reduced": 0.5, "off": 0.0}
const LOW_DOTS: float = 0.3
const BUDGET: Dictionary[String, int] = {"forward_plus": 12, "mobile": 6, "gl_compatibility": 3}
const SHELLS: Dictionary[String, int] = {"forward_plus": 6, "mobile": 3, "gl_compatibility": 2}
const SCALE_AT_ZERO: float = 0.62
const SCALE_PER_LEVEL: float = 0.048

var mode: String = "full"
var player: EntityView = null
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var most: int = -1
var shells: int = -1
var played: Dictionary[String, int] = {}

var _pool: Array[FxShow] = []
var _held: Dictionary[int, FxShow] = {}

func _init() -> void:
	name = "FxPlayer"

func _process(_delta: float) -> void:
	FrameBudget.begin(&"fx")
	advance(clock.call())
	FrameBudget.end()

static func table() -> Dictionary:
	var data: Variant = TABLE.data
	if data is Dictionary:
		return data
	return {"schools": {}, "effects": {}}

static func effect(cue: String) -> Dictionary:
	return (table().get("effects", {}) as Dictionary).get(cue, {})

static func cues() -> Array[String]:
	var found: Array[String] = []
	for cue: Variant in (table().get("effects", {}) as Dictionary).keys():
		found.append(str(cue))
	return found

static func colour_of(cue: String) -> Color:
	var school: String = str(effect(cue).get("school", "neutral"))
	return Color.html(str((table().get("schools", {}) as Dictionary).get(school, "#c9d4e4")))

static func scale_of(level: float) -> float:
	return clampf(SCALE_AT_ZERO + SCALE_PER_LEVEL * level, 0.6, 1.4)

static func spell_cue(spell: String) -> String:
	var named: String = str((table().get("aliases", {}) as Dictionary).get(spell, spell))
	var cue: String = "spell/" + named
	return cue if not effect(cue).is_empty() else ""

static func affect_cue(word: String) -> String:
	var cue: String = "affect/" + word
	return cue if not effect(cue).is_empty() else ""

static func undrawn() -> Dictionary:
	return table().get("undrawn", {})

static func shell_budget() -> int:
	var method: String = RenderPath.method()
	if method == "forward_plus" and ShaderWarmup.is_intel(RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_name()):
		return SHELLS["mobile"]
	return int(SHELLS.get(method, SHELLS["mobile"]))

static func shells_shown(views: Array[EntityView], own: EntityView, aimed: EntityView, most: int) -> Array[EntityView]:
	var wearing: Array[EntityView] = []
	for view: EntityView in views:
		if is_instance_valid(view) and not view.marks.shell_kind().is_empty():
			wearing.append(view)
	var centre: Vector3 = own.global_position if own != null and is_instance_valid(own) else Vector3.ZERO
	wearing.sort_custom(func(a: EntityView, b: EntityView) -> bool:
		var rank_a: int = 0 if a == own else 1 if a == aimed else 2
		var rank_b: int = 0 if b == own else 1 if b == aimed else 2
		if rank_a != rank_b:
			return rank_a < rank_b
		return a.global_position.distance_squared_to(centre) < b.global_position.distance_squared_to(centre))
	return wearing.slice(0, maxi(0, most))

func land(show: FxShow, serial: int, now: float) -> void:
	if show != null and show.serial == serial:
		show.land(now)

func slain(view: EntityView, now: float) -> void:
	if view == null:
		return
	for show: FxShow in _pool:
		if show.live and show.target == view and show.look in FxShow.CARRIERS and now - show.lands_at < float(FxShow.AFTER[show.look]):
			show.land(now)
			show.slay()

func set_mode(chosen: String) -> void:
	if not chosen in MODES or chosen == mode:
		return
	mode = chosen
	if mode == "off":
		clear()
	settings_changed.emit()

func settings() -> Dictionary:
	return {"spell_effects": mode}

func restore_settings(kept: Dictionary) -> void:
	var chosen: String = str(kept.get("spell_effects", "full"))
	mode = chosen if chosen in MODES else "full"

static func budget() -> int:
	var method: String = RenderPath.method()
	if method == "forward_plus" and ShaderWarmup.is_intel(RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_name()):
		return BUDGET["mobile"]
	return int(BUDGET.get(method, BUDGET["mobile"]))

func most_live() -> int:
	return most if most > 0 else budget()

func shell_limit() -> int:
	if mode == "off":
		return 0
	return shells if shells >= 0 else shell_budget()

func fit_shells(views: Array[EntityView], aimed: EntityView) -> void:
	var shown: Array[EntityView] = shells_shown(views, player, aimed, shell_limit())
	for view: EntityView in views:
		if is_instance_valid(view):
			view.marks.set_shell_allowed(view in shown or view.marks.shell_kind().is_empty())

func live_shows() -> Array[FxShow]:
	var found: Array[FxShow] = []
	for show: FxShow in _pool:
		if show.live:
			found.append(show)
	return found

func play(cue: String, facts: Dictionary = {}) -> FxShow:
	var spec: Dictionary = effect(cue)
	if spec.is_empty():
		push_warning("FxPlayer: no effect for the cue '%s'" % cue)
		return null
	played[cue] = int(played.get(cue, 0)) + 1
	var caster: EntityView = _figure(facts.get("caster", null))
	var target: EntityView = _figure(facts.get("target", null))
	var look: String = str(spec.get("look", ""))
	if caster != null and look in ["gather", "release", "fizzle", "backfire"]:
		let_go(caster, look != "release")
	if mode == "off" or not look in FxShow.LOOKS:
		return null
	var now: float = clock.call()
	var show: FxShow = _take(_priority(caster, target))
	if show == null:
		return null
	show.cue = cue
	show.look = look
	var tint_cue: String = str(facts.get("spell", cue))
	show.colour = colour_of(tint_cue if not effect(tint_cue).is_empty() else cue)
	show.size = scale_of(float(facts.get("level", spec.get("level", 8)))) * float(MODE_SIZE.get(mode, 1.0))
	show.share = float(MODE_DOTS.get(mode, 1.0)) * (LOW_DOTS if GraphicsSettings.live_prop_detail() == "near" else 1.0)
	show.caster = caster
	show.target = target
	show.lands_at = float(facts.get("lands_at", now))
	var point: Variant = facts.get("point", null)
	if point is Vector3:
		show.point = point
	elif caster != null:
		show.point = FxShow.chest_of(caster) - caster.global_transform.basis.z.normalized() * 3.0
	elif target != null:
		show.point = FxShow.chest_of(target)
	else:
		show.point = Vector3.ZERO
	show.priority = _priority(caster, target)
	show.begin(now)
	if look == "gather" and caster != null:
		_held[caster.get_instance_id()] = show
	show.advance(now)
	return show

func let_go(view: EntityView, at_once: bool = false) -> void:
	if view == null:
		return
	var key: int = view.get_instance_id()
	var show: FxShow = _held.get(key, null)
	_held.erase(key)
	if show == null or not show.live or show.caster != view:
		return
	if at_once:
		show.stop()
	else:
		show.let_go(clock.call())

func holding(view: EntityView) -> bool:
	var show: FxShow = _held.get(view.get_instance_id(), null) if view != null else null
	return show != null and show.live and show.caster == view and show.let_go_at < 0.0

func clear() -> void:
	for show: FxShow in _pool:
		show.stop()
	_held.clear()

func advance(now: float) -> void:
	for show: FxShow in _pool:
		if show.live and not show.advance(now):
			for key: int in _held.keys():
				if _held[key] == show:
					_held.erase(key)

func play_every(view: EntityView) -> void:
	var now: float = clock.call()
	for cue: String in cues():
		var spec: Dictionary = effect(cue)
		var facts: Dictionary = {"caster": view, "lands_at": now + 0.25}
		match str(spec.get("look", "")):
			"heal", "aura", "ward", "disc", "dust": facts = {"target": view}
			"sparks": facts = {"point": FxShow.hands_of(view)}
			"quake": facts = {"caster": view, "point": view.global_position}
		var saved: int = most
		most = maxi(most_live(), cues().size())
		play(cue, facts)
		most = saved

static func _figure(given: Variant) -> EntityView:
	return given as EntityView if is_instance_valid(given) and given is EntityView else null

func _priority(caster: EntityView, target: EntityView) -> int:
	return 2 if player != null and (caster == player or target == player) else 1

func _take(priority: int) -> FxShow:
	var live: int = 0
	for show: FxShow in _pool:
		if not show.live:
			if live_shows().size() < most_live():
				return show
		else:
			live += 1
	if live < most_live():
		var made := FxShow.new()
		add_child(made)
		_pool.append(made)
		return made
	var least: FxShow = null
	for show: FxShow in _pool:
		if show.live and (least == null or show.priority < least.priority
				or (show.priority == least.priority and show.started < least.started)):
			least = show
	if least == null or least.priority > priority:
		return null
	for key: int in _held.keys():
		if _held[key] == least:
			_held.erase(key)
	least.stop()
	return least
