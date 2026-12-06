class_name ResourceMemo
extends RefCounted

static var _named: Dictionary[String, ResourceMemo] = {}

var most: int = 0
var _held: Dictionary = {}


static func named(name: String, limit: int = 0) -> ResourceMemo:
	var found: ResourceMemo = _named.get(name)
	if found == null:
		assert(Threads.main(), "ResourceMemo is main-thread only")
		found = ResourceMemo.new()
		found.most = limit
		_named[name] = found
	return found


static func clear_all() -> void:
	_named.clear()


static func held() -> int:
	var count: int = 0
	for name: String in _named:
		count += _named[name].size()
	return count


func has(key: Variant) -> bool:
	return _held.has(key)


func at(key: Variant) -> Variant:
	return _held.get(key)


func keep(key: Variant, value: Variant) -> Variant:
	if most > 0 and _held.size() >= most:
		_held.clear()
	_held[key] = value
	return value


func size() -> int:
	return _held.size()


func items() -> Dictionary:
	return _held.duplicate()
