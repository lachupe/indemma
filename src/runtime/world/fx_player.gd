class_name FxPlayer
extends Node3D

# What an event looks like (FEAT.520; facts row fx.event_look, ADR 0212): the one player of spell and fight effects.
#
# It listens to nothing. CombatDirector and its helpers, which have already understood the event -- resolved the two
# figures, queued the blow and worked out when it lands -- call play() with a cue and those facts at the moment they
# compute them: CombatBlows.strike() a spell's carrier (spell/<name>), CombatBlows.release() the finish burst, once
# per cast whatever order the hit line and the prompt come in (cast/release), CombatDirector.on_cast() the gather,
# fizzle and backfire, CombatStates.on_affect() a heal, CombatBlows.clang() a parry's sparks. A cue's look, colour and
# level are data/fx/effects.json's; the level alone gives the effect its scale (scale_of()). The fx layer never
# resolves names, queues blows or keeps a clock of its own for a blow.
#
# Every effect is one show of a pool (FxShow), never made per hit. At most budget() play at once, by renderer; a new
# one past it finishes the least wanted early (a bystander's before the player's own or one aimed at the player, the
# oldest first). The player's setting (Settings > Comfort > Spell effects, beside the lightning flashes): full,
# reduced (smaller, fewer dots) or off (nothing drawn). The Graphics dialog's small-prop detail "near" throws a third
# of the dots.
#
# The style is the user's (2026-12-05): "muted, serious style. No awfully flashy and long lasting effects ... higher
# level spells should have more grand effects ... But they should be noticable in a fight".

signal settings_changed

const TABLE: String = "res://data/fx/effects.json"
const MODES: PackedStringArray = ["full", "reduced", "off"]
## The setting's share of an effect's size and of its dots.
const MODE_SIZE: Dictionary[String, float] = {"full": 1.0, "reduced": 0.7, "off": 0.0}
const MODE_DOTS: Dictionary[String, float] = {"full": 1.0, "reduced": 0.5, "off": 0.0}
## The dots thrown at the Graphics dialog's lowest small-prop detail.
const LOW_DOTS: float = 0.3
## The most effects playing at once, by renderer (guesses of the design, to be measured with the perf tour on Mobile):
## an Intel adapter on Forward+ counts as Mobile's.
const BUDGET: Dictionary[String, int] = {"forward_plus": 12, "mobile": 6, "gl_compatibility": 3}
## The level -> scale line: level 1 (magic missile, cure light) at about two thirds, level 15 (fireball, harm) at
## about four thirds.
const SCALE_AT_ZERO: float = 0.62
const SCALE_PER_LEVEL: float = 0.048

static var _table: Dictionary = {}

var mode: String = "full"
## The player's own figure (CombatDirector.bind()): its effects and those aimed at it are the last cut.
var player: EntityView = null
## The time every show is moved to: the ticks clock, the one CombatDirector times blows by (a test sets its own).
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
## The most shows at once; -1: budget() for this renderer.
var most: int = -1
## How many times each cue was played (what tests and the recording tour read).
var played: Dictionary[String, int] = {}

var _pool: Array[FxShow] = []
## The held gathers, by the caster's instance id.
var _held: Dictionary[int, FxShow] = {}

func _init() -> void:
	name = "FxPlayer"

func _process(_delta: float) -> void:
	FrameBudget.begin(&"fx")
	advance(clock.call())
	FrameBudget.end()

# -- The table ------------------------------------------------------------------------------------------------------------

static func table() -> Dictionary:
	if _table.is_empty():
		var text: String = FileAccess.get_file_as_string(TABLE)
		var parsed: Variant = JSON.parse_string(text)
		_table = parsed if parsed is Dictionary else {"schools": {}, "effects": {}}
	return _table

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

## An effect's scale from its spell's level: the one parameter that makes a higher-level spell grander.
static func scale_of(level: float) -> float:
	return clampf(SCALE_AT_ZERO + SCALE_PER_LEVEL * level, 0.6, 1.4)

## The cue of an attack spell (CombatBlows.spell_of()'s name), "" for a spell the table has no look for.
static func spell_cue(spell: String) -> String:
	var cue: String = "spell/" + spell
	return cue if not effect(cue).is_empty() else ""

# -- The setting and the budget -------------------------------------------------------------------------------------------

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

func live_shows() -> Array[FxShow]:
	var found: Array[FxShow] = []
	for show: FxShow in _pool:
		if show.live:
			found.append(show)
	return found

# -- Playing ----------------------------------------------------------------------------------------------------------------

## Plays `cue` (data/fx/effects.json) with what its caller knows: `caster` and `target` (EntityView, either may be
## missing), `lands_at` (when a spell's blow lands, on the clock CombatDirector times blows by), `point` (where to play
## with no figure: a clang, or the air ahead of a caster with no target), `spell` (the spell cue whose colour a
## release takes), `level` (over the table's). Returns the show, or null where nothing is drawn.
func play(cue: String, facts: Dictionary = {}) -> FxShow:
	var spec: Dictionary = effect(cue)
	if spec.is_empty():
		push_warning("FxPlayer: no effect for the cue '%s'" % cue)
		return null
	played[cue] = int(played.get(cue, 0)) + 1
	var caster: EntityView = _figure(facts.get("caster", null))
	var target: EntityView = _figure(facts.get("target", null))
	var look: String = str(spec.get("look", ""))
	# A held gather ends whatever comes next for its caster: another gather, the release, a fizzle or a backfire.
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
	else:
		show.point = Vector3.ZERO
	show.priority = _priority(caster, target)
	show.begin(now)
	if look == "gather" and caster != null:
		_held[caster.get_instance_id()] = show
	show.advance(now)
	return show

## The gather held over `view` goes out (CombatDirector.end_ring(): whenever the ring ends, its timeout included);
## `at_once` where another effect takes its place.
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

## Whether a gather is held over `view`.
func holding(view: EntityView) -> bool:
	var show: FxShow = _held.get(view.get_instance_id(), null) if view != null else null
	return show != null and show.live and show.caster == view and show.let_go_at < 0.0

## Every show stopped (the link gone, the setting off).
func clear() -> void:
	for show: FxShow in _pool:
		show.stop()
	_held.clear()

## Moves every live show to `now`.
func advance(now: float) -> void:
	for show: FxShow in _pool:
		if show.live and not show.advance(now):
			for key: int in _held.keys():
				if _held[key] == show:
					_held.erase(key)

## Every effect of the table played once, on `view` (the recording tour of the shader warm-up: tools/long_frames_probe.gd
## `--warm-record` and `--fx`), so that each kind of surface they draw is met and recorded.
func play_every(view: EntityView) -> void:
	var now: float = clock.call()
	for cue: String in cues():
		var spec: Dictionary = effect(cue)
		var facts: Dictionary = {"caster": view, "lands_at": now + 0.25}
		match str(spec.get("look", "")):
			"heal": facts = {"target": view}
			"sparks": facts = {"point": FxShow.hands_of(view)}
		var saved: int = most
		most = maxi(most_live(), cues().size())
		play(cue, facts)
		most = saved

static func _figure(given: Variant) -> EntityView:
	return given as EntityView if is_instance_valid(given) and given is EntityView else null

func _priority(caster: EntityView, target: EntityView) -> int:
	return 2 if player != null and (caster == player or target == player) else 1

## A show from the pool: a free one, a new one while under the budget, else the least wanted live one cut short and
## taken (lower priority first, then the oldest); null where all are worth more than this one.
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
