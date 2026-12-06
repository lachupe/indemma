class_name FxCue
extends RefCounted

var cue: String = ""
var opening: StringName = &""
var serial: int = 0
var holder: String = ""
var caster: EntityView = null
var target: EntityView = null
var point: Variant = null
var seen_caster: bool = false
var facts: Dictionary = {}
var show: FxShow = null
var show_serial: int = -1
var lands_at: float = 0.0
var window: float = 0.0
var ends_at: float = INF
var live: bool = false
var landed: bool = false
var killed: bool = false

func drawn() -> FxShow:
	return show if show != null and show.live and show.serial == show_serial else null

func caster_here() -> EntityView:
	return caster if FxCue.here(caster) else null

func target_here() -> EntityView:
	return target if FxCue.here(target) else null

static func here(view: EntityView) -> bool:
	return view != null and is_instance_valid(view) and view.is_inside_tree()
