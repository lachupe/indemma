class_name RoomSky
extends RefCounted

# Which sky a room stands under -- the open sky, a roof, or rock -- as the window reads the map on the main
# thread. The rule itself is SkyRule's; this is its main-thread reader, with the cache it keeps for one map
# and one overlay. It lived in MapLighting, the render class, and moved here (docs/current/architecture.md,
# "Layers") so that the layout, the elevation, the presentation and the surround can ask for a room's sky
# without reaching the light. It reads no scene and no Node. Any thread since package 1.12b: the loader's thread asks
# it of the map it lays out (MapLayout.prepare_vertical()) while the main thread may ask it of the map it draws; its
# caches are kept by layout with the map (package 1.12c: a relayout's thread asks of a new layout of the map the
# window draws; ARCH.27 part 2), behind the map's sky lock.

const OPEN: String = SkyRule.OPEN
const ROOFED: String = SkyRule.ROOFED
const UNDERGROUND: String = SkyRule.UNDERGROUND

## Which sky a room stands under: the one sky rule (SkyRule), as the window reads the map -- over the
## catalogue's layout, the overlay's stated skies, and a deathtrap's ways as the character knows them.
##
## Rock first, because a cave is indoors too and would otherwise answer as a shop. A room's own `sky`
## in the overlay has the last word: the map says CITY and NO_SUNDEATH for both a dwarven delving and a
## Bree cellar, and only a reader can tell one from the other where the prose does not. Only words for
## rock put a city or indoor room under rock. A ceiling or a vault is a roof: a third of the map's indoor
## rooms mention one, a barn and a guild kitchen among them, and lighting all of those as caves made
## ordinary houses darker than the street.
##
## `layout` is the layout the rooms beside it are read on, the catalogue's where null: a layout laid out again on a
## worker is not the catalogue's until LayoutPipeline.commit() (MapLayout.prepare_vertical(), package 1.12c).
static func sky_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> String:
	var found: String = _asking(catalogue, overlay, layout).sky(id)
	_asked(catalogue, layout)
	return found

## The sky a room is DRAWN under (SkyRule.look_sky()): its own `look_sky` where the overlay states one, else sky_of().
## The look's readers ask this -- the light, roofs and ceilings, the dark of rock, the room's parts (MapRoomView.sky)
## -- while every reader that decides spaces, frames, storeys or the layout asks sky_of() (the user, 2026-10-10, TODO
## B.6 P3b: "Look-only sky").
static func look_sky_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> String:
	var found: String = _asking(catalogue, overlay, layout).look_sky(id)
	_asked(catalogue, layout)
	return found

## The sky rule the window reads for one map (SkyRule.OnLayout, over the catalogue's layout as it is when asked).
## What it works out of rock and of rooms walled in by rock is kept for its map; what it works out of pockets sealed
## by rock and of water under it, which read the skies the overlay states round them, for one overlay, and until
## forget_pockets(). It holds the map and the overlay only while a question is asked (_asking() to _asked()), so that
## a map or an overlay left behind is freed and nothing is held at exit.
class Slot:
	extends RefCounted
	var rule := SkyRule.OnLayout.new(null, null, null, true)
	## The overlay the pockets were worked out for (its instance id).
	var overlay: int = 0
	## How many questions are being asked of it, one inside another.
	var asking: int = 0
	## The forget_pockets() count the pockets were worked out under.
	var forgot: int = 0

## A slot by layout (_slot_key(): the layout's instance id, the catalogue's for a map with none yet), kept with its map
## (MapCatalogue.derived_get(), the table SKY; ARCH.27 part 2): the two layouts asked last of it, the one the window
## draws and the one the loader's or the relayout's thread lays out and hands the window next (MapLayout.prepare_vertical(),
## packages 1.12b and 1.12c), which so inherits what was worked out for it. The slots die with their map, so none holds a
## freed map's id. A rule's caches change as it is asked, so a question holds its map's sky lock (also kept in the table)
## from _asking() to _asked(): the main thread and the loader's take turns, and no slot is dropped while asked. Godot's Mutex
## is recursive, so a question asked inside another is fine. Nothing else is locked while it is held but RoomWays' and
## RoomFacts' memos and the catalogue's fingerprints, whose locks are held a moment and call nothing.
##
## Discovery mode: the rule is made with `known_exits`, which reads MapCatalogue.exits_of(), as the character knows
## them. The loader's catalogue has Discovery mode off until MapExplorer.finish_load() configures it, so that
## exits_of() is the map's own and writes nothing there; prepare_vertical() asks nothing with it on.
const SLOTS_KEPT: int = 2
const SKY: StringName = &"sky"
## How many times forget_pockets() was called, by the main thread alone; a slot forgets its pockets when asked under another
## count. (MapBuildings.configure() calls it without naming a map.)
static var _forgets: int = 0

## The map's sky lock and its slots, made once (the first to keep one wins).
static func _lock_of(catalogue: MapCatalogue) -> Mutex:
	var kept: Variant = catalogue.derived_get(SKY, "lock")
	if kept == null:
		kept = catalogue.derived_keep(SKY, "lock", Mutex.new())
	return kept

static func _slots_of(catalogue: MapCatalogue) -> Dictionary:
	var kept: Variant = catalogue.derived_get(SKY, "slots")
	if kept == null:
		kept = catalogue.derived_keep(SKY, "slots", {})
	return kept

static func _asking(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout = null) -> SkyRule.OnLayout:
	_lock_of(catalogue).lock()
	var slots: Dictionary = _slots_of(catalogue)
	var on: MapLayout = layout if layout != null else catalogue.layout
	var map: int = _slot_key(catalogue, on)
	var slot: Slot = slots.get(map)
	if slot == null:
		# A layout freed already is dropped first, so that the layout before is let go once the window has the next one.
		for kept: int in slots.keys():
			if kept != catalogue.get_instance_id() and not is_instance_id_valid(kept):
				slots.erase(kept)
		slot = Slot.new()
		slots[map] = slot
		# The oldest first, but never one being asked: a question asked inside another holds its slot.
		for kept: int in slots.keys():
			if slots.size() <= SLOTS_KEPT:
				break
			if kept != map and (slots[kept] as Slot).asking == 0:
				slots.erase(kept)
	if slot.forgot != _forgets:
		slot.rule.forget_pockets()
		slot.forgot = _forgets
	if overlay != null and slot.overlay != overlay.get_instance_id():
		slot.rule.forget_pockets()
		slot.overlay = overlay.get_instance_id()
	slot.asking += 1
	slot.rule.catalogue = catalogue
	slot.rule.settings = catalogue.rule_settings
	slot.rule.layout = on
	if overlay != null:
		slot.rule.overlay = overlay
	return slot.rule

static func _asked(catalogue: MapCatalogue, layout: MapLayout = null) -> void:
	var slot: Slot = _slots_of(catalogue).get(_slot_key(catalogue, layout if layout != null else catalogue.layout))
	if slot != null:
		slot.asking = maxi(slot.asking - 1, 0)
		if slot.asking == 0:
			slot.rule.catalogue = null
			slot.rule.overlay = null
			slot.rule.layout = null
	_lock_of(catalogue).unlock()

## Which slot a question is asked of: the layout's (its instance id), the catalogue's where it has none yet. What the
## rule keeps of rock (rock_of(), enclosed_by_rock(), and the pockets and the water through them) reads the rooms beside
## a room on the layout (flanked_by_rock()), so it holds for one layout only: kept by catalogue, it outlived a relayout
## and mixed the old layout's answers into the new one's, and while a relayout's thread asks of its new layout and the
## main thread of the old one (package 1.12c) the two would write each other's. The new layout's slot is the main
## thread's once commit() makes it the catalogue's.
static func _slot_key(catalogue: MapCatalogue, on: MapLayout) -> int:
	return on.get_instance_id() if on != null else catalogue.get_instance_id()

## The sky over a deathtrap, whose terrain says nothing (SkyRule.deathtrap_sky()).
static func deathtrap_sky(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var found: String = _asking(catalogue, overlay).deathtrap_sky(id)
	_asked(catalogue)
	return found

## Whether a room is indoors (SkyRule.indoor()): its terrain and sun flag, or the overlay's environment.
static func indoor(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	var found: bool = _asking(catalogue, overlay, layout).indoor(id)
	_asked(catalogue, layout)
	return found

## Whether a room is cut into the rock, by its words or the cave rooms beside it (SkyRule.under_rock()).
static func under_rock(catalogue: MapCatalogue, id: String) -> bool:
	var found: bool = _asking(catalogue, null).under_rock(id)
	_asked(catalogue)
	return found

## Whether a room is under a roof or the ground by its words, or the cave rooms beside it
## (SkyRule.roofed_words()).
static func roofed_words(catalogue: MapCatalogue, id: String) -> bool:
	var found: bool = _asking(catalogue, null).roofed_words(id)
	_asked(catalogue)
	return found

## Whether two sides of a room open onto cave terrain in its frame (SkyRule.flanked_by_rock()).
static func flanked_by_rock(catalogue: MapCatalogue, id: String) -> bool:
	var found: bool = _asking(catalogue, null).flanked_by_rock(id)
	_asked(catalogue)
	return found

## The most rooms of water one search follows (SkyRule.WATER_ROOMS).
const WATER_ROOMS: int = SkyRule.WATER_ROOMS

## Whether a room of water lies under the rock (SkyRule.sunless_water()): the Stagnant Underground Lake,
## the Dark Underground Lake, a Flooded Tunnel, which were lit as open sky.
static func sunless_water(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var found: bool = _asking(catalogue, overlay).sunless_water(id)
	_asked(catalogue)
	return found

## Whether a city or indoor room is walled in by rock on its ways out (SkyRule.enclosed_by_rock()).
static func enclosed_by_rock(catalogue: MapCatalogue, id: String, depth: int = 2) -> bool:
	var found: bool = _asking(catalogue, null).enclosed_by_rock(id, depth)
	_asked(catalogue)
	return found

## Rock by the map alone (SkyRule.rock_of()).
static func rock_of(catalogue: MapCatalogue, id: String) -> bool:
	var found: bool = _asking(catalogue, null).rock_of(id)
	_asked(catalogue)
	return found

## The most rooms a pocket sealed by rock may hold (SkyRule.POCKET_ROOMS).
const POCKET_ROOMS: int = SkyRule.POCKET_ROOMS

## Whether a city or indoor room lies in a small pocket sealed by rock (SkyRule.sealed_by_rock()). An
## edit that states a sky rebuilds the window, which configures MapBuildings again, and that calls
## forget_pockets().
static func sealed_by_rock(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var found: bool = _asking(catalogue, overlay).sealed_by_rock(id)
	_asked(catalogue)
	return found

## Forgets every answer of sealed_by_rock() and sunless_water(), for when the overlay's skies may have changed. Every
## map's: the caller names none, and each slot forgets its own at its next question.
static func forget_pockets() -> void:
	_forgets += 1
