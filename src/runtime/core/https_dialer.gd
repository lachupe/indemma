class_name HttpsDialer
extends RefCounted

const STAGGER_MS: int = 300
const PER_FAMILY: int = 2

var trusted: X509Certificate = null


class Route:
	extends RefCounted
	var scheme: String
	var host: String
	var port: int
	var address: String
	var tls: TLSOptions = null

	func host_header() -> String:
		var usual: bool = port == (443 if scheme == "https" else 80)
		return "Host: " + (host if usual else "%s:%d" % [host, port])

	func url(path: String) -> String:
		var authority: String = "[%s]" % address if ":" in address else address
		return "%s://%s:%d%s" % [scheme, authority, port, path]


class Attempt:
	extends RefCounted
	var address: String
	var _peer := StreamPeerTCP.new()
	var _refused: bool = false

	func start(to: String, port: int) -> void:
		address = to
		_refused = _peer.connect_to_host(to, port) != OK

	func status() -> StreamPeerTCP.Status:
		if _refused:
			return StreamPeerTCP.STATUS_ERROR
		_peer.poll()
		return _peer.get_status()

	func stop() -> void:
		_peer.disconnect_from_host()


static func split_url(url: String) -> PackedStringArray:
	var scheme: String = url.get_slice("://", 0)
	if not "://" in url or scheme not in ["http", "https"]:
		return PackedStringArray()
	var rest: String = url.substr(scheme.length() + 3)
	var slash: int = rest.find("/")
	var host: String = rest if slash < 0 else rest.substr(0, slash)
	var path: String = "/" if slash < 0 else rest.substr(slash)
	var port: String = "443" if scheme == "https" else "80"
	if ":" in host:
		port = host.get_slice(":", 1)
		host = host.get_slice(":", 0)
	if host.is_empty() or not port.is_valid_int():
		return PackedStringArray()
	return PackedStringArray([scheme, host, port, path])


static func candidates(found: PackedStringArray) -> PackedStringArray:
	var fourth := PackedStringArray()
	var sixth := PackedStringArray()
	for address: String in found:
		if ":" in address:
			sixth.append(address)
		else:
			fourth.append(address)
	var ordered := PackedStringArray()
	for index: int in PER_FAMILY:
		if index < fourth.size():
			ordered.append(fourth[index])
		if index < sixth.size():
			ordered.append(sixth[index])
	return ordered


func dial(scheme: String, host: String, port: int, deadline: int) -> Route:
	var route := Route.new()
	route.scheme = scheme
	route.host = host
	route.port = port
	route.address = host
	if scheme == "https":
		route.tls = TLSOptions.client(trusted, host)
	if host.is_valid_ip_address():
		return route
	var ordered: PackedStringArray = candidates(await _addresses(host, deadline))
	if ordered.size() == 1:
		route.address = ordered[0]
	elif ordered.size() > 1:
		var reached: String = await _first_connected(ordered, port, deadline)
		if not reached.is_empty():
			route.address = reached
	return route


func _addresses(host: String, deadline: int) -> PackedStringArray:
	var found := PackedStringArray()
	var item: int = IP.resolve_hostname_queue_item(host)
	if item == IP.RESOLVER_INVALID_ID:
		return found
	while IP.get_resolve_item_status(item) == IP.RESOLVER_STATUS_WAITING and Time.get_ticks_msec() <= deadline:
		await _next_frame()
	if IP.get_resolve_item_status(item) == IP.RESOLVER_STATUS_DONE:
		for address: Variant in IP.get_resolve_item_addresses(item):
			found.append(str(address))
	IP.erase_resolve_item(item)
	return found


func _attempt() -> Attempt:
	return Attempt.new()


func _first_connected(ordered: PackedStringArray, port: int, deadline: int) -> String:
	var trying: Array[Attempt] = []
	var next: int = 0
	var next_at: int = 0
	var reached: String = ""
	while reached.is_empty() and Time.get_ticks_msec() <= deadline:
		if next < ordered.size() and (trying.is_empty() or Time.get_ticks_msec() >= next_at):
			var attempt: Attempt = _attempt()
			attempt.start(ordered[next], port)
			trying.append(attempt)
			next += 1
			next_at = Time.get_ticks_msec() + STAGGER_MS
		for index: int in range(trying.size() - 1, -1, -1):
			var status: StreamPeerTCP.Status = trying[index].status()
			if status == StreamPeerTCP.STATUS_CONNECTED:
				reached = trying[index].address
			elif status != StreamPeerTCP.STATUS_CONNECTING:
				trying[index].stop()
				trying.remove_at(index)
				next_at = 0
		if trying.is_empty() and next >= ordered.size():
			break
		if reached.is_empty():
			await _next_frame()
	for attempt: Attempt in trying:
		attempt.stop()
	return reached


func _next_frame() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	await tree.process_frame
