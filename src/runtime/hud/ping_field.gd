class_name PingField
extends StatField

const CAP: float = 999.0

var quality: LinkQuality = null

func _init() -> void:
	super()
	name = "PingField"
	refresh()

func bind(measured_by: LinkQuality) -> void:
	quality = measured_by
	quality.changed.connect(refresh)
	refresh()

func refresh() -> void:
	if quality == null or not quality.live or not quality.measured() or (quality.blocked() and not quality.silent()):
		show_reading("— ms", "— %", &"text_dim", &"text_dim")
		return
	if quality.silent():
		show_reading("no", "reply", &"danger", &"danger")
		return
	var ink: StringName = quality.band()
	var time: String = "— ms" if quality.replies().is_empty() else "%d ms" % roundi(minf(quality.average(), CAP))
	show_reading(time, "%d%%" % roundi(quality.loss()), ink, ink)

func widest_texts() -> PackedStringArray:
	return PackedStringArray(["999 ms", "100%", "— ms", "— %", "no", "reply"])

func words() -> String:
	return explanation(quality)

static func explanation(measured_by: LinkQuality) -> String:
	if measured_by == null or not measured_by.live:
		return "Not connected"
	if measured_by.silent():
		return "%s\nThe connection may be lost" % measured_by.silence_words()
	var said: PackedStringArray = []
	if not measured_by.measured():
		said.append("Measuring")
	elif measured_by.blocked():
		said.append("Ping blocked here")
	elif measured_by.replies().is_empty():
		said.append("No reply · loss 100%")
	else:
		said.append("%d ms · loss %d%%" % [roundi(measured_by.average()), roundi(measured_by.loss())])
		said.append("%d–%d ms · ±%d" % [roundi(measured_by.fastest()), roundi(measured_by.slowest()), roundi(measured_by.deviation())])
	said.append(measured_by.host + (" (%s)" % measured_by.secure if not measured_by.secure.is_empty() else ""))
	return "\n".join(said)
