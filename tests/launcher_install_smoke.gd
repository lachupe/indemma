# tier: fast
extends "res://tests/test_support.gd"

# The launcher's install and update (FEAT.424, ADRs 0193 and 0207), against release folders on disk (no network). The
# plan: a fresh install fetches every file of this platform; a delta made for the base is laid over it, one for another
# base is not; a pack is fetched only when its version changed (or its file is missing); an entry without sums, a file
# path that leaves the install, a release without this platform's engine and two files sharing one flat name are
# refused; a release the player went back from is held. End to end with LauncherFolderSource and manifests signed with
# keys made for the test (a manifest signed with the spare verifies, one signed by an unknown key is refused): a
# fresh install from nothing, a second release that changed one pack fetches that pack only,
# a download with a bad sha256 is refused and the old pack stays, an interrupted download resumes where it broke, a
# part of another release is deleted, an unsigned or badly signed manifest is refused, a delta that cannot be read
# while a delta is installed changes nothing, files in place are adopted, too little disk is said, a second launcher
# is refused, a switch that cannot finish stops, a switch broken half way is finished by the next start, and Go back
# returns to the release before. Rollback protection: a release whose signed serial is below the newest installed
# (an older signed release served again, or the base alone while a newer delta is installed) is not installed, Go back
# keeps the newest, and a manifest of the wrong kind is refused; a switch that cannot finish is undone (the install
# whole on the release it was, the journal gone). The installed manifest is one PackLoader plans from. No map.
#
#   ./run.sh --headless --script tests/launcher_install_smoke.gd

const PLATFORM: String = "linux.x86_64"

var failed: bool = false
var releases: String = ""
## The test's signing key and its spare (the release keys are not the test's to use): the installer trusts both.
var key: CryptoKey = null
var spare: CryptoKey = null


func run() -> void:
	key = Crypto.new().generate_rsa(2048)
	spare = Crypto.new().generate_rsa(2048)
	plans()
	release_notes()
	reads_urls()
	await installs_end_to_end()
	await refuses_what_is_not_signed()
	await reads_again_in_mid_publish()
	await adopts_and_locks()
	await goes_back()
	await refuses_older_releases()
	await moves_from_the_old_delta_to_a_new_base()
	moves_the_delta_address()
	await guards_and_holds()
	await waits_for_a_saving_game()
	print("launcher_install_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func entry(name: String, version: String, file: String, bytes: int = 4, sha: String = "s") -> Dictionary:
	return {"name": name, "version": version, "file": file, "format": 1, "bytes": bytes, "sha256": sha}


func manifest(packs: Array[Dictionary], release: String, base: String = "", serial: int = 0, kind: String = ""
		) -> ReleaseManifest:
	var data: Dictionary = {"schema": 1, "release": release, "platform": PLATFORM, "packs": packs}
	if not base.is_empty():
		data["base"] = base
	if serial > 0:
		data["serial"] = serial
	if not kind.is_empty():
		data["kind"] = kind
	return ReleaseManifest.parse(JSON.stringify(data))


func engine_entry() -> Dictionary:
	var engine: Dictionary = entry("engine-" + PLATFORM, "engine-1", "indemma.x86_64")
	engine["parts"] = [{"file": "indemma.x86_64", "bytes": 4, "sha256": "a"}, {"file": "libcore.so", "bytes": 4, "sha256": "b"}]
	return engine


func base_release() -> ReleaseManifest:
	return manifest([engine_entry(), entry("engine-windows.x86_64", "engine-1", "indemma.exe"),
		entry("launcher", "launcher-1", "launcher.pck"), entry("code", "code-1", "indemma.pck"),
		entry("playdata", "playdata-1", "packs/playdata.pck"), entry("props", "props-1", "packs/props.pck")], "r1")


func fetched(plan: LauncherPlan) -> Array:
	return plan.fetches.map(func(f: LauncherPlan.Fetch) -> String: return f.file)


func with_notes(release: ReleaseManifest, text: String, base: String = "") -> ReleaseManifest:
	var data: Dictionary = JSON.parse_string(JSON.stringify({"schema": 1, "release": release.release,
		"platform": PLATFORM, "notes": text, "packs": release.entries.map(func(e: ReleaseManifest.Entry) -> Dictionary:
			return e.raw)}))
	if not base.is_empty():
		data["base"] = base
	return ReleaseManifest.parse(JSON.stringify(data))


func release_notes() -> void:
	var nothing: Callable = func(_file: String) -> int: return -1
	var all_there: Callable = func(_file: String) -> int: return 4
	var base: ReleaseManifest = with_notes(base_release(), "# Base words")
	check_eq(base.notes, "# Base words", "a manifest's notes are read")
	check_eq(base_release().notes, "", "a manifest with none has none")
	var fresh: LauncherPlan = LauncherPlan.make(null, base, null, PLATFORM, false, nothing)
	check_eq(fresh.release_notes, "# Base words", "a base alone offers its own notes")
	var delta: ReleaseManifest = with_notes(manifest([entry("props", "props-2", "packs/props.pck")], "r2", "r1"),
		"# Delta words", "r1")
	var installed := ReleaseManifest.parse(JSON.stringify(fresh.manifest))
	var update: LauncherPlan = LauncherPlan.make(installed, base, delta, PLATFORM, false, all_there)
	check_eq(update.release_notes, "# Delta words", "a delta laid over the base offers the delta's notes")
	var silent: ReleaseManifest = manifest([entry("props", "props-3", "packs/props.pck")], "r3", "r1")
	check_eq(LauncherPlan.make(installed, base, silent, PLATFORM, false, all_there).release_notes, "",
		"a delta with none offers none, not the base's")
	check_eq(LauncherNotes.to_bbcode("# Title\n\n## More\n- one **bold** [x]\n\nplain"),
		"[color=#f2e8cf][font_size=20][b]Title[/b][/font_size][/color]\n\n\n[color=#e3c891][font_size=16][b]More[/b][/font_size][/color]\n  [color=#b08d56]•[/color]  one [b]bold[/b] [lb]x[rb]\n\nplain",
		"headings, bullets, bold and a literal bracket become BBCode")
	check_eq(LauncherNotes.to_bbcode("### Part\nwords that wrap\nonto a **second\nline**\n\n- a bullet that\n  wraps\n- next"),
		"[color=#e3c891][b]Part[/b][/color]\nwords that wrap onto a [b]second line[/b]\n\n  [color=#b08d56]•[/color]  a bullet that wraps\n  [color=#b08d56]•[/color]  next",
		"a paragraph or bullet wrapped over several lines shows as one, as in Markdown")
	check_eq(LauncherNotes.to_bbcode("a **b"), "a **b", "an unpaired bold marker stays as typed")


func plans() -> void:
	var nothing: Callable = func(_file: String) -> int: return -1
	var all_there: Callable = func(_file: String) -> int: return 4
	var fresh: LauncherPlan = LauncherPlan.make(null, base_release(), null, PLATFORM, false, nothing)
	check(fresh.problems.is_empty(), "a good base plans: %s" % ", ".join(fresh.problems))
	check_eq(fetched(fresh), ["indemma.x86_64", "libcore.so", "launcher.pck", "indemma.pck", "packs/playdata.pck",
		"packs/props.pck"], "a fresh install fetches every file of this platform, the engine's libraries too")
	check(fresh.restart, "a new engine or launcher restarts the launcher")
	var installed := ReleaseManifest.parse(JSON.stringify(fresh.manifest))
	check(installed.problems.is_empty() and installed.entry("engine-windows.x86_64") == null,
		"the installed manifest reads and holds no other platform's engine")
	var same: LauncherPlan = LauncherPlan.make(installed, base_release(), null, PLATFORM, false, all_there)
	check(same.fetches.is_empty() and not same.restart, "the same release installed fetches nothing")
	var repair: LauncherPlan = LauncherPlan.make(installed, base_release(), null, PLATFORM, false,
		func(file: String) -> int: return -1 if file == "packs/props.pck" else 4)
	check_eq(fetched(repair), ["packs/props.pck"], "a missing file of the same version is fetched again")
	var delta: ReleaseManifest = manifest([entry("props", "props-2", "packs/props.pck", 5, "p2"),
		entry("music", "music-1", "packs/music.pck")], "r2", "r1")
	var update: LauncherPlan = LauncherPlan.make(installed, base_release(), delta, PLATFORM, false, all_there)
	check_eq(fetched(update), ["packs/props.pck", "packs/music.pck"], "a delta fetches only the packs it changed or adds")
	check(update.fetches.all(func(f: LauncherPlan.Fetch) -> bool: return f.source == LauncherPlan.DELTA),
		"from the delta")
	check_eq(str(update.manifest["release"]), "r2", "the installed manifest names the delta's release")
	var stray: ReleaseManifest = manifest([entry("props", "props-9", "packs/props.pck")], "r9", "r0")
	var ignored: LauncherPlan = LauncherPlan.make(installed, base_release(), stray, PLATFORM, false, all_there)
	check(ignored.fetches.is_empty() and ignored.notes.size() == 1, "a delta for another base is ignored and said")
	var elsewhere: ReleaseManifest = ReleaseManifest.parse(JSON.stringify({"schema": 1, "release": "r2", "base": "r1",
		"kind": "delta", "platforms": ["macos.universal", "windows.x86_64"],
		"packs": [entry("props", "props-2", "packs/props.pck")]}))
	var other_platform: LauncherPlan = LauncherPlan.make(installed, base_release(), elsewhere, PLATFORM, false, all_there)
	check(other_platform.fetches.is_empty() and ("not " + PLATFORM) in "; ".join(other_platform.notes),
		"a delta for other platforms is ignored and said: %s" % "; ".join(other_platform.notes))
	var here: ReleaseManifest = ReleaseManifest.parse(JSON.stringify({"schema": 1, "release": "r2", "base": "r1",
		"kind": "delta", "platforms": [PLATFORM], "packs": [entry("props", "props-2", "packs/props.pck")]}))
	check_eq(fetched(LauncherPlan.make(installed, base_release(), here, PLATFORM, false, all_there)),
		["packs/props.pck"], "a delta naming this platform is laid over the base")
	check(not ReleaseManifest.parse("{\"schema\": 1, \"platforms\": \"linux.x86_64\"}").problems.is_empty(),
		"platforms that are not a list are a problem of the manifest")
	check(not ReleaseManifest.parse_bytes(PackedByteArray([0xFF, 0xFE])).problems.is_empty(),
		"invalid UTF-8 bytes are a problem of the manifest")
	check(ReleaseManifest.parse_bytes("{\"schema\": 1}".to_utf8_buffer()).problems.is_empty(),
		"valid UTF-8 bytes parse as a manifest")
	check_eq(LauncherPlan.delta_manifest(PLATFORM), "manifest-linux.x86_64.json", "each platform reads its own delta")
	var refresh: ReleaseManifest = ReleaseManifest.parse(JSON.stringify({"schema": 1, "release": "r1", "base": "r1",
		"kind": "delta", "serial": 20, "platforms": [PLATFORM, "windows.x86_64"], "launcher_refresh": true,
		"packs": [entry("launcher", "launcher-2", "launcher.pck")]}))
	var refreshed: LauncherPlan = LauncherPlan.make(installed, base_release(), refresh, PLATFORM, false, all_there)
	check(fetched(refreshed) == ["launcher.pck"] and refreshed.restart and str(refreshed.manifest["release"]) == "r1",
		"a launcher refresh fetches the launcher alone, restarts it and keeps the release: %s" % str(fetched(refreshed)))
	var after_refresh := ReleaseManifest.parse(JSON.stringify(refreshed.manifest))
	var partial: ReleaseManifest = ReleaseManifest.parse(JSON.stringify({"schema": 1, "release": "r2", "base": "r1",
		"kind": "delta", "serial": 20, "platforms": [PLATFORM], "packs": [entry("launcher", "launcher-2",
		"launcher.pck"), entry("props", "props-2", "packs/props.pck")]}))
	var next: LauncherPlan = LauncherPlan.make(after_refresh, base_release(), partial, PLATFORM, false, all_there)
	check(fetched(next) == ["packs/props.pck"] and not next.held and str(next.manifest["release"]) == "r2",
		"then its platform's delta of the same serial installs: %s; %s" % [str(fetched(next)), "; ".join(next.notes)])
	var engine_delta: ReleaseManifest = manifest([entry("launcher", "launcher-2", "launcher.pck"),
		entry("props", "props-2", "packs/props.pck")], "r2", "r1")
	var program: LauncherPlan = LauncherPlan.make(installed, base_release(), engine_delta, PLATFORM, true, all_there)
	check_eq(program.fetches.map(func(f: LauncherPlan.Fetch) -> bool: return f.running), [true, false],
		"the launcher's file is the running program's, a pack is not")
	check(program.restart, "and the launcher starts again")
	var gone: ReleaseManifest = manifest([engine_entry(), entry("code", "code-1", "indemma.pck")], "r0")
	var dropped: LauncherPlan = LauncherPlan.make(manifest([engine_entry(), entry("old", "old-1", "packs/old.pck"),
		entry("code", "code-1", "indemma.pck")], "r-1"), gone, null, PLATFORM, false, all_there)
	check_eq(Array(dropped.removed), ["packs/old.pck"], "a pack the release no longer names is removed")
	var unsummed: ReleaseManifest = manifest([engine_entry(), {"name": "props", "version": "props-1",
		"file": "packs/props.pck"}], "r1")
	check(not LauncherPlan.make(null, unsummed, null, PLATFORM, false, nothing).problems.is_empty(),
		"an entry without its size and sha256 cannot be installed")
	for bad: String in ["../outside.pck", "packs/../../x", "/etc/x", "packs\\x.pck", "C:x.pck", ".update/x",
			".previous/x", ".update-x/y", ".Update/x", ".PREVIOUS/x", ".previous./x", "packs./x.pck", "packs/x.pck ",
			"packs//x.pck", "launcher.cfg", "Launcher-Settings.cfg", "packs/Manifest.json"]:
		var hostile: ReleaseManifest = manifest([engine_entry(), entry("props", "props-1", bad)], "r1")
		var refused: LauncherPlan = LauncherPlan.make(null, hostile, null, PLATFORM, false, nothing)
		check("unsafe" in "; ".join(refused.problems), "the path %s is a problem of the plan: %s" % [bad,
			"; ".join(refused.problems)])
	check(LauncherSignature.release_keys().size() >= 2, "the launcher trusts the signing key and a spare")
	check(LauncherPlan.safe_path("packs/props.pck") and LauncherPlan.safe_path("indemma.x86_64"), "a plain path is safe")
	var no_engine: LauncherPlan = LauncherPlan.make(null, manifest([entry("engine-windows.x86_64", "e-1", "indemma.exe"),
		entry("code", "code-1", "indemma.pck")], "r1"), null, PLATFORM, false, nothing)
	check("no engine for" in "; ".join(no_engine.problems), "a release without this platform's engine is refused: %s"
		% "; ".join(no_engine.problems))
	var clash: LauncherPlan = LauncherPlan.make(null, manifest([engine_entry(), entry("a", "a-1", "packs/x.pck", 4, "1"),
		entry("b", "b-1", "x.pck", 4, "2")], "r1"), null, PLATFORM, false, nothing)
	check("flat" in "; ".join(clash.problems), "two files of one flat name with different sums are refused")
	var held_data: Dictionary = fresh.manifest.duplicate(true)
	held_data["release"] = "r1"
	held_data["held"] = "r2"
	var held: LauncherPlan = LauncherPlan.make(ReleaseManifest.parse(JSON.stringify(held_data)), base_release(), delta,
		PLATFORM, false, all_there)
	check(held.held and held.fetches.is_empty(), "a release the player went back from is held")
	var newer: ReleaseManifest = manifest([entry("props", "props-3", "packs/props.pck", 5, "p3")], "r3", "r1")
	check(not LauncherPlan.make(ReleaseManifest.parse(JSON.stringify(held_data)), base_release(), newer, PLATFORM,
		false, all_there).held, "a newer one is not")
	serials(all_there)


## Rollback protection in the plan: the signed serial against the newest the install took.
func serials(all_there: Callable) -> void:
	var packs: Array[Dictionary] = [engine_entry(), entry("code", "code-1", "indemma.pck")]
	var base_10: ReleaseManifest = manifest(packs, "r1", "", 10, "base")
	var on_delta: LauncherPlan = LauncherPlan.make(null, base_10, manifest([entry("code", "code-2", "indemma.pck")], "r2",
		"r1", 20, "delta"), PLATFORM, false, all_there)
	check_eq([on_delta.manifest["serial"], on_delta.manifest["newest"]], [20, 20],
		"the installed manifest keeps the release's serial and the newest")
	var installed := ReleaseManifest.parse(JSON.stringify(on_delta.manifest))
	var base_alone: LauncherPlan = LauncherPlan.make(installed, base_10, null, PLATFORM, false, all_there)
	check(base_alone.older and base_alone.held and base_alone.fetches.is_empty() and base_alone.removed.is_empty(),
		"the base alone, older than the installed delta (its delta 'not there'), is not installed")
	check("older than the newest" in "; ".join(base_alone.notes), "and said: %s" % "; ".join(base_alone.notes))
	var replay: LauncherPlan = LauncherPlan.make(installed, base_10, manifest([entry("code", "code-15", "indemma.pck")],
		"r1.5", "r1", 15, "delta"), PLATFORM, false, all_there)
	check(replay.older and replay.fetches.is_empty(), "an older delta of the same base is not installed")
	var unsigned_age: LauncherPlan = LauncherPlan.make(installed, manifest(packs, "r0"), null, PLATFORM, false, all_there)
	check(unsigned_age.older, "a manifest made before the serial counts as serial 0")
	var same: LauncherPlan = LauncherPlan.make(installed, base_10, manifest([entry("code", "code-2", "indemma.pck")],
		"r2", "r1", 20, "delta"), PLATFORM, false, all_there)
	check(not same.older, "the same serial is the same release (a repair may run)")
	var went_back: Dictionary = on_delta.manifest.duplicate(true)
	went_back["serial"] = 10
	went_back["newest"] = 20
	var after_back: LauncherPlan = LauncherPlan.make(ReleaseManifest.parse(JSON.stringify(went_back)), base_10,
		manifest([entry("code", "code-15", "indemma.pck")], "r1.5", "r1", 15, "delta"), PLATFORM, false, all_there)
	check(after_back.older, "after Go back the newest still counts: a release between is not installed")
	var newer: LauncherPlan = LauncherPlan.make(installed, manifest(packs, "r3", "", 30, "base"), null, PLATFORM, false,
		all_there)
	check(not newer.older and newer.manifest["newest"] == 30, "a newer base is installed")
	var swapped: LauncherPlan = LauncherPlan.make(null, manifest(packs, "r2", "r1", 20, "delta"), null, PLATFORM, false,
		all_there)
	check("of kind delta" in "; ".join(swapped.problems), "a delta's manifest served as the base is refused")
	var base_as_delta: LauncherPlan = LauncherPlan.make(null, base_10, manifest(packs, "r3", "r1", 30, "base"),
		PLATFORM, false, all_there)
	check(str(base_as_delta.manifest["release"]) == "r1" and "of kind base" in "; ".join(base_as_delta.notes),
		"a base's manifest served as the delta is ignored")


func reads_urls() -> void:
	check_eq(HttpsDialer.split_url("https://github.com/o/r/releases/download/v1/props.pck"),
		PackedStringArray(["https", "github.com", "443", "/o/r/releases/download/v1/props.pck"]), "an https URL splits")
	check_eq(HttpsDialer.split_url("http://localhost:8080"), PackedStringArray(["http", "localhost", "8080", "/"]),
		"a port and no path")
	check(HttpsDialer.split_url("ftp://x/y").is_empty(), "another scheme is none")
	check_eq(LauncherHttpSource.redirect_target("/b/c", "https://h.example/a"), "https://h.example:443/b/c",
		"a redirect to a path stays on the host")
	check(not LauncherHttpSource.redirect_allowed("https://a.example/x", "http://b.example/x"),
		"a redirect from https to http is refused")
	check(LauncherHttpSource.redirect_allowed("https://a.example/x", "https://b.example/x"), "https to https is not")
	OS.set_environment(LauncherConfig.TEST_HTTP_ENV, "1")
	for url: String in ["http://127.0.0.1:8/r", "http://10.77.0.1:8770/base", "http://192.168.0.5/r", "http://172.20.1.1/r"]:
		check(LauncherConfig.plain_http_allowed(url), "with the test switch, plain http to %s" % url)
	for url: String in ["http://example.com/r", "http://8.8.8.8/r", "http://172.32.0.1/r", "http://10.1.1/r"]:
		check(not LauncherConfig.plain_http_allowed(url), "never plain http to %s" % url)
	OS.unset_environment(LauncherConfig.TEST_HTTP_ENV)
	check(not LauncherConfig.plain_http_allowed("http://10.77.0.1:8770/base"), "nor without the switch")


## Writes a release folder: the files flat, its manifest and the manifest's signature. "engine" is this platform's
## executable, "code" the code pack, the rest packs. `lie_about` names a pack whose file does not match its sha256;
## `signed_with` another key signs it (null: unsigned).
func write_release(folder: String, release: String, base: String, files: Dictionary, lie_about: String = "",
		sign: bool = true, signed_with: CryptoKey = null, serial: int = 0) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var packs: Array[Dictionary] = []
	for name: String in files:
		var body: String = files[name]
		var file: String = {"engine": "indemma.x86_64", "code": "indemma.pck"}.get(name, "packs/%s.pck" % name)
		var path: String = folder.path_join(file.get_file())
		write(path, body)
		var sha: String = LauncherInstaller.sha256_of(path)
		if name == lie_about:
			write(path, body.reverse())
		packs.append(entry("engine-" + PLATFORM if name == "engine" else name, "%s-%s" % [name, release], file,
			body.length(), sha))
	var data: Dictionary = {"schema": 1, "release": release, "platform": PLATFORM, "packs": packs}
	if not base.is_empty():
		data["base"] = base
	if serial > 0:
		data["serial"] = serial
		data["kind"] = "delta" if not base.is_empty() else "base"
	write_manifest(folder, JSON.stringify(data), sign, signed_with,
		LauncherPlan.MANIFEST if base.is_empty() else LauncherPlan.delta_manifest(PLATFORM))


func write_manifest(folder: String, text: String, sign: bool = true, signed_with: CryptoKey = null,
		name: String = LauncherPlan.MANIFEST) -> void:
	write(folder.path_join(name), text)
	var signature: String = folder.path_join(name + LauncherSignature.SUFFIX)
	DirAccess.remove_absolute(signature)
	if sign:
		var out: FileAccess = FileAccess.open(signature, FileAccess.WRITE)
		out.store_buffer(LauncherSignature.sign(text.to_utf8_buffer(), signed_with if signed_with != null else key))
		out.close()


func write(path: String, body: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	out.store_string(body)
	out.close()


func installer_of(install: String) -> LauncherInstaller:
	var made := LauncherInstaller.new(install)
	made.keys = [key, spare]
	made.signature_retry_s = 0.0
	return made


func installed_text(install: String, file: String) -> String:
	return FileAccess.get_file_as_string(install.path_join(file))


## The download parts under .update/ (relative to it).
func parts_in(install: String, folder: String = LauncherInstaller.WORK) -> PackedStringArray:
	var found: PackedStringArray = []
	var absolute: String = install.path_join(folder)
	if not DirAccess.dir_exists_absolute(absolute):
		return found
	for name: String in DirAccess.get_files_at(absolute):
		if name.ends_with(LauncherInstaller.PART):
			found.append(folder.path_join(name))
	for name: String in DirAccess.get_directories_at(absolute):
		found.append_array(parts_in(install, folder.path_join(name)))
	return found


func installs_end_to_end() -> void:
	releases = test_path("launcher-releases")
	var install: String = test_path("launcher-install")
	var base: String = releases.path_join("r1")
	var long_props: String = "props of release two, long enough to break half way".repeat(4)
	write_release(base, "r1", "", {"engine": "engine one", "code": "code one", "playdata": "playdata one",
		"props": "props one"})
	var installer: LauncherInstaller = installer_of(install)
	var first: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base), null, PLATFORM, false)
	check(first.ok, "a fresh install from nothing goes through: %s" % "; ".join(first.refused))
	check_eq(first.fetched.size(), 4, "it fetches every file")
	check_eq(installed_text(install, "packs/props.pck"), "props one", "the packs are in place")
	var plan: PackLoader.Plan = PackLoader.plan(ReleaseManifest.read(install), null, install, test_path("launcher-no-updates"),
		PackLoader.file_size)
	check_eq(plan.choices.size(), 2, "PackLoader plans the install's packs from the written manifest")
	check(not DirAccess.dir_exists_absolute(install.path_join("packs/.update")), "nothing is staged among the packs")
	check(not FileAccess.file_exists(install.path_join(".update/lock")), "the lock is let go")

	var legacy: String = releases.path_join("d-legacy")
	write_release(legacy, "r2", "r1", {"props": "props of a delta for launchers from before"})
	DirAccess.rename_absolute(legacy.path_join(LauncherPlan.delta_manifest(PLATFORM)),
		legacy.path_join(LauncherPlan.MANIFEST))
	DirAccess.rename_absolute(legacy.path_join(LauncherPlan.delta_manifest(PLATFORM) + LauncherSignature.SUFFIX),
		legacy.path_join(LauncherPlan.MANIFEST + LauncherSignature.SUFFIX))
	var old_name: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(legacy), PLATFORM, false)
	check(old_name.ok and old_name.fetched.is_empty() and ReleaseManifest.read(install).release == "r1",
		"a delta only under manifest.json (for launchers from before) is not this launcher's: %s"
		% "; ".join(old_name.refused))
	var delta: String = releases.path_join("d2")
	write_release(delta, "r2", "r1", {"props": long_props})
	var second: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(delta), PLATFORM, false)
	check(second.ok and Array(second.fetched) == ["packs/props.pck"], "a second release fetches the changed pack only: %s"
		% ", ".join(second.fetched))
	check_eq(installed_text(install, "packs/props.pck"), long_props, "and switches it in")
	check_eq(ReleaseManifest.read(install).release, "r2", "the installed manifest names the new release")
	check_eq(installed_text(install, ".previous/packs/props.pck"), "props one", "the pack it replaced is kept aside")

	var bad: String = releases.path_join("d3")
	write_release(bad, "r3", "r1", {"props": "props of release three"}, "props")
	var third: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(bad), PLATFORM, false)
	check(not third.ok and third.refused.size() == 1 and "sha256" in third.refused[0],
		"a download with the wrong sha256 is refused: %s" % "; ".join(third.refused))
	check_eq(installed_text(install, "packs/props.pck"), long_props, "the old pack stays")
	check_eq(ReleaseManifest.read(install).release, "r2", "and the manifest still names it")
	check(parts_in(install).is_empty(), "the bad download is deleted: %s" % str(parts_in(install)))

	var good: String = releases.path_join("d4")
	write_release(good, "r4", "r1", {"props": long_props.reverse()})
	var broken := LauncherFolderSource.new(good)
	broken.stop_after = 50
	var fourth: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base), broken, PLATFORM, false)
	check(not fourth.ok and fourth.broken and "broke" in "; ".join(fourth.refused), "a broken download is said")
	check_eq(installed_text(install, "packs/props.pck"), long_props, "and the install is untouched")
	var kept: PackedStringArray = parts_in(install)
	check(kept.size() == 1 and LauncherInstaller.file_size(install.path_join(kept[0])) == 50,
		"what came is kept, in a part named by its sum: %s" % str(kept))
	write(install.path_join(".update/packs/props.pck.0123456789ab.part"), "a part of another release")
	var resumed := LauncherFolderSource.new(good)
	var fifth: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base), resumed, PLATFORM, false)
	check(fifth.ok, "the next run finishes it: %s" % "; ".join(fifth.refused))
	check_eq(resumed.resumed_from.get("props.pck", -1), 50, "from where it broke")
	check_eq(installed_text(install, "packs/props.pck"), long_props.reverse(), "and switches the whole pack in")
	check(not FileAccess.file_exists(install.path_join(".update/packs/props.pck.0123456789ab.part")),
		"a part of another release is deleted")

	var unreadable: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(releases.path_join("not-reachable")), PLATFORM, false)
	check(not unreadable.ok and unreadable.fetched.is_empty() and "cannot be read" in "; ".join(unreadable.refused),
		"a delta that cannot be read while a delta is installed fails the check: %s" % "; ".join(unreadable.refused))
	check(unreadable.unreachable, "said as unreachable (the launcher then starts the installed release)")
	check_eq(ReleaseManifest.read(install).release, "r4", "and the install stays on the delta's release")
	check_eq(installed_text(install, "packs/props.pck"), long_props.reverse(), "with the delta's pack")
	var garbled: String = releases.path_join("d-garbled")
	write_manifest(garbled, "{\"schema\": 1, \"packs\": 7}", true, null, LauncherPlan.delta_manifest(PLATFORM))
	var unparsed: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(garbled), PLATFORM, false)
	check(not unparsed.ok and unparsed.fetched.is_empty(), "a delta that does not parse changes nothing either")
	check_eq(ReleaseManifest.read(install).release, "r4", "the install stays")

	var tight: LauncherInstaller = installer_of(install)
	tight.space_left = func() -> int: return 10
	var d5: String = releases.path_join("d5")
	write_release(d5, "r5", "r1", {"props": "props of release five"})
	var cramped: LauncherInstaller.Result = await tight.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(d5), PLATFORM, false)
	check(not cramped.ok and "free disk" in "; ".join(cramped.refused), "too little disk is said before downloading: %s"
		% "; ".join(cramped.refused))

	await stops_a_switch_that_cannot_finish(install, base, d5)
	finishes_a_broken_switch(install)
	undoes_a_switch_that_cannot_finish(install)


func stops_a_switch_that_cannot_finish(install: String, base: String, delta: String) -> void:
	write(install.path_join(".update/packs/playdata.pck.new"), "playdata six")
	DirAccess.make_dir_recursive_absolute(install.path_join("packs/blocked/held"))
	write(install.path_join(".update/switch.json"), JSON.stringify({"moves": [{"from": ".update/packs/playdata.pck.new",
		"to": "packs/blocked", "keep": ""}], "remove": [], "manifest": {"release": "r-blocked"}}))
	var stopped: LauncherInstaller.Result = await installer_of(install).install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(delta), PLATFORM, false)
	check(not stopped.ok and stopped.fetched.is_empty() and "Close the game" in "; ".join(stopped.refused),
		"a switch that cannot finish stops the run and says to close the game: %s" % "; ".join(stopped.refused))
	check_eq(ReleaseManifest.read(install).release, "r4", "nothing else happens")
	DirAccess.remove_absolute(install.path_join(".update/switch.json"))
	DirAccess.remove_absolute(install.path_join(".update/packs/playdata.pck.new"))
	DirAccess.remove_absolute(install.path_join("packs/blocked/held"))
	DirAccess.remove_absolute(install.path_join("packs/blocked"))


func finishes_a_broken_switch(install: String) -> void:
	write(install.path_join(".update/packs/playdata.pck.five"), "playdata five")
	var manifest_now: Variant = JSON.parse_string(installed_text(install, ReleaseManifest.PATH))
	var data: Dictionary = manifest_now
	data["release"] = "r5"
	write(install.path_join(".update/switch.json"), JSON.stringify({"moves": [{"from": ".update/packs/playdata.pck.five",
		"to": "packs/playdata.pck", "keep": ".previous/packs/playdata.pck"}], "remove": [], "manifest": data}))
	check_eq(installer_of(install).finish_switch(), "", "a switch broken half way is finished at the next start")
	check_eq(installed_text(install, "packs/playdata.pck"), "playdata five", "its moves are done")
	check_eq(ReleaseManifest.read(install).release, "r5", "its manifest written")
	check(not FileAccess.file_exists(install.path_join(".update/switch.json")), "and its journal gone")


## A source whose manifest is the old one at the first read and the published one from the second on, as a launcher
## reading between publish.py's signature and its manifest sees (FEAT.424).
class MidPublish extends LauncherFolderSource:
	var published: String = ""
	var manifest_reads: int = 0

	func read(remote: String, cap: int = CAP) -> Reply:
		var got: Reply = super.read(remote, cap)
		if remote == LauncherPlan.MANIFEST:
			manifest_reads += 1
			if manifest_reads == 1 and not published.is_empty():
				DirAccess.copy_absolute(published, root.path_join(remote))
		return got


func reads_again_in_mid_publish() -> void:
	var older: String = releases.path_join("mid-older")
	write_release(older, "r0", "", {"engine": "engine zero", "code": "code zero"})
	var folder: String = releases.path_join("mid-publish")
	write_release(folder, "r1", "", {"engine": "engine one", "code": "code one"})
	var aside: String = releases.path_join("mid-publish-manifest.json")
	DirAccess.copy_absolute(folder.path_join(LauncherPlan.MANIFEST), aside)
	DirAccess.copy_absolute(older.path_join(LauncherPlan.MANIFEST), folder.path_join(LauncherPlan.MANIFEST))
	var source := MidPublish.new(folder)
	source.published = aside
	var done: LauncherInstaller.Result = await installer_of(test_path("launcher-mid")).install(source, null, PLATFORM,
		false)
	check(done.ok and source.manifest_reads >= 2, "a signature newer than its manifest: read again once, then installed: %s"
		% "; ".join(done.refused))
	DirAccess.copy_absolute(older.path_join(LauncherPlan.MANIFEST), folder.path_join(LauncherPlan.MANIFEST))
	var stuck := MidPublish.new(folder)
	var refused: LauncherInstaller.Result = await installer_of(test_path("launcher-mid-stuck")).install(stuck, null,
		PLATFORM, false)
	check(not refused.ok and refused.fetched.is_empty() and "not good" in "; ".join(refused.refused)
		and stuck.manifest_reads == 2, "a pair still not matching after the second read is refused: %s"
		% "; ".join(refused.refused))


func refuses_what_is_not_signed() -> void:
	var install: String = test_path("launcher-unsigned")
	var unsigned: String = releases.path_join("unsigned")
	write_release(unsigned, "r1", "", {"engine": "engine one", "code": "code one"}, "", false)
	var first: LauncherInstaller.Result = await installer_of(install).install(LauncherFolderSource.new(unsigned), null,
		PLATFORM, false)
	check(not first.ok and first.fetched.is_empty() and "not signed" in "; ".join(first.refused),
		"an unsigned base is refused: %s" % "; ".join(first.refused))
	var forged: String = releases.path_join("forged")
	write_release(forged, "r1", "", {"engine": "engine one", "code": "code one"}, "", true,
		Crypto.new().generate_rsa(2048))
	var second: LauncherInstaller.Result = await installer_of(install).install(LauncherFolderSource.new(forged), null,
		PLATFORM, false)
	check(not second.ok and second.fetched.is_empty() and "not good" in "; ".join(second.refused),
		"a base signed with another key is refused: %s" % "; ".join(second.refused))
	var by_spare: String = releases.path_join("by-spare")
	write_release(by_spare, "r1", "", {"engine": "engine one", "code": "code one"}, "", true, spare)
	var spared: LauncherInstaller.Result = await installer_of(test_path("launcher-spare")).install(
		LauncherFolderSource.new(by_spare), null, PLATFORM, false)
	check(spared.ok, "a manifest signed with the spare key verifies (the rotation path): %s" % "; ".join(spared.refused))
	var base: String = releases.path_join("r1")
	var bad_delta: String = releases.path_join("d-forged")
	write_release(bad_delta, "r2", "r1", {"engine": "an engine from elsewhere"}, "", true, Crypto.new().generate_rsa(2048))
	var third: LauncherInstaller.Result = await installer_of(install).install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(bad_delta), PLATFORM, false)
	check(not third.ok and third.fetched.is_empty() and "the delta" in "; ".join(third.refused),
		"a delta signed with another key is refused, the base not installed around it: %s" % "; ".join(third.refused))
	check(ReleaseManifest.read(install) == null, "nothing installed")


func sleeper() -> int:
	var pid: int = OS.create_process("sleep", ["120"])
	var deadline: int = Time.get_ticks_msec() + 10000
	while not LauncherInstaller.process_named(pid, "sleep") and Time.get_ticks_msec() < deadline:
		await process_frame
	return pid


func adopts_and_locks() -> void:
	var base: String = releases.path_join("r1")
	var install: String = test_path("launcher-adopt")
	for file: String in ["indemma.x86_64", "indemma.pck"]:
		DirAccess.make_dir_recursive_absolute(install)
		DirAccess.copy_absolute(base.path_join(file), install.path_join(file))
	var adopting: LauncherInstaller = installer_of(install)
	var result: LauncherInstaller.Result = await adopting.install(LauncherFolderSource.new(base), null, PLATFORM, false)
	check(result.ok, "an install whose files are partly there goes through: %s" % "; ".join(result.refused))
	check_eq(Array(result.adopted), ["indemma.x86_64", "indemma.pck"], "the files in place with their sums are used")
	check_eq(Array(result.fetched), ["packs/playdata.pck", "packs/props.pck"], "only the rest is fetched")
	check(not result.plan.restart, "an engine in place restarts nothing")

	var other: int = await sleeper()
	write(install.path_join(".update/lock"), str(other))
	var second: LauncherInstaller = installer_of(install)
	second.launcher_name = "sleep"
	var locked: LauncherInstaller.Result = await second.install(LauncherFolderSource.new(base), null, PLATFORM, false)
	check(not locked.ok and "another launcher" in "; ".join(locked.refused), "a second launcher is refused: %s"
		% "; ".join(locked.refused))
	var not_a_launcher: LauncherInstaller.Result = await installer_of(install).install(LauncherFolderSource.new(base),
		null, PLATFORM, false)
	check(not_a_launcher.ok, "a lock whose number now belongs to another program is taken (F4): %s"
		% "; ".join(not_a_launcher.refused))
	OS.kill(other)
	write(install.path_join(".update/lock"), "999999999")
	var stale: LauncherInstaller.Result = await installer_of(install).install(LauncherFolderSource.new(base), null,
		PLATFORM, false)
	check(stale.ok, "a lock whose launcher is gone is taken: %s" % "; ".join(stale.refused))


## Two moves, the first done and the second blocked: the first is put back, the journal goes, the install is whole.
func undoes_a_switch_that_cannot_finish(install: String) -> void:
	var props_before: String = installed_text(install, "packs/props.pck")
	write(install.path_join(".update/packs/props.pck.six"), "props six")
	write(install.path_join(".update/packs/playdata.pck.six"), "playdata six")
	DirAccess.make_dir_recursive_absolute(install.path_join("packs/blocked/held"))
	var manifest_now: Variant = JSON.parse_string(installed_text(install, ReleaseManifest.PATH))
	var data: Dictionary = manifest_now
	data["release"] = "r6"
	write(install.path_join(".update/switch.json"), JSON.stringify({"moves": [
		{"from": ".update/packs/props.pck.six", "to": "packs/props.pck", "keep": ".previous/packs/props.pck"},
		{"from": ".update/packs/playdata.pck.six", "to": "packs/blocked", "keep": ""}], "remove": [], "manifest": data}))
	var said: String = installer_of(install).finish_switch()
	check("Nothing changed" in said and "Close the game" in said, "a switch that cannot finish is undone: %s" % said)
	check_eq(installed_text(install, "packs/props.pck"), props_before, "the move already done is put back")
	check_eq(installed_text(install, ".update/packs/props.pck.six"), "props six", "its file waits in .update/ for Retry")
	check_eq(ReleaseManifest.read(install).release, "r5", "the manifest still names the release it was")
	check(not FileAccess.file_exists(install.path_join(".update/switch.json")), "and the journal is gone (whole again)")
	for path: String in [".update/packs/props.pck.six", ".update/packs/playdata.pck.six", "packs/blocked/held",
			"packs/blocked"]:
		DirAccess.remove_absolute(install.path_join(path))


func moves_from_the_old_delta_to_a_new_base() -> void:
	var install: String = test_path("launcher-moves")
	var base: String = releases.path_join("m-base")
	write_release(base, "m1", "", {"engine": "engine m", "code": "code m1", "props": "props m1"}, "", true, null, 10)
	var delta: String = releases.path_join("m-delta")
	write_release(delta, "m2", "m1", {"code": "code m2"}, "", true, null, 20)
	var installer: LauncherInstaller = installer_of(install)
	await installer.install(LauncherFolderSource.new(base), LauncherFolderSource.new(delta), PLATFORM, false)
	check_eq(installed_text(install, "indemma.pck"), "code m2", "a base with its delta installed")
	var newer: String = releases.path_join("m-new-base")
	write_release(newer, "m3", "", {"engine": "engine m", "code": "code m3", "props": "props m1"}, "", true, null, 30)
	var moved: LauncherInstaller.Result = await installer_of(install).install(LauncherFolderSource.new(newer),
		LauncherFolderSource.new(delta), PLATFORM, false)
	check(moved.ok and ReleaseManifest.read(install).release == "m3",
		"a new base installs while the old address still serves the delta of the old one: %s" % "; ".join(moved.refused))
	check_eq(installed_text(install, "indemma.pck"), "code m3", "with the new base's code")


func moves_the_delta_address() -> void:
	var base: String = "https://github.com/o/r/releases/latest/download"
	var retired: String = "https://releases.someone.workers.dev/delta"
	check_eq(LauncherConfig.current_delta(base, retired), "https://github.com/o/r/releases/download/delta",
		"a launcher.cfg written before the move reads the delta on GitHub")
	check_eq(LauncherConfig.current_delta(base, ""), "", "no delta stays none")
	for kept: String in ["https://github.com/o/r/releases/download/delta", "http://127.0.0.1:1/delta", "offline/delta"]:
		check_eq(LauncherConfig.current_delta(base, kept), kept, "another delta address is left as written")
	check_eq(LauncherConfig.current_delta("http://127.0.0.1:1/base", retired), retired,
		"and so is one beside a base that is not GitHub's")
	var folder: String = test_path("launcher-moved-config")
	write(folder.path_join(LauncherConfig.FILE), "[source]\nbase=\"%s\"\ndelta=\"%s\"\n" % [base, retired])
	check_eq(LauncherConfig.read(folder).delta, "https://github.com/o/r/releases/download/delta", "read from the file")


## An older signed release served again is not installed; Go back keeps the newest (the 2026-12-01 review, F1).
func refuses_older_releases() -> void:
	var install: String = test_path("launcher-older")
	var base: String = releases.path_join("s-base")
	write_release(base, "s1", "", {"engine": "engine s", "code": "code s1", "props": "props s1"}, "", true, null, 10)
	var delta: String = releases.path_join("s-delta")
	write_release(delta, "s2", "s1", {"props": "props s2"}, "", true, null, 20)
	var installer: LauncherInstaller = installer_of(install)
	await installer.install(LauncherFolderSource.new(base), null, PLATFORM, false)
	var first: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(delta), PLATFORM, false)
	check(first.ok and ReleaseManifest.read(install).newest == 20, "the base, then its delta install; newest 20: %s"
		% "; ".join(first.refused))
	var no_delta: String = releases.path_join("s-empty")
	DirAccess.make_dir_recursive_absolute(no_delta)
	var gone: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(no_delta), PLATFORM, false)
	check(gone.ok and gone.fetched.is_empty() and gone.plan.older, "the delta 'not there' does not take the install back")
	check_eq(installed_text(install, "packs/props.pck"), "props s2", "the delta's pack stays")
	var old_delta: String = releases.path_join("s-delta-old")
	write_release(old_delta, "s1.5", "s1", {"props": "props s1.5"}, "", true, null, 15)
	var replay: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(old_delta), PLATFORM, false)
	check(replay.ok and replay.fetched.is_empty() and ReleaseManifest.read(install).release == "s2",
		"an older signed delta served again is not installed")
	check_eq(installer.go_back(), "", "Go back goes through")
	var back: ReleaseManifest = ReleaseManifest.read(install)
	check(back.release == "s1" and back.newest == 20, "Go back keeps the newest (20): %s %d" % [back.release, back.newest])
	var between: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(old_delta), PLATFORM, false)
	check(between.ok and between.fetched.is_empty() and ReleaseManifest.read(install).release == "s1",
		"and after it a release below the newest is not installed either")


## The 2026-12-01 review's mediums: an up-to-date start writes nothing (F9), a base without its manifest plays the install
## (F10), an unusable journal is dropped (F13), a removal is not switched with automatic off (F8), unticking
## "Update automatically" mid-download holds the update back (F7), no switch under a running game (F3).
func waits_for_a_saving_game() -> void:
	var install: String = test_path("launcher-saving-game")
	var marks: String = test_path("launcher-saving-marks")
	var next: String = releases.path_join("saving-two")
	write_release(next, "r2", "", {"engine": "engine one", "code": "code one", "playdata": "playdata two"})
	var launcher := LauncherRun.new(install, PLATFORM, false)
	launcher.saving_dir = marks
	launcher.installer.keys = [key, spare]
	launcher.installer.signature_retry_s = 0.0
	check((await launcher.installer.install(LauncherFolderSource.new(releases.path_join("r1")), null, PLATFORM, false)).ok, "r1 installs")

	var game: int = await sleeper()
	write(install.path_join(LauncherInstaller.GAME_MARK), "%d\nsleep\n" % game)
	var results: Array[LauncherInstaller.Result] = []
	var update: Callable = func() -> void:
		results.append(await launcher.installer.install(LauncherFolderSource.new(next), null, PLATFORM, false))
	var last: SavingBeat = SavingBeat.new(marks)
	update.call()
	await await_until(func() -> bool: return launcher.step == LauncherRun.Step.SAVING, 10.0, "the update's wait for the save")
	check(results.is_empty() and ReleaseManifest.read(install).release == "r1", "no switch while the last game saves")
	last.finish()
	OS.kill(game)
	await await_until(func() -> bool: return not results.is_empty(), 10.0, "the update after the save")
	check(results[0].ok and ReleaseManifest.read(install).release == "r2", "then the update goes through by itself: %s"
		% "; ".join(results[0].refused))

	game = await sleeper()
	write(install.path_join(LauncherInstaller.GAME_MARK), "%d\nsleep\n" % game)
	last = SavingBeat.new(marks)
	launcher.go_back()
	check_eq(launcher.step, LauncherRun.Step.SAVING, "Go back waits for the save too")
	last.finish()
	OS.kill(game)
	await await_until(func() -> bool: return not launcher.checking, 10.0, "the Go back after the save")
	check_eq(ReleaseManifest.read(install).release, "r1", "then it goes back by itself: %s" % launcher.problem)

	game = await sleeper()
	write(install.path_join(LauncherInstaller.GAME_MARK), "%d\nsleep\n" % game)
	await launcher.go_back()
	check("game is running" in launcher.problem, "a game that plays on is refused at once: %s" % launcher.problem)
	last = SavingBeat.new(marks)
	launcher.saving_most_s = 0.3
	await launcher.go_back()
	check_eq(launcher.problem, LauncherRun.SAVING_LONG, "a save that does not end is named, not a game to close")
	last.finish()
	OS.kill(game)


func guards_and_holds() -> void:
	var base: String = releases.path_join("r1")
	var install: String = test_path("launcher-mediums")
	var installer: LauncherInstaller = installer_of(install)
	check((await installer.install(LauncherFolderSource.new(base), null, PLATFORM, false)).ok, "r1 installs")
	var data: Dictionary = JSON.parse_string(installed_text(install, ReleaseManifest.PATH))
	data["marker"] = 1
	write(install.path_join(ReleaseManifest.PATH), JSON.stringify(data))
	var same: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base), null, PLATFORM, false)
	check(same.ok and "marker" in installed_text(install, ReleaseManifest.PATH),
		"an up-to-date start writes no manifest (F9)")
	check(not FileAccess.file_exists(install.path_join(".update/switch.json")), "nor a journal")

	var empty: String = releases.path_join("m-empty")
	DirAccess.make_dir_recursive_absolute(empty)
	var mid_publish: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(empty), null, PLATFORM,
		false, true, true)
	check(not mid_publish.ok and mid_publish.unreachable, "a base without its manifest, a whole install there, is "
		+ "'unreachable' (play the install, F10): %s" % "; ".join(mid_publish.refused))

	write(install.path_join(".update/switch.json"), JSON.stringify({"moves": [], "remove": [], "manifest": {}}))
	check_eq(installer.finish_switch(), "", "a journal without a release in its manifest is dropped (F13)")
	check_eq(ReleaseManifest.read(install).release, "r1", "and nothing is written over the installed manifest")
	write(install.path_join(".update/switch.json"), JSON.stringify({"moves": [{"from": "../x", "to": "packs/x.pck"}],
		"remove": [], "manifest": {"release": "r9"}}))
	check_eq(installer.finish_switch(), "", "a journal with a path out of the install is dropped")
	check(not FileAccess.file_exists(install.path_join(".update/switch.json")), "its file gone")

	var dropping: String = releases.path_join("m-drop")
	write_release(dropping, "r1", "", {"engine": "engine one", "code": "code one", "playdata": "playdata one"})
	var offered: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(dropping), null, PLATFORM,
		false, false)
	check(offered.pending and offered.plan.fetches.is_empty(), "with automatic off, a removal alone is offered (F8)")
	check(FileAccess.file_exists(install.path_join("packs/props.pck")), "and nothing is switched")

	var two: String = releases.path_join("m-two")
	write_release(two, "r2", "", {"engine": "engine one", "code": "code one", "playdata": "playdata two",
		"props": "props two"})
	var untick: Callable = func(_index: int, _fetch: LauncherPlan.Fetch, _part: String) -> void: installer.hold_back = true
	installer.fetching.connect(untick)
	var held: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(two), null, PLATFORM, false)
	installer.fetching.disconnect(untick)
	check(held.pending and held.fetched.size() == 1, "unticked during the first download: that one finishes, no more "
		+ "(F7): %d fetched" % held.fetched.size())
	check_eq(ReleaseManifest.read(install).release, "r1", "and nothing is switched")
	installer.hold_back = false

	var game: int = await sleeper()
	write(install.path_join(LauncherInstaller.GAME_MARK), "%d\nsleep\n" % game)
	var under_game: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(two), null, PLATFORM,
		false)
	check(not under_game.ok and "game is running" in "; ".join(under_game.refused),
		"no switch while the game runs (F3): %s" % "; ".join(under_game.refused))
	check_eq(ReleaseManifest.read(install).release, "r1", "the install stays")
	check("game is running" in installer.go_back() or installer.previous_release().is_empty(),
		"nor a Go back")
	write(install.path_join(LauncherInstaller.GAME_MARK), "%d\nindemma.x86_64\n" % game)
	var crashed: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(two), null, PLATFORM, false)
	check(crashed.ok and ReleaseManifest.read(install).release == "r2",
		"a mark whose number is another program's (the game crashed) does not count: %s" % "; ".join(crashed.refused))
	OS.kill(game)
	check(LauncherInstaller.process_named(OS.get_process_id(), OS.get_executable_path().get_file()),
		"this process is named as its executable")
	check(LauncherInstaller.process_named(OS.get_process_id(), ""), "this process lives")
	check(not LauncherInstaller.process_named(2147483632, ""), "a number no process holds does not live")
	var tasks: String = "\"start.exe\",\"32\",\"Console\",\"1\",\"15,940 K\"\r\n\"Indemma.exe\",\"4120\",\"Console\",\"1\",\"1,200 K\"\r\n"
	check(LauncherInstaller.image_in_task_list(tasks, 4120) == "indemma.exe" and LauncherInstaller.image_in_task_list(tasks, 32) == "start.exe"
		and LauncherInstaller.image_in_task_list(tasks, 41) == "" and LauncherInstaller.image_in_task_list("", 32) == "",
		"the Windows task list is read whole: a number names its program, a number not listed none (FIX.760)")
	var windows: LauncherInstaller = installer_of(install)
	windows.on_windows = true
	var three: String = releases.path_join("m-three")
	write_release(three, "r3", "", {"engine": "engine one", "code": "code one", "playdata": "playdata 3",
		"props": "props 3"})
	check((await windows.install(LauncherFolderSource.new(three), null, PLATFORM, false)).ok, "r3 installs (Windows rules)")
	check(FileAccess.file_exists(install.path_join(".update/unproven.json")), "the switched files are listed (F5)")
	write(install.path_join("packs/props.pck"), "\u0000\u0000\u0000\u0000\u0000\u0000\u0000")
	var proven: LauncherInstaller.Result = await windows.install(LauncherFolderSource.new(three), null, PLATFORM, false)
	check(proven.ok and installed_text(install, "packs/props.pck") == "props 3",
		"a file the power cut left wrong is found at the next start and fetched again: %s" % "; ".join(proven.refused))
	check_eq(JSON.parse_string(installed_text(install, ".update/unproven.json")), ["packs/props.pck"],
		"the list then names only the file fetched again (itself switched in)")
	var wide: String = "release ∑ é ✓ " .repeat(50)
	var path: String = install.path_join("wide.json")
	check(AtomicFile.write_text(path, wide) == OK and FileAccess.get_file_as_string(path) == wide
		and not FileAccess.file_exists(path + ".tmp"), "a whole write of multi-byte text passes the size check (F12)")


func goes_back() -> void:
	var base: String = releases.path_join("r1")
	var install: String = test_path("launcher-back")
	var installer: LauncherInstaller = installer_of(install)
	await installer.install(LauncherFolderSource.new(base), null, PLATFORM, false)
	check_eq(installer.previous_release(), "", "a fresh install has nothing to go back to")
	var delta: String = releases.path_join("d-back")
	write_release(delta, "r2", "r1", {"props": "props two", "music": "music two"})
	var update: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(delta), PLATFORM, false)
	check(update.ok, "the update goes through")
	check_eq(installer.previous_release(), "r1", "the release before is kept to go back to")
	check_eq(installer.go_back(), "", "Go back goes through")
	check_eq(installed_text(install, "packs/props.pck"), "props one", "the earlier pack is back")
	check(not FileAccess.file_exists(install.path_join("packs/music.pck")), "a pack the newer release added is gone")
	var back: ReleaseManifest = ReleaseManifest.read(install)
	check(back.release == "r1" and back.held == "r2", "the manifest names the earlier release and holds r2 back")
	check_eq(installer.previous_release(), "", "and there is no more going back")
	var again: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(delta), PLATFORM, false)
	check(again.ok and again.fetched.is_empty() and ReleaseManifest.read(install).release == "r1",
		"the release gone back from is not installed again")
	check(not DirAccess.dir_exists_absolute(install.path_join(".update/gone")), "what Go back replaced is deleted")
	var newer: String = releases.path_join("d-back3")
	write_release(newer, "r3", "r1", {"props": "props three"})
	var third: LauncherInstaller.Result = await installer.install(LauncherFolderSource.new(base),
		LauncherFolderSource.new(newer), PLATFORM, false)
	check(third.ok and ReleaseManifest.read(install).release == "r3", "a newer release is installed")
	check_eq(ReleaseManifest.read(install).held, "", "and nothing is held any more")
	check_eq(installer.previous_release(), "r1", "with r1 to go back to")
	PackLoader.mark_started(install)
	check_eq(installer.previous_release(), "", "once the game started on r3, Go back is no longer offered")
	await installer.install(LauncherFolderSource.new(base), LauncherFolderSource.new(newer), PLATFORM, false)
	check(not DirAccess.dir_exists_absolute(install.path_join(".previous")), "and the next run removes the kept files")
