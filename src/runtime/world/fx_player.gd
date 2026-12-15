class_name FxPlayer
extends Node3D

signal settings_changed
signal sounded(cue: StringName, phase: StringName, source: Node3D, at: Vector3, facts: Dictionary)

const TABLE: JSON = preload("res://data/fx/effects.json")
const MODES: PackedStringArray = ["full", "reduced", "off"]
const MODE_SIZE: Dictionary[String, float] = {"full": 1.0, "reduced": 0.7, "off": 0.0}
const MODE_DOTS: Dictionary[String, float] = {"full": 1.0, "reduced": 0.5, "off": 0.0}
const LOW_DOTS: float = 0.3
const BUDGET: Dictionary[String, int] = {"forward_plus": 12, "mobile": 6, "gl_compatibility": 3}
const SHELLS: Dictionary[String, int] = {"forward_plus": 6, "mobile": 3, "gl_compatibility": 2}
const SCALE_AT_ZERO: float = 0.62
const SCALE_PER_LEVEL: float = 0.048
const PLAIN_LEVEL: float = 8.0
const PLAIN_AFTER: float = 0.5
const NEUTRAL_COLOUR: String = "#c9d4e4"
const CAST_PHASES: Array[StringName] = [&"gather", &"release", &"fizzle", &"backfire"]
const OPENS: Dictionary[String, StringName] = {"cast/gather": &"gather", "cast/release": &"release",
	"cast/fizzle": &"fizzle", "cast/backfire": &"backfire", "spell": &"carrier", "affect": &"impact", "area": &"impact"}

var mode: String = "full"
var player: EntityView = null
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var most: int = -1
var shells: int = -1
var played: Dictionary[String, int] = {}

var _pool: Array[FxShow] = []
var _held: Dictionary[String, FxCue] = {}
var _cues: Array[FxCue] = []
var _serial: int = 0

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

static func schools() -> Dictionary:
	return table().get("schools", {})

static func opening_of(cue: String) -> StringName:
	return OPENS.get(cue, OPENS.get(cue.get_slice("/", 0), &""))

static func look_of(cue: String) -> String:
	return str(effect(cue).get("look", ""))

static func drawn(cue: String) -> bool:
	return not effect(cue).is_empty()

static func spell_of(cue: String) -> String:
	return Spells.named(cue.get_slice("/", 1)) if cue.contains("/") else ""

static func school_of(cue: String, spell: String = "") -> String:
	if not Spells.named(spell).is_empty():
		return Spells.school_of(spell)
	if not spell_of(cue).is_empty():
		return Spells.school_of(spell_of(cue))
	return str(effect(cue).get("tint", Spells.NEUTRAL))

static func colour_of(cue: String, spell: String = "") -> Color:
	return Color.html(str(schools().get(school_of(cue, spell), NEUTRAL_COLOUR)))

static func scale_of(level: float) -> float:
	return clampf(SCALE_AT_ZERO + SCALE_PER_LEVEL * level, 0.6, 1.4)

static func spell_cue(spell: String) -> String:
	var named: String = Spells.named(spell)
	return "spell/" + named if not named.is_empty() else ""

static func affect_cue(word: String) -> String:
	return "affect/" + word if not word.is_empty() else ""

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

func land(record: FxCue, now: float) -> void:
	if record == null or not record.live or record.landed or record.opening != &"carrier":
		return
	record.landed = true
	record.lands_at = now
	record.ends_at = now + record.window
	_sound(record, &"impact")
	var show: FxShow = record.drawn()
	if show != null:
		show.land(now)

func slain(view: EntityView, now: float) -> void:
	if view == null:
		return
	for record: FxCue in _cues.duplicate():
		if record.live and record.opening == &"carrier" and not record.killed and record.target_here() == view \
				and now - record.lands_at < record.window:
			land(record, now)
			record.killed = true
			record.ends_at += float(FxShow.KILL_AFTER.get(look_of(record.cue), 0.0))
			_sound(record, &"kill")
			var show: FxShow = record.drawn()
			if show != null:
				show.slay()

func set_mode(chosen: String) -> void:
	if not chosen in MODES or chosen == mode:
		return
	mode = chosen
	if mode == "off":
		_stop_shows()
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

func is_player(view: EntityView, who: String) -> bool:
	return (view != null and view == player) or CombatFeed.is_you(who)

func play(cue: String, facts: Dictionary = {}) -> FxCue:
	var now: float = clock.call()
	played[cue] = int(played.get(cue, 0)) + 1
	var record := FxCue.new()
	record.cue = cue
	record.opening = opening_of(cue)
	record.caster = _figure(facts.get("caster", null))
	record.target = _figure(facts.get("target", null))
	record.seen_caster = record.caster != null
	record.point = facts.get("point", null)
	var who: String = TypedRead.text(facts, "who")
	var target_name: String = TypedRead.text(facts, "target_name")
	record.holder = _holder(record.caster, who)
	record.lands_at = float(facts.get("lands_at", now))
	record.window = float(FxShow.AFTER.get(look_of(cue), PLAIN_AFTER))
	var spell: String = Spells.named(str(facts.get("spell", "")))
	if spell.is_empty():
		spell = spell_of(cue)
	_serial += 1
	record.serial = _serial
	record.facts = Spells.identity(spell)
	if record.caster != null or not who.is_empty():
		record.facts["caster_is_player"] = is_player(record.caster, who)
	if record.target != null or not target_name.is_empty():
		record.facts["target_is_player"] = is_player(record.target, target_name)
	record.facts.merge({"lands_at": record.lands_at, "serial": record.serial, "carried": record.opening == &"carrier",
		"voice": TypedRead.text(facts, "voice", CasterVoice.PLAIN),
		"strained": bool(facts.get("strained", false))})
	if record.opening in CAST_PHASES:
		_release_held(record.holder, record.opening != &"release")
	if not record.opening.is_empty():
		_open(record, now)
	record.show = _draw(record, now)
	record.show_serial = record.show.serial if record.show != null else -1
	return record

func _open(record: FxCue, now: float) -> void:
	record.live = true
	_sound(record, record.opening)
	match record.opening:
		&"gather":
			record.ends_at = INF if not record.holder.is_empty() else now + CastRing.CAST_TIMEOUT
			if not record.holder.is_empty():
				_held[record.holder] = record
		&"carrier":
			record.ends_at = maxf(record.lands_at, now) + record.window
		_:
			record.live = false
			return
	_cues.append(record)

func _draw(record: FxCue, now: float) -> FxShow:
	var spec: Dictionary = effect(record.cue)
	if spec.is_empty():
		if record.opening.is_empty():
			push_warning("FxPlayer: no effect for the cue '%s'" % record.cue)
		return null
	var look: String = str(spec.get("look", ""))
	var caster: EntityView = record.caster
	var target: EntityView = record.target
	if mode == "off" or not look in FxShow.LOOKS or (caster == null and target == null and not record.point is Vector3):
		return null
	var show: FxShow = _take(_priority(caster, target))
	if show == null:
		return null
	show.cue = record.cue
	show.look = look
	show.colour = colour_of(record.cue, str(record.facts["spell"]))
	var level: int = Spells.level_of(spell_of(record.cue))
	show.size = scale_of(float(level) if level >= 0 else PLAIN_LEVEL) * float(MODE_SIZE.get(mode, 1.0))
	show.share = float(MODE_DOTS.get(mode, 1.0)) * (LOW_DOTS if GraphicsSettings.live_prop_detail() == "near" else 1.0)
	show.caster = caster
	show.target = target
	show.lands_at = record.lands_at
	if record.point is Vector3:
		show.point = record.point
	elif caster != null:
		show.point = FxShow.chest_of(caster) + FxShow.forward_of(caster) * 3.0
	else:
		show.point = FxShow.chest_of(target)
	show.priority = _priority(caster, target)
	show.begin(now)
	show.advance(now)
	return show

func let_go(view: EntityView, at_once: bool = false, who: String = "") -> void:
	_release_held(_holder(_figure(view), who), at_once)

func _release_held(holder: String, at_once: bool) -> void:
	if holder.is_empty():
		return
	var record: FxCue = _held.get(holder, null)
	_held.erase(holder)
	if record == null or not record.live:
		return
	var show: FxShow = record.drawn()
	if show != null:
		if at_once:
			show.stop()
		else:
			show.let_go(clock.call())
	_end(record)

func holding(view: EntityView, who: String = "") -> bool:
	var record: FxCue = _held.get(_holder(_figure(view), who), null)
	return record != null and record.live

func _stop_shows() -> void:
	for show: FxShow in _pool:
		show.stop()

func forget() -> void:
	_stop_shows()
	_held.clear()
	for record: FxCue in _cues.duplicate():
		_end(record)

func advance(now: float) -> void:
	for show: FxShow in _pool:
		if show.live:
			show.advance(now)
	for record: FxCue in _cues.duplicate():
		if record.live and (now >= record.ends_at
				or (record.opening == &"gather" and record.seen_caster and record.caster_here() == null)):
			if _held.get(record.holder, null) == record:
				_held.erase(record.holder)
			_end(record)

func _end(record: FxCue) -> void:
	if not record.live:
		return
	record.live = false
	_cues.erase(record)
	_sound(record, &"ended")

func _sound(record: FxCue, phase: StringName) -> void:
	var near_target: bool = phase == &"impact" or phase == &"kill" or record.opening == &"impact"
	var first: EntityView = record.target_here() if near_target else record.caster_here()
	var second: EntityView = record.caster_here() if near_target else record.target_here()
	var source: EntityView = first if first != null else second
	var facts: Dictionary = record.facts.duplicate()
	facts["positioned"] = first != null or record.point is Vector3
	if phase == &"carrier" and record.target_here() != null:
		facts["to"] = FxShow.chest_of(record.target)
	sounded.emit(StringName(record.cue), phase, source, _place(record, source), facts)

func _place(record: FxCue, source: EntityView) -> Vector3:
	if source != null:
		return FxShow.chest_of(source)
	if record.point is Vector3:
		return record.point
	if FxCue.here(player):
		return FxShow.chest_of(player)
	return Vector3.ZERO

static func _holder(view: EntityView, who: String) -> String:
	if view != null:
		return "#%d" % view.get_instance_id()
	return "@" + who if not who.is_empty() else ""

func play_every(view: EntityView) -> void:
	var now: float = clock.call()
	for cue: String in cues():
		var spec: Dictionary = effect(cue)
		var facts: Dictionary = {"caster": view, "lands_at": now + 0.25}
		match str(spec.get("look", "")):
			"heal", "aura", "ward", "disc", "dust": facts = {"target": view}
			"sparks": facts = {"point": view.hand_anchor()}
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
	least.stop()
	return least
