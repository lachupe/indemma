# tier: fast
extends "res://tests/test_support.gd"

# The launcher's HTTP source (FEAT.424 slice 3, review finding 8) against a small HTTP server in this test's own
# process, on 127.0.0.1 only (never an outside host): a whole file; a download broken after N bytes (the server closes
# mid-body), its part kept, then resumed with a Range request (206); a server that ignores Range (200: the part starts
# over); a part already whole (416); a chain of redirects (302); a manifest that is not there (404: MISSING) told from a
# host that does not answer (FAILED); a manifest over the cap; plain http refused unless allowed (tests only). The
# update check's short limit: a server error (503) and a host that takes the connection but never answers are FAILED,
# the silent one within the read's answer limit (shortened here), far under the download's idle limit; the limit itself
# is a few seconds (the user, 2026-12-01: "the launcher should start without updates server being available!").
#
#   ./run.sh --headless --script tests/launcher_http_smoke.gd

var failed: bool = false


## A server for the test. Paths: /files/<name> (Range honoured), /norange/<name> (Range ignored), /break/<n>/<name>
## (the length of the whole answer named, n bytes sent, then closed), /hop/<k>/<path> (302 to /hop/<k-1>/<path>, k = 0
## to /<path>), /stall/<n>/<name> (the whole length named, n bytes sent, then nothing for 2 s); a name it does not
## hold is 404. Each request's path and Range are kept in `seen`.
class LocalServer:
	extends RefCounted
	var server := TCPServer.new()
	var files: Dictionary[String, PackedByteArray] = {}
	var seen: PackedStringArray = []
	var running: bool = false

	func start() -> int:
		if server.listen(0, "127.0.0.1") != OK:
			return -1
		running = true
		_serve()
		return server.get_local_port()

	func stop() -> void:
		running = false
		server.stop()

	func _serve() -> void:
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		while running:
			if server.is_connection_available():
				await _answer(server.take_connection())
			await tree.process_frame

	func _answer(peer: StreamPeerTCP) -> void:
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		var request := PackedByteArray()
		var waited: int = 0
		while not request.get_string_from_ascii().contains("\r\n\r\n") and waited < 300:
			peer.poll()
			var available: int = peer.get_available_bytes()
			if available > 0:
				var got: Array = peer.get_partial_data(available)
				var chunk: PackedByteArray = got[1]
				request.append_array(chunk)
			else:
				waited += 1
				await tree.process_frame
		var head: String = request.get_string_from_ascii()
		var path: String = head.get_slice(" ", 1)
		var from: int = -1
		for line: String in head.split("\r\n"):
			if line.to_lower().begins_with("range: bytes="):
				from = line.get_slice("=", 1).get_slice("-", 0).to_int()
		seen.append("%s %d" % [path, from])
		if path.begins_with("/stall/"):
			var pieces: PackedStringArray = path.trim_prefix("/").split("/")
			var body: PackedByteArray = files.get(pieces[pieces.size() - 1], PackedByteArray())
			_send(peer, "200 OK", [], body, pieces[1].to_int())
			await tree.create_timer(2.0).timeout
		else:
			_respond(peer, path, from)
		peer.disconnect_from_host()

	func _respond(peer: StreamPeerTCP, path: String, from: int) -> void:
		var pieces: PackedStringArray = path.trim_prefix("/").split("/")
		var kind: String = pieces[0]
		if kind == "down":
			_send(peer, "503 Service Unavailable", [], "down".to_utf8_buffer())
			return
		if kind == "hop":
			var left: int = pieces[1].to_int()
			var rest: String = "/".join(pieces.slice(2))
			var location: String = "/hop/%d/%s" % [left - 1, rest] if left > 0 else "/" + rest
			_send(peer, "302 Found", ["Location: " + location], PackedByteArray())
			return
		var name: String = pieces[pieces.size() - 1]
		if not files.has(name):
			_send(peer, "404 Not Found", [], "not here".to_utf8_buffer())
			return
		var body: PackedByteArray = files[name]
		if kind == "break":
			var cut: int = pieces[1].to_int()
			_send(peer, "200 OK", [], body, cut)
		elif kind == "norange" or from < 0:
			_send(peer, "200 OK", [], body)
		elif from >= body.size():
			_send(peer, "416 Range Not Satisfiable", ["Content-Range: bytes */%d" % body.size()], PackedByteArray())
		else:
			_send(peer, "206 Partial Content", ["Content-Range: bytes %d-%d/%d" % [from, body.size() - 1, body.size()]],
				body.slice(from))

	## Sends an answer naming the body's whole length; `cut` bytes of it only when cut >= 0.
	func _send(peer: StreamPeerTCP, status: String, headers: Array, body: PackedByteArray, cut: int = -1) -> void:
		var head: String = "HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n" % [status, body.size()]
		for header: String in headers:
			head += header + "\r\n"
		peer.put_data((head + "\r\n").to_ascii_buffer())
		peer.put_data(body if cut < 0 else body.slice(0, cut))


func run() -> void:
	var server := LocalServer.new()
	var body := PackedByteArray()
	for index: int in 5000:
		body.append((index * 7 + 3) % 251)
	server.files["pack.bin"] = body
	server.files["manifest.json"] = "{\"schema\": 1}".to_utf8_buffer()
	var port: int = server.start()
	check(port > 0, "the local server listens")
	var address: String = "http://127.0.0.1:%d" % port
	var folder: String = test_path("launcher-http")
	DirAccess.make_dir_recursive_absolute(folder)
	var part: String = folder.path_join("pack.bin.part")

	check_eq(await source(address + "/files").fetch("pack.bin", part), OK, "a whole file comes")
	check_eq(FileAccess.get_file_as_bytes(part), body, "byte for byte")

	DirAccess.remove_absolute(part)
	var broken: Error = await source(address + "/break/1200").fetch("pack.bin", part)
	check(broken != OK, "a close mid-body is a broken download, not a whole one (%s)" % error_string(broken))
	check_eq(LauncherInstaller.file_size(part), 1200, "what came is kept")
	check_eq(await source(address + "/files").fetch("pack.bin", part), OK, "the next fetch resumes it")
	check(server.seen[server.seen.size() - 1] == "/files/pack.bin 1200", "with a Range from where it broke: %s"
		% server.seen[server.seen.size() - 1])
	check_eq(FileAccess.get_file_as_bytes(part), body, "and the file is whole")

	check_eq(await source(address + "/files").fetch("pack.bin", part), OK, "a part already whole: the server says 416")
	check_eq(FileAccess.get_file_as_bytes(part), body, "and the part is left as it is")

	DirAccess.remove_absolute(part)
	await source(address + "/break/700").fetch("pack.bin", part)
	check_eq(await source(address + "/norange").fetch("pack.bin", part), OK, "a server that ignores Range sends it all")
	check_eq(FileAccess.get_file_as_bytes(part), body, "and the part starts over, not doubled")

	DirAccess.remove_absolute(part)
	check_eq(await source(address + "/hop/3/files").fetch("pack.bin", part), OK, "a chain of redirects is followed")
	check_eq(FileAccess.get_file_as_bytes(part), body, "to the file")

	var found: LauncherSource.Reply = await source(address + "/files").read("manifest.json")
	check(found.found == LauncherSource.Found.THERE and found.body.get_string_from_utf8() == "{\"schema\": 1}",
		"a manifest reads")
	var missing: LauncherSource.Reply = await source(address + "/files").read("delta.json")
	check_eq(missing.found, LauncherSource.Found.MISSING, "a 404 is not there")
	var cut: LauncherSource.Reply = await source(address + "/break/5").read("manifest.json")
	check_eq(cut.found, LauncherSource.Found.FAILED, "a manifest cut short could not be read")
	var big: LauncherSource.Reply = await source(address + "/files").read("pack.bin", 1000)
	check_eq(big.found, LauncherSource.Found.FAILED, "a body over the cap is refused")
	var plain := LauncherHttpSource.new(address + "/files")
	var refused: LauncherSource.Reply = await plain.read("manifest.json")
	check(refused.found == LauncherSource.Found.FAILED and "plain http" in refused.why, "plain http is refused: %s"
		% refused.why)

	var down: LauncherSource.Reply = await source(address + "/down").read("manifest.json")
	check_eq(down.found, LauncherSource.Found.FAILED, "a server error (503) could not be read, not missing")

	check(LauncherHttpSource.ANSWER_MS > 0 and LauncherHttpSource.ANSWER_MS <= 5000,
		"the update check gives a host at most 5 s to connect and answer (%d ms)" % LauncherHttpSource.ANSWER_MS)
	check(LauncherHttpSource.ANSWER_MS < LauncherHttpSource.new("https://127.0.0.1").idle_ms,
		"less than a download's idle limit")
	var silent := TCPServer.new()
	check_eq(silent.listen(0, "127.0.0.1"), OK, "a silent server listens (and never answers)")
	var quiet: LauncherHttpSource = source("http://127.0.0.1:%d" % silent.get_local_port())
	quiet.answer_ms = 400
	var since: int = Time.get_ticks_msec()
	var unanswered: LauncherSource.Reply = await quiet.read("manifest.json")
	var took: int = Time.get_ticks_msec() - since
	check_eq(unanswered.found, LauncherSource.Found.FAILED, "a host that never answers could not be read")
	check(took >= 300 and took < quiet.idle_ms, "given up after the answer limit, not the idle one (%d ms)" % took)
	silent.stop()
	var trickle: LauncherHttpSource = source(address + "/stall/5")
	trickle.answer_ms = 600
	var began: int = Time.get_ticks_msec()
	var stalled: LauncherSource.Reply = await trickle.read("manifest.json")
	var waited_ms: int = Time.get_ticks_msec() - began
	check(stalled.found == LauncherSource.Found.FAILED and waited_ms < 1800,
		"a manifest whose body stalls is given up within the read's one deadline, not the idle limit (F11, %d ms)"
		% waited_ms)

	server.stop()
	var gone: LauncherSource.Reply = await source(address + "/files").read("manifest.json")
	check_eq(gone.found, LauncherSource.Found.FAILED, "a host that does not answer could not be read, not missing")
	print("launcher_http_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func source(url: String) -> LauncherHttpSource:
	var made := LauncherHttpSource.new(url)
	made.allow_plain = true
	made.idle_ms = 5000
	return made
