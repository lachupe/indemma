class_name PlayScale
extends RefCounted
## The size figures are drawn at in a room (FEAT.268): the room's own drawn scale (MapWindow.drawn_scale(): 1, less in a miniature)
## times its play scale (PlayZone.scale_of(): 1, less in a room whose people are drawn small on a vast place). The one size every
## figure takes -- the body at the door (Walker), the crowd (RoomOccupants), theory mobs (RoomMobs), the loot (GroundItemsView) --
## and so the camera's, which follows the body's (Walker.fit_to_room()).

## How long after the followed figure left a play zone the camera still takes CHANGE_SECONDS to change (its way out eases as slowly
## as its way in).
const LEAVING_MSEC: int = 2000

## The meta of the easing's holder (the Walker) that keeps when its figure was last in a play zone.
const ZONED_AT: StringName = &"play_zoned_at"

## The size figures standing in room `id` are drawn at.
static func figure(window: MapWindow, id: String) -> float:
	return window.drawn_scale(id) * PlayZone.scale_of(window.catalogue, id)

## How long the camera takes to change to the size of a figure in room `id` (Walker.eased()): PlayZone.CHANGE_SECONDS in a play
## zone and just after leaving one (`holder`'s ZONED_AT), else `usual`.
static func ease_seconds(catalogue: MapCatalogue, holder: Object, id: String, usual: float) -> float:
	if PlayZone.has(catalogue, id):
		holder.set_meta(ZONED_AT, Time.get_ticks_msec())
		return PlayZone.CHANGE_SECONDS
	return PlayZone.CHANGE_SECONDS if Time.get_ticks_msec() - int(holder.get_meta(ZONED_AT, -LEAVING_MSEC)) < LEAVING_MSEC else usual
