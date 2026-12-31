class_name SecretDark
extends Node
const LapSpy_secret_dark = preload("res://tools/lap_spy.gd")

const PANE_PARAMETER: StringName = &"house_dark"

var _catalogue: MapCatalogue = null
var _from: String = ""
var _direction: String = ""
var _dark: bool = false

static func hang(holder: Node3D, catalogue: MapCatalogue, from: String, direction: String) -> SecretDark:
	LapSpy_secret_dark.lap("secret_dark:12")
	if holder == null or catalogue == null or not catalogue.room_table.has(from) \
			or not (KnownWays.secret_of(catalogue, from, direction) \
			or DiscoveryPolicy.row_conceals(WayRecords.side_row(catalogue, from, direction))):
		LapSpy_secret_dark.lap("secret_dark:15")
		return null
	LapSpy_secret_dark.lap("secret_dark:16")
	var made := SecretDark.new()
	LapSpy_secret_dark.lap("secret_dark:17")
	made.name = "SecretDark"
	LapSpy_secret_dark.lap("secret_dark:18")
	holder.add_child(made)
	LapSpy_secret_dark.lap("secret_dark:19")
	made.watch(catalogue, from, direction)
	LapSpy_secret_dark.lap("secret_dark:20")
	return made

func watch(catalogue: MapCatalogue, from: String, direction: String) -> void:
	LapSpy_secret_dark.lap("secret_dark:23")
	_catalogue = catalogue
	LapSpy_secret_dark.lap("secret_dark:24")
	_from = from
	LapSpy_secret_dark.lap("secret_dark:25")
	_direction = direction
	LapSpy_secret_dark.lap("secret_dark:26")
	var policy := DiscoveryPolicy.of(catalogue)
	LapSpy_secret_dark.lap("secret_dark:27")
	policy.secrets_changed.connect(_on_secrets)
	LapSpy_secret_dark.lap("secret_dark:28")
	policy.changing.connect(_on_changing)
	LapSpy_secret_dark.lap("secret_dark:29")
	follow()

func hidden() -> bool:
	LapSpy_secret_dark.lap("secret_dark:32")
	var row := WayRecords.side_row(_catalogue, _from, _direction)
	LapSpy_secret_dark.lap("secret_dark:33")
	if row.is_empty():
		LapSpy_secret_dark.lap("secret_dark:34")
		return DiscoveryPolicy.of(_catalogue).way_unknown(_catalogue, _from, _direction)
	LapSpy_secret_dark.lap("secret_dark:35")
	return HouseDoor.kept_from(_catalogue, row, _from)

func follow() -> void:
	LapSpy_secret_dark.lap("secret_dark:38")
	_dark = hidden()
	LapSpy_secret_dark.lap("secret_dark:39")
	for part: Node in get_parent().find_children("*", "GeometryInstance3D", true, false):
		LapSpy_secret_dark.lap("secret_dark:40")
		var drawn := part as GeometryInstance3D
		LapSpy_secret_dark.lap("secret_dark:41")
		if drawn.has_meta(PropLights.PORCH_LAMP):
			LapSpy_secret_dark.lap("secret_dark:42")
			PropLights.put_porch_out(drawn, _dark)
			LapSpy_secret_dark.lap("secret_dark:43")
			continue
		LapSpy_secret_dark.lap("secret_dark:44")
		var panes := PieceSurfaces.own_override(drawn) as ShaderMaterial if drawn is MultiMeshInstance3D else null
		LapSpy_secret_dark.lap("secret_dark:45")
		if panes != null and panes.shader == HouseKitCrown.WINDOW_SHADER:
			LapSpy_secret_dark.lap("secret_dark:46")
			PieceSurfaces.dress(drawn, {PANE_PARAMETER: 1.0 if _dark else null})

func _on_secrets(_id: String, _way: String) -> void:
	LapSpy_secret_dark.lap("secret_dark:49")
	follow()

func _on_changing() -> void:
	LapSpy_secret_dark.lap("secret_dark:52")
	_follow_if_changed.call_deferred()

func _follow_if_changed() -> void:
	LapSpy_secret_dark.lap("secret_dark:55")
	if hidden() != _dark:
		LapSpy_secret_dark.lap("secret_dark:56")
		follow()
