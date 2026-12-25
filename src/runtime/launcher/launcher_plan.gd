class_name LauncherPlan
extends RefCounted

# What the launcher fetches, from where, and what it writes (FEAT.424, ADRs 0177 and 0193). Pure: it reads manifests and
# file sizes and touches no file and no network, so tests/launcher_install_smoke.gd tests it as it is.
#
# A release is a base (every pack, on the game's GitHub Releases) plus at most one delta (only the entries that differ
# from that base, cumulative, on R2). The remote release is the base's entries with the delta's laid over them by name;
# a delta made for another base is ignored and said. An entry is fetched when the installed one has another version, or
# when one of its files is missing or has the wrong size (a repair); otherwise it is kept. An engine for another
# platform is left out. The engine and the launcher are the running program: their files are replaced as the others
# are (every replaced file is renamed to .previous/ first, which Windows allows for a running executable); the new copy
# runs from the next start (`restart`). What the installed manifest will say is `manifest`,
# written by the installer last.
#
# Slice 3: a file path that could leave the install root (absolute, `..`, a backslash, a drive colon) or reach the
# launcher's own folders (`.update`, `.previous`) is a problem of the plan, as is a release with no engine for this
# platform and two files that share one flat remote name with different sums (sources are flat). An installed
# manifest that holds a release back (`held`: the player went back from it) plans nothing while that release is the
# remote one.
#
# Rollback protection (the 2026-12-01 launcher review, F1): every published manifest carries a signed `serial` that only
# grows and its `kind` (base or delta). The installed manifest keeps `newest`, the highest serial it ever took (Go back
# keeps it too). A remote release below it (an older signed release served again, or the base alone while a newer delta
# is installed and the delta's host answers "not there") is not installed: the plan is held on the installed release
# (`older`), and the player plays what is there. A base manifest of kind delta is a problem; a delta of kind base is
# ignored. Manifests made before the serial count as serial 0.
#
# Slice 4: a file listed with zstd `chunks` is fetched as those chunks (Fetch.chunks; the installer unpacks them into
# the file); its download is the chunks' bytes. A chunk without its name, size, sha256 or unpacked size, or chunks whose
# unpacked sizes do not add up to the file's, make the entry a problem; chunk names count as flat names too.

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
	## The file's zstd chunks, fetched one by one and unpacked into it (slice 4); empty: the file is fetched as it is.
	var chunks: Array[ReleaseManifest.Chunk] = []

	func download_size() -> int:
		if chunks.is_empty():
			return bytes
		var total: int = 0
		for chunk: ReleaseManifest.Chunk in chunks:
			total += chunk.bytes
		return total

	func disk_size() -> int:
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
			if not changed and size_of.call(part.file) == part.bytes:
				continue
			var fetch := Fetch.new()
			fetch.name = entry.name
			fetch.version = entry.version
			fetch.source = source_of[entry.name]
			fetch.remote = part.file.get_file()
			fetch.file = part.file
			fetch.bytes = part.bytes
			fetch.sha256 = part.sha256
			fetch.running = running
			fetch.executable = is_engine(entry.name) and not windows
			fetch.chunks = part.chunks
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


## Every file of the entry names its size and sha256, and each of its chunks its name, size, sha256 and unpacked size,
## the unpacked sizes adding up to the file's.
static func has_sums(entry: ReleaseManifest.Entry) -> bool:
	if entry.parts.is_empty():
		return false
	for part: ReleaseManifest.Part in entry.parts:
		if part.file.is_empty() or part.bytes < 0 or part.sha256.is_empty():
			return false
		if part.chunks.is_empty():
			continue
		var unpacked: int = 0
		for chunk: ReleaseManifest.Chunk in part.chunks:
			if chunk.file.is_empty() or "/" in chunk.file or "\\" in chunk.file or chunk.bytes < 0 \
					or chunk.sha256.is_empty() or chunk.raw_bytes < 0 or chunk.raw_bytes > MAX_CHUNK:
				return false
			unpacked += chunk.raw_bytes
		if unpacked != part.bytes:
			return false
	return true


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
