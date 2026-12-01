class_name LauncherConfig
extends RefCounted

# Where the launcher fetches the release from (FEAT.424): <install root>/launcher.cfg, written by tools/release/build.sh
# (the repository and the R2 address live there, not in code, so that a rename changes the build, not the launcher).
#
#   [source]
#   base="https://github.com/<repository>/releases/latest/download"   the base release (every pack)
#   delta="https://<r2 address>/delta"                                 the delta over that base; "" for none
#
# A value is an https address (LauncherHttpSource) or a folder, absolute or relative to the install root
# (LauncherFolderSource: tests and installs from a disk). Plain http is refused (slice 3); the manifests are signed
# (LauncherSignature), the packs checked against the sums the signed manifest names. A local check may name
# http://127.0.0.1 with LOOPBACK_ENV set (loopback_allowed()).

const FILE: String = "launcher.cfg"
const SECTION: String = "source"
## Set to "1" to let launcher.cfg name a plain http server on this machine (a local release check only).
const LOOPBACK_ENV: String = "INDEMMA_LAUNCHER_LOOPBACK_HTTP"

var base: String = ""
var delta: String = ""
## Why the configuration cannot be used; "" when it can.
var problem: String = ""
var root: String = ""


## The configuration under `install_root`.
static func read(install_root: String) -> LauncherConfig:
	var config := LauncherConfig.new()
	config.root = install_root
	var file := ConfigFile.new()
	var path: String = install_root.path_join(FILE)
	var err: Error = file.load(path)
	if err != OK:
		config.problem = "no %s beside the program (%s)" % [FILE, error_string(err)]
		return config
	config.base = str(file.get_value(SECTION, "base", "")).strip_edges()
	config.delta = str(file.get_value(SECTION, "delta", "")).strip_edges()
	if config.base.is_empty():
		config.problem = "%s names no base source" % FILE
	for value: String in [config.base, config.delta]:
		if value.begins_with("http://") and not loopback_allowed(value):
			config.problem = "%s: plain http is refused (%s); use https or a folder" % [FILE, value]
	return config


## The base release's source; null when the configuration has a problem.
func base_source() -> LauncherSource:
	return null if not problem.is_empty() else source_of(base)


## The delta's source; null when there is none.
func delta_source() -> LauncherSource:
	return null if not problem.is_empty() or delta.is_empty() else source_of(delta)


func source_of(value: String) -> LauncherSource:
	if value.begins_with("https://"):
		return LauncherHttpSource.new(value)
	if loopback_allowed(value):
		var local := LauncherHttpSource.new(value)
		local.allow_plain = true
		return local
	return LauncherFolderSource.new(value if value.is_absolute_path() else root.path_join(value))


## Plain http to this machine (127.0.0.1 or localhost) when LOOPBACK_ENV is "1": a release check against a local server
## (FEAT.424 slice 3's real check). Never by default, never another host.
static func loopback_allowed(value: String) -> bool:
	var parts: PackedStringArray = LauncherHttpSource.split_url(value)
	return OS.get_environment(LOOPBACK_ENV) == "1" and parts.size() == 4 and parts[0] == "http" \
		and parts[1] in ["127.0.0.1", "localhost"]
