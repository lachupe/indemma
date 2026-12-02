class_name Protocol
extends RefCounted

# The names of MMapper's frontend protocol, written once (docs/current/architecture.md, "Core services").
#
# A frame is `Package.Name <optional json>` (MumeLink): MUME's own GMCP packages relayed under their own names,
# and MMapper's under MMapper.*. Every reader used to write the names it listens for out as literals, so a
# rename in MMapper meant a hunt over twenty files; here each is a constant, and the lint
# (tests/architecture_smoke.gd, "protocol") counts the literals left elsewhere.
#
# The constants are Strings, not StringNames: every reader compares them with the `package: String` that
# MumeLink.package_received carries, most of them in a `match`. A String constant keeps each comparison exactly
# as it was, without leaning on how a match compares a String value with a StringName pattern.
#
# Also here: the subscriptions MumeLink asks for (Core.Supports.Set), and the one parse of a Room.Info's id.

# -- The link's limits ----------------------------------------------------------------------------------------

## The largest frame MumeLink accepts, and the queue of frames it holds between two polls. Godot's WebSocketPeer
## defaults (65,535 bytes inbound, 4096 packets) close the link with code 1009 on a bigger frame, and MMapper relays
## each package as one frame of whatever size (Room.Known.List is unbounded). Set on the socket before connect_to_url.
const MAX_FRAME_BYTES: int = 8 << 20
const MAX_QUEUED_FRAMES: int = 4096

# -- Core: the handshake. MMapper answers Core on a frontend's behalf; it is not subscribable. ----------------

const CORE_HELLO: String = "Core.Hello"
const CORE_SUPPORTS_SET: String = "Core.Supports.Set"

# -- MUME's packages, relayed verbatim -----------------------------------------------------------------------

const CHAR_NAME: String = "Char.Name"
const CHAR_STATUS_VARS: String = "Char.StatusVars"
const CHAR_VITALS: String = "Char.Vitals"

const COMM_CHANNEL_TEXT: String = "Comm.Channel.Text"

const EVENT_DARKNESS: String = "Event.Darkness"
const EVENT_MOON: String = "Event.Moon"
const EVENT_SUN: String = "Event.Sun"

const GROUP_ADD: String = "Group.Add"
const GROUP_REMOVE: String = "Group.Remove"
const GROUP_SET: String = "Group.Set"
const GROUP_UPDATE: String = "Group.Update"

const ROOM_INFO: String = "Room.Info"
const ROOM_UPDATE_EXITS: String = "Room.UpdateExits"
const ROOM_CHARS_ADD: String = "Room.Chars.Add"
const ROOM_CHARS_REMOVE: String = "Room.Chars.Remove"
const ROOM_CHARS_SET: String = "Room.Chars.Set"
const ROOM_CHARS_UPDATE: String = "Room.Chars.Update"
const ROOM_KNOWN_ADD: String = "Room.Known.Add"
const ROOM_KNOWN_LIST: String = "Room.Known.List"
const ROOM_KNOWN_UPDATED: String = "Room.Known.Updated"

# -- MMapper's own packages ----------------------------------------------------------------------------------

const MMAPPER_ACCOUNT_CHARS: String = "MMapper.Account.Chars"
const MMAPPER_ACCOUNT_MENU: String = "MMapper.Account.Menu"
const MMAPPER_ACCOUNT_REPLY: String = "MMapper.Account.Reply"

## The effects on the character, whole at each change (CharAffects).
const MMAPPER_CHAR_ABILITIES: String = "MMapper.Char.Abilities"
const MMAPPER_CHAR_AFFECTS: String = "MMapper.Char.Affects"
const MMAPPER_CHAR_BURDEN: String = "MMapper.Char.Burden"
const MMAPPER_CHAR_COMMAND: String = "MMapper.Char.Command"
## MUME's verdict on `consider <character>`, an event: {verdict (a stable code, easiest first: pushover ... hopeless),
## grade, text, target (what was typed after `consider`, left out when unseen)}. The only source of the dialog's verdict (ARCH.8
## slice 4).
const MMAPPER_CHAR_CONSIDER: String = "MMapper.Char.Consider"
const MMAPPER_CHAR_CONTAINER: String = "MMapper.Char.Container"
const MMAPPER_CHAR_EQUIPMENT: String = "MMapper.Char.Equipment"
## Who follows the character and takes its orders, whole at each change, with the answer to an `order`
## (FollowersState). Read where MMapper sends it (FollowersState merges it into the Group list); missing otherwise.
const MMAPPER_CHAR_FOLLOWERS: String = "MMapper.Char.Followers"
const MMAPPER_CHAR_INVENTORY: String = "MMapper.Char.Inventory"
const MMAPPER_CHAR_ITEM: String = "MMapper.Char.Item"
const MMAPPER_CHAR_LEVEL: String = "MMapper.Char.Level"
## Hunger and thirst as MUME's lines last said them (ARCH.8 slice 3): {hungry, thirsty}, each a boolean and left out until a
## line spoke of it; whole at each change, replayed, forgotten when the character leaves the game. Read by CharNeeds.
const MMAPPER_CHAR_NEEDS: String = "MMapper.Char.Needs"
## A command MUME refused, or answered "already" (TODO 8.13 step 3), an event, never replayed: {reason (a stable
## code, always), text (MUME's line, always), action (left out where the sentence answers several commands), target
## (who or what the line names), dir (one letter: a move's, or the side a door command named)}. A door's refusals
## carry the door command as `action` (open, close, lock, unlock, pick). MMapper sends every MUME refusal in it (follow, protect, order,
## practise, helpless, door-heavy and the fight's too); the client no longer reads them from the terminal's text.
const MMAPPER_CHAR_REFUSED: String = "MMapper.Char.Refused"
const MMAPPER_CHAR_SCORE: String = "MMapper.Char.Score"
const MMAPPER_CHAR_SKILLS: String = "MMapper.Char.Skills"
const MMAPPER_CHAR_STAT: String = "MMapper.Char.Stat"
const MMAPPER_CHAR_TROPHIES: String = "MMapper.Char.Trophies"
## {wimpy}: MUME's answer to `change wimpy N` ("Wimpy set to: N"). MMapper does not send it yet (2026-10-01).
const MMAPPER_CHAR_WIMPY: String = "MMapper.Char.Wimpy"
## A skill improved by use, an event: {skill (null where MUME named none), text}.
const MMAPPER_CHAR_IMPROVED: String = "MMapper.Char.Improved"
## The languages and how well each is known, from a bare `change language` (11.11): {languages: [{name, knowledge,
## speaking}], speaking}.
const MMAPPER_CHAR_LANGUAGES: String = "MMapper.Char.Languages"

const MMAPPER_COMBAT_EVENT: String = "MMapper.Combat.Event"

## A message on the group's channel (ARCH.8 slice 6): {speaker ("you" for the player), text (what was said), line (the whole line)} --
## an event, never replayed. Read by GroupCalls; Session.State `packages` lists it.
const MMAPPER_COMM_GROUP: String = "MMapper.Comm.Group"

const MMAPPER_GUILD_PRACTISED: String = "MMapper.Guild.Practised"
const MMAPPER_GUILD_TEACHER: String = "MMapper.Guild.Teacher"

const MMAPPER_INN_OFFER: String = "MMapper.Inn.Offer"

## Sent, not received: one line of player input.
const MMAPPER_INPUT_COMMAND: String = "MMapper.Input.Command"
## Sent, not received: ask MMapper to time MUME's own answer to GMCP Core.Ping, {} (FEAT.466; LinkQuality, every few seconds
## while connected). MMapper sends `Core.Ping <its average>` unless one is already out, and keeps MUME's answer from the
## player's own client.
const MMAPPER_INPUT_PING: String = "MMapper.Input.Ping"
## Sent: one read-only command MMapper sends to MUME itself, keeping the reply out of the terminal: {id, text}
## (the spec's section 36; QuietRead). Only where MMapper.Session.State has `quiet` >= 1.
const MMAPPER_INPUT_QUIET: String = "MMapper.Input.Quiet"
## The one answer to an MMapper.Input.Quiet, when it is over: {id, text, status (done, refused, failed, stopped),
## reason, lines, paged, complete}. The packages MMapper's readers make of the reply come before it.
const MMAPPER_INPUT_REPLY: String = "MMapper.Input.Reply"

## MUME's answer to the Core.Ping an MMapper.Input.Ping asked for, timed by MMapper: {"rttMs": n}, or {"lost": true} when
## none came in 8 s (FEAT.466; LinkQuality).
const MMAPPER_LINK_PING: String = "MMapper.Link.Ping"

## The prioritised Log (the spec's section 37; ImportantLog). Only where MMapper.Session.State has `log` >= 1.
## A line MMapper ranked 1-10, an event: {seq, text (ANSI), plain, priority, route (log|screen), tags, about, rule}.
const MMAPPER_LOG_LINE: String = "MMapper.Log.Line"
## The rules as they stand, replayed and sent after every change: {version, file, user, disabled, defaults, inactive}.
const MMAPPER_LOG_RULES: String = "MMapper.Log.Rules"
## Sent: {requestId, rule, sample?}; a rule without `id` is added (MMapper names it u<n>), with one it is replaced.
const MMAPPER_LOG_SET_RULE: String = "MMapper.Log.SetRule"
## Sent: {requestId, id}; deleting a default (d.*) disables it.
const MMAPPER_LOG_DELETE_RULE: String = "MMapper.Log.DeleteRule"
## The answer to SetRule and DeleteRule: {requestId, ok, id, samplePriority} or an error.
const MMAPPER_LOG_RULE_SAVED: String = "MMapper.Log.RuleSaved"
## Sent: {text}: asks for a line's suggested template and the rule that ranked it.
const MMAPPER_LOG_EXPLAIN: String = "MMapper.Log.Explain"
## The answer to Explain: {text, template, tags, names, priority, rule}.
const MMAPPER_LOG_EXPLAINED: String = "MMapper.Log.Explained"

const MMAPPER_MAP_POSITION: String = "MMapper.Map.Position"

const MMAPPER_ROOM_CONTAINER: String = "MMapper.Room.Container"
const MMAPPER_ROOM_CONTENTS: String = "MMapper.Room.Contents"
## What MUME printed of the room's doors (TODO 8.13 steps 3 and 6), whole at each change, replayed, begun afresh in
## another room: {room (MUME's room id; left out where MUME gave none), doors: [{dir (one letter; left out where no
## line gave the side), name (left out unless MUME showed it, or the player typed it and MUME answered about that
## door), state: open|closed|locked|iced|blocked|broken|molten|unknown, since (unix seconds)}]} (DoorState). On
## MMapper's main since 2026-10-01; it may arrive before the MMapper.Map.Position of its room: go by `room`.
const MMAPPER_ROOM_DOOR: String = "MMapper.Room.Door"
## A player in the room raised a hand to be grouped (MUME's `raise` social): {name, keyword, text}. An event (FEAT.42).
const MMAPPER_ROOM_HAND_RAISED: String = "MMapper.Room.HandRaised"
## MUME's answer to a look along a side, paired by MMapper with the look whichever client sent it (docs/current/map-knowledge.md, "Zone scouting";
## the package "MMapper.Room.Look"): {room, dir, command, kind, text, lines, door?: {name, state}, uncertain, reasons, dropped, raw}.
## An event, to observers too. On MMapper's branch exit-looks, not on its main yet; ZoneScout records it.
const MMAPPER_ROOM_LOOK: String = "MMapper.Room.Look"
## A social or emote someone in the room did (ARCH.8 slice 5): {actor, social, form (alone|other|you|self), text, target?} -- an
## event, never replayed; the player's own socials are not told. Read by SocialFeed; Session.State `packages` lists it.
const MMAPPER_ROOM_SOCIAL: String = "MMapper.Room.Social"

const MMAPPER_SESSION_ERROR: String = "MMapper.Session.Error"
const MMAPPER_SESSION_STATE: String = "MMapper.Session.State"
## The client's request that MMapper remember the login it relays as its own auto-login, {"remember": bool}; the pass
## phrase stays with MMapper, in memory while it runs (TODO 11.10; ADR 0170). MMapper.Session.State answers with `rememberedAccount`.
const MMAPPER_SESSION_REMEMBER_LOGIN: String = "MMapper.Session.RememberLogin"

const MMAPPER_SHOP_DEAL: String = "MMapper.Shop.Deal"
const MMAPPER_SHOP_LIST: String = "MMapper.Shop.List"

## Sent, and answered with the filter as it stands: {roomDescriptions} leaves the rooms' description paragraphs out
## of this client's MMapper.Terminal.Output (the spec's section 9.3; TranscriptFilter). Per connection; only where
## MMapper.Session.State has `hidden` >= 1.
const MMAPPER_TERMINAL_FILTER: String = "MMapper.Terminal.Filter"
## One per thing MMapper kept out of the terminal, an event: {kind, ...}: a room's description, a quiet command's
## reply, the level line. Read by nobody, on purpose (the user, 2026-10-02: "Nothing needed, just hide").
const MMAPPER_TERMINAL_HIDDEN: String = "MMapper.Terminal.Hidden"
const MMAPPER_TERMINAL_OUTPUT: String = "MMapper.Terminal.Output"

const MMAPPER_TIME_STATE: String = "MMapper.Time.State"

const MMAPPER_TRADE_CANCEL: String = "MMapper.Trade.Cancel"
const MMAPPER_TRADE_OPERATION: String = "MMapper.Trade.Operation"
const MMAPPER_TRADE_REQUEST: String = "MMapper.Trade.Request"

const MMAPPER_VIEW_TEXT: String = "MMapper.View.Text"

const MMAPPER_WEATHER_EVENT: String = "MMapper.Weather.Event"
const MMAPPER_WEATHER_GROUND: String = "MMapper.Weather.Ground"

const MMAPPER_XML_ELEMENT: String = "MMapper.Xml.Element"

# -- Subscriptions: a module and its version, as Core.Supports.Set takes them --------------------------------

const SUBSCRIBE_CHAR: String = "Char 1"
const SUBSCRIBE_COMM_CHANNEL: String = "Comm.Channel 1"
const SUBSCRIBE_EVENT: String = "Event 1"
const SUBSCRIBE_GROUP: String = "Group 1"
const SUBSCRIBE_ROOM: String = "Room 1"
const SUBSCRIBE_ROOM_CHARS: String = "Room.Chars 1"
const SUBSCRIBE_ROOM_KNOWN: String = "Room.Known 1"
const SUBSCRIBE_MMAPPER_MAP: String = "MMapper.Map 1"
const SUBSCRIBE_MMAPPER_SESSION: String = "MMapper.Session 1"
const SUBSCRIBE_MMAPPER_TERMINAL: String = "MMapper.Terminal 1"
const SUBSCRIBE_MMAPPER_TIME: String = "MMapper.Time 1"
const SUBSCRIBE_MMAPPER_WEATHER: String = "MMapper.Weather 1"
const SUBSCRIBE_MMAPPER_COMBAT: String = "MMapper.Combat 1"
const SUBSCRIBE_MMAPPER_ROOM: String = "MMapper.Room 1"
const SUBSCRIBE_MMAPPER_CHAR: String = "MMapper.Char 1"
const SUBSCRIBE_MMAPPER_XML: String = "MMapper.Xml 1"
const SUBSCRIBE_MMAPPER_SHOP: String = "MMapper.Shop 1"
const SUBSCRIBE_MMAPPER_GUILD: String = "MMapper.Guild 1"
const SUBSCRIBE_MMAPPER_INN: String = "MMapper.Inn 1"
const SUBSCRIBE_MMAPPER_TRADE: String = "MMapper.Trade 1"
const SUBSCRIBE_MMAPPER_VIEW: String = "MMapper.View 1"
const SUBSCRIBE_MMAPPER_ACCOUNT: String = "MMapper.Account 1"
## For MMapper.Input.Reply, the answer to a quiet command; sending one needs no subscription.
const SUBSCRIBE_MMAPPER_INPUT: String = "MMapper.Input 1"
## The prioritised Log (the spec's section 37): MMapper.Log.Line, Rules, RuleSaved and Explained.
const SUBSCRIBE_MMAPPER_LOG: String = "MMapper.Log 1"
## MUME's own round trip (FEAT.466): MMapper.Link.Ping, the answer to MMapper.Input.Ping; without it none arrives.
const SUBSCRIBE_MMAPPER_LINK: String = "MMapper.Link 1"

# -- Wire words: the strings MMapper's enums go out as (src/frontend/protocol_vocab.json, "enums" and "xml_tags"). --
# tests/protocol_smoke.gd holds each to the vocabulary file; a word MMapper renames fails there, not in play.

## MMapper.Combat.Event `kind` (CombatKindEnum).
const COMBAT_KIND_BLOW: String = "blow"
const COMBAT_KIND_FLEE: String = "flee"
const COMBAT_KIND_REFUSED: String = "refused"
const COMBAT_KIND_BASH: String = "bash"
const COMBAT_KIND_BACKSTAB: String = "backstab"
const COMBAT_KIND_CONDITION: String = "condition"
const COMBAT_KIND_DEATH: String = "death"
const COMBAT_KIND_CAST: String = "cast"
const COMBAT_KIND_SELF: String = "self"
const COMBAT_KIND_AFFECT: String = "affect"
const COMBAT_KIND_RESCUE: String = "rescue"
const COMBAT_KIND_ASSIST: String = "assist"

## MMapper.Xml.Element `tag`, the ones naming somebody or something (XmlTagEnum).
const XML_TAG_CHARACTER: String = "character"
const XML_TAG_PLAYER: String = "player"
const XML_TAG_ENEMY: String = "enemy"
const XML_TAG_FAMILIAR: String = "familiar"
const XML_TAG_OBJECT: String = "object"

## The room a Room.Info names: MUME's own id as a String, "" where there is none (a room entered in the dark
## or in fog comes without one). JSON gives the number as a float, which is written as the integer; a String
## id is taken as it stands. This is the parse DoorState.read_room_info and MapExplorer.note_room_info make
## today, character for character; Collector.on_room_info parses the same field differently (it keeps only an
## integer, and a negative or non-numeric one becomes no room), so it is not repointed to this until that is
## settled.
static func room_id_of(fields: Dictionary) -> String:
	var raw: Variant = fields.get("id")
	return str(int(raw)) if raw is float or raw is int else str(raw) if raw is String else ""
