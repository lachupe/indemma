class_name TcpDialer
extends RefCounted

var host: String = ""
var port: int = 0
var error: String = ""
var tcp: StreamPeerTCP = null

var _lookup: int = -1

func _init(to_host: String, to_port: int) -> void:
	host = to_host
	port = to_port
	if host.is_valid_ip_address():
		_dial(host)
		return
	_lookup = IP.resolve_hostname_queue_item(host)
	if _lookup < 0:
		error = "could not look up %s" % host

func looking_up() -> bool:
	return _lookup >= 0

func poll() -> void:
	if _lookup < 0:
		return
	var status: IP.ResolverStatus = IP.get_resolve_item_status(_lookup)
	if status == IP.RESOLVER_STATUS_WAITING:
		return
	var address: String = IP.get_resolve_item_address(_lookup) if status == IP.RESOLVER_STATUS_DONE else ""
	IP.erase_resolve_item(_lookup)
	_lookup = -1
	if address.is_empty():
		error = "could not look up %s" % host
		return
	_dial(address)

func cancel() -> void:
	if _lookup >= 0:
		IP.erase_resolve_item(_lookup)
		_lookup = -1
	if tcp != null:
		tcp.disconnect_from_host()
	tcp = null

func _dial(address: String) -> void:
	tcp = StreamPeerTCP.new()
	var result: Error = tcp.connect_to_host(address, port)
	if result != OK:
		error = "could not connect to %s:%d (error %d)" % [host, port, result]
		tcp = null
