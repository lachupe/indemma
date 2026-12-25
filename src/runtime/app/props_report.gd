class_name PropsReport
extends RefCounted


static func text(ports: Contexts) -> String:
	if ports.map.catalogue() == null or ports.body_view.current.is_empty():
		return "No room."
	var items: Array[Dictionary] = ports.map.overlay().baked_items(ports.map.catalogue(), ports.body_view.current,
		ports.map.overlay().resolve(ports.map.catalogue(), ports.body_view.current))
	if items.is_empty():
		return "The props layer holds no props for this room."
	var lines: PackedStringArray = []
	for item: Dictionary in items:
		lines.append("%s · %s (%s): %s" % [item["prop"], item.get("builder", ""), item.get("origin", ""), item.get("evidence", "")])
	return "Props from the props layer:\n" + "\n".join(lines)

static func show(ports: Contexts) -> void:
	ports.ui.props_report.dialog_text = text(ports)
	ports.ui.props_report.popup_centered(Vector2i(560, 360))
