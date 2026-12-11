# tier: fast own
extends "res://tests/test_support.gd"

const PREDELETE_FREE := "NOTIFICATION_PREDELETE(?:[^\\n]*\\n){0,4}?[^\\n]*get_parent\\(\\) == null"

class Owner extends Node:
	var kept := Label.new()
	var handed := Label.new()
	var listed: Array[Control] = [Control.new()]
	func _init() -> void:
		HeldNodes.own(self)

class Given extends RefCounted:
	var held: Node = null

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await own_checks()
	await every_owner()
	no_hand_frees()
	end_test(0)

func own_checks() -> void:
	var taker := Node.new()
	var owner := Owner.new()
	taker.add_child(owner.handed)
	var kept: int = owner.kept.get_instance_id()
	var listed: int = owner.listed[0].get_instance_id()
	var handed: Label = owner.handed
	owner.free()
	await process_frame
	check(instance_from_id(kept) == null, "a loose node goes with its owner")
	check(instance_from_id(listed) == null, "a loose node in an owner's array goes with it")
	check(is_instance_valid(handed) and handed.get_parent() == taker, "a node handed to a parent stays there")
	taker.free()
	var given := Given.new()
	given.held = Node.new()
	var id: int = given.held.get_instance_id()
	HeldNodes.own(given)
	HeldNodes.release(given)
	await process_frame
	check(instance_from_id(id) == null, "release() frees what an owner holds before the owner goes")

func every_owner() -> void:
	var all: Array[String] = []
	collect("res://src", all)
	all.sort()
	var made: int = 0
	for path: String in all:
		var script := load(path) as GDScript
		if script == null or script.is_abstract() or not script.can_instantiate():
			continue
		if not ClassDB.is_parent_class(script.get_instance_base_type(), &"Node") or needs_arguments(script):
			continue
		var before: Array[int] = Node.get_orphan_node_ids()
		(script.new() as Node).free()
		await process_frame
		made += 1
		var left: PackedStringArray = []
		for id: int in Node.get_orphan_node_ids():
			var node := instance_from_id(id) as Node
			if node == null or before.has(id) or node.get_parent() != null or node.is_queued_for_deletion():
				continue
			left.append("%s (%s)" % [node.name, node.get_class()])
			node.free()
		check(left.is_empty(), "%s made alone and freed leaves no node: %s" % [path, ", ".join(left)])
	check(made > 50, "the owners were made: %d" % made)

func no_hand_frees() -> void:
	var all: Array[String] = []
	collect("res://src", all)
	var pattern := RegEx.create_from_string(PREDELETE_FREE)
	for path: String in all:
		check(pattern.search(FileAccess.get_file_as_string(path)) == null,
			"%s frees its loose nodes on predelete by hand; HeldNodes.own() does that" % path)

static func needs_arguments(script: GDScript) -> bool:
	for method: Dictionary in script.get_script_method_list():
		if method["name"] == "_init":
			var args: Array = method["args"]
			var defaults: Array = method["default_args"]
			return args.size() > defaults.size()
	return false

static func collect(folder: String, into: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			into.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		collect(folder.path_join(sub), into)
