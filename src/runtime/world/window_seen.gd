class_name WindowSeen
extends RefCounted

const WAIT_MOST: int = 30

var catalogue: MapCatalogue
var overlay: MapOverlay
var version: int = -1
var frame: StringName = &""
var origin := Vector3i.ZERO
var discovered: int = -1
var discovery_on: bool = false
var revision: int = -1
var views: int = -1
var rooms_moved: bool = false
var views_moved: bool = false

var _waited: int = 0

func moved(window: MapWindow) -> bool:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	return window.revision != revision or window.views_serial != views or window.catalogue.layout.version != version \
		or policy.map_revision != discovered or policy.enabled != discovery_on

func due(window: MapWindow) -> bool:
	if not moved(window):
		return false
	if not elsewhere(window) and (window.budget.mode == FrameBudget.Mode.STEP or window.budget.yield_scenery()) \
			and _waited < WAIT_MOST:
		_waited += 1
		return false
	_waited = 0
	rooms_moved = window.revision != revision
	views_moved = window.views_serial != views
	revision = window.revision
	views = window.views_serial
	return true

func elsewhere(window: MapWindow) -> bool:
	return not is_same(window.catalogue, catalogue) or not is_same(window.overlay, overlay) or window.active_frame != frame \
		or window.origin != origin

func behind(hook: WindowHook) -> bool:
	return hook.is_inside_tree() and hook.attached != null and hook.attached.catalogue != null and moved(hook.attached)

func differs(window: MapWindow) -> bool:
	if not is_same(window.catalogue, catalogue) or not is_same(window.overlay, overlay):
		return true
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	return window.catalogue.layout.version != version or window.active_frame != frame or window.origin != origin \
		or policy.map_revision != discovered or policy.enabled != discovery_on

func take(window: MapWindow) -> void:
	catalogue = window.catalogue
	overlay = window.overlay
	version = window.catalogue.layout.version
	frame = window.active_frame
	origin = window.origin
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	discovered = policy.map_revision
	discovery_on = policy.enabled
	revision = window.revision
	views = window.views_serial
	rooms_moved = false
	views_moved = false
	_waited = 0

func forget() -> void:
	revision = -1
	version = -1
