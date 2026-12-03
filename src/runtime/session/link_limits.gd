class_name LinkLimits
extends RefCounted

# The limits of the link's edge, written once (ADR 0223; FIX.824): what one frame of the game takes from the network, how
# big one message may be, how many wait, and how deep a body may nest. Both transports (WebSocketTransport,
# CoreTransport) and the one decoder (ProtocolDecoder, at MumeLink.receive_package) read them here and nowhere else;
# docs/contracts/facts.json, "link-edge-limits".
#
# Why these numbers:
# - A frame's budget is what one _process may hand to the readers. MUME's own stream is a few KB a second; a login
#   replay is a few hundred packages; the budget is ten times that, so play never waits, and a flood (or a server that
#   goes wrong) costs at most this much per frame instead of the whole queue at once. The rest waits for the next frame
#   in order. At least one package goes each frame, however big, so a large one never blocks the line.
# - The message cap is the frame cap FIX.311 set for Room.Known.List (MMapper relays each package as one frame of any
#   size): a bigger body is dropped and counted. The WebSocket's own buffer is twice that, so a message between the two
#   still arrives and is dropped by count; one over the buffer makes Godot close the link (code 1009), as before.
# - The WebSocket's queue is Godot's: bounded by its buffer and packet count, and lossless (a full buffer stops reading
#   the socket, which holds MMapper back). The core's queue is the transport's own: reading from MUME pauses while it is
#   above its low mark (MUME's TCP holds the rest), and above its cap the oldest package that is not essential is
#   dropped and counted (ESSENTIAL below says which are).

## The most packages handed to the readers in one frame, per transport.
const PACKAGES_PER_FRAME: int = 256
## The most body bytes handed to the readers in one frame, per transport (after the first package, which always goes).
const BYTES_PER_FRAME: int = 1 << 20
## The largest message (a WebSocket frame, or a package's body from the core): a bigger one is dropped and counted.
const MAX_MESSAGE_BYTES: int = 8 << 20
## The WebSocket's inbound buffer (Godot's default 65,535 closed the link on a bigger frame, FIX.311): room for one
## message over the cap, so that it is dropped by count, not by the link closing.
const SOCKET_BUFFER_BYTES: int = 2 * MAX_MESSAGE_BYTES
## Frames the WebSocket holds between two polls (Godot's max_queued_packets).
const SOCKET_QUEUED_FRAMES: int = 4096
## The most bytes read from MUME in one frame (the embedded core); the rest stays in the socket.
const MUD_BYTES_PER_FRAME: int = 65536
## The core's package queue: reading from MUME pauses while more than this many wait.
const QUEUE_LOW: int = PACKAGES_PER_FRAME
## The core's package queue: above this, the oldest package that is not essential is dropped and counted.
const QUEUE_CAP: int = 4096
## The longest package name the decoder takes (the longest known is under 40).
const MAX_NAME_LENGTH: int = 64
## The deepest a body may nest (objects and lists): the readers walk bodies recursively (XmlStream.find_tag); MMapper's
## deepest, an XML element's children, is a handful.
const MAX_DEPTH: int = 32
## A kind of drop is said in the log once, then at most once in this many milliseconds, with its count.
const LOG_EVERY_MSEC: int = 30000
## The most entries of a list the decoder's shape table names (ProtocolDecoder.SHAPES), where its row gives no other.
const LIST_MOST: int = 2048
## The most people a Room.Chars or Group list may hold: no room of MUME's and no group comes near it, and each entry
## costs the readers' per-person work (names matched against every other name).
const PEOPLE_MOST: int = 128
## The longest a SHORT text may be (a name, a label, a keyword): the readers match each against the others, and a
## fuzzed name of 20,000 characters with a list of labels froze RoomChars' targets for 35 seconds (FEAT.470).
const SHORT_TEXT: int = 256
## Distinct unknown names counted by name; the rest are counted together.
const UNKNOWN_NAMES_KEPT: int = 64

## Never dropped from a full queue: what tells the session's state, whole or as a change to it, rather than a passing
## event (the spec, section 8.1, "Initial state replay": MMapper replays these; a lost one leaves a reader wrong until
## the next whole one, a lost Remove leaves a ghost). Events (text, combat lines, socials, weather lines) may be dropped
## from a flood and are counted; MMapper.Terminal.Output is one of them, and the count says how many went.
const ESSENTIAL: PackedStringArray = [
	Protocol.MMAPPER_SESSION_STATE,
	Protocol.MMAPPER_SESSION_ERROR,
	Protocol.MMAPPER_MAP_POSITION,
	Protocol.MMAPPER_ACCOUNT_MENU,
	Protocol.MMAPPER_ACCOUNT_CHARS,
	Protocol.MMAPPER_INPUT_REPLY,
	Protocol.MMAPPER_ROOM_DOOR,
	Protocol.MMAPPER_ROOM_CONTENTS,
	Protocol.MMAPPER_CHAR_AFFECTS,
	Protocol.MMAPPER_CHAR_FOLLOWERS,
	Protocol.MMAPPER_CHAR_LEVEL,
	Protocol.MMAPPER_CHAR_NEEDS,
	Protocol.MMAPPER_TIME_STATE,
	Protocol.CHAR_NAME,
	Protocol.CHAR_STATUS_VARS,
	Protocol.CHAR_VITALS,
	Protocol.GROUP_SET,
	Protocol.GROUP_ADD,
	Protocol.GROUP_REMOVE,
	Protocol.GROUP_UPDATE,
	Protocol.ROOM_INFO,
	Protocol.ROOM_UPDATE_EXITS,
	Protocol.ROOM_CHARS_SET,
	Protocol.ROOM_CHARS_ADD,
	Protocol.ROOM_CHARS_REMOVE,
	Protocol.ROOM_CHARS_UPDATE,
	Protocol.EVENT_DARKNESS,
	Protocol.EVENT_MOON,
	Protocol.EVENT_SUN,
]

static func essential(package: String) -> bool:
	return ESSENTIAL.has(package)
