extends RefCounted

# A recorded MUME session as the socket brings it (the bytes of MMapper's tests/TestMumeCore: telnet with GMCP, Room.Info
# with an id, an XML room, a prompt, a group tell), for the checks of the embedded core (tests/mumecore_godot_smoke.gd,
# tests/link_transports_smoke.gd). No network.

const IAC: int = 255
const WILL: int = 251
const DO: int = 253
const SB: int = 250
const SE: int = 240
const GA: int = 249
const GMCP: int = 201

static func session(room_id: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.append_array("Welcome to the fake MUME (a recorded session).\r\n".to_utf8_buffer())
	out.append_array(gmcp("Char.Name {\"name\":\"Tester\",\"fullname\":\"Tester the Hobbit\"}"))
	out.append_array(gmcp("Char.Vitals {\"hp\":100,\"maxhp\":100,\"mana\":50,\"maxmana\":50,\"mp\":90,\"maxmp\":90}"))
	out.append_array(gmcp("Room.Info {\"id\":%d,\"name\":\"The Prancing Pony\",\"area\":\"Bree\",\"environment\":\"building\","
		% room_id + "\"exits\":{\"n\":{\"id\":12346},\"e\":{\"id\":12347,\"flags\":[\"hidden\"]}}}"))
	out.append_array(("<room><name>The Prancing Pony\r\n</name><description>The common room of the inn is busy and loud.\r\n"
		+ "</description>A wooden barrel stands here.\r\n</room><exits>Exits: north, east.\r\n</exits>").to_utf8_buffer())
	out.append_array(prompt())
	out.append_array("\r\n<tell>Gandalf tells the group 'all west'</tell>\r\n".to_utf8_buffer())
	out.append_array(prompt())
	return out

static func will_gmcp() -> PackedByteArray:
	return PackedByteArray([IAC, WILL, GMCP])

static func do_gmcp() -> PackedByteArray:
	return PackedByteArray([IAC, DO, GMCP])

static func prompt() -> PackedByteArray:
	var out: PackedByteArray = "<prompt>* HP:Fine&gt;</prompt>".to_utf8_buffer()
	out.append_array(PackedByteArray([IAC, GA]))
	return out

static func gmcp(text: String) -> PackedByteArray:
	var out := PackedByteArray([IAC, SB, GMCP])
	out.append_array(text.to_utf8_buffer())
	out.append_array(PackedByteArray([IAC, SE]))
	return out

static func contains_bytes(hay: PackedByteArray, needle: PackedByteArray) -> bool:
	for i: int in range(hay.size() - needle.size() + 1):
		if hay.slice(i, i + needle.size()) == needle:
			return true
	return false
