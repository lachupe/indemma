class_name LauncherConfig
extends RefCounted

const FILE: String = "launcher.cfg"
const SECTION: String = "source"
const TEST_HTTP_ENV: String = "INDEMMA_LAUNCHER_TEST_HTTP"
const LATEST: String = "/releases/latest/download"
const DELTA_RELEASE: String = "/releases/download/delta"
const RETIRED_DELTA_HOST: String = ".workers.dev"

var base: String = ""
var delta: String = ""
var problem: String = ""
var root: String = ""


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
	config.delta = current_delta(config.base, str(file.get_value(SECTION, "delta", "")).strip_edges())
	if config.base.is_empty():
		config.problem = "%s names no base source" % FILE
	for value: String in [config.base, config.delta]:
		if value.begins_with("http://") and not plain_http_allowed(value):
			config.problem = "%s: plain http is refused (%s); use https or a folder" % [FILE, value]
	return config


static func current_delta(base_address: String, delta_address: String) -> String:
	var parts: PackedStringArray = HttpsDialer.split_url(delta_address)
	if parts.is_empty() or not parts[1].ends_with(RETIRED_DELTA_HOST) or not base_address.ends_with(LATEST):
		return delta_address
	return base_address.trim_suffix(LATEST) + DELTA_RELEASE


func base_source() -> LauncherSource:
	return null if not problem.is_empty() else source_of(base)


func delta_source() -> LauncherSource:
	return null if not problem.is_empty() or delta.is_empty() else source_of(delta)


func source_of(value: String) -> LauncherSource:
	if value.begins_with("https://"):
		return LauncherHttpSource.new(value)
	if plain_http_allowed(value):
		var local := LauncherHttpSource.new(value)
		local.allow_plain = true
		return local
	return LauncherFolderSource.new(value if value.is_absolute_path() else root.path_join(value))


static func plain_http_allowed(value: String) -> bool:
	var parts: PackedStringArray = HttpsDialer.split_url(value)
	if OS.get_environment(TEST_HTTP_ENV) != "1" or parts.size() != 4 or parts[0] != "http":
		return false
	return parts[1] in ["127.0.0.1", "localhost"] or private_ipv4(parts[1])


static func private_ipv4(host: String) -> bool:
	var octets: PackedStringArray = host.split(".")
	if octets.size() != 4:
		return false
	for octet: String in octets:
		if not octet.is_valid_int() or int(octet) < 0 or int(octet) > 255:
			return false
	var a: int = int(octets[0])
	var b: int = int(octets[1])
	return a == 10 or (a == 172 and b >= 16 and b <= 31) or (a == 192 and b == 168)
