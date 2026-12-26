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
	if quality == null or not quality.live or not quality.measured() or quality.blocked():
		show_reading("— ms", "— %", &"text_dim", &"text_dim")
		return
	var ink: StringName = quality.band()
	var time: String = "— ms" if quality.replies().is_empty() else "%d ms" % roundi(minf(quality.average(), CAP))
	show_reading(time, "%d%%" % roundi(quality.loss()), ink, ink)

func widest_texts() -> PackedStringArray:
	return PackedStringArray(["999 ms", "100%", "— ms", "— %"])

func words() -> String:
	return explanation(quality)

static func explanation(measured_by: LinkQuality) -> String:
	var said: PackedStringArray = [
		"Ping: the time to reach the game's host and get an answer back, in milliseconds. Lower is better.",
		"Packet loss: the share of the last tries that got no answer. It is felt as commands that stall."
	]
	if measured_by == null or not measured_by.live:
		said.append("Not measured while there is no connection to the game.")
		return "\n".join(said)
	if not measured_by.measured():
		said.append("Measuring now.")
	elif measured_by.blocked():
		said.append("Ping is blocked or missing here, so there are no numbers.")
	elif measured_by.replies().is_empty():
		said.append("No reply at all: loss 100%.")
	else:
		said.append("Average %d ms · spread ±%d ms · fastest %d ms · slowest %d ms · loss %d%%" % [roundi(measured_by.average()),
			roundi(measured_by.deviation()), roundi(measured_by.fastest()), roundi(measured_by.slowest()), roundi(measured_by.loss())])
	said.append("%d of the last %d samples, one every %d s" % [measured_by.samples.size(), LinkQuality.WINDOW, roundi(LinkQuality.INTERVAL)])
	said.append("Host: " + measured_by.host + (" (%s)" % measured_by.secure if not measured_by.secure.is_empty() else ""))
	return "\n".join(said)
