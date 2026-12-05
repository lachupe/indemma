class_name RoomEventFeed
extends Node

signal travel(phase: String, actor: String, target: String, detail: String, event: Dictionary)
signal created(phase: String, actor: String, detail: String, event: Dictionary)
signal stealth(phase: String, actor: String, detail: String, event: Dictionary)
signal ward(phase: String, actor: String, detail: String, event: Dictionary)

const PACKAGE: String = Protocol.MMAPPER_ROOM_EVENT
const STUB_UNTIL: Dictionary[String, String] = {
	Protocol.ROOM_EVENT_TRAVEL: "FEAT.523",
	Protocol.ROOM_EVENT_CREATE: "FEAT.523",
	Protocol.ROOM_EVENT_STEALTH: "FEAT.524",
	Protocol.ROOM_EVENT_WARD: "FEAT.523",
}
const PHASES: Dictionary[String, PackedStringArray] = {
	Protocol.ROOM_EVENT_TRAVEL: ["portal-open", "portal", "portal-sense", "depart", "arrive", "summoned", "transferred",
		"recalled"],
	Protocol.ROOM_EVENT_CREATE: ["mushroom"],
	Protocol.ROOM_EVENT_STEALTH: ["sneak-move", "sneak-arrive", "hide-leave"],
	Protocol.ROOM_EVENT_WARD: ["thinner", "shatter"],
}

var unrouted: int = 0
var seen: Dictionary[String, int] = {}

func listen(link: MumeLink) -> void:
	PackageRouter.of(link).on(PACKAGE, receive)

func receive(package: String, payload: Variant) -> void:
	if package != PACKAGE or not payload is Dictionary:
		return
	var event: Dictionary = payload
	var kind: String = str(event.get("kind", ""))
	var phase: String = str(event.get("phase", ""))
	if not PHASES.has(kind) or not phase in PHASES[kind]:
		unrouted += 1
		return
	seen[kind] = int(seen.get(kind, 0)) + 1
	var actor: String = str(event.get("actor", ""))
	var detail: String = str(event.get("detail", ""))
	match kind:
		Protocol.ROOM_EVENT_TRAVEL: travel.emit(phase, actor, str(event.get("target", "")), detail, event)
		Protocol.ROOM_EVENT_CREATE: created.emit(phase, actor, detail, event)
		Protocol.ROOM_EVENT_STEALTH: stealth.emit(phase, actor, detail, event)
		Protocol.ROOM_EVENT_WARD: ward.emit(phase, actor, detail, event)
