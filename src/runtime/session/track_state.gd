class_name TrackState
extends Node

signal changed
signal room_tracks_changed(tracks: Array[Dictionary])
signal trail_changed(active: bool, info: Dictionary)

const TRAIL_TTL_SECONDS: float = 300.0
const MAX_HISTORY: int = 32
const QUALITY_STRENGTH: Dictionary = {
	"apparent": 1.0,
	"clear": 0.82,
	"plain": 0.64,
	"vague": 0.44,
	"faint": 0.28,
	"": 0.55,
}
const DIRECTIONS: PackedStringArray = ["north", "east", "south", "west", "up", "down"]
const END_REASONS: PackedStringArray = ["found", "lost", "cannot", "stopped", "no-trail"]

var _default_clock := SessionClock.new()
var clock: Callable = _default_clock.seconds
var tracking: bool = false
var received_any: bool = false
var target: String = ""
var target_enemy: bool = false
var direction: String = ""
var quality: String = ""
var bloody: bool = false
var age: String = ""
var end_reason: String = ""
var current_room: String = ""
var room_tracks: Array[Dictionary] = []
var room_tracks_room: String = ""
var followed_rooms: Array[Dictionary] = []
var _pending_follow: bool = false

func _init() -> void:
	name = "TrackState"

func listen(link: MumeLink) -> void:
	PackageRouter.of(link).on(Protocol.MMAPPER_CHAR_TRACK, _on_package)

func _on_package(_package: String, payload: Variant) -> void:
	if payload is Dictionary:
		apply_track(payload)

func apply_track(payload: Dictionary) -> void:
	var kind: String = TypedRead.text(payload, "kind").strip_edges().to_lower()
	match kind:
		"room":
			var parsed: Array[Dictionary] = []
			for raw: Variant in TypedRead.arr(payload, "tracks"):
				if not raw is Dictionary:
					continue
				var entry: Dictionary = raw
				var qual: String = TypedRead.text(entry, "quality").strip_edges().to_lower()
				parsed.append({
					"who": TypedRead.text(entry, "who"),
					"enemy": TypedRead.flag(entry, "enemy"),
					"count": maxi(0, TypedRead.int_of(entry, "count")),
					"quality": qual,
					"bloody": TypedRead.flag(entry, "bloody"),
					"dir": _norm_dir(TypedRead.text(entry, "dir")),
					"from": TypedRead.flag(entry, "from"),
					"age": TypedRead.text(entry, "age"),
					"strength": _strength_for(qual),
				})
			room_tracks = parsed
			room_tracks_room = current_room
			received_any = true
			room_tracks_changed.emit(room_tracks.duplicate(true))
			changed.emit()
		"none":
			room_tracks.clear()
			room_tracks_room = current_room
			received_any = true
			room_tracks_changed.emit([] as Array[Dictionary])
			changed.emit()
		"trail":
			tracking = true
			received_any = true
			_pending_follow = false
			var who: String = TypedRead.text(payload, "who")
			if not who.is_empty():
				target = who
			if payload.has("enemy"):
				target_enemy = TypedRead.flag(payload, "enemy")
			direction = _norm_dir(TypedRead.text(payload, "dir"))
			quality = TypedRead.text(payload, "quality").strip_edges().to_lower()
			bloody = TypedRead.flag(payload, "bloody")
			age = TypedRead.text(payload, "age")
			end_reason = ""
			if not current_room.is_empty():
				_record_room(current_room)
			trail_changed.emit(true, pill_info())
			changed.emit()
		"follow":
			tracking = true
			received_any = true
			_pending_follow = true
			end_reason = ""
			var dir: String = _norm_dir(TypedRead.text(payload, "dir"))
			if not dir.is_empty():
				direction = dir
			if not current_room.is_empty():
				_record_room(current_room)
			trail_changed.emit(true, pill_info())
			changed.emit()
		"end":
			tracking = false
			received_any = true
			_pending_follow = false
			direction = ""
			followed_rooms.clear()
			var why: String = TypedRead.text(payload, "why").strip_edges().to_lower()
			end_reason = why if why in END_REASONS else "stopped"
			var who: String = TypedRead.text(payload, "who")
			if not who.is_empty():
				target = who
				target_enemy = TypedRead.flag(payload, "enemy")
			trail_changed.emit(false, pill_info())
			changed.emit()

func note_room(room_id: String) -> void:
	if room_id == current_room:
		return
	current_room = room_id
	var cleared_tracks: bool = false
	if room_tracks_room != room_id:
		cleared_tracks = not room_tracks.is_empty()
		room_tracks.clear()
		room_tracks_room = ""
	if cleared_tracks:
		room_tracks_changed.emit([] as Array[Dictionary])
	if tracking:
		if not room_id.is_empty():
			_record_room(room_id)
		if _pending_follow:
			_pending_follow = false
		else:
			direction = ""
	elif not end_reason.is_empty():
		end_reason = ""
		trail_changed.emit(false, pill_info())
	changed.emit()

func forget(reason: String = "") -> void:
	if reason == SessionReaders.IN_VOID:
		var had_tracks: bool = not room_tracks.is_empty()
		room_tracks.clear()
		room_tracks_room = ""
		if had_tracks:
			room_tracks_changed.emit([] as Array[Dictionary])
			changed.emit()
		return
	tracking = false
	received_any = false
	target = ""
	target_enemy = false
	direction = ""
	quality = ""
	bloody = false
	age = ""
	end_reason = ""
	current_room = ""
	room_tracks.clear()
	room_tracks_room = ""
	followed_rooms.clear()
	_pending_follow = false
	room_tracks_changed.emit([] as Array[Dictionary])
	trail_changed.emit(false, pill_info())
	changed.emit()

func dismiss_notice() -> void:
	end_reason = ""
	trail_changed.emit(tracking, pill_info())
	changed.emit()

func active_followed(now: float = -1.0) -> Array[Dictionary]:
	var t: float = _now() if now < 0.0 else now
	_prune_history(t)
	var out: Array[Dictionary] = []
	for entry: Dictionary in followed_rooms:
		var elapsed: float = maxf(0.0, t - TypedRead.num(entry, "at"))
		var copy: Dictionary = entry.duplicate()
		copy["fade"] = clampf(1.0 - elapsed / TRAIL_TTL_SECONDS, 0.0, 1.0)
		out.append(copy)
	return out

func quality_strength(q: String = "") -> float:
	return _strength_for((quality if q.is_empty() else q).strip_edges().to_lower())

func pill_visible() -> bool:
	return tracking or not end_reason.is_empty()

func pill_info() -> Dictionary:
	return {
		"active": tracking,
		"target": target if not target.is_empty() else "quarry",
		"enemy": target_enemy,
		"direction": direction,
		"quality": quality,
		"strength": _strength_for(quality),
		"bloody": bloody,
		"age": age,
		"end_reason": end_reason,
		"lost": end_reason == "lost",
		"arrived": end_reason == "found",
		"note": age,
	}

func map_snapshot() -> Dictionary:
	var tracks_here: Array[Dictionary] = []
	if room_tracks_room == current_room:
		tracks_here = room_tracks.duplicate(true)
	return {
		"tracking": tracking,
		"current_room": current_room,
		"direction": direction,
		"quality": quality,
		"strength": _strength_for(quality),
		"bloody": bloody,
		"target": target,
		"enemy": target_enemy,
		"room_tracks": tracks_here,
		"followed": active_followed(),
	}

func ground_snapshot() -> Dictionary:
	var tracks_here: Array[Dictionary] = []
	if room_tracks_room == current_room:
		tracks_here = room_tracks.duplicate(true)
	return {
		"tracking": tracking,
		"current_room": current_room,
		"direction": direction,
		"quality": quality,
		"strength": _strength_for(quality),
		"bloody": bloody,
		"target": target,
		"room_tracks": tracks_here,
	}

func _record_room(room_id: String) -> void:
	var now: float = _now()
	_prune_history(now)
	if not followed_rooms.is_empty() and str(followed_rooms[-1].get("room", "")) == room_id:
		followed_rooms[-1]["at"] = now
		followed_rooms[-1]["bloody"] = bloody
		followed_rooms[-1]["dir"] = direction
		return
	followed_rooms.append({
		"room": room_id,
		"at": now,
		"bloody": bloody,
		"dir": direction,
	})
	while followed_rooms.size() > MAX_HISTORY:
		followed_rooms.remove_at(0)

func _prune_history(now: float) -> void:
	var keep: Array[Dictionary] = []
	for entry: Dictionary in followed_rooms:
		if now - TypedRead.num(entry, "at") < TRAIL_TTL_SECONDS:
			keep.append(entry)
	followed_rooms = keep

func _now() -> float:
	if clock.is_valid():
		return float(clock.call())
	return _default_clock.seconds()

static func _strength_for(qual: String) -> float:
	if QUALITY_STRENGTH.has(qual):
		return float(QUALITY_STRENGTH[qual])
	return 0.55

static func _norm_dir(raw: String) -> String:
	var word: String = raw.strip_edges().to_lower()
	return word if word in DIRECTIONS else ""
