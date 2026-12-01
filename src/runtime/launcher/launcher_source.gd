class_name LauncherSource
extends RefCounted

# Where the launcher's files come from (FEAT.424): the base release, or the delta. A source names a file by its plain
# name (GitHub release assets and the R2 delta are flat), not by its path in the install. Two kinds: a folder
# (LauncherFolderSource: tests and offline installs) and HTTP (LauncherHttpSource). Callers await both methods.
#
# A read tells "not there" (THERE / MISSING: a 404, no such file) from "could not be read" (FAILED: no connection, a
# server error, a body over the cap), so that a delta that does not answer is never taken for "no delta" (slice 3).

enum Found { THERE, MISSING, FAILED }

## A manifest (or its signature) is small: a body over this is refused (FAILED).
const CAP: int = 1 << 20


## What a read gave.
class Reply:
	extends RefCounted
	var found: Found = Found.FAILED
	var body := PackedByteArray()
	## Why it failed, for the log and the window.
	var why: String = ""

	static func of(what: Found, bytes: PackedByteArray = PackedByteArray(), reason: String = "") -> Reply:
		var reply := Reply.new()
		reply.found = what
		reply.body = bytes
		reply.why = reason
		return reply


## A small file whole (a manifest, a signature), at most `cap` bytes.
func read(_remote: String, _cap: int = CAP) -> Reply:
	return Reply.of(Found.FAILED, PackedByteArray(), "no source")


## Adds the remote file to `part` from the part's current length (a broken download resumes) until the source has sent
## all of it. OK only then; a short part stays for the next run. ERR_FILE_CANT_WRITE when the part could not be written
## (the disk full), ERR_FILE_NOT_FOUND when the source does not have the file. The caller checks size and sha256.
func fetch(_remote: String, _part: String) -> Error:
	return ERR_UNAVAILABLE


## What this source is, for the log.
func describe() -> String:
	return "no source"


## Waits one frame (or 10 ms without a tree), so that long work keeps the window drawing.
static func next_frame() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null:
		await tree.process_frame
	else:
		OS.delay_msec(10)
