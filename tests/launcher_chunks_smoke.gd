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
const WORLD: String = "packs/world.pck"
const WRITE_PACK: String = "import json, sys; sys.path.insert(0, sys.argv[1]); import packer; files = json.load(open(sys.argv[2])); " \
	+ "packer.write_pck(sys.argv[3], (4, 7, 2), [packer.Entry(path, files[path].encode()) for path in files])"
const MAKE_DELTA: String = "import sys; sys.path.insert(0, sys.argv[1]); import delta; " \
	+ "delta.make(*sys.argv[2:6], sign_it=False, level=3, jobs=2, chunk=int(sys.argv[6]), say=lambda line: None)"

var failed: bool = false
var key: CryptoKey = null
var base_flat: String = ""


func run() -> void:
	var probe: Array = []
	if OS.execute("python3", ["-c", "import shutil,sys; sys.exit(0 if shutil.which('zstd') else 1)"], probe) != 0:
		skip("python3 or zstd is not on this machine")
		return
	key = Crypto.new().generate_rsa(2048)
	plans_chunks()
	plans_instructions()
	await installs_from_chunks()
	await rebuilds_packs()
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


func release(build: String, flat: String, name: String, serial: int, files: Dictionary) -> Dictionary:
	var packs: Array = []
	for file: String in files:
		if files[file] is Dictionary:
			write_pack(build.path_join(file), files[file])
		else:
			write(build.path_join(file), files[file])
		var pack: String = {"indemma.x86_64": "engine-" + PLATFORM, "indemma.pck": "code"}.get(file,
			file.get_file().get_basename())
		packs.append({"name": pack, "version": "%s-%s" % [pack, name], "file": file, "format": 1,
			"bytes": LauncherInstaller.file_size(build.path_join(file)), "sha256": LauncherInstaller.sha256_of(build.path_join(file))})
	var manifest_path: String = build.path_join("packs/manifest.json")
	write(manifest_path, JSON.stringify({"schema": 1, "release": name, "kind": "base", "serial": serial,
		"platform": PLATFORM, "packs": packs}))
	var output: Array = []
	var tool: String = ProjectSettings.globalize_path("res://tools/release/compress.py")
	var code: int = OS.execute("python3", [tool, ProjectSettings.globalize_path(build), "--level", "3", "--jobs", "2",
		"--chunk-bytes", str(CHUNK_BYTES)], output, true)
	check_eq(code, 0, "compress.py ran: %s" % str(output))
	var text: String = FileAccess.get_file_as_string(manifest_path)
	write_signed(flat.path_join(LauncherPlan.MANIFEST), text)
	for chunk: String in DirAccess.get_files_at(build.path_join("chunks")):
		DirAccess.copy_absolute(build.path_join("chunks").path_join(chunk), flat.path_join(chunk))
	return JSON.parse_string(text)


func write_signed(path: String, text: String) -> void:
	write(path, text)
	write_bytes(path + LauncherSignature.SUFFIX, LauncherSignature.sign(text.to_utf8_buffer(), key))


func write_bytes(path: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	out.store_buffer(bytes)
	out.close()


func python(arguments: PackedStringArray, what: String) -> void:
	var output: Array = []
	check_eq(OS.execute("python3", arguments, output, true), 0, "%s: %s" % [what, str(output)])


func release_tools() -> String:
	return ProjectSettings.globalize_path("res://tools/release")


func write_pack(path: String, files: Dictionary) -> void:
	var listed: String = path + ".json"
	write(listed, JSON.stringify(files, "", false))
	python(["-c", WRITE_PACK, release_tools(), ProjectSettings.globalize_path(listed),
		ProjectSettings.globalize_path(path)], "packer.py wrote a pack")
	DirAccess.remove_absolute(listed)


func world_release(name: String, serial: int, world: Dictionary) -> String:
	var build: String = ProjectSettings.globalize_path(test_path("launcher-rebuild-build-" + name))
	release(build, test_path("launcher-rebuild-flat-" + name), name, serial, {"indemma.x86_64": body("engine", 600),
		"indemma.pck": body("code", 300), WORLD: world})
	return build


func world_delta(base_build: String, new_build: String) -> String:
	var flat: String = ProjectSettings.globalize_path(test_path(new_build.get_file() + "-delta"))
	python(["-c", MAKE_DELTA, release_tools(), base_build.path_join(ReleaseManifest.PATH),
		new_build.path_join(ReleaseManifest.PATH), new_build.path_join("chunks"), flat, str(CHUNK_BYTES)],
		"delta.py made a delta")
	var manifest: String = flat.path_join(LauncherPlan.delta_manifest(PLATFORM))
	write_signed(manifest, FileAccess.get_file_as_string(manifest))
	check(world_entry(flat).patch != null, "the delta carries the world pack's unpacking instructions")
	return flat


func world_entry(flat: String) -> ReleaseManifest.Entry:
	return ReleaseManifest.parse(FileAccess.get_file_as_string(flat.path_join(
		LauncherPlan.delta_manifest(PLATFORM)))).entry("world")


func instructions_of(base_build: String, new_build: String) -> PackedByteArray:
	var path: String = ProjectSettings.globalize_path(test_path(new_build.get_file() + ".patch"))
	python([release_tools().path_join("patch.py"), "make", base_build.path_join(WORLD), new_build.path_join(WORLD), path],
		"patch.py made instructions")
	return FileAccess.get_file_as_bytes(path)


func offer_instructions(delta: String, name: String, instructions: PackedByteArray) -> String:
	var flat: String = test_path("launcher-rebuild-offer-" + name)
	DirAccess.make_dir_recursive_absolute(flat)
	for file: String in DirAccess.get_files_at(delta):
		DirAccess.copy_absolute(delta.path_join(file), flat.path_join(file))
	var remote: String = "world.pck.patch"
	write_bytes(flat.path_join(remote), instructions)
	var manifest: String = flat.path_join(LauncherPlan.delta_manifest(PLATFORM))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest))
	for pack: Dictionary in data["packs"]:
		if pack["name"] == "world":
			pack["patch"] = {"file": remote, "bytes": instructions.size(),
				"sha256": LauncherInstaller.sha256_of(flat.path_join(remote))}
	write_signed(manifest, JSON.stringify(data))
	return flat


func base_install(name: String) -> String:
	var install: String = test_path("launcher-rebuild-install-" + name)
	var result: LauncherInstaller.Result = await installer_of(install).install(LauncherFolderSource.new(base_flat), null,
		PLATFORM, false)
	check(result.ok, "%s: the base installs: %s" % [name, "; ".join(result.refused)])
	return install


func update(install: String, delta: String, rebuilt: bool, why: String, what: String) -> Array[String]:
	var source := LauncherFolderSource.new(delta)
	var installer: LauncherInstaller = installer_of(install)
	var result: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base_flat), source, PLATFORM,
		false)
	check(result.ok, "%s: it installs: %s" % [what, "; ".join(result.refused)])
	check_eq(LauncherInstaller.sha256_of(install.path_join(WORLD)), world_entry(delta).sha256,
		"%s: the installed pack is the release's" % what)
	check_eq(ReleaseManifest.read(install).entry("world").sha256, world_entry(delta).sha256,
		"%s: the installed manifest names it" % what)
	var fetched: Array[String] = []
	fetched.assign(source.resumed_from.keys())
	check_eq(fetched.any(func(file: String) -> bool: return not file.begins_with("world.pck.patch")), not rebuilt,
		"%s: the whole pack is fetched only when it cannot be rebuilt: %s" % [what, str(fetched)])
	var said: String = "; ".join(installer.said)
	check_eq("fetching it whole" in said, not why.is_empty(), "%s: a whole download for a rebuild is said: %s" % [
		what, said])
	if not why.is_empty():
		check(why in said, "%s: the log says why (%s): %s" % [what, why, said])
	check_eq("rebuilt %s (" % WORLD in said, rebuilt, "%s: the log says a rebuilt pack is rebuilt: %s" % [what, said])
	check_eq("fetched %s (" % WORLD in said, not rebuilt, "%s: the log says a whole one is fetched: %s" % [what, said])
	check_eq(installer.progress_in_file(), result.plan.download_bytes(), "%s: every byte of the download is counted" % what)
	check_eq(installer.disk_progress_in_file(), result.plan.disk_bytes(), "%s: every byte of disk work is counted" % what)
	var work: String = install.path_join(LauncherInstaller.WORK).path_join("packs")
	check(not DirAccess.dir_exists_absolute(work) or DirAccess.get_files_at(work).is_empty(),
		"%s: nothing is left in the work folder" % what)
	return fetched


func rebuilds_packs() -> void:
	var world: Dictionary = {"a/kept.scn": body("kept", 3000), "a/changed.scn": body("one", 700), "b/empty.txt": "",
		"b/gone.res": body("gone", 400), "z/last.bin": body("last", 2501)}
	var two: Dictionary = world.duplicate()
	two["a/changed.scn"] = body("two", 900)
	two["b/added.res"] = body("added", 333)
	two.erase("b/gone.res")
	var three: Dictionary = two.duplicate()
	three["a/changed.scn"] = body("three", 650)
	var returned: Dictionary = two.duplicate()
	returned["a/changed.scn"] = world["a/changed.scn"]
	var build_one: String = world_release("w1", 100, world)
	base_flat = test_path("launcher-rebuild-flat-w1")
	var build_two: String = world_release("w2", 200, two)
	var delta_two: String = world_delta(build_one, build_two)
	var delta_three: String = world_delta(build_one, world_release("w3", 300, three))
	var delta_returned: String = world_delta(build_one, world_release("w4", 400, returned))
	var base_sum: String = LauncherInstaller.sha256_of(build_one.path_join(WORLD))

	var install: String = await base_install("chain")
	var fetched: Array[String] = await update(install, delta_two, true, "", "from the base")
	check(not fetched.is_empty(), "the instructions were fetched")
	var installer: LauncherInstaller = installer_of(install)
	check_eq(installer.go_back(), "", "Go back works after a rebuild")
	check_eq(LauncherInstaller.sha256_of(install.path_join(WORLD)), base_sum, "and gives the base's pack back")
	await update(install, delta_three, true, "", "from the base after Go back")
	install = await base_install("earlier")
	await update(install, delta_two, true, "", "from the base again")
	await update(install, delta_three, true, "", "from an earlier delta")
	install = await base_install("returned")
	await update(install, delta_returned, true, "", "an entry the base holds")
	install = await base_install("missing")
	await update(install, delta_two, true, "", "before an entry returns to the base's bytes")
	await update(install, delta_returned, false, "not in the installed pack", "an entry only the base held")

	install = await base_install("gone")
	DirAccess.remove_absolute(install.path_join(WORLD))
	await update(install, delta_two, false, "", "no installed pack")
	var good: PackedByteArray = FileAccess.get_file_as_bytes(build_one.path_join(WORLD))
	install = await base_install("foreign")
	write_bytes(install.path_join(WORLD), body("not a pack", good.size()).to_utf8_buffer())
	fetched = await update(install, delta_two, false, "not a Godot pack", "a foreign file")
	check(not fetched.any(func(file: String) -> bool: return file.begins_with("world.pck.patch")),
		"no instructions are fetched for a pack that does not read")
	install = await base_install("cut")
	write_bytes(install.path_join(WORLD), good.slice(0, good.size() >> 1))
	await update(install, delta_two, false, "no directory", "a pack cut in half")
	install = await base_install("cut-directory")
	write_bytes(install.path_join(WORLD), good.slice(0, good.size() - 10))
	await update(install, delta_two, false, "cut short", "a pack whose directory is cut")
	install = await base_install("damaged")
	var damaged: PackedByteArray = good.duplicate()
	var inside: int = damaged.decode_u64(24) + 20
	damaged[inside] = damaged[inside] ^ 0xff
	write_bytes(install.path_join(WORLD), damaged)
	await update(install, delta_two, false, "sha256 is not the one named", "a damaged entry")

	var instructions: PackedByteArray = instructions_of(build_one, build_two)
	install = await base_install("plain")
	await update(install, offer_instructions(delta_two, "plain", instructions), true, "", "instructions without chunks")
	var newer: PackedByteArray = instructions.duplicate()
	newer.encode_u32(4, LauncherRebuild.VERSION + 1)
	install = await base_install("newer")
	await update(install, offer_instructions(delta_two, "newer", newer), false, "of version", "an unknown version")
	var strange: PackedByteArray = instructions.duplicate()
	strange[0] = strange[0] ^ 0xff
	install = await base_install("strange")
	await update(install, offer_instructions(delta_two, "strange", strange), false, "not unpacking instructions",
		"a bad magic")
	await refuses_damaged_bounds(delta_two, instructions)
	await rechecks_room(delta_two, damaged)
	await resumes_rebuilds(delta_two, instructions)


func refuses_damaged_bounds(delta: String, instructions: PackedByteArray) -> void:
	var pack: int = instructions.decode_u64(8)
	var head: int = instructions.decode_u64(16)
	var listed: int = instructions.decode_u64(24)
	var length: int = instructions.size()
	var directory: int = LauncherRebuild.PREFIX_BYTES + head
	var table: int = directory + listed
	var header: int = LauncherRebuild.PREFIX_BYTES
	var relative: bool = instructions.decode_u32(header + 20) & LauncherRebuild.RELATIVE_OFFSETS != 0
	var file_base: int = instructions.decode_u64(header + 24) if relative else 0
	var fields: Array[int] = []
	var places: Array[int] = []
	var at: int = directory + 4
	for index: int in instructions.decode_u32(directory):
		var entry: int = at + 4 + instructions.decode_u32(at)
		if instructions.decode_u64(entry + 8) > 0:
			fields.append(entry)
			places.append(table + index * LauncherRebuild.PLACE_BYTES)
		at = entry + LauncherRebuild.ENTRY_BYTES
	var last: int = fields[0]
	for entry: int in fields:
		if instructions.decode_u64(entry) > instructions.decode_u64(last):
			last = entry
	var other: int = fields[1] if fields[0] == last else fields[0]
	var carried: Array[int] = []
	carried.assign(places.filter(func(place: int) -> bool: return instructions.decode_u64(place) != 0))
	var held: Array[int] = []
	held.assign(places.filter(func(place: int) -> bool: return instructions.decode_u64(place) == 0))
	check(not carried.is_empty() and not held.is_empty(), "the instructions both carry entries and count on held ones")

	var wide: Array[Array] = [
		["H 0", 16, 0, "cut short"],
		["H past the file", 16, length + 1, "cut short"],
		["H all ones", 16, -1, "cut short"],
		["D 0", 24, 0, "not the end of the pack"],
		["D past the file", 24, length + 1, "cut short"],
		["D all ones", 24, -1, "cut short"],
		["H and D together past the file", 24, length - LauncherRebuild.PREFIX_BYTES, "cut short"],
		["P 0", 8, 0, "the release's has"],
		["P one more", 8, pack + 1, "the release's has"],
		["P all ones", 8, -1, "the release's has"],
		["an entry offset past the end", last, pack, "past its end"],
		["an entry offset all ones", last, -1, "cannot be rebuilt"],
		["an entry size of the whole pack", last + 8, pack, "past its end"],
		["an entry size all ones", last + 8, -1, "past its end"],
		["an entry that ends past P", last + 8, pack - file_base - instructions.decode_u64(last) + 1, "past its end"],
		["an entry size 0", last + 8, 0, "sha256 is not the one named"],
		["two entries at one offset", last, instructions.decode_u64(other), "entries overlap"],
		["an entry back at the first offset", last, 0, "entries overlap"],
		["an entry into the directory", last, pack - listed - instructions.decode_u64(last + 8) + 1 - file_base,
			"overlap the directory"],
		["a carried entry's place 0", carried[0], 0, "not in the installed pack"],
		["a carried entry's place past the file", carried[0], length + 1, "cut short"],
		["a carried entry's place all ones", carried[0], -1, "cut short"],
		["a carried entry's place in the head", carried[0], 1, "cut short"],
		["a held entry's place past the file", held[0], length + 1, "cut short"]]
	var narrow: Array[Array] = [
		["no entries", directory, 0, "bytes after its last entry"],
		["one entry more than there are", directory, instructions.decode_u32(directory) + 1, "directory is cut short"],
		["entries all ones", directory, 0xffffffff, "directory is cut short"],
		["a name of no bytes", directory + 4, 0, "does not read"],
		["a name past the file", directory + 4, length + 1, "directory is cut short"],
		["a name all ones", directory + 4, 0xffffffff, "directory is cut short"]]
	var number: int = 0
	for row: Array in wide + narrow:
		var what: String = row[0]
		var position: int = row[1]
		var value: int = row[2]
		var why: String = row[3]
		var bad: PackedByteArray = instructions.duplicate()
		if number < wide.size():
			bad.encode_u64(position, value)
		else:
			bad.encode_u32(position, value)
		var name: String = "bound-%d" % number
		number += 1
		var install: String = await base_install(name)
		await update(install, offer_instructions(delta, name, bad), false, why, what)


func rechecks_room(delta: String, damaged: PackedByteArray) -> void:
	var entry: ReleaseManifest.Entry = world_entry(delta)
	var whole: int = entry.bytes
	for chunk: ReleaseManifest.Chunk in entry.parts[0].chunks:
		whole += chunk.bytes
	check(whole > entry.bytes, "the whole pack comes as chunks")

	var install: String = await base_install("no-room")
	write_bytes(install.path_join(WORLD), damaged)
	var before: String = LauncherInstaller.sha256_of(install.path_join(WORLD))
	var installer: LauncherInstaller = installer_with_room(install, [1 << 40, whole - 1])
	var result: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base_flat),
		LauncherFolderSource.new(delta), PLATFORM, false)
	check("cannot be rebuilt" in "; ".join(installer.said), "no room: the update fell back to the whole pack")
	check(not result.ok and "free disk" in "; ".join(result.refused),
		"too little room for the whole pack is refused: %s" % "; ".join(result.refused))
	check_eq(LauncherInstaller.sha256_of(install.path_join(WORLD)), before, "no room: the installed pack stays")
	check_eq(ReleaseManifest.read(install).release, "w1", "no room: nothing is switched")

	install = await base_install("just-room")
	write_bytes(install.path_join(WORLD), damaged)
	installer = installer_with_room(install, [1 << 40, whole])
	result = await installer.install(LauncherFolderSource.new(base_flat), LauncherFolderSource.new(delta), PLATFORM,
		false)
	check(result.ok and "cannot be rebuilt" in "; ".join(installer.said),
		"with room for the whole pack the fallback completes: %s" % "; ".join(result.refused))
	check_eq(LauncherInstaller.sha256_of(install.path_join(WORLD)), entry.sha256, "just room: the pack is the release's")


func installer_with_room(install: String, answers: Array[int]) -> LauncherInstaller:
	var installer: LauncherInstaller = installer_of(install)
	installer.space_left = func() -> int:
		var left: int = answers[0]
		if answers.size() > 1:
			answers.remove_at(0)
		return left
	return installer


func resumes_rebuilds(delta: String, instructions: PackedByteArray) -> void:
	var entry: ReleaseManifest.Entry = world_entry(delta)
	var pack := LauncherPlan.Fetch.new()
	pack.file = WORLD
	pack.sha256 = entry.sha256
	var patch := LauncherPlan.Fetch.new()
	patch.file = WORLD.get_base_dir().path_join(entry.patch.file)
	patch.sha256 = entry.patch.sha256
	var install: String = await base_install("killed")
	write_bytes(install.path_join(LauncherInstaller.staged(patch)), instructions)
	write_bytes(install.path_join(LauncherInstaller.staged(pack)) + LauncherInstaller.REBUILT,
		body("half written", entry.bytes + 500).to_utf8_buffer())
	var fetched: Array[String] = await update(install, delta, true, "", "a rebuild killed while writing")
	check(fetched.is_empty(), "its instructions are not fetched again: %s" % str(fetched))

	install = await base_install("begun")
	write_bytes(install.path_join(LauncherInstaller.staged(pack)) + LauncherInstaller.PART, PackedByteArray())
	await update(install, delta, false, "its whole download was already begun",
		"a whole download already begun goes on")

	install = await base_install("broken")
	var before: String = LauncherInstaller.sha256_of(install.path_join(WORLD))
	var broken := LauncherFolderSource.new(delta)
	broken.stop_after = 100
	var result: LauncherInstaller.Result = await installer_of(install).install(LauncherFolderSource.new(base_flat), broken,
		PLATFORM, false)
	check(not result.ok and result.broken, "a download of instructions that breaks is said as broken")
	check_eq(LauncherInstaller.sha256_of(install.path_join(WORLD)), before, "the installed pack stays")
	var source := LauncherFolderSource.new(delta)
	result = await installer_of(install).install(LauncherFolderSource.new(base_flat), source, PLATFORM, false)
	check(result.ok and source.resumed_from.values().any(func(at: int) -> bool: return at > 0),
		"the instructions resume where they broke: %s" % str(source.resumed_from))
	check_eq(LauncherInstaller.sha256_of(install.path_join(WORLD)), entry.sha256, "and the pack is rebuilt")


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


func plans_instructions() -> void:
	var patch: Dictionary = {"file": "world.pck.patch", "bytes": 9, "sha256": "p",
		"chunks": [{"file": "world.pck.patch.pppp.zst.0", "bytes": 5, "sha256": "c1", "raw_bytes": 9}]}
	var world: Dictionary = {"name": "world", "version": "w2", "file": WORLD, "bytes": 100, "sha256": "w",
		"chunks": [{"file": "world.pck.wwww.zst.0", "bytes": 60, "sha256": "c0", "raw_bytes": 100}], "patch": patch}
	var data: Dictionary = {"schema": 1, "release": "r2", "platform": PLATFORM, "packs": [
		{"name": "engine-" + PLATFORM, "version": "e1", "file": "indemma.x86_64", "bytes": 10, "sha256": "a"}, world]}
	var there: Callable = func(file: String) -> int: return 80 if file == WORLD else -1
	var nothing: Callable = func(_file: String) -> int: return -1
	var fetch: LauncherPlan.Fetch = world_fetch(data, there)
	check(fetch.patch != null and fetch.download_size() == 5, "a pack that is installed is planned by its instructions")
	check_eq(fetch.disk_size(), 2 * 9 + 2 * 100, "disk work: the instructions unpacked and checked, the pack written and checked")
	var installer := LauncherInstaller.new(test_path("launcher-rebuild-room"))
	check_eq(installer.room_for(fetch), 5 + 9 + 100, "room: the instructions to come and the whole new pack beside the old one")
	fetch = world_fetch(data, nothing)
	check(fetch.patch == null and fetch.download_size() == 60, "a pack that is not installed is planned whole")
	for bad: Variant in ["words", {"file": "world.pck.patch"}, {"file": "../world.pck.patch", "bytes": 9, "sha256": "p"}]:
		world["patch"] = bad
		fetch = world_fetch(data, there)
		check(fetch.patch == null and fetch.download_size() == 60, "instructions that are not usable leave the whole pack: %s"
			% str(bad))
	world.erase("patch")
	fetch = world_fetch(data, there)
	check(fetch.patch == null and fetch.download_size() == 60, "a manifest without instructions plans the whole pack")


func world_fetch(data: Dictionary, size_of: Callable) -> LauncherPlan.Fetch:
	var plan: LauncherPlan = LauncherPlan.make(null, ReleaseManifest.parse(JSON.stringify(data)), null, PLATFORM, false,
		size_of)
	check(plan.problems.is_empty(), "the plan runs: %s" % "; ".join(plan.problems))
	return plan.fetches[1]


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
