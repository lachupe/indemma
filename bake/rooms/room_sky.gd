class_name RoomSky
extends RefCounted


const OPEN: String = SkyRule.OPEN
const ROOFED: String = SkyRule.ROOFED
const UNDERGROUND: String = SkyRule.UNDERGROUND

static func sky_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> String:
	var found: String = _asking(catalogue, overlay, layout).sky(id)
	_asked(catalogue, layout)
	return found

static func look_sky_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> String:
	var found: String = _asking(catalogue, overlay, layout).look_sky(id)
	_asked(catalogue, layout)
	return found

class Slot:
	extends RefCounted
	var rule := SkyRule.OnLayout.new(null, null, null, true)
	var overlay: int = 0
	var asking: int = 0
	var forgot: int = 0

const SLOTS_KEPT: int = 2
const SKY: StringName = &"sky"
static var _forgets: int = 0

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
		for kept: int in slots.keys():
			if kept != catalogue.get_instance_id() and not is_instance_id_valid(kept):
				slots.erase(kept)
		slot = Slot.new()
		slots[map] = slot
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

static func _slot_key(catalogue: MapCatalogue, on: MapLayout) -> int:
	return on.get_instance_id() if on != null else catalogue.get_instance_id()

static func deathtrap_sky(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var found: String = _asking(catalogue, overlay).deathtrap_sky(id)
	_asked(catalogue)
	return found

static func indoor(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	var found: bool = _asking(catalogue, overlay, layout).indoor(id)
	_asked(catalogue, layout)
	return found

static func under_rock(catalogue: MapCatalogue, id: String) -> bool:
	var found: bool = _asking(catalogue, null).under_rock(id)
	_asked(catalogue)
	return found

static func roofed_words(catalogue: MapCatalogue, id: String) -> bool:
	var found: bool = _asking(catalogue, null).roofed_words(id)
	_asked(catalogue)
	return found

static func flanked_by_rock(catalogue: MapCatalogue, id: String) -> bool:
	var found: bool = _asking(catalogue, null).flanked_by_rock(id)
	_asked(catalogue)
	return found

const WATER_ROOMS: int = SkyRule.WATER_ROOMS

static func sunless_water(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var found: bool = _asking(catalogue, overlay).sunless_water(id)
	_asked(catalogue)
	return found

static func enclosed_by_rock(catalogue: MapCatalogue, id: String, depth: int = 2) -> bool:
	var found: bool = _asking(catalogue, null).enclosed_by_rock(id, depth)
	_asked(catalogue)
	return found

static func rock_of(catalogue: MapCatalogue, id: String) -> bool:
	var found: bool = _asking(catalogue, null).rock_of(id)
	_asked(catalogue)
	return found

const POCKET_ROOMS: int = SkyRule.POCKET_ROOMS

static func sealed_by_rock(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var found: bool = _asking(catalogue, overlay).sealed_by_rock(id)
	_asked(catalogue)
	return found

static func forget_pockets() -> void:
	_forgets += 1
