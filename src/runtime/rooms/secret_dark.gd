class_name SecretDark
extends Node

const PANE_PARAMETER: StringName = &"house_dark"

var _catalogue: MapCatalogue = null
var _from: String = ""
var _direction: String = ""

static func hang(holder: Node3D, catalogue: MapCatalogue, from: String, direction: String) -> SecretDark:
	if holder == null or catalogue == null or not catalogue.room_table.has(from) or not KnownWays.secret_of(catalogue, from, direction):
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
	DiscoveryPolicy.of(catalogue).secrets_changed.connect(_on_secrets)
	follow()

func follow() -> void:
	var dark: bool = DiscoveryPolicy.of(_catalogue).way_unknown(_catalogue, _from, _direction)
	for part: Node in get_parent().find_children("*", "GeometryInstance3D", true, false):
		var drawn := part as GeometryInstance3D
		if drawn.has_meta(PropLights.PORCH_LAMP):
			PropLights.put_porch_out(drawn, dark)
		elif drawn is MultiMeshInstance3D and drawn.material_override is ShaderMaterial \
				and (drawn.material_override as ShaderMaterial).shader == HouseKitCrown.WINDOW_SHADER:
			drawn.set_instance_shader_parameter(PANE_PARAMETER, 1.0 if dark else 0.0)

func _on_secrets(_id: String, _way: String) -> void:
	follow()
