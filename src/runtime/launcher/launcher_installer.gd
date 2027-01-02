class_name LauncherInstaller
extends RefCounted

# Brings an install up to the remote release (FEAT.424; ADRs 0193 and 0207; the plan is LauncherPlan's). The install
# root is the folder of the executable, where PackLoader reads packs/manifest.json; the launcher never writes
# user://packs/.
#
# One run:
#   lock     .update/lock names the launcher's process; a second launcher on the same folder is refused while it lives
#   finish   a switch broken half way (its journal) is finished first; when it cannot be (a file held open by a
#            running game), its done steps are undone, last first, and the journal deleted (the install whole on the
#            release it was), nothing else happens: "close the game and Retry"
#   read     the base and the delta manifest, each verified against its detached signature (LauncherSignature) before
#            anything is planned; unsigned or badly signed is refused. A delta that cannot be read (as opposed to one
#            that is not there, a 404) while a delta is installed stops the run: the install never falls back to the
#            base's older packs because the delta's host hiccuped
#   adopt    a file already in place (or already fetched in this run, the launcher's copy of the executable) whose size
#            and sha256 match is used as it is, per file
#   fetch    each other file goes to .update/<file>.<sha12>.part (named by its sum, so that a part of another release is
#            never resumed; parts and staged files no plan names are deleted at the start), is checked whole against
#            its size and sha256 (on frames: the window keeps drawing, VERIFYING), and is renamed to
#            .update/<file>.<sha12>. A short part stays for the next run; a longer one or a whole one with the wrong
#            sum is deleted. Nothing is switched unless every file arrived; there must be room for about twice the
#            download first. A file listed with zstd chunks (slice 4, tools/release/compress.py) is fetched chunk by
#            chunk instead: each chunk to .update/<folder>/<chunk>.<chunk sha12>.part (resumed, named by its own sum),
#            checked against its size and sha256, unpacked in memory to its known size and added to the file's
#            .part, then deleted; the whole file is then checked as above. A broken run resumes at the first chunk the
#            file's part does not hold whole (a half-added tail is cut off). Room needed: the chunks still to come plus
#            the unpacked bytes still to write
#   switch   a journal (.update/switch.json) lists the moves; each file the release replaces or drops is moved to
#            .previous/ (also how the running program's files make way on Windows: a running file can be renamed),
#            each verified file renamed into place, the installed manifest written last, the journal deleted. A
#            step that fails undoes the switch (see finish). A remote release whose signed serial is below the
#            installed manifest's `newest` is not installed (LauncherPlan, rollback protection)
#
# .previous/ holds the release before the switch (previous.json: its manifest, the files kept, the files added) until
# the game has started on the new one (PackLoader writes .previous/started), so the launcher can Go back to it
# (go_back(): the same journalled switch the other way; the installed manifest then holds the newer release back).

const WORK: String = ".update"
const JOURNAL: String = "switch.json"
const LOCK: String = "lock"
const PREVIOUS: String = ".previous"
const PREVIOUS_RECORD: String = "previous.json"
## Written by PackLoader when the game started on the release that replaced .previous/'s.
const STARTED: String = "started"
## .update/gone/: the files a Go back replaced, deleted at the next run's start.
const GONE: String = "gone"
## Written by PackLoader in the install root while the game runs: its process id and its executable's name. No switch
## and no Go back runs under a running game (the 2026-12-01 review, F3: Godot reads a pack by path with the offsets of
## its start, so a pack replaced under it gives broken resources or a crash).
const GAME_MARK: String = ".game-running"
## .update/unproven.json (Windows): the files the last switch moved in, hashed against the installed manifest at the
## next start; one that does not match (a power cut before the disk had the data) is deleted, so the plan fetches it.
const UNPROVEN: String = "unproven.json"
const PART: String = ".part"
const REBUILT: String = ".rebuilt"
const MACOS_INSTALL_FOLDER: String = "indemma-game"
const APP_PROGRAM_FOLDER: String = ".app/Contents/MacOS"
const CHUNK: int = 1 << 20
## A hash yields a frame every this many chunks.
const HASH_CHUNKS_PER_FRAME: int = 8
const SIGNATURE_CAP: int = 4096
## rwxr-xr-x, an engine file's mode off Windows.
const EXECUTABLE: int = FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER | FileAccess.UNIX_EXECUTE_OWNER \
	| FileAccess.UNIX_READ_GROUP | FileAccess.UNIX_EXECUTE_GROUP | FileAccess.UNIX_READ_OTHER | FileAccess.UNIX_EXECUTE_OTHER

signal fetching(index: int, fetch: LauncherPlan.Fetch, part: String)
signal downloading
signal verifying(file: String)
signal switching


## What one run did.
class Result:
	extends RefCounted
	## The whole release is installed (or already was).
	var ok: bool = false
	var fetched: PackedStringArray = []
	## Files used as they were (in place, or already fetched in this run).
	var adopted: PackedStringArray = []
	var refused: PackedStringArray = []
	var plan: LauncherPlan = null
	## A manifest or its signature could not be read (no DNS, no connection, no answer in time, a server error; not a
	## 404): the check stopped before planning, nothing fetched or switched. The launcher then starts the installed
	## release when it is whole (LauncherRun, the user 2026-12-01: start without the update server).
	var unreachable: bool = false
	## A download broke or a host did not answer: worth one more try by itself.
	var broken: bool = false
	## The run only checked (`fetch_files` off): the plan has files to download, nothing was fetched or switched.
	var pending: bool = false


var root: String = ""
## The plan of the running (or last) install.
var current_plan: LauncherPlan = null
## One line per step, for the launcher's log and window.
var said: PackedStringArray = []
## How long to wait before reading a manifest and its signature again when they do not match (tests set 0).
var signature_retry_s: float = 3.0

## The keys the manifests' signatures are checked with: the trusted list compiled in (tests set their own).
var keys: Array[CryptoKey] = LauncherSignature.release_keys()
## () -> int: free bytes on the install's disk, -1 when unknown.
var space_left: Callable = _space_left
## A Go back changed the engine or the launcher: the launcher starts itself again.
var went_back_restart: bool = false
## sha256 to a checked file of this run with those bytes (adopted or staged).
var _have: Dictionary[String, String] = {}
var _broke: bool = false
var _unreached: bool = false
## The last signature asked for was not there (as opposed to present and wrong).
var _unsigned: bool = false
var _progress_done: int = 0
var _progress_part: String = ""
var _disk_done: int = 0
var _disk_active: int = 0
var _rebuilding: LauncherRebuild = null


## "Update automatically" was turned off during this run (LauncherRun.set_automatic): no further file is fetched and
## nothing is switched; the run ends as `pending` (the files already fetched wait in .update/ for the Update click).
## The 2026-12-01 review, F7.
var hold_back: bool = false
var before_switch: Callable = Callable()
## The launcher's executable name: a lock counts only while a process of this name holds it (a test sets another).
var launcher_name: String = OS.get_executable_path().get_file()
## Windows has no sync(1): there the files a switch moved are listed (UNPROVEN) and hashed once at the next start (F5).
var on_windows: bool = OS.has_feature("windows")


func _init(install_root: String) -> void:
	root = install_root


static func install_root() -> String:
	if in_app_bundle():
		return OS.get_data_dir().path_join(MACOS_INSTALL_FOLDER)
	return OS.get_executable_path().get_base_dir()


static func in_app_bundle() -> bool:
	return OS.has_feature("macos") and OS.get_executable_path().get_base_dir().ends_with(APP_PROGRAM_FOLDER)


static func app_resources() -> String:
	return OS.get_executable_path().get_base_dir().get_base_dir().path_join("Resources")


## Reads the remote manifests, fetches what changed and switches it in. `delta` may be null (no delta source). With
## `fetch_files` off it only checks (signatures included) and, when there is something to download, says so
## (`pending`) and stops: the launcher's "Update automatically" off never downloads without a click. With `whole_install`
## (a whole install is there to start) a delta that cannot be read stops the check too (`unreachable`), never an
## install of the base alone: the installed release is what starts (ADR 0207, never backwards).
func install(base: LauncherSource, delta: LauncherSource, platform: String,
		windows: bool = OS.has_feature("windows"), fetch_files: bool = true, whole_install: bool = false) -> Result:
	var busy: String = _lock()
	if busy.is_empty():
		busy = await _lock_settled()
	if not busy.is_empty():
		var refused := Result.new()
		refused.refused.append(busy)
		_say(busy)
		return refused
	var result: Result = await _install(base, delta, platform, windows, fetch_files, whole_install)
	_unlock()
	return result


func _install(base: LauncherSource, delta: LauncherSource, platform: String, windows: bool, fetch_files: bool,
		whole_install: bool) -> Result:
	var result := Result.new()
	_have.clear()
	_broke = false
	_unreached = false
	_unsigned = false
	var pending: String = finish_switch()
	if not pending.is_empty():
		result.refused.append(pending)
		return result
	if FileAccess.file_exists(root.path_join(PREVIOUS).path_join(STARTED)):
		clear_previous()
	await _prove_last_switch()
	var installed: ReleaseManifest = ReleaseManifest.read(root)
	var problems: PackedStringArray = []
	var base_reply: LauncherSource.Reply = await base.read(LauncherPlan.MANIFEST)
	if base_reply.found == LauncherSource.Found.FAILED:
		result.unreachable = true
		result.broken = true
		result.refused.append("the release at %s cannot be read (%s)" % [base.describe(), base_reply.why])
		_say(result.refused[0])
		return result
	var base_manifest: ReleaseManifest = null
	if base_reply.found == LauncherSource.Found.MISSING:
		problems.append("the release at %s has no %s" % [base.describe(), LauncherPlan.MANIFEST])
		# Mid-publish (the manifest not up yet) is not a broken install: with a whole install, play it (F10).
		_unreached = _unreached or whole_install
	else:
		var why: String = await _signature_problem(base, base_reply, LauncherPlan.MANIFEST)
		if why.is_empty():
			base_manifest = ReleaseManifest.parse_bytes(base_reply.body, base.describe())
		else:
			problems.append("the base release: " + why)
			_unreached = _unreached or (whole_install and _unsigned)
	var delta_manifest: ReleaseManifest = null
	var delta_installed: bool = installed != null and not installed.base.is_empty() \
		and installed.release != installed.base
	if delta != null and problems.is_empty():
		var delta_name: String = LauncherPlan.delta_manifest(platform)
		var reply: LauncherSource.Reply = await delta.read(delta_name)
		match reply.found:
			LauncherSource.Found.MISSING:
				if delta_installed:
					_say("note: no delta at %s any more: back to the base release" % delta.describe())
			LauncherSource.Found.FAILED:
				var unread: String = "the delta at %s cannot be read (%s)" % [delta.describe(), reply.why]
				if delta_installed or whole_install:
					result.broken = true
					_unreached = true
					problems.append(unread + "; the install stays as it is")
				else:
					_say("note: " + unread)
			_:
				var why: String = await _signature_problem(delta, reply, delta_name)
				if not why.is_empty():
					problems.append("the delta: " + why)
				else:
					delta_manifest = ReleaseManifest.parse_bytes(reply.body, delta.describe())
					if not delta_manifest.problems.is_empty() and delta_installed:
						problems.append("the delta does not read (%s); the install stays as it is" % "; ".join(
							delta_manifest.problems))
	if not problems.is_empty():
		result.refused.append_array(problems)
		result.unreachable = _unreached
		_say("cannot install: " + "; ".join(problems))
		return result
	var plan: LauncherPlan = LauncherPlan.make(installed, base_manifest, delta_manifest, platform, windows,
		size_in_install)
	result.plan = plan
	current_plan = plan
	for note: String in plan.notes:
		_say("note: " + note)
	if not plan.problems.is_empty():
		result.refused.append_array(plan.problems)
		_say("cannot install: " + "; ".join(plan.problems))
		return result
	_keep_whole_downloads(plan)
	clean_work(plan)
	if plan.held:  # also a release older than the newest installed (plan.older)
		result.ok = true
		return result
	await _adopt(plan, result)
	_say("release %s: %d files to fetch (%d bytes), %d kept, %d in place" % [str(plan.manifest["release"]),
		plan.fetches.size(), plan.download_bytes(), plan.kept.size(), result.adopted.size()])
	if not _changes(plan, installed):
		result.ok = true
		return result
	if not fetch_files or hold_back:
		result.pending = true
		_say("update available: release %s, %d files (%d bytes)" % [str(plan.manifest["release"]),
			plan.fetches.size(), plan.download_bytes()])
		return result
	var room: String = _room_problem(plan)
	if not room.is_empty():
		result.refused.append(room)
		_say(room)
		return result
	for index: int in plan.fetches.size():
		if hold_back:
			return _held_back(plan, result)
		var fetch: LauncherPlan.Fetch = plan.fetches[index]
		fetching.emit(index, fetch, root.path_join(staged(fetch)) + PART)
		var source: LauncherSource = delta if fetch.source == LauncherPlan.DELTA else base
		var problem: String = await _fetch_one(fetch, source)
		if problem.is_empty():
			result.fetched.append(fetch.file)
		else:
			result.refused.append(problem)
			_say("refused: " + problem)
	result.broken = _broke
	if not result.refused.is_empty():
		_say("nothing switched: the install stays as it was")
		return result
	var game: String = ""
	if before_switch.is_valid():
		game = await before_switch.call()
	if hold_back:
		return _held_back(plan, result)
	if game.is_empty():
		game = game_running()
	if not game.is_empty():
		result.refused.append(game)
		_say(game)
		return result
	switching.emit()
	var problem: String = _switch(plan, installed)
	if not problem.is_empty():
		result.refused.append(problem)
		return result
	result.ok = true
	return result


## Hashes the files the last switch moved in (Windows, F5) against the installed manifest; a file that does not match
## is deleted, so this run's plan fetches it again. The list goes once checked.
func _prove_last_switch() -> void:
	var list_path: String = root.path_join(WORK).path_join(UNPROVEN)
	if not FileAccess.file_exists(list_path):
		return
	var listed: Variant = JsonFile.read(list_path)
	var installed: ReleaseManifest = ReleaseManifest.read(root)
	if listed is Array and installed != null:
		var sums: Dictionary[String, String] = {}
		for entry: ReleaseManifest.Entry in installed.entries:
			for part: ReleaseManifest.Part in entry.parts:
				sums[part.file] = part.sha256
		for item: Variant in listed:
			var file: String = str(item)
			if not sums.has(file) or not LauncherPlan.safe_path(file) or not FileAccess.file_exists(root.path_join(file)):
				continue
			if await hash_of(root.path_join(file), file) != sums[file]:
				DirAccess.remove_absolute(root.path_join(file))
				_say("%s did not reach the disk whole after the last update: fetched again" % file)
	DirAccess.remove_absolute(list_path)


## Whether the plan changes the install: a file to fetch or remove, another release, or a serial to record. An up to
## date start writes nothing (the 2026-12-01 review, F9).
static func _changes(plan: LauncherPlan, installed: ReleaseManifest) -> bool:
	if installed == null or not plan.fetches.is_empty() or not plan.removed.is_empty():
		return true
	return installed.release != str(plan.manifest.get("release", "")) or not installed.held.is_empty() \
		or installed.newest != TypedRead.int_val(plan.manifest.get("newest", 0)) \
		or installed.serial != TypedRead.int_val(plan.manifest.get("serial", 0))


func _held_back(plan: LauncherPlan, result: Result) -> Result:
	result.pending = true
	_say("update held back (\"Update automatically\" was turned off): release %s waits for Update" % str(
		plan.manifest["release"]))
	return result


## Why a switch cannot run now: "" when no game runs from this install, else what to tell the player. A mark left by a
## game that crashed (its process gone, or the number now another program's) does not count.
func game_running() -> String:
	var path: String = root.path_join(GAME_MARK)
	if not FileAccess.file_exists(path):
		return ""
	var lines: PackedStringArray = FileAccess.get_file_as_string(path).strip_edges().split("\n")
	var pid: int = lines[0].strip_edges().to_int()
	var name: String = lines[1].strip_edges() if lines.size() > 1 else ""
	if pid <= 0 or pid == OS.get_process_id() or not process_named(pid, name):
		return ""
	return "the game is running from this folder (process %d): close it, then Retry to install the update" % pid


## Why `manifest` (read from `source`) is not to be trusted; "" when its signature is good. A signature that does not
## match is read again once with the manifest, after `signature_retry_s`: tools/release/publish.py puts the new
## signature a moment before the new manifest, and a launcher reading in between holds a pair that does not match
## (FEAT.424, decided 2026-12-02). When the second pair is good, `manifest.body` becomes the manifest read then.
func _signature_problem(source: LauncherSource, manifest: LauncherSource.Reply, name: String) -> String:
	if keys.is_empty():
		return "this launcher holds no release key"
	for attempt: int in 2:
		var reply: LauncherSource.Reply = await source.read(name + LauncherSignature.SUFFIX,
			SIGNATURE_CAP)
		if reply.found == LauncherSource.Found.MISSING:
			_unsigned = true
			return "%s is not signed (no %s%s): refused" % [source.describe(), name,
				LauncherSignature.SUFFIX]
		if reply.found == LauncherSource.Found.FAILED:
			_broke = true
			_unreached = true
			return "its signature cannot be read (%s)" % reply.why
		if LauncherSignature.verify(manifest.body, reply.body, keys):
			return ""
		if attempt == 1:
			break
		_say("note: %s: the manifest's signature does not match; reading both again" % source.describe())
		var until: int = Time.get_ticks_msec() + int(signature_retry_s * 1000.0)
		while Time.get_ticks_msec() < until:
			await LauncherSource.next_frame()
		var again: LauncherSource.Reply = await source.read(name)
		if again.found != LauncherSource.Found.THERE:
			break
		manifest.body = again.body
	return "%s: the manifest's signature is not good: refused" % source.describe()


## Why the disk cannot take the plan's downloads, or "". A plain file needs about twice what is still to come; a file
## fetched as chunks needs the chunks still to come (compressed) plus the unpacked bytes still to write (the user,
## 2026-12-02: "Make sure we have a free space check before downloading").
func _room_problem(plan: LauncherPlan) -> String:
	var need: int = 0
	for fetch: LauncherPlan.Fetch in plan.fetches:
		need += room_for(fetch)
	var left: int = space_left.call()
	if left >= 0 and left < need:
		return "not enough free disk space: about %s needed (the download and the unpacked files), %s free" % [
			String.humanize_size(need), String.humanize_size(left)]
	return ""


func room_for(fetch: LauncherPlan.Fetch) -> int:
	if file_size(root.path_join(staged(fetch))) == fetch.bytes:
		return 0
	if fetch.patch != null:
		return room_for(fetch.patch) + fetch.bytes
	var have: int = maxi(0, file_size(root.path_join(staged(fetch)) + PART))
	if fetch.chunks.is_empty():
		return 2 * maxi(0, fetch.bytes - have)
	var need: int = maxi(0, fetch.bytes - have)
	var at: int = 0
	for chunk: ReleaseManifest.Chunk in fetch.chunks:
		at += chunk.raw_bytes
		if at > have:
			need += maxi(0, chunk.bytes - maxi(0, file_size(root.path_join(chunk_part(fetch, chunk)))))
	return need


func _space_left() -> int:
	DirAccess.make_dir_recursive_absolute(root)
	var dir: DirAccess = DirAccess.open(root)
	return -1 if dir == null else int(dir.get_space_left())


## Uses the files already in place whose size and sha256 match (a launcher-only download already has the executable
## and the launcher's pack; an install that lost its manifest has every pack): they need no fetch and no move.
func _adopt(plan: LauncherPlan, result: Result) -> void:
	var remaining: Array[LauncherPlan.Fetch] = []
	for fetch: LauncherPlan.Fetch in plan.fetches:
		var in_place: String = root.path_join(fetch.file)
		if file_size(in_place) == fetch.bytes and await hash_of(in_place, fetch.file) == fetch.sha256:
			if fetch.executable:
				FileAccess.set_unix_permissions(in_place, EXECUTABLE)
			_have[fetch.sha256] = in_place
			result.adopted.append(fetch.file)
			continue
		remaining.append(fetch)
	plan.fetches = remaining
	plan.restart = remaining.any(func(fetch: LauncherPlan.Fetch) -> bool: return fetch.running)


func _keep_whole_downloads(plan: LauncherPlan) -> void:
	for fetch: LauncherPlan.Fetch in plan.fetches:
		if fetch.patch != null and FileAccess.file_exists(root.path_join(staged(fetch)) + PART):
			fetch.patch = null


func clean_work(plan: LauncherPlan) -> void:
	var wanted: Dictionary[String, bool] = {WORK.path_join(JOURNAL): true, WORK.path_join(LOCK): true,
		WORK.path_join(UNPROVEN): true}
	for fetch: LauncherPlan.Fetch in plan.fetches:
		_want_downloads(fetch, wanted)
		if fetch.patch != null:
			_want_downloads(fetch.patch, wanted)
	for file: String in _files_under(WORK):
		if not wanted.has(file):
			DirAccess.remove_absolute(root.path_join(file))
			_say("removed a leftover %s" % file)
	_remove_empty_folders(WORK)


static func _want_downloads(fetch: LauncherPlan.Fetch, wanted: Dictionary[String, bool]) -> void:
	wanted[staged(fetch)] = true
	wanted[staged(fetch) + PART] = true
	for chunk: ReleaseManifest.Chunk in fetch.chunks:
		wanted[chunk_part(fetch, chunk)] = true


## Finishes a switch whose journal is there: the moves not yet done, the removals, the manifest. "" when there was none
## or it went through; else what stopped it (the journal stays: the next start finishes it).
func finish_switch() -> String:
	var journal_path: String = root.path_join(WORK).path_join(JOURNAL)
	if not FileAccess.file_exists(journal_path):
		return ""
	var read: Variant = JsonFile.read(journal_path)
	if not read is Dictionary:
		_say("the switch's journal does not read; fetching again")
		DirAccess.remove_absolute(journal_path)
		return ""
	var journal: Dictionary = read
	var unusable: String = _journal_problem(journal)
	if not unusable.is_empty():
		_say("the switch's journal is unusable (%s); fetching again" % unusable)
		DirAccess.remove_absolute(journal_path)
		return ""
	var moves: Array = journal.get("moves", []) if journal.get("moves") is Array else []
	for item: Variant in moves:
		if not item is Dictionary:
			continue
		var move: Dictionary = item
		var from: String = root.path_join(str(move.get("from", "")))
		var to: String = root.path_join(str(move.get("to", "")))
		var keep: String = str(move.get("keep", ""))
		if not FileAccess.file_exists(from):
			if FileAccess.file_exists(to):
				continue  # done by a run that broke off
			return _undo(journal, journal_path, "%s is missing" % str(move.get("from", "")))
		DirAccess.make_dir_recursive_absolute(to.get_base_dir())
		if not keep.is_empty() and FileAccess.file_exists(to):
			var problem: String = _move_aside(to, root.path_join(keep))
			if not problem.is_empty():
				return _undo(journal, journal_path, problem)
		var err: Error = DirAccess.rename_absolute(from, to)
		if err != OK:
			return _undo(journal, journal_path, "%s could not replace %s (%s)" % [from.get_file(),
				str(move.get("to", "")), error_string(err)])
	var removals: Array = journal.get("remove", []) if journal.get("remove") is Array else []
	for item: Variant in removals:
		if not item is Dictionary:
			continue
		var removal: Dictionary = item
		var file: String = root.path_join(str(removal.get("file", "")))
		var keep: String = str(removal.get("keep", ""))
		if not FileAccess.file_exists(file):
			continue
		if keep.is_empty():
			DirAccess.remove_absolute(file)
		else:
			var problem: String = _move_aside(file, root.path_join(keep))
			if not problem.is_empty():
				return _undo(journal, journal_path, problem)
	var manifest: Dictionary = journal["manifest"]
	if not moves.is_empty() and on_windows:
		var moved: Array[String] = []
		for item: Variant in moves:
			if item is Dictionary:
				var step: Dictionary = item
				moved.append(str(step.get("to", "")))
		JsonFile.write(root.path_join(WORK).path_join(UNPROVEN), moved, JsonFile.Style.TAB_KEPT)
	elif not moves.is_empty():
		# The renamed files' data on the disk before the manifest names them (F5: a power cut after the switch must not
		# leave a right-sized file of zeros the manifest calls installed). GDScript has no fsync; sync(1) is everywhere.
		OS.execute("sync", [])
	DirAccess.make_dir_recursive_absolute(root.path_join("packs"))
	if JsonFile.write(root.path_join(ReleaseManifest.PATH), JsonFile.whole_numbers(manifest), JsonFile.Style.TAB_KEPT) != OK:
		return _undo(journal, journal_path, "the manifest could not be written")
	if journal.get("previous") is Dictionary:
		var record: Dictionary = journal["previous"]
		DirAccess.make_dir_recursive_absolute(root.path_join(PREVIOUS))
		JsonFile.write(root.path_join(PREVIOUS).path_join(PREVIOUS_RECORD), JsonFile.whole_numbers(record),
			JsonFile.Style.TAB_KEPT)
	elif journal.get("drop_previous", false) == true:
		clear_previous()
	DirAccess.remove_absolute(journal_path)
	_say("switched to release %s" % str(manifest.get("release", "")))
	return ""


## Why a journal cannot be trusted: a manifest without its release (it would be written over the installed one), or a
## path that leaves the install root (F13). "" when it can be.
static func _journal_problem(journal: Dictionary) -> String:
	var manifest: Variant = journal.get("manifest")
	if not manifest is Dictionary:
		return "no manifest"
	var named: Dictionary = manifest
	if str(named.get("release", "")).is_empty():
		return "no release in its manifest"
	for list: String in ["moves", "remove"]:
		if not journal.get(list, []) is Array:
			return "%s is not a list" % list
		for item: Variant in journal.get(list, []):
			if not item is Dictionary:
				return "a step that is not an object"
			var step: Dictionary = item
			for key: String in ["from", "to", "file", "keep"]:
				var path: String = str(step.get(key, ""))
				if not path.is_empty() and not _inside(path):
					return "the path %s" % path
	return ""


## A relative path that stays inside the root (the launcher's own folders allowed: the journal moves through them).
static func _inside(path: String) -> bool:
	if path.is_absolute_path() or path.begins_with("/") or "\\" in path or ":" in path:
		return false
	return not path.split("/").has("..")


func _move_aside(file: String, keep: String) -> String:
	DirAccess.make_dir_recursive_absolute(keep.get_base_dir())
	if FileAccess.file_exists(keep):
		DirAccess.remove_absolute(keep)
	var err: Error = DirAccess.rename_absolute(file, keep)
	if err != OK:
		return "%s could not be moved aside (%s)" % [file.get_file(), error_string(err)]
	return ""


## A switch that cannot go on (`why`: a file held open by the running game or a virus scan, a full disk) is undone
## (the 2026-12-01 launcher review, F2): the journal's removals and moves, last first, each one that was done (in this
## run or a broken earlier one) is renamed back, and the journal is deleted. The install is then the release it was,
## whole, so Offline start and Go back work again, and the verified files wait in .update/ for Retry. When something
## cannot be renamed back the journal stays and the next start finishes the switch instead.
func _undo(journal: Dictionary, journal_path: String, why: String) -> String:
	var failed: PackedStringArray = []
	var removals: Array = journal.get("remove", []) if journal.get("remove") is Array else []
	for index: int in range(removals.size() - 1, -1, -1):
		if not removals[index] is Dictionary:
			continue
		var removal: Dictionary = removals[index]
		var file: String = root.path_join(str(removal.get("file", "")))
		var keep: String = str(removal.get("keep", ""))
		if not keep.is_empty() and FileAccess.file_exists(root.path_join(keep)) and not FileAccess.file_exists(file):
			if DirAccess.rename_absolute(root.path_join(keep), file) != OK:
				failed.append(str(removal.get("file", "")))
	var moves: Array = journal.get("moves", []) if journal.get("moves") is Array else []
	for index: int in range(moves.size() - 1, -1, -1):
		if not moves[index] is Dictionary:
			continue
		var move: Dictionary = moves[index]
		var from: String = root.path_join(str(move.get("from", "")))
		var to: String = root.path_join(str(move.get("to", "")))
		var keep: String = str(move.get("keep", ""))
		if FileAccess.file_exists(to) and not FileAccess.file_exists(from):
			DirAccess.make_dir_recursive_absolute(from.get_base_dir())
			if DirAccess.rename_absolute(to, from) != OK:
				failed.append(str(move.get("to", "")))
				continue
		if not keep.is_empty() and FileAccess.file_exists(root.path_join(keep)) and not FileAccess.file_exists(to):
			if DirAccess.rename_absolute(root.path_join(keep), to) != OK:
				failed.append(str(move.get("to", "")))
	if not failed.is_empty():
		return _stopped("%s; and %s could not be put back" % [why, ", ".join(failed)])
	DirAccess.remove_absolute(journal_path)
	var line: String = "the switch could not finish: %s. Nothing changed: the install is as it was. Close the game " \
		% why + "if it runs, then Retry"
	_say(line)
	return line


func _stopped(why: String) -> String:
	var line: String = "the switch stopped half way: %s. Close the game if it runs, then Retry" % why
	_say(line)
	return line


## Writes the journal of `plan` and switches it in; "" when it went through.
func _switch(plan: LauncherPlan, installed: ReleaseManifest) -> String:
	var moves: Array[Dictionary] = []
	var removals: Array[Dictionary] = []
	var kept: Array[String] = []
	var added: Array[String] = []
	for fetch: LauncherPlan.Fetch in plan.fetches:
		var keep: String = PREVIOUS.path_join(fetch.file)
		if FileAccess.file_exists(root.path_join(fetch.file)):
			kept.append(fetch.file)
		else:
			added.append(fetch.file)
		moves.append({"from": staged(fetch), "to": fetch.file, "keep": keep})
	for file: String in plan.removed:
		if FileAccess.file_exists(root.path_join(file)):
			kept.append(file)
			removals.append({"file": file, "keep": PREVIOUS.path_join(file)})
	var journal: Dictionary = {"moves": moves, "remove": removals, "manifest": plan.manifest}
	var before: Variant = JsonFile.read(root.path_join(ReleaseManifest.PATH)) if installed != null else null
	if before is Dictionary and not kept.is_empty():
		var old: Dictionary = before
		old.erase("held")
		journal["previous"] = {"release": installed.release, "manifest": old, "kept": kept, "added": added,
			"replaced_by": str(plan.manifest.get("release", ""))}
	DirAccess.make_dir_recursive_absolute(root.path_join(WORK))
	var err: Error = JsonFile.write(root.path_join(WORK).path_join(JOURNAL), journal, JsonFile.Style.TAB_KEPT)
	if err != OK:
		return "the switch's journal could not be written (%s)" % error_string(err)
	if not moves.is_empty() or not removals.is_empty():
		clear_previous()  # after the journal: a journal that cannot be written keeps the Go back point (F13)
	return finish_switch()


## The release Go back would return to; "" when there is none (or the game already started on the newer one).
func previous_release() -> String:
	if FileAccess.file_exists(root.path_join(PREVIOUS).path_join(STARTED)):
		return ""
	var read: Variant = JsonFile.read(root.path_join(PREVIOUS).path_join(PREVIOUS_RECORD))
	if not read is Dictionary:
		return ""
	var record: Dictionary = read
	return str(record.get("release", ""))


## Switches the install back to the release in .previous/ and holds the newer one back; "" when it went through.
func go_back() -> String:
	var busy: String = _lock()
	if not busy.is_empty():
		return busy
	var problem: String = _go_back()
	_unlock()
	return problem


func _go_back() -> String:
	went_back_restart = false
	var pending: String = finish_switch()
	if not pending.is_empty():
		return pending
	var game: String = game_running()
	if not game.is_empty():
		return game
	var read: Variant = JsonFile.read(root.path_join(PREVIOUS).path_join(PREVIOUS_RECORD))
	if not read is Dictionary:
		return "there is no earlier release to go back to"
	var record: Dictionary = read
	if not record.get("manifest") is Dictionary:
		return "there is no earlier release to go back to"
	var manifest: Dictionary = record["manifest"]
	manifest["held"] = str(record.get("replaced_by", ""))
	var now: ReleaseManifest = ReleaseManifest.read(root)
	if now != null:
		var earlier: ReleaseManifest = ReleaseManifest.parse(JSON.stringify(manifest))
		manifest["newest"] = maxi(maxi(now.newest, now.serial), maxi(earlier.newest, earlier.serial))
	var running: Dictionary[String, bool] = _running_files(ReleaseManifest.read(root))
	running.merge(_running_files(ReleaseManifest.parse(JSON.stringify(manifest))))
	var moves: Array[Dictionary] = []
	var removals: Array[Dictionary] = []
	var kept: Array = record.get("kept") if record.get("kept") is Array else []
	var added: Array = record.get("added") if record.get("added") is Array else []
	for file: Variant in kept:
		var path: String = str(file)
		if not LauncherPlan.safe_path(path):
			continue
		moves.append({"from": PREVIOUS.path_join(path), "to": path, "keep": WORK.path_join(GONE).path_join(path)})
		went_back_restart = went_back_restart or running.has(path)
	for file: Variant in added:
		var path: String = str(file)
		if not LauncherPlan.safe_path(path):
			continue
		removals.append({"file": path, "keep": WORK.path_join(GONE).path_join(path)})
		went_back_restart = went_back_restart or running.has(path)
	var journal: Dictionary = {"moves": moves, "remove": removals, "manifest": manifest, "drop_previous": true}
	DirAccess.make_dir_recursive_absolute(root.path_join(WORK))
	var err: Error = JsonFile.write(root.path_join(WORK).path_join(JOURNAL), journal, JsonFile.Style.TAB_KEPT)
	if err != OK:
		return "the switch's journal could not be written (%s)" % error_string(err)
	var problem: String = finish_switch()
	if problem.is_empty():
		_say("went back to release %s" % str(manifest.get("release", "")))
	return problem


static func _running_files(manifest: ReleaseManifest) -> Dictionary[String, bool]:
	var files: Dictionary[String, bool] = {}
	if manifest == null:
		return files
	for entry: ReleaseManifest.Entry in manifest.entries:
		if LauncherPlan.is_running_program(entry.name):
			for part: ReleaseManifest.Part in entry.parts:
				files[part.file] = true
	return files


## Deletes the go-back point: the files .previous/previous.json lists, the record and the started mark. Only what the
## record names is deleted (never a file of the player's), then the folders left empty.
func clear_previous() -> void:
	var folder: String = root.path_join(PREVIOUS)
	if not DirAccess.dir_exists_absolute(folder):
		return
	var read: Variant = JsonFile.read(folder.path_join(PREVIOUS_RECORD))
	var record: Dictionary = {}
	if read is Dictionary:
		record = read
	if record.get("kept") is Array:
		var kept: Array = record["kept"]
		for file: Variant in kept:
			if LauncherPlan.safe_path(str(file)):
				DirAccess.remove_absolute(folder.path_join(str(file)))
	DirAccess.remove_absolute(folder.path_join(PREVIOUS_RECORD))
	DirAccess.remove_absolute(folder.path_join(STARTED))
	_remove_empty_folders(PREVIOUS)
	DirAccess.remove_absolute(folder)


## The verified copy of an install file waiting for the switch, relative to the root: named by its sha256, so a part
## of another release is never resumed into this one.
static func staged(fetch: LauncherPlan.Fetch) -> String:
	return WORK.path_join(fetch.file) + "." + fetch.sha256.left(12)


## Where one chunk of a fetch is downloaded, relative to the root: beside the file's staged copy, named by the chunk's
## own sha256 (a chunk part of other bytes is never resumed).
static func chunk_part(fetch: LauncherPlan.Fetch, chunk: ReleaseManifest.Chunk) -> String:
	return staged(fetch).get_base_dir().path_join(chunk.file) + "." + chunk.sha256.left(12) + PART


func progress_in_file() -> int:
	if _progress_part.is_empty():
		return _progress_done
	return _progress_done + maxi(0, file_size(_progress_part))


func disk_progress_in_file() -> int:
	return _disk_done + _disk_active + (_rebuilding.written if _rebuilding != null else 0)


func size_in_install(file: String) -> int:
	return file_size(root.path_join(file))


static func file_size(path: String) -> int:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	return -1 if file == null else int(file.get_length())


## The sha256 of a file, read a chunk at a time; "" when it cannot be read. At once (tests and tools).
static func sha256_of(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	while file.get_position() < file.get_length():
		context.update(file.get_buffer(mini(CHUNK, file.get_length() - file.get_position())))
	return context.finish().hex_encode()


func hash_of(path: String, file_named: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	_disk_active = 0
	verifying.emit(file_named)
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	var chunks: int = 0
	while file.get_position() < file.get_length():
		context.update(file.get_buffer(mini(CHUNK, file.get_length() - file.get_position())))
		_disk_active = int(file.get_position())
		chunks += 1
		if chunks % HASH_CHUNKS_PER_FRAME == 0:
			await LauncherSource.next_frame()
	_disk_done += _disk_active
	_disk_active = 0
	file.close()
	return context.finish().hex_encode()


func _fetch_one(fetch: LauncherPlan.Fetch, source: LauncherSource) -> String:
	var done: String = root.path_join(staged(fetch))
	_progress_done = 0
	_progress_part = ""
	_disk_done = 0
	_disk_active = 0
	if file_size(done) == fetch.bytes:
		_progress_done = fetch.download_size()
		_disk_done = fetch.disk_size() - fetch.bytes
		if await hash_of(done, fetch.file) == fetch.sha256:
			return _keep(fetch, done)
		_progress_done = 0
		_disk_done = 0
	DirAccess.make_dir_recursive_absolute(done.get_base_dir())
	var part: String = done + PART
	if _have.has(fetch.sha256) and DirAccess.copy_absolute(_have[fetch.sha256], part) == OK \
			and file_size(part) == fetch.bytes:
		_progress_done = fetch.download_size()
		_disk_done = fetch.disk_size() - fetch.bytes
		if await hash_of(part, fetch.file) == fetch.sha256:
			return _rename_checked(fetch, part, done)
		_progress_done = 0
		_disk_done = 0
	if source == null:
		return "%s: no source for the %s" % [fetch.file, fetch.source]
	if fetch.patch != null:
		var problem: String = await _rebuild(fetch, source, done)
		if fetch.patch != null:
			return problem
		var room: String = _room_problem(current_plan)
		if not room.is_empty():
			return room
		downloading.emit()
	if not fetch.chunks.is_empty():
		return await _fetch_chunks(fetch, source, part, done)
	_progress_part = part
	var err: Error = await source.fetch(fetch.remote, part)
	var size: int = file_size(part)
	if err == ERR_FILE_CANT_WRITE:
		return "%s %s: could not be written to the disk (full?); what came is kept" % [fetch.name, fetch.file]
	if size > fetch.bytes:
		DirAccess.remove_absolute(part)
		return "%s %s: %d bytes, %d named; deleted" % [fetch.name, fetch.file, size, fetch.bytes]
	if err != OK:
		_broke = true
		return "%s %s: the download broke (%s); it resumes next time" % [fetch.name, fetch.file, error_string(err)]
	if size < fetch.bytes:
		_broke = true
		return "%s %s: %d of %d bytes came; the rest resumes next time" % [fetch.name, fetch.file, maxi(size, 0),
			fetch.bytes]
	_progress_done = fetch.bytes
	_progress_part = ""
	if await hash_of(part, fetch.file) != fetch.sha256:
		DirAccess.remove_absolute(part)
		return "%s %s: its sha256 is not the one named; deleted" % [fetch.name, fetch.file]
	return _rename_checked(fetch, part, done)


func _rebuild(fetch: LauncherPlan.Fetch, source: LauncherSource, done: String) -> String:
	var rebuild := LauncherRebuild.new()
	if not await rebuild.read_installed(root.path_join(fetch.file)):
		_take_whole(fetch, rebuild.problem)
		return ""
	var refused: String = await _fetch_one(fetch.patch, source)
	if not refused.is_empty():
		return refused
	var instructions: String = root.path_join(staged(fetch.patch))
	var pack: String = done + REBUILT
	verifying.emit(fetch.file)
	if await rebuild.read_instructions(instructions, fetch.bytes):
		_rebuilding = rebuild
		var whole: bool = await rebuild.write(pack)
		_rebuilding = null
		if whole:
			_disk_done += rebuild.written
			if await hash_of(pack, fetch.file) == fetch.sha256:
				refused = _rename_checked(fetch, pack, done)
				if refused.is_empty():
					_drop(instructions)
				return refused
			rebuild.problem = "the rebuilt pack's sha256 is not the one named"
	_drop(pack)
	if rebuild.disk_failed:
		return "%s %s: could not be written to the disk (full?); the download is kept" % [fetch.name, fetch.file]
	_take_whole(fetch, rebuild.problem)
	return ""


func _take_whole(fetch: LauncherPlan.Fetch, why: String) -> void:
	_drop(root.path_join(staged(fetch.patch)))
	fetch.patch = null
	_progress_done = 0
	_progress_part = ""
	_disk_done = 0
	_disk_active = 0
	var begun: FileAccess = AtomicFile.open_part(root.path_join(staged(fetch)) + PART)
	if begun != null:
		begun.close()
	_say("note: %s cannot be rebuilt from the installed pack (%s): fetching it whole, %s" % [fetch.file, why,
		String.humanize_size(fetch.download_size())])


static func _drop(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _fetch_chunks(fetch: LauncherPlan.Fetch, source: LauncherSource, part: String, done: String) -> String:
	var have: int = maxi(0, file_size(part))
	var first: int = 0
	var at: int = 0
	while first < fetch.chunks.size() and at + fetch.chunks[first].raw_bytes <= have:
		at += fetch.chunks[first].raw_bytes
		_progress_done += fetch.chunks[first].bytes
		first += 1
	_disk_done = at
	if have > at and not AtomicFile.cut_part(part, at):
		return "%s %s: its part could not be cut back to its whole chunks" % [fetch.name, fetch.file]
	for index: int in range(first, fetch.chunks.size()):
		if index > first:
			downloading.emit()
		var chunk: ReleaseManifest.Chunk = fetch.chunks[index]
		var chunk_path: String = root.path_join(chunk_part(fetch, chunk))
		_progress_part = chunk_path
		var err: Error = await source.fetch(chunk.file, chunk_path)
		var size: int = file_size(chunk_path)
		if err == ERR_FILE_CANT_WRITE:
			return "%s %s: could not be written to the disk (full?); what came is kept" % [fetch.name, chunk.file]
		if size > chunk.bytes:
			DirAccess.remove_absolute(chunk_path)
			return "%s %s: %d bytes, %d named; deleted" % [fetch.name, chunk.file, size, chunk.bytes]
		if err != OK:
			_broke = true
			return "%s %s: the download broke (%s); it resumes next time" % [fetch.name, chunk.file, error_string(err)]
		if size < chunk.bytes:
			_broke = true
			return "%s %s: %d of %d bytes came; the rest resumes next time" % [fetch.name, chunk.file, maxi(size, 0),
				chunk.bytes]
		var problem: String = await _unpack(fetch, chunk, chunk_path, part)
		if not problem.is_empty():
			return problem
		DirAccess.remove_absolute(chunk_path)
		_progress_done += chunk.bytes
		_progress_part = ""
	_progress_part = ""
	if file_size(part) != fetch.bytes or await hash_of(part, fetch.file) != fetch.sha256:
		DirAccess.remove_absolute(part)
		return "%s %s: unpacked, its sha256 is not the one named; deleted" % [fetch.name, fetch.file]
	return _rename_checked(fetch, part, done)


func _unpack(fetch: LauncherPlan.Fetch, chunk: ReleaseManifest.Chunk, chunk_path: String, part: String) -> String:
	_disk_active = 0
	verifying.emit(fetch.file)
	var data: PackedByteArray = FileAccess.get_file_as_bytes(chunk_path)
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	var piece: int = CHUNK * HASH_CHUNKS_PER_FRAME
	for start: int in range(0, data.size(), piece):
		var end_at: int = mini(start + piece, data.size())
		context.update(data.slice(start, end_at))
		_disk_active = int(float(end_at) / float(maxi(1, data.size())) * float(chunk.raw_bytes) * 0.5)
		await LauncherSource.next_frame()
	if data.size() != chunk.bytes or context.finish().hex_encode() != chunk.sha256:
		_disk_active = 0
		DirAccess.remove_absolute(chunk_path)
		return "%s %s: its sha256 is not the one named; deleted" % [fetch.name, chunk.file]
	var raw: PackedByteArray = data.decompress(chunk.raw_bytes, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != chunk.raw_bytes:
		_disk_active = 0
		DirAccess.remove_absolute(chunk_path)
		return "%s %s: could not be unpacked to %d bytes; deleted" % [fetch.name, chunk.file, chunk.raw_bytes]
	var into: FileAccess = AtomicFile.open_part(part)
	if into == null:
		_disk_active = 0
		return "%s %s: could not be written to the disk" % [fetch.name, fetch.file]
	var stored: bool = into.store_buffer(raw) and into.get_error() == OK
	into.close()
	if not stored:
		_disk_active = 0
		AtomicFile.cut_part(part, file_size(part) - raw.size())
		return "%s %s: could not be written to the disk (full?)" % [fetch.name, fetch.file]
	_disk_done += chunk.raw_bytes
	_disk_active = 0
	await LauncherSource.next_frame()
	return ""


func _rename_checked(fetch: LauncherPlan.Fetch, part: String, done: String) -> String:
	var err: Error = DirAccess.rename_absolute(part, done)
	if err != OK:
		return "%s: could not be kept (%s)" % [fetch.file, error_string(err)]
	_say("fetched %s (%s)" % [fetch.file, fetch.version])
	return _keep(fetch, done)


func _keep(fetch: LauncherPlan.Fetch, done: String) -> String:
	if fetch.executable:
		var err: Error = FileAccess.set_unix_permissions(done, EXECUTABLE)
		if err != OK:
			return "%s: could not be made executable (%s)" % [fetch.file, error_string(err)]
	_have[fetch.sha256] = done
	return ""


## Takes .update/lock for this process; "" when taken, else why not (another launcher lives on it).
func _lock() -> String:
	var path: String = root.path_join(WORK).path_join(LOCK)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if FileAccess.file_exists(path):
		var holder: int = FileAccess.get_file_as_string(path).strip_edges().to_int()
		if holder > 0 and holder != OS.get_process_id() and process_named(holder, launcher_name):
			return "another launcher (process %d) is updating this folder; close it, then Retry" % holder
	var err: Error = AtomicFile.write_text(path, str(OS.get_process_id()))
	if err != OK:
		return "the install folder cannot be written (%s)" % error_string(err)
	return ""


## Two launchers that wrote the lock at once: after a frame the lock names the one that wrote last, and the other gives
## way (the 2026-12-01 review, F4). "" when this launcher holds it.
func _lock_settled() -> String:
	await LauncherSource.next_frame()
	await LauncherSource.next_frame()
	var holder: int = FileAccess.get_file_as_string(root.path_join(WORK).path_join(LOCK)).strip_edges().to_int()
	if holder > 0 and holder != OS.get_process_id() and process_named(holder, launcher_name):
		return "another launcher (process %d) is updating this folder; close it, then Retry" % holder
	return ""


static func process_named(pid: int, name: String) -> bool:
	if OS.has_feature("windows"):
		var image: String = windows_image(pid)
		return not image.is_empty() and (name.is_empty() or image == name.to_lower())
	var output: Array = []
	if OS.execute("ps", ["-o", "comm=", "-p", str(pid)], output) != 0:
		return false
	var comm: String = str(output[0]).strip_edges().get_file() if not output.is_empty() else ""
	return name.is_empty() or comm.is_empty() or name.begins_with(comm) or comm.begins_with(name)


## The executable name (lower case) of Windows process `pid` from the whole task list, "" when no process has that
## number or the list cannot be read. The list is read whole and searched here: tasklist's own filter
## (/FI "PID eq N") printed nothing under Wine even for a live process (FIX.760), which made a running game look gone.
static func windows_image(pid: int) -> String:
	var output: Array = []
	if OS.execute("tasklist", ["/NH", "/FO", "CSV"], output) != 0 or output.is_empty():
		return ""
	return image_in_task_list(str(output[0]), pid)


## The image name of `pid` in tasklist's CSV text (`"name.exe","1234","Console","1","15,940 K"` a line), "" if absent.
static func image_in_task_list(text: String, pid: int) -> String:
	for line: String in text.split("\n", false):
		var cells: PackedStringArray = line.strip_edges().trim_prefix("\"").trim_suffix("\"").split("\",\"")
		if cells.size() >= 2 and cells[1].strip_edges() == str(pid):
			return cells[0].strip_edges().to_lower()
	return ""


func _unlock() -> void:
	var path: String = root.path_join(WORK).path_join(LOCK)
	if FileAccess.get_file_as_string(path).strip_edges().to_int() == OS.get_process_id():
		DirAccess.remove_absolute(path)


## Files under the root's `folder` (relative to the root), recursively.
func _files_under(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var absolute: String = root.path_join(folder)
	if not DirAccess.dir_exists_absolute(absolute):
		return found
	for name: String in DirAccess.get_files_at(absolute):
		found.append(folder.path_join(name))
	for name: String in DirAccess.get_directories_at(absolute):
		found.append_array(_files_under(folder.path_join(name)))
	return found


func _remove_empty_folders(folder: String) -> void:
	var absolute: String = root.path_join(folder)
	if not DirAccess.dir_exists_absolute(absolute):
		return
	for name: String in DirAccess.get_directories_at(absolute):
		_remove_empty_folders(folder.path_join(name))
		DirAccess.remove_absolute(absolute.path_join(name))


func _say(line: String) -> void:
	said.append(line)
	print("launcher: " + line)
