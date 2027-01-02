class_name LauncherPlan
extends RefCounted

const BASE: String = "base"
const DELTA: String = "delta"
const ENGINE: String = "engine"
const LAUNCHER: String = "launcher"
## The name a manifest has in its source.
const MANIFEST: String = "manifest.json"


static func delta_manifest(platform: String) -> String:
	return "manifest-%s.json" % platform


## One file to fetch: where it comes from (`source`, under the name `remote`) and where it goes (`file`, relative to the
## install root), with the size and sha256 it must have.
class Fetch:
	extends RefCounted
	var name: String = ""
	var version: String = ""
	var source: String = BASE
	var remote: String = ""
	var file: String = ""
	var bytes: int = -1
	var sha256: String = ""
	## A file of the running program (the engine's or the launcher's): a new one restarts the launcher. The file in place
	## is renamed to .previous/ before the new one goes in, which Windows allows for a running executable.
	var running: bool = false
	## The file is made executable once checked (the engine's files off Windows: the manifest carries no file modes).
	var executable: bool = false
	var chunks: Array[ReleaseManifest.Chunk] = []
	var patch: Fetch = null

	func download_size() -> int:
		if patch != null:
			return patch.download_size()
		if chunks.is_empty():
			return bytes
		var total: int = 0
		for chunk: ReleaseManifest.Chunk in chunks:
			total += chunk.bytes
		return total

	func disk_size() -> int:
		if patch != null:
			return patch.disk_size() + bytes * 2
		if chunks.is_empty():
			return bytes
		return bytes * 2


var fetches: Array[Fetch] = []
## Entries whose installed copy stays.
var kept: PackedStringArray = []
## Installed files no entry names any more: removed after the switch.
var removed: PackedStringArray = []
## Reasons nothing can be installed (a bad base manifest, an entry without sums). Empty when the plan can run.
var problems: PackedStringArray = []
## What is said but does not stop the plan (a delta for another base).
var notes: PackedStringArray = []
## The engine or the launcher changes: the launcher starts itself again before it starts the game.
var restart: bool = false
## The installed manifest to write last.
var manifest: Dictionary = {}
## The remote release is the one the player went back from, or older than the newest installed (`older`): nothing is
## fetched or switched.
var held: bool = false
## The remote release's serial is below the newest this install took: not installed (rollback protection).
var older: bool = false
## The remote release's "What's new" text (the delta's when one is laid over the base, else the base's).
var release_notes: String = ""


## The plan to bring the install (`installed`, null when there is none) to the remote release. `size_of(file)` gives an
## installed file's size (relative to the install root), -1 when it is missing.
static func make(installed: ReleaseManifest, base: ReleaseManifest, delta: ReleaseManifest, platform: String,
		windows: bool, size_of: Callable) -> LauncherPlan:
	var plan := LauncherPlan.new()
	if base == null:
		plan.problems.append("no base manifest")
		return plan
	plan.problems.append_array(base.problems)
	if base.kind != "" and base.kind != BASE:
		plan.problems.append("the base release's manifest is of kind %s" % base.kind)
	var laid_over: ReleaseManifest = delta
	if delta != null and delta.kind != "" and delta.kind != DELTA:
		plan.notes.append("the delta's manifest is of kind %s: ignored" % delta.kind)
		laid_over = null
	elif delta != null and not delta.problems.is_empty():
		plan.notes.append_array(delta.problems)
		laid_over = null
	elif delta != null and delta.base != base.release:
		plan.notes.append("the delta %s is for base %s, the base is %s: ignored" % [delta.release, delta.base,
			base.release])
		laid_over = null
	elif delta != null and not delta.platforms.is_empty() and platform not in delta.platforms:
		plan.notes.append("the delta %s is for %s, not %s: ignored" % [delta.release, ", ".join(delta.platforms),
			platform])
		laid_over = null
	var chosen: Array[ReleaseManifest.Entry] = []
	var source_of: Dictionary[String, String] = {}
	for entry: ReleaseManifest.Entry in base.entries:
		var newer: ReleaseManifest.Entry = laid_over.entry(entry.name) if laid_over != null else null
		chosen.append(newer if newer != null else entry)
		source_of[entry.name] = DELTA if newer != null else BASE
	if laid_over != null:
		for entry: ReleaseManifest.Entry in laid_over.entries:
			if not source_of.has(entry.name):
				chosen.append(entry)
				source_of[entry.name] = DELTA
	var packs: Array[Dictionary] = []
	var named: Dictionary[String, bool] = {}
	var remote_sums: Dictionary[String, String] = {}
	var engine_found: bool = false
	for entry: ReleaseManifest.Entry in chosen:
		if not is_for(entry.name, base.platform, platform):
			continue
		if not has_sums(entry):
			plan.problems.append("%s %s: a file without its size or sha256" % [entry.name, entry.version])
			continue
		var unsafe: PackedStringArray = []
		for part: ReleaseManifest.Part in entry.parts:
			if not safe_path(part.file):
				unsafe.append(part.file)
		var remotes: Array[ReleaseManifest.Part] = []
		remotes.assign(entry.parts)
		var patch: ReleaseManifest.Part = entry.patch
		if patch != null and not (part_has_sums(patch) and safe_path(patch.file) and not "/" in patch.file):
			plan.notes.append("%s %s: its unpacking instructions are not usable: fetched whole" % [entry.name,
				entry.version])
			patch = null
		if patch != null:
			remotes.append(patch)
		for part: ReleaseManifest.Part in remotes:
			var flats: Dictionary[String, String] = {part.file.get_file(): part.sha256}
			for chunk: ReleaseManifest.Chunk in part.chunks:
				flats[chunk.file] = chunk.sha256
			for flat: String in flats:
				if remote_sums.has(flat) and remote_sums[flat] != flats[flat]:
					plan.problems.append("%s: two files named %s with different sums (sources are flat)" % [
						entry.name, flat])
				remote_sums[flat] = flats[flat]
		if not unsafe.is_empty():
			plan.problems.append("%s %s: unsafe file paths %s" % [entry.name, entry.version, ", ".join(unsafe)])
			continue
		engine_found = engine_found or is_engine(entry.name)
		packs.append(entry.raw)
		for part: ReleaseManifest.Part in entry.parts:
			named[part.file] = true
		var old: ReleaseManifest.Entry = installed.entry(entry.name) if installed != null else null
		var changed: bool = old == null or old.version != entry.version
		var running: bool = is_running_program(entry.name)
		var any: bool = false
		for part: ReleaseManifest.Part in entry.parts:
			var size: int = size_of.call(part.file)
			if not changed and size == part.bytes:
				continue
			var fetch: Fetch = _fetch_of(entry, part, source_of[entry.name], part.file)
			if patch != null and size >= 0:
				fetch.patch = _fetch_of(entry, patch, source_of[entry.name],
					part.file.get_base_dir().path_join(patch.file))
			fetch.running = running
			fetch.executable = is_engine(entry.name) and not windows
			plan.fetches.append(fetch)
			any = true
		if any:
			plan.restart = plan.restart or running
		else:
			plan.kept.append(entry.name)
	if not engine_found:
		plan.problems.append("the release %s has no engine for %s" % [base.release, platform])
	if installed != null:
		for entry: ReleaseManifest.Entry in installed.entries:
			for part: ReleaseManifest.Part in entry.parts:
				if not named.has(part.file) and part.file not in plan.removed and safe_path(part.file):
					plan.removed.append(part.file)
	plan.release_notes = laid_over.notes if laid_over != null else base.notes
	var release: String = laid_over.release if laid_over != null else base.release
	var serial: int = laid_over.serial if laid_over != null else base.serial
	var floor: int = maxi(installed.newest, installed.serial) if installed != null else 0
	plan.manifest = {"schema": ReleaseManifest.SCHEMA, "release": release, "base": base.release, "platform": platform,
		"serial": serial, "newest": maxi(floor, serial), "packs": packs}
	if not plan.release_notes.is_empty():
		plan.manifest["notes"] = plan.release_notes
	if serial < floor:
		plan.held = true
		plan.older = true
		plan.fetches.clear()
		plan.removed.clear()
		plan.restart = false
		plan.notes.append("the server offers release %s (serial %d), older than the newest this install took (serial "
			% [release, serial] + "%d): staying on %s" % [floor, installed.release])
	elif installed != null and not installed.held.is_empty() and installed.held == release:
		plan.held = true
		plan.fetches.clear()
		plan.removed.clear()
		plan.restart = false
		plan.notes.append("staying on %s: you went back from %s; a newer release will be installed" % [
			installed.release, release])
	return plan


static func _fetch_of(entry: ReleaseManifest.Entry, part: ReleaseManifest.Part, source: String, file: String) -> Fetch:
	var fetch := Fetch.new()
	fetch.name = entry.name
	fetch.version = entry.version
	fetch.source = source
	fetch.remote = part.file.get_file()
	fetch.file = file
	fetch.bytes = part.bytes
	fetch.sha256 = part.sha256
	fetch.chunks = part.chunks
	return fetch


## The most a chunk may unpack to (it is unpacked in memory): 256 MiB; compress.py writes 64 MiB.
const MAX_CHUNK: int = 1 << 28


## The launcher's own files, which no entry may name (compared lower-case).
const OWN_FILES: PackedStringArray = ["launcher.cfg", "launcher-settings.cfg", "packs/manifest.json"]


## A file path the install may write: relative, inside the root, not in the launcher's own folders or files. Windows
## folds case and drops a trailing dot or space from a name, so no piece may end in one and the launcher's folders and
## files are compared lower-case (the 2026-12-01 launcher review, F14).
static func safe_path(file: String) -> bool:
	if file.is_empty() or file.is_absolute_path() or file.begins_with("/") or "\\" in file or ":" in file:
		return false
	for piece: String in file.split("/"):
		if piece.is_empty() or piece.ends_with(".") or piece.ends_with(" "):
			return false
	var lower: String = file.to_lower()
	var top: String = lower.get_slice("/", 0)
	return top != ".previous" and not top.begins_with(".update") and lower not in OWN_FILES


## Whether an entry belongs on this platform: every pack does; an engine only when it is this platform's
## ("engine-<platform>", or "engine" in a manifest made for this platform or for none).
static func is_for(name: String, manifest_platform: String, platform: String) -> bool:
	if name == ENGINE:
		return manifest_platform.is_empty() or manifest_platform == platform
	if name.begins_with(ENGINE + "-"):
		return name == ENGINE + "-" + platform
	return true


static func has_sums(entry: ReleaseManifest.Entry) -> bool:
	return not entry.parts.is_empty() and entry.parts.all(part_has_sums)


static func part_has_sums(part: ReleaseManifest.Part) -> bool:
	if part.file.is_empty() or part.bytes < 0 or part.sha256.is_empty():
		return false
	if part.chunks.is_empty():
		return true
	var unpacked: int = 0
	for chunk: ReleaseManifest.Chunk in part.chunks:
		if chunk.file.is_empty() or "/" in chunk.file or "\\" in chunk.file or chunk.bytes < 0 \
				or chunk.sha256.is_empty() or chunk.raw_bytes < 0 or chunk.raw_bytes > MAX_CHUNK:
			return false
		unpacked += chunk.raw_bytes
	return unpacked == part.bytes


## The engine's entry (its executables and libraries), of any platform.
static func is_engine(name: String) -> bool:
	return name == ENGINE or name.begins_with(ENGINE + "-")


## The engine's and the launcher's files are the program the launcher runs in.
static func is_running_program(name: String) -> bool:
	return is_engine(name) or name == LAUNCHER


func download_bytes() -> int:
	var total: int = 0
	for fetch: Fetch in fetches:
		total += fetch.download_size()
	return total


func disk_bytes() -> int:
	var total: int = 0
	for fetch: Fetch in fetches:
		total += fetch.disk_size()
	return total
