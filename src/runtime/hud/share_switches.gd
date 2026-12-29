class_name ShareSwitches
extends RefCounted

const SEND_GROUP: String = "What you send"
const EXAMINE_GROUP: String = "What Indemma examines by itself"
const DEVELOPER_WORDS: String = "Do not wait after a fight (developer)"
const SEND_LABELS: Dictionary[String, String] = {FindsShare.ROOMS: "Send rooms", FindsShare.EXITS: "Send exits", FindsShare.ITEMS: "Send items",
	FindsShare.MOBS: "Send creatures", FindsShare.OBJECTS: "Send objects", FindsShare.TICKETS: "Send my tickets and bug reports",
	FindsShare.LOOK: "Send my avatar"}
const EXAMINE_LABELS: Dictionary[String, String] = {FindsShare.ITEMS: "Examine items", FindsShare.MOBS: "Examine creatures, never players",
	FindsShare.OBJECTS: "Examine objects"}

static func register(registry: MenuRegistry, share: FindsShare) -> void:
	var data: String = SettingsWindow.PATH + "/" + SettingsWindow.DATA
	var collector: Collector = share.collector
	registry.add_separator(data, 40, SEND_GROUP)
	for index: int in FindsShare.PARTS.size():
		var part: String = FindsShare.PARTS[index]
		registry.add_check(StringName("game.send." + part), data, SEND_LABELS[part], share.switch_part.bind(part),
			func() -> bool: return share.shares[part], 41 + index)
	registry.add_separator(data, 50, EXAMINE_GROUP)
	for index: int in Collector.KINDS.size():
		var kind: String = Collector.KINDS[index]
		registry.add_check(StringName("game.examine." + kind), data, EXAMINE_LABELS[kind], collector.switch_kind.bind(kind),
			collector.kind_on.bind(kind), 51 + index).when(collector.kind_allowed.bind(kind), "Needs \"%s\"." % SEND_LABELS[kind])
	registry.add_check(&"game.examine.developer", data, DEVELOPER_WORDS, collector.switch_developer,
		func() -> bool: return collector.mode == Collector.DEVELOPER, 60).when(
		func() -> bool: return registry.developer and collector.active(), "Needs %s and an Examine switch on." % MenuRegistry.DEVELOPER_OPTIONS)
