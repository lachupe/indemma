# tier: fast
extends "res://tests/test_support.gd"

# The launcher fetches a release's files as zstd chunks (FEAT.424 slice 4). The chunks are made by the release's own
# tool (tools/release/compress.py, the zstd command line), so this also proves Godot's decoder reads its frames: a fresh
# install from a folder that holds only the chunks gives every file whole; a download that breaks inside a chunk
# resumes that chunk next time and keeps the chunks already unpacked; a file part with a half-added chunk is cut back
# and finished; a chunk with the wrong sha256 is refused and deleted, the install untouched; the plan counts the
# chunks' bytes as its download, the free-space check the chunks plus the unpacked bytes; chunks whose unpacked sizes
# do not add up to the file's are a problem of the plan. Skipped where python3 or zstd is missing.
#
#   ./run.sh --headless --script tests/launcher_chunks_smoke.gd

const PLATFORM: String = "linux.x86_64"
const CHUNK_BYTES: int = 1000

var failed: bool = false
var key: CryptoKey = null


func run() -> void:
	var probe: Array = []
	if OS.execute("python3", ["-c", "import shutil,sys; sys.exit(0 if shutil.which('zstd') else 1)"], probe) != 0:
		skip("python3 or zstd is not on this machine")
		return
	key = Crypto.new().generate_rsa(2048)
	plans_chunks()
	await installs_from_chunks()
	print("launcher_chunks_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


## Bytes of a text that compresses but not to nothing: `n` bytes.
func body(seed: String, n: int) -> String:
	var text: String = ""
	var i: int = 0
	while text.length() < n:
		text += "%s %d %s;" % [seed, i, str(i * 7919 % 1009)]
		i += 1
	return text.left(n)


func write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	out.store_string(text)
	out.close()


## Builds release `name` from `files` (install path to text) with compress.py, then lays it out flat in `flat` as a
## source holds it: the signed manifest and the chunks only (no whole file, so every file must come from its chunks).
## Returns the manifest's data.
func release(build: String, flat: String, name: String, serial: int, files: Dictionary) -> Dictionary:
	var packs: Array = []
	for file: String in files:
		write(build.path_join(file), files[file])
		var pack: String = {"indemma.x86_64": "engine-" + PLATFORM, "indemma.pck": "code"}.get(file,
			file.get_file().get_basename())
		packs.append({"name": pack, "version": "%s-%s" % [pack, name], "file": file, "format": 1,
			"bytes": (files[file] as String).length(), "sha256": LauncherInstaller.sha256_of(build.path_join(file))})
	var manifest_path: String = build.path_join("packs/manifest.json")
	write(manifest_path, JSON.stringify({"schema": 1, "release": name, "kind": "base", "serial": serial,
		"platform": PLATFORM, "packs": packs}))
	var output: Array = []
	var tool: String = ProjectSettings.globalize_path("res://tools/release/compress.py")
	var code: int = OS.execute("python3", [tool, ProjectSettings.globalize_path(build), "--level", "3", "--jobs", "2",
		"--chunk-bytes", str(CHUNK_BYTES)], output, true)
	check_eq(code, 0, "compress.py ran: %s" % str(output))
	var text: String = FileAccess.get_file_as_string(manifest_path)
	DirAccess.make_dir_recursive_absolute(flat)
	write(flat.path_join(LauncherPlan.MANIFEST), text)
	var signature: FileAccess = FileAccess.open(flat.path_join(LauncherPlan.MANIFEST + LauncherSignature.SUFFIX),
		FileAccess.WRITE)
	signature.store_buffer(LauncherSignature.sign(text.to_utf8_buffer(), key))
	signature.close()
	for chunk: String in DirAccess.get_files_at(build.path_join("chunks")):
		DirAccess.copy_absolute(build.path_join("chunks").path_join(chunk), flat.path_join(chunk))
	return JSON.parse_string(text)


func installer_of(install: String) -> LauncherInstaller:
	var made := LauncherInstaller.new(install)
	made.keys = [key]
	made.signature_retry_s = 0.0
	return made


func plans_chunks() -> void:
	var data: Dictionary = {"schema": 1, "release": "r1", "platform": PLATFORM, "packs": [
		{"name": "engine-" + PLATFORM, "version": "e1", "file": "indemma.x86_64", "bytes": 10, "sha256": "a",
			"chunks": [{"file": "indemma.x86_64.aaaa.zst.0", "bytes": 4, "sha256": "c0", "raw_bytes": 6},
				{"file": "indemma.x86_64.aaaa.zst.1", "bytes": 3, "sha256": "c1", "raw_bytes": 4}]},
		{"name": "props", "version": "p1", "file": "packs/props.pck", "bytes": 10, "sha256": "b",
			"chunks": [{"file": "props.pck.bbbb.zst.0", "bytes": 4, "sha256": "c2", "raw_bytes": 9}]}]}
	var plan: LauncherPlan = LauncherPlan.make(null, ReleaseManifest.parse(JSON.stringify(data)), null, PLATFORM,
		false, func(_file: String) -> int: return -1)
	check(plan.problems.size() == 1 and "props" in plan.problems[0],
		"chunks that do not add up to the file are a problem: %s" % "; ".join(plan.problems))
	(data["packs"][1]["chunks"] as Array)[0]["raw_bytes"] = 10
	plan = LauncherPlan.make(null, ReleaseManifest.parse(JSON.stringify(data)), null, PLATFORM, false,
		func(_file: String) -> int: return -1)
	check(plan.problems.is_empty(), "chunks that add up plan: %s" % "; ".join(plan.problems))
	check_eq(plan.download_bytes(), 11, "the download is the chunks' bytes")
	check_eq(plan.disk_bytes(), 40, "the disk work is unpacking plus checking each chunked file")
	check_eq(plan.fetches[0].chunks.size(), 2, "a fetch carries its chunks")
	var installer := LauncherInstaller.new(test_path("launcher-chunks-room"))
	check_eq(installer.room_for(plan.fetches[0]), 7 + 10, "room: the chunks to come plus the unpacked bytes")
	(data["packs"][1]["chunks"] as Array)[0]["file"] = "indemma.x86_64.aaaa.zst.0"
	plan = LauncherPlan.make(null, ReleaseManifest.parse(JSON.stringify(data)), null, PLATFORM, false,
		func(_file: String) -> int: return -1)
	check(not plan.problems.is_empty(), "two chunks of one flat name with different sums are a problem")


func installs_from_chunks() -> void:
	var build: String = ProjectSettings.globalize_path(test_path("launcher-chunks-build"))
	var flat: String = test_path("launcher-chunks-r1")
	var install: String = test_path("launcher-chunks-install")
	var props: String = body("props", 3500)
	var files: Dictionary = {"indemma.x86_64": body("engine", 1200), "indemma.pck": body("code", 400),
		"packs/props.pck": props}
	var data: Dictionary = release(build, flat, "r1", 100, files)
	var props_chunks: Array = (data["packs"] as Array).filter(func(e: Dictionary) -> bool: return e["name"] == "props"
		)[0]["chunks"]
	check_eq(props_chunks.size(), 4, "compress.py cut the props pack into four chunks")

	# A break inside the third chunk of props: two chunks unpacked stay, the third's part waits.
	var broken := LauncherFolderSource.new(flat)
	broken.stop_after = 100
	var installer: LauncherInstaller = installer_of(install)
	var tries: int = 0
	var result: LauncherInstaller.Result = null
	while tries < 200:
		tries += 1
		result = await installer.install(broken, null, PLATFORM, false)
		if result.ok:
			break
		check(result.broken, "a break is said as broken: %s" % "; ".join(result.refused))
	check(result != null and result.ok, "the install finishes chunk by chunk across broken runs (%d runs)" % tries)
	check(tries > 1, "it needed several runs (the source breaks every 100 bytes)")
	check(broken.resumed_from.values().any(func(at: int) -> bool: return at > 0), "a chunk resumed where it broke")
	for file: String in files:
		check_eq(FileAccess.get_file_as_string(install.path_join(file)), files[file], "%s is whole" % file)
	check(not DirAccess.dir_exists_absolute(install.path_join(LauncherInstaller.WORK).path_join("packs")) or
		DirAccess.get_files_at(install.path_join(LauncherInstaller.WORK).path_join("packs")).is_empty(),
		"no chunk part is left")

	# Release two: props changed. A half-added chunk in the file's part is cut back; a bad chunk is refused.
	var props2: String = body("props two", 3500)
	var flat2: String = test_path("launcher-chunks-r2")
	var build2: String = ProjectSettings.globalize_path(test_path("launcher-chunks-build2"))
	files["packs/props.pck"] = props2
	var data2: Dictionary = release(build2, flat2, "r2", 200, files)
	var entry: Dictionary = (data2["packs"] as Array).filter(func(e: Dictionary) -> bool: return e["name"] == "props")[0]
	var fetch := LauncherPlan.Fetch.new()
	fetch.file = "packs/props.pck"
	fetch.sha256 = entry["sha256"]
	var part: String = install.path_join(LauncherInstaller.staged(fetch)) + LauncherInstaller.PART
	write(part, props2.left(CHUNK_BYTES + 123))  # chunk 0 whole, then a tail of chunk 1 half added
	var first_chunk: String = flat2.path_join((entry["chunks"] as Array)[1]["file"])
	var good: PackedByteArray = FileAccess.get_file_as_bytes(first_chunk)
	var bad: PackedByteArray = good.duplicate()
	bad[bad.size() - 1] = bad[bad.size() - 1] ^ 0xff
	var out: FileAccess = FileAccess.open(first_chunk, FileAccess.WRITE)
	out.store_buffer(bad)
	out.close()
	result = await installer.install(LauncherFolderSource.new(flat2), null, PLATFORM, false)
	check(not result.ok and "sha256" in "; ".join(result.refused), "a bad chunk is refused: %s" % "; ".join(
		result.refused))
	check_eq(FileAccess.get_file_as_string(install.path_join("packs/props.pck")), props, "the installed pack stays")
	check_eq(LauncherInstaller.file_size(part), CHUNK_BYTES, "the half-added tail was cut back to the whole chunk")
	out = FileAccess.open(first_chunk, FileAccess.WRITE)
	out.store_buffer(good)
	out.close()
	result = await installer.install(LauncherFolderSource.new(flat2), null, PLATFORM, false)
	check(result.ok, "with the good chunk it finishes: %s" % "; ".join(result.refused))
	check_eq(FileAccess.get_file_as_string(install.path_join("packs/props.pck")), props2, "props is release two's")
	check_eq(ReleaseManifest.read(install).release, "r2", "the installed manifest names release two")
