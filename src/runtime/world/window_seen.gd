class_name WindowSeen
extends RefCounted
## What a window hook (MazeMist, Waterfalls, PlaceCover, PlaceParticles) built its pieces for: the map, the overlay, the
## layout's version, the frame, the origin and the discovery's state. Each hook asked these seven of the window in its own
## `stale()`, and kept seven fields of its own to ask them against (ARCH.14); this is that one question, asked in one
## place. A hook adds what it needs besides (its rooms, its detail, how many rooms stood built).

var catalogue: MapCatalogue
var overlay: MapOverlay
var version: int = -1
var frame: StringName = &""
var origin := Vector3i.ZERO
var discovered: int = -1
var discovery_on: bool = false

## Whether the window is other than the one last taken: another map or overlay, another layout, frame or origin, or what
## was discovered, or the discovery turned on or off. The window must have a catalogue.
func differs(window: MapWindow) -> bool:
	if not is_same(window.catalogue, catalogue) or not is_same(window.overlay, overlay):
		return true
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	return window.catalogue.layout.version != version or window.active_frame != frame or window.origin != origin \
		or policy.map_revision != discovered or policy.enabled != discovery_on

## Takes the window as it stands now.
func take(window: MapWindow) -> void:
	catalogue = window.catalogue
	overlay = window.overlay
	version = window.catalogue.layout.version
	frame = window.active_frame
	origin = window.origin
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	discovered = policy.map_revision
	discovery_on = policy.enabled
