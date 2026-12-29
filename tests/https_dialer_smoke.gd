# tier: fast
extends "res://tests/test_support.gd"

const HOST: String = "dialer.test"

var failed: bool = false


class Scripted:
	extends HttpsDialer.Attempt
	var answer: StreamPeerTCP.Status

	func _init(said: StreamPeerTCP.Status) -> void:
		answer = said

	func start(to: String, _port: int) -> void:
		address = to

	func status() -> StreamPeerTCP.Status:
		return answer

	func stop() -> void:
		pass


class Fake:
	extends HttpsDialer
	var found := PackedStringArray()
	var says: Dictionary[String, StreamPeerTCP.Status] = {}
	var started: PackedStringArray = []

	func _addresses(_host: String, _deadline: int) -> PackedStringArray:
		return found

	func _attempt() -> HttpsDialer.Attempt:
		return Picked.new(self)


class Picked:
	extends HttpsDialer.Attempt
	var owner: Fake
	var chosen: HttpsDialer.Attempt

	func _init(dialer: Fake) -> void:
		owner = dialer

	func start(to: String, port: int) -> void:
		address = to
		owner.started.append(to)
		chosen = Scripted.new(owner.says[to]) if owner.says.has(to) else HttpsDialer.Attempt.new()
		chosen.start(to, port)

	func status() -> StreamPeerTCP.Status:
		return chosen.status()

	func stop() -> void:
		chosen.stop()


class TlsServer:
	extends RefCounted
	var server := TCPServer.new()
	var key: CryptoKey
	var certificate: X509Certificate
	var seen: PackedStringArray = []
	var reply: String = ""
	var running: bool = false

	func start() -> int:
		var crypto := Crypto.new()
		key = crypto.generate_rsa(2048)
		certificate = crypto.generate_self_signed_certificate(key, "CN=%s,O=Indemma,C=IT" % HOST)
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
		var tls := StreamPeerTLS.new()
		if tls.accept_stream(peer, TLSOptions.server(key, certificate)) != OK:
			return
		var until: int = Time.get_ticks_msec() + 3000
		var request := PackedByteArray()
		while Time.get_ticks_msec() < until and not _whole(request):
			tls.poll()
			if tls.get_status() == StreamPeerTLS.STATUS_CONNECTED:
				var available: int = tls.get_available_bytes()
				if available > 0:
					var got: Array = tls.get_partial_data(available)
					var chunk: PackedByteArray = got[1]
					request.append_array(chunk)
			elif tls.get_status() != StreamPeerTLS.STATUS_HANDSHAKING:
				return
			await tree.process_frame
		seen.append(request.get_string_from_utf8())
		var body: PackedByteArray = reply.to_utf8_buffer()
		var head: String = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % body.size()
		tls.put_data(head.to_ascii_buffer())
		tls.put_data(body)
		for _frame: int in 3:
			tls.poll()
			await tree.process_frame
		tls.disconnect_from_stream()

	func _whole(request: PackedByteArray) -> bool:
		var text: String = request.get_string_from_utf8()
		var split: int = text.find("\r\n\r\n")
		if split < 0:
			return false
		for line: String in text.left(split).split("\r\n"):
			if line.to_lower().begins_with("content-length:"):
				return request.size() >= split + 4 + line.get_slice(":", 1).to_int()
		return true


func run() -> void:
	check_eq(HttpsDialer.candidates(PackedStringArray(["2001:db8::1", "2001:db8::2", "2001:db8::3", "192.0.2.1",
		"192.0.2.2", "192.0.2.3"])), PackedStringArray(["192.0.2.1", "2001:db8::1", "192.0.2.2", "2001:db8::2"]),
		"IPv4 first, the families in turn, two of each")
	await races()
	await over_tls()
	print("https_dialer_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func races() -> void:
	var silent: StreamPeerTCP.Status = StreamPeerTCP.STATUS_CONNECTING
	var open: StreamPeerTCP.Status = StreamPeerTCP.STATUS_CONNECTED
	var dialer := Fake.new()
	dialer.found = PackedStringArray(["192.0.2.1", "2001:db8::1"])
	dialer.says = {"192.0.2.1": silent, "2001:db8::1": open}
	var began: int = Time.get_ticks_msec()
	var route: HttpsDialer.Route = await dialer.dial("https", HOST, 443, began + 5000)
	var took: int = Time.get_ticks_msec() - began
	check_eq(route.address, "2001:db8::1", "a silently dropped first address does not hold up the second")
	check(took >= HttpsDialer.STAGGER_MS and took < 2000, "the second starts after the stagger (%d ms)" % took)
	check_eq(route.host_header(), "Host: " + HOST, "the name stays in the Host header, without the usual port")
	check_eq(route.url("/v1/records"), "https://[2001:db8::1]:443/v1/records", "an IPv6 address goes in brackets")

	dialer = Fake.new()
	dialer.found = PackedStringArray(["2001:db8::1", "192.0.2.1"])
	dialer.says = {"192.0.2.1": open, "2001:db8::1": silent}
	route = await dialer.dial("https", HOST, 443, Time.get_ticks_msec() + 5000)
	check(route.address == "192.0.2.1" and dialer.started == PackedStringArray(["192.0.2.1"]),
		"a player with a dead IPv6 goes straight over IPv4: %s" % str(dialer.started))

	dialer = Fake.new()
	dialer.found = PackedStringArray(["192.0.2.1", "192.0.2.2"])
	dialer.says = {"192.0.2.1": StreamPeerTCP.STATUS_ERROR, "192.0.2.2": open}
	began = Time.get_ticks_msec()
	route = await dialer.dial("https", HOST, 443, began + 5000)
	check(route.address == "192.0.2.2" and Time.get_ticks_msec() - began < HttpsDialer.STAGGER_MS,
		"a refused address moves on at once")

	dialer = Fake.new()
	dialer.found = PackedStringArray(["192.0.2.1", "192.0.2.2"])
	dialer.says = {"192.0.2.1": silent, "192.0.2.2": silent}
	began = Time.get_ticks_msec()
	route = await dialer.dial("https", HOST, 443, began + 600)
	took = Time.get_ticks_msec() - began
	check(route.address == HOST and took >= 600 and took < 1500, "nothing answers: the name is dialled as before (%d ms)" % took)

	dialer = Fake.new()
	route = await dialer.dial("https", HOST, 443, Time.get_ticks_msec() + 1000)
	check_eq(route.address, HOST, "a name that does not resolve is left to the engine")
	route = await dialer.dial("http", "127.0.0.1", 8080, Time.get_ticks_msec() + 1000)
	check(route.address == "127.0.0.1" and route.tls == null and route.host_header() == "Host: 127.0.0.1:8080",
		"an address is dialled as written")


func over_tls() -> void:
	var server := TlsServer.new()
	var port: int = server.start()
	check(port > 0, "the TLS server listens")
	var dialer := Fake.new()
	dialer.trusted = server.certificate
	dialer.found = PackedStringArray(["192.0.2.1", "127.0.0.1"])
	dialer.says = {"192.0.2.1": StreamPeerTCP.STATUS_CONNECTING}

	server.reply = "{\"schema\": 1}"
	var source := LauncherHttpSource.new("https://%s:%d" % [HOST, port])
	source.dialer = dialer
	var read: LauncherSource.Reply = await source.read("manifest.json")
	check(read.found == LauncherSource.Found.THERE and read.body.get_string_from_utf8() == server.reply,
		"the launcher reads over TLS by address, the certificate checked against the name: %s" % read.why)
	check(not server.seen.is_empty() and server.seen[-1].contains("\r\nHost: %s:%d\r\n" % [HOST, port]),
		"with the name as its Host")

	var folder: String = test_path("https-dialer-share")
	DirAccess.make_dir_recursive_absolute(folder.path_join("outbox"))
	server.reply = "{\"ok\": true, \"install_id\": \"%s\", \"token\": \"%s\"}" % ["a".repeat(32), "c".repeat(64)]
	var share := FindsShare.new()
	share.root = folder
	share.dialer = dialer
	get_root().add_child(share)
	share.base_url = "https://%s:%d" % [HOST, port]
	share.shares = DataProgramDialog.all_of(true)
	share.wait = 3600.0
	JsonFile.write(folder.path_join("outbox").path_join("1".repeat(32) + ".json"), {"id": "1".repeat(32), "kind": "request"})
	share.send_next()
	var until: int = Time.get_ticks_msec() + 5000
	while share.install_id.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
	check_eq(share.install_id, "a".repeat(32), "a report's request goes the same way")
	check(server.seen.size() == 2 and server.seen[-1].begins_with("POST /v1/register ")
		and server.seen[-1].contains("\r\nHost: %s:%d\r\n" % [HOST, port]), "with the name as its Host")
	share.queue_free()
	server.stop()
