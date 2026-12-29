class_name SecretDark
extends Node

const PANE_PARAMETER: StringName = &"house_dark"

var _catalogue: MapCatalogue = null
var _from: String = ""
var _direction: String = ""
var _dark: bool = false

static func hang(holder: Node3D, catalogue: MapCatalogue, from: String, direction: String) -> SecretDark:
	if holder == null or catalogue == null or not catalogue.room_table.has(from) \
			or not (KnownWays.secret_of(catalogue, from, direction) \
			or DiscoveryPolicy.row_conceals(WayRecords.side_row(catalogue, from, direction))):
		return null
	var made := SecretDark.new()
	made.name = "SecretDark"
	holder.add_child(made)
	made.watch(catalogue, from, direction)
	return made

func watch(catalogue: MapCatalogue, from: String, direction: String) -> void:
	_catalogue = catalogue
	_from = from
	_direction = direction
	var policy := DiscoveryPolicy.of(catalogue)
	policy.secrets_changed.connect(_on_secrets)
	policy.changing.connect(_on_changing)
	follow()

func hidden() -> bool:
	var row := WayRecords.side_row(_catalogue, _from, _direction)
	if row.is_empty():
		return DiscoveryPolicy.of(_catalogue).way_unknown(_catalogue, _from, _direction)
	return HouseDoor.kept_from(_catalogue, row, _from)

func follow() -> void:
	_dark = hidden()
	for part: Node in get_parent().find_children("*", "GeometryInstance3D", true, false):
		var drawn := part as GeometryInstance3D
		if drawn.has_meta(PropLights.PORCH_LAMP):
			PropLights.put_porch_out(drawn, _dark)
			continue
		var panes := PieceSurfaces.own_override(drawn) as ShaderMaterial if drawn is MultiMeshInstance3D else null
		if panes != null and panes.shader == HouseKitCrown.WINDOW_SHADER:
			drawn.set_instance_shader_parameter(PANE_PARAMETER, 1.0 if _dark else 0.0)

func _on_secrets(_id: String, _way: String) -> void:
	follow()

func _on_changing() -> void:
	_follow_if_changed.call_deferred()

func _follow_if_changed() -> void:
	if hidden() != _dark:
		follow()
