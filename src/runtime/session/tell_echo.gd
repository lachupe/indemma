class_name TellEcho
extends RefCounted

const OWN_TELL: String = "You tell "
const ECHO_MARK: String = "> "
const VERBS: PackedStringArray = ["t", "te", "tel", "tell"]
const PLAIN_LETTERS: Dictionary = {
	"à": "a", "á": "a", "â": "a", "ä": "a", "ã": "a", "å": "a",
	"è": "e", "é": "e", "ê": "e", "ë": "e",
	"ì": "i", "í": "i", "î": "i", "ï": "i",
	"ò": "o", "ó": "o", "ô": "o", "ö": "o", "õ": "o",
	"ù": "u", "ú": "u", "û": "u", "ü": "u",
	"ç": "c", "ñ": "n", "ý": "y", "ÿ": "y",
}

static func plain_name(word: String) -> String:
	var out: String = word.to_lower()
	for letter: String in PLAIN_LETTERS:
		out = out.replace(letter, PLAIN_LETTERS[letter])
	return out

static func answers(echoed: String, reply: String) -> bool:
	if not echoed.begins_with(ECHO_MARK) or not reply.begins_with(OWN_TELL):
		return false
	var quote: int = reply.find(" '", OWN_TELL.length())
	if quote < 0:
		return false
	var words: PackedStringArray = echoed.substr(ECHO_MARK.length()).split(" ", false, 2)
	if words.size() < 3 or not words[0].to_lower() in VERBS:
		return false
	var named: String = reply.substr(OWN_TELL.length(), quote - OWN_TELL.length())
	if plain_name(named) != plain_name(words[1]):
		return false
	var body: String = reply.substr(quote + 2).trim_suffix("'").strip_edges().to_lower()
	return not body.is_empty() and words[2].to_lower().contains(body)
