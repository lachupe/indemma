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
# returns to the release before. The installed manifest is one PackLoader plans from. No map.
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
	reads_urls()
	await installs_end_to_end()
	await refuses_what_is_not_signed()
	await adopts_and_locks()
	await goes_back()
	print("launcher_install_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func entry(name: String, version: String, file: String, bytes: int = 4, sha: String = "s") -> Dictionary:
	return {"name": name, "version": version, "file": file, "format": 1, "bytes": bytes, "sha256": sha}


func manifest(packs: Array[Dictionary], release: String, base: String = "") -> ReleaseManifest:
	var data: Dictionary = {"schema": 1, "release": release, "platform": PLATFORM, "packs": packs}
	if not base.is_empty():
		data["base"] = base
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
			".previous/x", ".update-x/y"]:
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


func reads_urls() -> void:
	check_eq(LauncherHttpSource.split_url("https://github.com/o/r/releases/download/v1/props.pck"),
		PackedStringArray(["https", "github.com", "443", "/o/r/releases/download/v1/props.pck"]), "an https URL splits")
	check_eq(LauncherHttpSource.split_url("http://localhost:8080"), PackedStringArray(["http", "localhost", "8080", "/"]),
		"a port and no path")
	check(LauncherHttpSource.split_url("ftp://x/y").is_empty(), "another scheme is none")
	check_eq(LauncherHttpSource.redirect_target("/b/c", "https://h.example/a"), "https://h.example:443/b/c",
		"a redirect to a path stays on the host")
	check(not LauncherHttpSource.redirect_allowed("https://a.example/x", "http://b.example/x"),
		"a redirect from https to http is refused")
	check(LauncherHttpSource.redirect_allowed("https://a.example/x", "https://b.example/x"), "https to https is not")


## Writes a release folder: the files flat, its manifest and the manifest's signature. "engine" is this platform's
## executable, "code" the code pack, the rest packs. `lie_about` names a pack whose file does not match its sha256;
## `signed_with` another key signs it (null: unsigned).
func write_release(folder: String, release: String, base: String, files: Dictionary, lie_about: String = "",
		sign: bool = true, signed_with: CryptoKey = null) -> void:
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
	write_manifest(folder, JSON.stringify(data), sign, signed_with)


func write_manifest(folder: String, text: String, sign: bool = true, signed_with: CryptoKey = null) -> void:
	write(folder.path_join(LauncherPlan.MANIFEST), text)
	var signature: String = folder.path_join(LauncherPlan.MANIFEST + LauncherSignature.SUFFIX)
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
	write_manifest(garbled, "{\"schema\": 1, \"packs\": 7}")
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


func stops_a_switch_that_cannot_finish(install: String, base: String, delta: String) -> void:
	write(install.path_join(".update/packs/playdata.pck.new"), "playdata six")
	DirAccess.make_dir_recursive_absolute(install.path_join("packs/blocked/held"))
	write(install.path_join(".update/switch.json"), JSON.stringify({"moves": [{"from": ".update/packs/playdata.pck.new",
		"to": "packs/blocked", "keep": ""}], "remove": [], "manifest": {}}))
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

	write(install.path_join(".update/lock"), "1")
	var locked: LauncherInstaller.Result = await installer_of(install).install(LauncherFolderSource.new(base), null,
		PLATFORM, false)
	check(not locked.ok and "another launcher" in "; ".join(locked.refused), "a second launcher is refused: %s"
		% "; ".join(locked.refused))
	write(install.path_join(".update/lock"), "999999999")
	var stale: LauncherInstaller.Result = await installer_of(install).install(LauncherFolderSource.new(base), null,
		PLATFORM, false)
	check(stale.ok, "a lock whose launcher is gone is taken: %s" % "; ".join(stale.refused))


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
