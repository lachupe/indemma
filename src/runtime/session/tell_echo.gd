class_name TellEcho
extends RefCounted

const OWN_TELL: String = "You tell "
const ECHO_MARK: String = "> "

static func answers(echoed: String, reply: String) -> bool:
	if not echoed.begins_with(ECHO_MARK) or not reply.begins_with(OWN_TELL):
		return false
	var quote: int = reply.find(" '", OWN_TELL.length())
	if quote < 0:
		return false
	var body: String = reply.substr(quote + 2).trim_suffix("'").strip_edges().to_lower()
	return not body.is_empty() and echoed.to_lower().contains(body)
