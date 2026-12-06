class_name KitWarmer
extends RefCounted

# The kits' model files read before a room needs them, off the main thread (fill-stalls, 2026-10-11). The user: "Forest
# rendering is slow, even old one"; a long frame of 818 ms, "fill 710 ms", the main thread blocked 508 ms on
# folio_wait_bit_common (a file's page being read in). NatureKit.mesh() loaded a piece's scene with load() the first
# time a room asked for it: on the Old Forest walk 273 loads, a Meshy prop's 20-130 ms each (its textures), the Kenney
# and megakit pieces a few ms, all on the main thread inside the window's fill.
#
# Now:
#   - warm_kit(): every piece of NatureKit's own PIECES (178 files, 7 MB: the trees, undergrowth and rocks the dressing,
#     the bands and the forest band draw) is asked for in the background once a map is drawn.
#   - scan(): the rooms the window will build next (`pending`, and `ahead` past where it is) are read for the props
#     they stand (MapOverlay.room_items(), the kinds' models with every `any` of them, and the seeded accents' pieces),
#     and those files asked for too. A few rooms a frame, within SCAN_USEC. And the files such a room is likely to want
#     beside its props (likely(): the kit trees of the trees trial, the feature catalogue's pieces, the ways' models, the
#     land border's accents, its wall kit's files; P.19, 2026-10-23: none of them was asked for, and each was read on
#     the main thread the first time), asked for without the room waiting for them.
#   - ready_for(): MapWindow builds a room other than the body's only once every file it was found to need is in
#     memory (or failed on the loader's threads: its kit reads it or draws without it), and goes on to other work
#     meanwhile; the files of a room asked about go to the front of the reads. There is no time-out (PERF.3, 2026-12-04:
#     "a frame never waits for a file"): before, a room waited WAIT_MSEC (1.5 s) and was then built anyway, its kit
#     reading the file cold, or WAIT_READING_MSEC (6 s) and its kit then waited in the frame for the read under way
#     (KitLoad.scene()'s load_threaded_get(): frames of 1-5 s). A room ahead now simply appears when its files are in;
#     one held past HELD_WARN_MSEC is said once in the log (a starved read), never built on a wait.
#   - poll(): each frame, KitLoad takes the reads finished and holds them, so that the kit's KitLoad.scene() finds
#     them at once. A file is let go once its kit used it (NatureKit holds its pieces' meshes, KitLoad.used() for a
#     wall kit's or the town pack's file), or HOLD_MSEC after a room last wanted it if none took it (an `any` model
#     the hash did not pick); the kits' own pieces (warm_kit()) only once taken.
#
# KitLoad is the one reader of the files (FEAT.154, 2026-10-29): this file decides which to ask for and when, KitLoad
# reads, holds and lets go. A file let go that a room is likely to want again is asked for again (likely(): before,
# each once a map, so a wall kit's file let go after HOLD_MSEC was read whole on the main thread when a room of that
# kit was first built, the dwarven pillars at Fornost).
#
# Looks are unchanged: the kits still make every mesh as before, from the same file; only when the file is read
# changes. Main thread only (it reads the overlay and NatureKit's tables); no Nodes, no static state.

## Whether files are read ahead at all (KitLoad.threaded(), INDEMMA_KIT_WARM).
var enabled: bool = KitLoad.threaded()

## Reads under way at once at most (ResourceLoader's threads are WorkerThreadPool's: the land and the plans use them).
const IN_FLIGHT_MOST: int = 6
## Of those, at most this many of likely()'s.
const LATER_FLIGHT_MOST: int = 3
## The main thread's time a frame for scan(), in microseconds.
const SCAN_USEC: int = 1000
## A room held for its files this long is said once in the log (ready_for()): a read starved behind the pool's other
## work. A warning, not a time-out: the room still waits for its files.
const HELD_WARN_MSEC: int = 10000
## A file read and held that no room has taken is let go this long after a room last wanted it.
const HOLD_MSEC: int = 20000
## How often poll() looks over the files held for those to let go.
const SWEEP_MSEC: int = 250
## Rooms looked ahead of the window's next one (`ahead` past its pointer).
const LOOK_AHEAD: int = 32
## Rooms remembered (their files); past this the memory is cleared.
const ROOMS_MOST: int = 6000

## Files waiting to be asked for, in order.
var _queue: Array[String] = []
var _queued: Dictionary[String, bool] = {}
## The files likely() asks for, read only while nothing a room waits for is waiting, and never in all the reads at once
## (LATER_FLIGHT_MOST), so that they do not hold a room back (their room does not wait for them).
var _later: Array[String] = []
var _later_queued: Dictionary[String, bool] = {}
## The reads this warmer asked KitLoad for still under way: path -> when asked (msec).
var _flight: Dictionary[String, int] = {}
## The files those reads gave, held by KitLoad: path -> when it came (msec).
var _held: Dictionary[String, int] = {}
## Files held until their kit takes them, whatever the time (warm_kit()'s).
var _pinned: Dictionary[String, bool] = {}
## When a room last wanted each file (want()): a file held is let go HOLD_MSEC after.
var _wanted_msec: Dictionary[String, int] = {}
## The pieces of each file, so that a file is let go once NatureKit holds them.
var _pieces_of: Dictionary[String, PackedStringArray] = {}
## Each room's files (scan()), and when the window first asked whether it was ready.
var _room_paths: Dictionary[String, PackedStringArray] = {}
var _asked_msec: Dictionary[String, int] = {}
var _catalogue: MapCatalogue = null
var _overlay: MapOverlay = null
var _kit_warmed: bool = false
## Each prop kind's pieces (gather() of its spec), read once a map: the spec is the same for every room that stands it.
var _kind_pieces: Dictionary[String, Array] = {}
## The pieces likely() asks for by what a room is, gathered once a map: [trees, ways, accents, features].
var _likely_sets: Array = []
## The wall files of each kit and family (wall_files()).
var _wall_files: Dictionary[String, PackedStringArray] = {}
## The pieces likely() asked for this map: piece -> its file, "" where it needed no reading (the file is asked for
## again, later, where it was let go before its kit took it).
var _likely_seen: Dictionary[String, String] = {}
## The model files learned by area (KitMisses): what the kits read cold, asked for again ahead of a room of that area.
var misses: KitMisses = KitMisses.new()
var _misses_begun: bool = false
## The area of the room last built (note_built()), under which the cold reads poll() takes are learned.
var _built_area: String = ""
## The KitLoad.slow() reads up to this msec are learned already.
var _slow_seen_msec: int = 0

## Counters for the probes.
var requested: int = 0
var loaded: int = 0
var released: int = 0
var held_back: int = 0
## The rooms held past HELD_WARN_MSEC (said in the log), and the longest any room was held for its files (msec).
var held_long: int = 0
var held_most_msec: int = 0
var _warned: Dictionary[String, bool] = {}
var scanned: int = 0
var scan_usec: int = 0
## Files likely() asked for, and the time room_files() spent in MapOverlay.room_items() and in likely().
var likely_asked: int = 0
## The rooms the window built (note_built()), and each scanned room's scan time: what the scan spent on rooms never built.
var _built: Dictionary[String, bool] = {}
var _scan_usec_of: Dictionary[String, int] = {}
var items_usec: int = 0
## The time poll() and ready_for() took: with scan(), what the window's fill.warm is.
var poll_usec: int = 0
var _swept_msec: int = 0
var ready_usec: int = 0
var likely_usec: int = 0

## Forgets every room's files where the map or the overlay is another.
func follow(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if not enabled:
		return
	if is_same(catalogue, _catalogue) and is_same(overlay, _overlay) and _room_paths.size() < ROOMS_MOST:
		return
	_catalogue = catalogue
	_overlay = overlay
	if not _misses_begun:
		_misses_begun = true
		misses.begin()
	_room_paths.clear()
	_asked_msec.clear()
	_kind_pieces.clear()
	_likely_sets.clear()
	_wall_files.clear()
	_likely_seen.clear()
	_scan_usec_of.clear()
	_built.clear()

## Asks once for every piece of NatureKit's own PIECES, and, behind every other read, the town pack's pieces (TownKit:
## a street's frontage and the kinds' `town` pieces, which no scan names), each held until its kit takes it.
func warm_kit() -> void:
	if not enabled or _kit_warmed:
		return
	_kit_warmed = true
	for piece: String in NatureKit.PIECES:
		var path: String = want_piece(piece)
		if not path.is_empty():
			_pinned[path] = true
	if TownKit.available():
		for piece: String in TownKit.PIECES:
			var path: String = TownKit.path_of(piece)
			want(path, true)
			_pinned[path] = true

## Asks for the file of `piece`, where NatureKit does not hold its mesh already; `later` as likely() does (want()).
func want_piece(piece: String, later: bool = false) -> String:
	if piece.is_empty() or NatureKit.cached(piece):
		return ""
	var path: String = NatureKit.path_of(piece)
	if path.is_empty():
		return ""
	if not _pieces_of.has(path):
		_pieces_of[path] = PackedStringArray()
	if not piece in _pieces_of[path]:
		_pieces_of[path].append(piece)
	want(path, later)
	return path

## Asks for the file at `path` in the background, where it is not read, held or asked for already, and NatureKit
## does not hold its pieces' meshes. `later`: one a room is only likely to want (likely()), behind every other.
func want(path: String, later: bool = false) -> void:
	_wanted_msec[path] = Time.get_ticks_msec()
	if _held.has(path) or _flight.has(path) or _queued.has(path) or KitLoad.failed(path) or taken(path):
		return
	queue(path, later, false)

## Asks for the file at `path` ahead of every other read waiting (want()): a room is held for it now (ready_for()).
func hurry(path: String) -> void:
	_wanted_msec[path] = Time.get_ticks_msec()
	if _held.has(path) or _flight.has(path) or KitLoad.failed(path) or taken(path):
		return
	if _queued.has(path):
		if not _queue.is_empty() and _queue[0] == path:
			return
		_queue.erase(path)
		_queued.erase(path)
	queue(path, false, true)

## Puts the file at `path` in the reads waiting: `later` behind every other (likely()), `first` ahead of them.
func queue(path: String, later: bool, first: bool) -> void:
	if later:
		if not _later_queued.has(path):
			_later.append(path)
			_later_queued[path] = true
			likely_asked += 1
		return
	# A room waits for it now: ahead of the likely ones.
	if _later_queued.has(path):
		_later_queued.erase(path)
		_later.erase(path)
	if first:
		_queue.push_front(path)
	else:
		_queue.append(path)
	_queued[path] = true

## Whether the file at `path` need not be read on the main thread: KitLoad.ready() (held, cached, used, or not to be
## read on its threads), or its pieces' meshes made already (NatureKit.cached()).
func in_memory(path: String) -> bool:
	return KitLoad.ready(path) or taken(path)

## The frame's work: the reads finished taken, the files held long enough let go, more reads started.
func poll() -> void:
	if not enabled:
		return
	var poll_at: int = Time.get_ticks_usec()
	var now: int = Time.get_ticks_msec()
	KitLoad.poll()
	# The slow reads KitLoad.scene() made on the main thread of a file nobody asked for (KitLoad.slow(), "cold": 10 ms or
	# more), learned under the area of the room being built.
	for read: Array in KitLoad.slow(_slow_seen_msec + 1):
		_slow_seen_msec = maxi(_slow_seen_msec, int(read[3]))
		if str(read[2]) == "cold":
			misses.note(_built_area, str(read[0]))
	misses.save(now)
	for path: String in _flight.keys():
		if KitLoad.reading(path):
			continue
		_flight.erase(path)
		if KitLoad.held(path):
			_held[path] = now
			loaded += 1
	# The files held let go a few times a second, not every frame: the sweep asks each of some hundreds whether NatureKit
	# took its pieces (P.19, 2026-10-23: 0.25 ms a frame, most of the warmer's main-thread time once the scan was cheap).
	if now - _swept_msec >= SWEEP_MSEC:
		_swept_msec = now
		for path: String in _held.keys():
			var stale: bool = not _pinned.has(path) and now - int(_wanted_msec.get(path, _held[path])) > HOLD_MSEC
			if stale or taken(path) or not KitLoad.held(path):
				_held.erase(path)
				KitLoad.release(path)
				released += 1
	while _flight.size() < IN_FLIGHT_MOST and not _queue.is_empty():
		var path: String = _queue.pop_front()
		_queued.erase(path)
		start_read(path, now)
	while _queue.is_empty() and not _later.is_empty() and _flight.size() < LATER_FLIGHT_MOST:
		var path: String = _later.pop_front()
		_later_queued.erase(path)
		if not _held.has(path) and not taken(path):
			start_read(path, now)
	poll_usec += Time.get_ticks_usec() - poll_at

## Asks KitLoad to read the file at `path` (it asks nothing where the file is in memory already).
func start_read(path: String, now: int) -> void:
	if KitLoad.request(path):
		_flight[path] = now
		requested += 1

## Whether the kit took the file at `path`: NatureKit holds the mesh of every piece it was asked for, or, for a file
## of no NatureKit piece (a wall kit's, the town pack's), a kit read it (KitLoad.used()).
func taken(path: String) -> bool:
	var pieces: PackedStringArray = _pieces_of.get(path, PackedStringArray())
	if pieces.is_empty():
		return KitLoad.used(path)
	for piece: String in pieces:
		if not NatureKit.cached(piece):
			return false
	return true

## Reads the files of the rooms in `ids` not read yet, within SCAN_USEC, and asks for them.
func scan(ids: Array[String]) -> void:
	if not enabled or _catalogue == null or _overlay == null:
		return
	var until: int = Time.get_ticks_usec() + SCAN_USEC
	for id: String in ids:
		if _room_paths.has(id):
			continue
		if Time.get_ticks_usec() >= until:
			return
		_room_paths[id] = room_files(id)

## The files of the props room `id` stands (MapProps.build()'s items, before a hand took any out): their kinds' models,
## every appearance's and every `any` of them (a superset: which one stands is a hash of the slot), and the pieces its
## seeded accents are drawn from. Asked for; and what the room is likely to want besides (likely()), asked for later.
func room_files(id: String) -> PackedStringArray:
	scanned += 1
	var started: int = Time.get_ticks_usec()
	var paths := PackedStringArray()
	if not _catalogue.rooms.has(id):
		return paths
	var pieces: Dictionary[String, bool] = {}
	# The room's props before a hand took any out (a superset), and its seeded accents as the pieces its `accents` name,
	# without their draws: MapOverlay.room_items() scattered them for each room scanned (P.19, 2026-10-23: most of the
	# scan's time).
	var patch: Dictionary = _overlay.resolve(_catalogue, id)
	var items: Array[Dictionary] = _overlay.collect_items(_catalogue, id, patch, false)
	gather(patch.get("accents", []), pieces, 0)
	items_usec += Time.get_ticks_usec() - started
	for item: Dictionary in items:
		var name: String = str(item.get("prop", ""))
		var kind: String = RoomProps.kind_of(name)
		if not _kind_pieces.has(kind):
			var of_kind: Dictionary[String, bool] = {}
			var spec: Variant = RoomProps.kinds().get(kind, {})
			if spec is Dictionary:
				gather(spec, of_kind, 0)
			_kind_pieces[kind] = of_kind.keys()
		for piece: String in _kind_pieces[kind]:
			pieces[piece] = true
	for piece: String in pieces:
		if not NatureKit.has(piece):
			continue
		var path: String = want_piece(piece)
		if not path.is_empty():
			paths.append(path)
	var likely_at: int = Time.get_ticks_usec()
	likely(id, patch)
	likely_usec += Time.get_ticks_usec() - likely_at
	scan_usec += Time.get_ticks_usec() - started
	_scan_usec_of[id] = Time.get_ticks_usec() - started
	return paths

## Asks for the files room `id` is likely to want beside its props, which the room does not wait for (ready_for() waits
## for its props' alone): a superset, by what the room is. Out of doors, the trees trial's kit trees (the woods, the
## bands, the borders all swap to them) and the land border's accents; with a way up or down, the ways' models and a
## hand's `way_models`; where the feature catalogue dresses it, its pieces (FeatureDressing.warm_pieces()); and its
## wall kit's files and its masonry's family (CaveKit), where it is walled in a kit or a cave's rock.
func likely(id: String, patch: Dictionary) -> void:
	if _likely_sets.is_empty():
		_likely_sets = likely_sets()
	var terrain: String = _catalogue.field(id, "terrain", "FIELD")
	var wanted: Array[String] = []
	if not WallKitRule.roofed(terrain, patch):
		wanted.append_array(_likely_sets[0])
		wanted.append_array(_likely_sets[2])
	var exits: Dictionary = _catalogue.exits_of(id)
	if exits.has("up") or exits.has("down"):
		wanted.append_array(_likely_sets[1])
		var hand: Variant = patch.get("way_models")
		if hand is Dictionary:
			for model: Variant in (hand as Dictionary).values():
				wanted.append(str(model))
	if FeatureDressing.dresses(_catalogue, _overlay, id):
		wanted.append_array(_likely_sets[3])
	# Each piece's file found once a map; afterwards a room that is likely to want it keeps it held (HOLD_MSEC from
	# now), or asks for it again where it was let go before its kit took it (want(): nothing where it is held, read or
	# waiting already).
	for piece: String in wanted:
		if not _likely_seen.has(piece):
			_likely_seen[piece] = want_piece(piece, true) if NatureKit.has(piece) else ""
		elif not _likely_seen[piece].is_empty():
			want(_likely_seen[piece], true)
	# What the kits read cold before for a room of this area (KitMisses), behind the rest, never pinned.
	for file: String in misses.files_of(_catalogue.field(id, "area", "")):
		want(file, true)
	var family: String = str(patch.get("masonry", CaveRule.default_family(terrain)))
	# The kit its walls wear (KitFace.room_kit(), the one owner): its builders' indoor kit too, where it says none.
	var kit: String = str(KitFace.room_kit(_catalogue, _overlay, id, patch, family)["kit"])
	if not kit.is_empty() or CaveRule.applies_to(terrain):
		var key: String = kit + "|" + family
		if not _wall_files.has(key):
			_wall_files[key] = wall_files(kit, family)
		# Asked for again where it was let go before CaveKit took it (KitLoad.used(): CaveKit keeps the mesh it makes).
		for path: String in _wall_files[key]:
			want(path, true)

## The rooms out of doors likely() leaves the trees and accents to: under a roof or rock they stand none.

## likely()'s pieces by what a room is, gathered once a map: [every kit tree the trees trial can draw (none while it is
## off): its looks, and every species, region, wood, mood and deep list of data/props/tree_trial.json, as the pieces of
## the level's models under their names (ModelSet.entry()), so a tree picked from a room's words is read ahead too (FIX.578); every
## imported way model, the land border's accents (RoomBorders.ACCENTS), the feature catalogue's pieces].
static func likely_sets() -> Array:
	var trees: Dictionary[String, bool] = {}
	gather(NatureKit.trial_looks(), trees, 0)
	var named: Dictionary[String, bool] = {}
	gather(NatureKit.tree_trial(), named, 0)
	for model: String in named:
		trees[model] = true
	var ways: Array[String] = []
	var imported: Dictionary = NatureKit.imported_pieces()
	for piece: String in imported:
		if imported[piece] is Dictionary and (imported[piece] as Dictionary).has("way"):
			ways.append(piece)
	var accents: Dictionary[String, bool] = {}
	gather(RoomBorders.ACCENTS, accents, 0)
	return [trees.keys(), ways, accents.keys(), FeatureDressing.warm_pieces()]

## The files of wall kit `kit` (every file WallKitRule.KITS names for it: its pieces, their variants, a pillar's parts,
## its courses and leaves) and of its roofed kit, and the pieces of the masonry `family` (CaveKit.PIECES).
static func wall_files(kit: String, family: String) -> PackedStringArray:
	var found := PackedStringArray()
	for each: String in [kit, WallKitRule.under_roof(kit)] if not kit.is_empty() else []:
		var files: Dictionary[String, bool] = {}
		gather_files(WallKitRule.KITS.get(each, {}), files, 0)
		for file: String in files:
			var path: String = WallKitRule.ROOT % file
			if not path in found:
				found.append(path)
	for piece: String in CaveKit.PIECES:
		var path: String = CaveKit.path_of(piece, family)
		if not path.is_empty() and not path in found:
			found.append(path)
	return found

## Every string under `value` that names a wall kit's file ("<dir>/<file>"), into `into`.
static func gather_files(value: Variant, into: Dictionary[String, bool], depth: int) -> void:
	if depth > 6:
		return
	if value is String or value is StringName:
		if "/" in str(value) and not str(value).begins_with("res://"):
			into[str(value)] = true
	elif value is Dictionary:
		for each: Variant in (value as Dictionary).values():
			gather_files(each, into, depth + 1)
	elif value is Array:
		for each: Variant in value as Array:
			gather_files(each, into, depth + 1)

## Every string under `value` that names one of NatureKit's pieces, into `into`.
static func gather(value: Variant, into: Dictionary[String, bool], depth: int) -> void:
	if depth > 6:
		return
	if value is String or value is StringName:
		if NatureKit.has(str(value)):
			into[str(value)] = true
	elif value is Dictionary:
		for each: Variant in (value as Dictionary).values():
			gather(each, into, depth + 1)
	elif value is Array:
		for each: Variant in value as Array:
			gather(each, into, depth + 1)

## Whether room `id` may be built now without the main thread reading a file: every file scan() found it to need is in
## memory (KitLoad.ready(): held, cached, used, failed on the threads or missing). Its files not in are asked for ahead
## of the other reads (hurry()); the room waits for them however long that takes (no time-out: the header). A room never
## scanned is read now.
## `now_msec`: the clock (Time.get_ticks_msec() where -1; a test's own).
func ready_for(id: String, now_msec: int = -1) -> bool:
	if not enabled or (_catalogue == null and not _room_paths.has(id)):
		return true
	var ready_at: int = Time.get_ticks_usec()
	var found: bool = _ready_for(id, Time.get_ticks_msec() if now_msec < 0 else now_msec)
	ready_usec += Time.get_ticks_usec() - ready_at
	return found

## Says which files room `id` needs, in place of scan()'s finding them (a test's room).
func expect(id: String, paths: PackedStringArray) -> void:
	_room_paths[id] = paths

## The read asked for next (the front of the reads waiting), "" where none waits.
func next_read() -> String:
	return "" if _queue.is_empty() else _queue[0]

func _ready_for(id: String, now: int) -> bool:
	if not _room_paths.has(id):
		_room_paths[id] = room_files(id)
	var paths: PackedStringArray = _room_paths[id]
	var missing := PackedStringArray()
	for path: String in paths:
		if not in_memory(path):
			missing.append(path)
			hurry(path)
	if missing.is_empty():
		if _asked_msec.has(id):
			held_most_msec = maxi(held_most_msec, now - _asked_msec[id])
			_asked_msec.erase(id)
		return true
	if not _asked_msec.has(id):
		_asked_msec[id] = now
	var held: int = now - _asked_msec[id]
	held_most_msec = maxi(held_most_msec, held)
	if held >= HELD_WARN_MSEC and not _warned.has(id):
		_warned[id] = true
		held_long += 1
		print("KitWarmer: room %s held %d ms for its files, still not in: %s (reading %d, queued %d)" % [id, held,
			", ".join(missing.slice(0, 4)), KitLoad.in_flight(), _queue.size()])
	held_back += 1
	return false

## The window built room `id` (MapWindow.make_room()): for the counters' part of the scan spent on rooms built.
func note_built(id: String) -> void:
	if enabled:
		_built[id] = true
		if _catalogue != null:
			_built_area = _catalogue.field(id, "area", "")

## Reads under way and waiting.
func busy() -> int:
	return _flight.size() + _queue.size() + _later.size()

func counters() -> Dictionary:
	return {"requested": requested, "loaded": loaded, "released": released, "held": _held.size(), "flight": _flight.size(),
		"queued": _queue.size(), "failed": int(KitLoad.counts()["failed"]), "pinned": _pinned.size(), "held_back": held_back, "held_long": held_long, "held_most_ms": held_most_msec, "scanned": scanned, "scan_ms": scan_usec / 1000,
		"likely": likely_asked, "later": _later.size(), "items_ms": items_usec / 1000, "built": _built.size(), "scanned_built": scanned_built(), "unbuilt_ms": unbuilt_usec() / 1000, "likely_ms": likely_usec / 1000, "poll_ms": poll_usec / 1000, "ready_ms": ready_usec / 1000}

## How many of the rooms scanned were built, and the scan's time on those never built (counters()).
func scanned_built() -> int:
	var count: int = 0
	for id: String in _scan_usec_of:
		count += int(_built.has(id))
	return count

func unbuilt_usec() -> int:
	var total: int = 0
	for id: String in _scan_usec_of:
		if not _built.has(id):
			total += _scan_usec_of[id]
	return total

