class_name SelectionMarker
extends Node3D

# What the overlay editor has hold of, drawn on the floor: a ring round a prop with a tick
# for the way it faces, a frame round a room, and a cross where "Add prop here" was asked.
#
# Thin, flat and drawn over whatever stands there, so that it reads at room framing without
# covering the thing it marks. It carries no text: the editor's panel says what is selected.

const COLOUR := Color(1.0, 0.78, 0.25, 0.92)
## The room's places while it is selected: dimmer, so that the selection stands out among them.
const HANDLE_COLOUR := Color(0.62, 0.86, 0.95, 0.75)
const HANDLE_RADIUS: float = 0.45
## How far above the floor the marks are drawn. They ignore depth, so this only keeps them
## off the floor's own plane where the renderer might still sort them under it.
const LIFT: float = 0.04

var ring := MeshInstance3D.new()
var tick := MeshInstance3D.new()
var frame := MeshInstance3D.new()
var cross := MeshInstance3D.new()
## Drawn where they are in the world, not where the selection is, so they hang from a node of
## their own that ignores this one's transform.
var handles := Node3D.new()
var _ring_radius: float = -1.0
var _handle_mesh: ArrayMesh = ring_mesh(HANDLE_RADIUS, 0.07, 24)
var _handle_material := StandardMaterial3D.new()

func _init() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = COLOUR
	material.no_depth_test = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.render_priority = 10
	for part: MeshInstance3D in [ring, tick, frame, cross]:
		part.material_override = material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visible = false
		add_child(part)
	tick.mesh = strip_mesh(Vector3.ZERO, Vector3(0.0, 0.0, 1.0), 0.08)
	_handle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_handle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_handle_material.albedo_color = HANDLE_COLOUR
	_handle_material.no_depth_test = true
	_handle_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_handle_material.render_priority = 9
	handles.top_level = true
	handles.name = "Places"
	add_child(handles)
	frame.mesh = frame_mesh(Grid.SIZE / 2 - 0.15, 0.12)
	cross.mesh = cross_mesh(0.7, 0.08)

## Rings a prop, `radius` across its footprint, with a tick along the way it faces.
func show_prop(holder: Node3D, radius: float) -> void:
	visible = true
	frame.visible = false
	if not is_equal_approx(radius, _ring_radius):
		ring.mesh = ring_mesh(radius, 0.08, 40)
		_ring_radius = radius
	var floor_point: Vector3 = holder.global_position
	global_transform = Transform3D(Basis(Vector3.UP, holder.global_rotation.y), floor_point + Vector3.UP * LIFT)
	ring.visible = true
	# A piece's front is its local +Z; the tick runs from the ring outwards that way.
	tick.visible = true
	tick.position = Vector3(0.0, 0.0, radius)
	tick.scale = Vector3(1.0, 1.0, maxf(0.6, radius * 0.6))

## Rings one of a room's places -- a way up or down, a spot, a slot -- with a tick for its facing.
func show_place(point: Vector3, yaw: float) -> void:
	visible = true
	frame.visible = false
	if not is_equal_approx(_ring_radius, 0.7):
		ring.mesh = ring_mesh(0.7, 0.08, 40)
		_ring_radius = 0.7
	global_transform = Transform3D(Basis(Vector3.UP, yaw), point + Vector3.UP * LIFT)
	ring.visible = true
	tick.visible = true
	tick.position = Vector3(0.0, 0.0, 0.7)
	tick.scale = Vector3(1.0, 1.0, 0.8)

## Draws a small ring at each of the selected room's places, which is where they can be taken.
func show_handles(points: Array[Vector3]) -> void:
	visible = true
	while handles.get_child_count() < points.size():
		var handle := MeshInstance3D.new()
		handle.mesh = _handle_mesh
		handle.material_override = _handle_material
		handle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		handles.add_child(handle)
	for index: int in range(handles.get_child_count()):
		var handle: MeshInstance3D = handles.get_child(index)
		handle.visible = index < points.size()
		if handle.visible:
			handle.global_position = points[index] + Vector3.UP * LIFT
	handles.visible = true

func hide_handles() -> void:
	handles.visible = false

## Frames a room, centred on `center`, its floor's middle.
func show_room(center: Vector3) -> void:
	visible = true
	ring.visible = false
	tick.visible = false
	frame.visible = true
	global_transform = Transform3D(Basis.IDENTITY, center + Vector3.UP * LIFT)

## Marks a point on a room's floor where something is about to be added.
func show_point(point: Vector3) -> void:
	cross.visible = true
	cross.global_position = point + Vector3.UP * LIFT

func hide_point() -> void:
	cross.visible = false

func clear() -> void:
	visible = false
	cross.visible = false
	handles.visible = false

static func surface(vertices: PackedVector3Array) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## A flat ring of quads.
static func ring_mesh(radius: float, width: float, segments: int) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var inner: float = maxf(radius - width / 2, 0.0)
	var outer: float = radius + width / 2
	for i: int in range(segments):
		var a: float = TAU * i / segments
		var b: float = TAU * (i + 1) / segments
		var da := Vector3(cos(a), 0.0, sin(a))
		var db := Vector3(cos(b), 0.0, sin(b))
		vertices.append_array([da * inner, da * outer, db * outer, da * inner, db * outer, db * inner])
	return surface(vertices)

## A flat strip from `from` to `to`, `width` across.
static func strip_mesh(from: Vector3, to: Vector3, width: float) -> ArrayMesh:
	return surface(strip_vertices(from, to, width))

## The strip's two triangles (strip_mesh()), read by the outlines made of strips without a mesh made and read back.
static func strip_vertices(from: Vector3, to: Vector3, width: float) -> PackedVector3Array:
	var along: Vector3 = (to - from).normalized()
	var aside: Vector3 = along.cross(Vector3.UP).normalized() * width / 2
	return PackedVector3Array([from - aside, from + aside, to + aside, from - aside, to + aside, to - aside])

## A square outline, `half` from the middle to each side.
static func frame_mesh(half: float, width: float) -> ArrayMesh:
	var corners: Array[Vector3] = [Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(half, 0, half), Vector3(-half, 0, half)]
	var vertices := PackedVector3Array()
	for i: int in range(4):
		vertices.append_array(strip_vertices(corners[i], corners[(i + 1) % 4], width))
	return surface(vertices)

## Two crossed strips, `reach` from the middle along each diagonal.
static func cross_mesh(reach: float, width: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	vertices.append_array(strip_vertices(Vector3(-reach, 0, -reach), Vector3(reach, 0, reach), width))
	vertices.append_array(strip_vertices(Vector3(-reach, 0, reach), Vector3(reach, 0, -reach), width))
	return surface(vertices)
