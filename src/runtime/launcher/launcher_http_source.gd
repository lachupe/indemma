class_name LauncherHttpSource
extends LauncherSource

# A release on the web (FEAT.424): the base on the game's GitHub Releases, the delta on R2, each file at
# `<base_url>/<name>`. A fetch resumes a broken download: it asks for the rest with a Range request and adds it to the
# part; a server that sends the whole file again (200) starts the part over, and one that says the range is past the end
# (416) leaves the part to the caller's check. Redirects (GitHub sends release assets elsewhere) are followed, never
# from https to http. Only https is spoken (`allow_plain` lets a test talk to a server on this machine). A body is
# whole only when every byte the server named came (an early close is a broken download, the part kept for the next
# run). HTTPClient rather than HTTPRequest: HTTPRequest's download_file starts its file over, and a pack does not fit in
# memory. tests/launcher_http_smoke.gd runs it against a server in the test's own process.
#
# Two limits: a manifest or signature read (the update check) gives up when the host has not been resolved, connected
# and begun to answer within ANSWER_MS, so that a launcher with no update server starts the installed game within a
# few seconds (the user, 2026-12-01: "the launcher should start without updates server being available!"); a download
# in progress is broken only when nothing came for `idle_ms`.

const REDIRECTS: int = 5
const AGENT: String = "User-Agent: indemma-launcher"

## The update check's limit (ms): resolve, connect and the first byte of the answer of a manifest or signature read.
const ANSWER_MS: int = 5000

## A connection that sends nothing this long is broken (ms): a download's connect, answer and body, a read's body.
var idle_ms: int = 30000
## A read's connect and first byte (ms); tests shorten it.
var answer_ms: int = ANSWER_MS
## Plain http is spoken too (tests against 127.0.0.1 only; launcher.cfg refuses http).
var allow_plain: bool = false
var base_url: String = ""
## Why the last request failed, for the log.
var last_why: String = ""
var _body := PackedByteArray()
var _cap: int = CAP


func _init(url: String) -> void:
	base_url = url.trim_suffix("/")


func read(remote: String, cap: int = CAP) -> Reply:
	_body = PackedByteArray()
	_cap = cap
	var err: Error = await _request(_url_of(remote), "", answer_ms)
	if err == OK:
		return Reply.of(Found.THERE, _body)
	if err == ERR_FILE_NOT_FOUND:
		return Reply.of(Found.MISSING)
	return Reply.of(Found.FAILED, PackedByteArray(), last_why if not last_why.is_empty() else error_string(err))


func fetch(remote: String, part: String) -> Error:
	return await _request(_url_of(remote), part, idle_ms)


func describe() -> String:
	return base_url


static func _decimal(text: String) -> int:
	if text.is_empty() or not text.is_valid_int() or text[0] in ["+", "-"]:
		return -1
	var digits: String = text.lstrip("0")
	if digits.length() > 19 or (digits.length() == 19 and digits > "9223372036854775807"):
		return -1
	return 0 if digits.is_empty() else digits.to_int()


static func split_url(url: String) -> PackedStringArray:
	var scheme: String = url.get_slice("://", 0)
	if not "://" in url or scheme not in ["http", "https"]:
		return PackedStringArray()
	var rest: String = url.substr(scheme.length() + 3).get_slice("#", 0)
	var authority: String = rest.get_slice("/", 0).get_slice("?", 0)
	var path: String = rest.substr(authority.length())
	if not path.begins_with("/"):
		path = "/" + path
	var port: String = "443" if scheme == "https" else "80"
	var host: String = authority
	if authority.begins_with("["):
		var close: int = authority.find("]")
		if close < 0:
			return PackedStringArray()
		host = authority.substr(1, close - 1)
		if not ":" in host or not host.is_valid_ip_address():
			return PackedStringArray()
		var suffix: String = authority.substr(close + 1)
		if not suffix.is_empty():
			if not suffix.begins_with(":"):
				return PackedStringArray()
			port = suffix.substr(1)
	elif ":" in authority:
		host = authority.get_slice(":", 0)
		port = authority.substr(host.length() + 1)
	var number: int = _decimal(port)
	if host.is_empty() or "@" in host or " " in host or "[" in host or "]" in host or number < 1 or number > 65535:
		return PackedStringArray()
	return PackedStringArray([scheme, host, str(number), path])


static func redirect_target(location: String, from: String) -> String:
	if location.begins_with("http://") or location.begins_with("https://"):
		return location
	var parts: PackedStringArray = split_url(from)
	if parts.is_empty() or not location.begins_with("/"):
		return ""
	if location.begins_with("//"):
		return parts[0] + ":" + location
	var host: String = "[" + parts[1] + "]" if ":" in parts[1] else parts[1]
	return "%s://%s:%s%s" % [parts[0], host, parts[2], location]


static func redirect_allowed(from: String, to: String) -> bool:
	return not split_url(to).is_empty() and not (from.begins_with("https://") and to.begins_with("http://"))


static func _header(client: HTTPClient, field: String) -> String:
	var headers: Dictionary = client.get_response_headers_as_dictionary()
	var value: String = ""
	for key: String in headers:
		if key.to_lower() == field:
			if not value.is_empty():
				return ""
			value = str(headers[key]).strip_edges()
	return value


static func _range_size(header: String, offset: int) -> int:
	var words: PackedStringArray = header.split(" ", false)
	if offset <= 0 or words.size() != 2 or words[0].to_lower() != "bytes":
		return -1
	var parts: PackedStringArray = words[1].split("/")
	if parts.size() != 2:
		return -1
	var span: PackedStringArray = parts[0].split("-")
	if span.size() != 2 or _decimal(span[0]) != offset:
		return -1
	var last: int = _decimal(span[1])
	if last < offset or (parts[1] != "*" and _decimal(parts[1]) <= last):
		return -1
	return last - offset + 1


func _url_of(remote: String) -> String:
	return base_url + "/" + remote.uri_encode()


func _fail(into: FileAccess, result: Error, why: String) -> Error:
	last_why = why
	return _close(into, result)


## GETs `url` into the part (or into _body when `part` is ""), giving the host `answer_within` ms to resolve, connect
## and begin its answer.
func _request(url: String, part: String, answer_within: int) -> Error:
	last_why = ""
	var into: FileAccess = null
	var offset: int = 0
	if not part.is_empty():
		into = AtomicFile.open_part(part)
		if into == null:
			return _fail(null, ERR_FILE_CANT_WRITE, "the part %s cannot be written" % part)
		offset = into.get_position()
	var current: String = url
	# One deadline for the whole read, every redirect hop and, for a manifest (no part), its body too (the 2026-12-01
	# review, F11); a download's body keeps its idle limit instead.
	var deadline: int = Time.get_ticks_msec() + answer_within
	for _hop: int in REDIRECTS + 1:
		var parts: PackedStringArray = split_url(current)
		if parts.is_empty():
			return _fail(into, ERR_INVALID_PARAMETER, "not an http(s) address: " + current)
		if parts[0] == "http" and not allow_plain:
			return _fail(into, ERR_UNAUTHORIZED, "plain http refused: " + current)
		var client := HTTPClient.new()
		var err: Error = client.connect_to_host(parts[1], parts[2].to_int(),
			TLSOptions.client() if parts[0] == "https" else null)
		if err != OK:
			return _fail(into, err, "cannot connect to " + parts[1])
		if not await _wait(client, [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING], deadline) \
				or client.get_status() != HTTPClient.STATUS_CONNECTED:
			return _fail(into, ERR_CANT_CONNECT, "%s cannot be reached" % parts[1])
		var headers := PackedStringArray([AGENT, "Accept: */*"])
		if offset > 0:
			headers.append("Range: bytes=%d-" % offset)
		err = client.request(HTTPClient.METHOD_GET, parts[3], headers)
		if err != OK:
			return _fail(into, err, "the request could not be sent")
		if not await _wait(client, [HTTPClient.STATUS_REQUESTING], deadline) or not client.has_response():
			return _fail(into, ERR_CONNECTION_ERROR, "no answer from " + parts[1])
		var code: int = client.get_response_code()
		if code in [301, 302, 303, 307, 308]:
			var next: String = redirect_target(_header(client, "location"), current)
			client.close()
			if not redirect_allowed(current, next):
				if split_url(next).is_empty():
					return _fail(into, ERR_INVALID_PARAMETER, "missing or invalid redirect Location")
				return _fail(into, ERR_UNAUTHORIZED, "a redirect from https to http refused: " + next)
			current = next
			continue
		if code == 416 and offset > 0:
			client.close()
			return _close(into, OK)
		var span: int = -1
		if code == 206:
			span = _range_size(_header(client, "content-range"), offset)
			var named: int = client.get_response_body_length()
			if span < 0 or (named >= 0 and named != span):
				client.close()
				return _fail(into, ERR_INVALID_DATA, "unexpected Content-Range for offset %d" % offset)
		elif code == 200 and offset > 0 and into != null:
			into.close()
			into = AtomicFile.open_part(part, true)
			if into == null:
				client.close()
				return _fail(null, ERR_FILE_CANT_WRITE, "the part %s cannot be written" % part)
		elif code != 200:
			client.close()
			return _fail(into, ERR_FILE_NOT_FOUND if code == 404 else ERR_QUERY_FAILED, "HTTP %d" % code)
		err = await _read_body(client, into, deadline if into == null else 0, span)
		client.close()
		return _close(into, err)
	return _fail(into, ERR_LINK_FAILED, "too many redirects")


func _read_body(client: HTTPClient, into: FileAccess, deadline: int, span: int) -> Error:
	var named: int = client.get_response_body_length()
	if into == null and named > _cap:
		last_why = "a body of %d bytes, over %d" % [named, _cap]
		return ERR_OUT_OF_MEMORY
	var got: int = 0
	var heard: int = Time.get_ticks_msec()
	while client.get_status() == HTTPClient.STATUS_BODY:
		if deadline > 0 and Time.get_ticks_msec() > deadline:
			last_why = "no whole answer in time"
			return ERR_TIMEOUT
		client.poll()
		var chunk: PackedByteArray = client.read_response_body_chunk()
		if chunk.is_empty():
			if Time.get_ticks_msec() - heard > idle_ms:
				last_why = "nothing came for %d s" % (idle_ms / 1000)
				return ERR_TIMEOUT
			await next_frame()
			continue
		heard = Time.get_ticks_msec()
		got += chunk.size()
		if span >= 0 and got > span:
			last_why = "the response exceeds its Content-Range"
			return ERR_INVALID_DATA
		if into != null:
			if not into.store_buffer(chunk) or into.get_error() != OK:
				var why: Error = into.get_error() if into.get_error() != OK else ERR_FILE_CANT_WRITE
				last_why = "the part could not be written (%s)" % error_string(why)
				return ERR_FILE_CANT_WRITE
		else:
			if _body.size() + chunk.size() > _cap:
				last_why = "a body over %d bytes" % _cap
				return ERR_OUT_OF_MEMORY
			_body.append_array(chunk)
	var status: HTTPClient.Status = client.get_status()
	var whole: bool
	if named >= 0:
		whole = got == named
	elif client.is_response_chunked():
		whole = status == HTTPClient.STATUS_CONNECTED
	else:
		whole = status == HTTPClient.STATUS_CONNECTED or status == HTTPClient.STATUS_DISCONNECTED
	if span >= 0 and got != span:
		whole = false
		named = span
	if not whole:
		last_why = "the connection closed after %d of %s bytes" % [got, str(named) if named >= 0 else "?"]
	return OK if whole else ERR_CONNECTION_ERROR


## Polls while the client is in one of `while_in`; false when the deadline (ticks in ms) passes first.
func _wait(client: HTTPClient, while_in: Array, deadline: int) -> bool:
	client.poll()
	while client.get_status() in while_in:
		if Time.get_ticks_msec() > deadline:
			return false
		await next_frame()
		client.poll()
	return true


static func _close(into: FileAccess, result: Error) -> Error:
	if into != null:
		into.close()
	return result

