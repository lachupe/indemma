# MMapper Frontend Protocol and Backend Separation

**Status:** Implemented in part, on MMapper's branch `mume3d`
(`src/frontend/`, fed by GameObserver, tested in `tests/TestFrontend.cpp`). Section 14 lists the
packages that are implemented and those that are only proposed; sections 15-19 are the original
design and plan, with a note at their head on what was built instead. The map request/response
packages are not implemented.  
The shared mumeproto library now publishes MMapper.Log, Char.Abilities, Char.Consider
and Room.HandRaised. See FrontendPublishers, FrontendMessagesChar and ImportantLog.
Check the session's advertised itemCommands version before sending commands. The
Indemma session fixture advertises version 8.
`MMapper.Char.Track` (FEAT.486) and `MMapper.Char.Whois` (FEAT.801) are published by the shared
libraries (indemma-libs) and read by Indemma.

**Date:** 2026-09-20  
**Changes:** 2026-09-28: a map identity in `MMapper.Session.State` (`mapName`, `mapRooms`,
`mapGeneration`, sent again when the map changes) and a room `fingerprint` in
`MMapper.Map.Position` and on each `<room>` of the XML export (sections 11 and 12.5), so that a
frontend reading its own export can tell when it is not MMapper's map. 2026-09-29: `game` in
`MMapper.Session.State` (section 11): whether a character is in the game, since MUME goes back to
its menu after a rent or a quit with the connection open. 2026-11-29 (ADR 0169): the **core backend**
(MMapper branch `exp/core-backend`, its `CORE-BACKEND.md`) keeps networking, GMCP and parsing and drops the map:
`MMapper.Map.Position` loses `id`, `externalId`, `fingerprint`, `layout` and `ridable` (top level and per exit) and
lists every exit Room.Info lists as `{serverId?, hidden?}`; `MMapper.Room.Contents` and `MMapper.Weather.Ground` lose
`externalId`; `MMapper.Session.State` loses `mapLoaded`, `mapName`, `mapRooms` and `mapGeneration`; the Log's
`outdoors` condition is ignored. Indemma keys every room by `serverId` alone and reads none of the removed fields,
so it works against both backends; the sections below mark each removed field. 2026-11-30 (FEAT.423 step 5c): **one
`MMapper.Map.Position` for both builds.** Both MMapper builds (the GUI's branch `mume3d` and the core, mumecore in
indemma-libs) build every package from one copy of the builders (indemma-libs `mumeproto`), over a host interface that
says what each build knows (`mumeproto/Host.h`). A field is sent when the host knows it: the GUI's map adds `id`,
`externalId`, `ridable`, `fingerprint`, `layout` (and in each exit `externalId` and `ridable`) and the map identity
of `MMapper.Session.State`; the core adds `sync`. Both send every exit the room has, with `hidden` (the GUI's map
keeps MUME's flag as the door flag HIDDEN); an exit to a room the host does not know is `{}` (the GUI used to leave
it out). The golden frames are one set, with a GUI-host and a core-host case for the four packages that differ.
2026-11-30 (FEAT.423 step 5d): the Log (its rules, `rules.json`) and the remembered login are mumeproto's too, on the
host's storage. Three jobs moved to the game: **`outdoors`** is ignored by both builds (the GUI no longer reads its
map's sundeath flag; section 37.2); MMapper no longer ends **the bleeding** by time: `MMapper.Char.Affects` keeps the
`bleeding` entry with its `refreshed` until a bind or a `stat` ends it, and no package comes when it goes quiet (the
game takes it as stopped 90 s after `refreshed`); **`MMapper.Log.Line`** comes as soon as its line is ranked, no
longer batched per prompt window (section 37.3). No package changed its shape.  
**Primary target:** MMapper C++/Qt  
**Initial consumer:** experimental Godot frontend / 3D client  
**Future consumers:** browser frontend (e.g. Babylon.js), alternative native frontends, tooling, tests, automation

---

## 1. Executive summary

This proposal introduces a structured **frontend protocol** between the MMapper core and presentation clients.

The central idea is simple:

> MMapper should be able to act as the authoritative MUME session / mapper backend, while UI and rendering become replaceable clients of that backend.

Instead of teaching each experimental frontend how to speak Telnet, negotiate MUME protocol features, parse game text, interpret GMCP, match rooms, maintain map state, and implement pathfinding, MMapper keeps doing the work it already does well. A frontend receives terminal output plus structured semantic state from MMapper and sends player input back through the same core.

The first use case is a Godot-based experimental client. Godot is useful here not merely as a renderer, but as a complete game engine in which lighting, animation, particles, shaders, sound, camera behavior, procedural rendering and alternative 3D representations of the MUME world can be explored quickly.

The protocol, however, must **not be Godot-specific**. The same backend boundary should later support:

- a browser-native frontend using Babylon.js / HTML,
- a standalone desktop client,
- an alternative renderer embedded back into MMapper,
- developer tools and automated tests,
- or a future architecture in which more semantic state is produced directly by MUME itself.

The last point is important. MMapper has already moved significant functionality toward GMCP: recent versions use GMCP for core game information and group management, and `MUME.Client` GMCP replaced the old remote-edit protocol. This proposal deliberately keeps the frontend protocol as close to GMCP as practical. Existing MUME GMCP packages should pass through unchanged. MMapper-specific information should be exposed as additional GMCP-style packages rather than creating an unrelated application RPC protocol.

This creates a useful long-term property:

> If functionality that is currently derived or maintained by MMapper is later implemented by MUME and exposed through GMCP, a frontend should require little or no architectural change.

The proposal is therefore less about "connecting Godot to MMapper" and more about defining a reusable **MUME semantic client boundary**.

---

## 2. Motivation

MMapper currently combines several responsibilities that are useful independently:

1. Connection to MUME.
2. Telnet protocol handling and related transport concerns.
3. GMCP handling.
4. Parsing game output where structured data is unavailable.
5. Room matching and player-position tracking.
6. Map/world state.
7. Pathfinding and mapper logic.
8. Built-in client functionality.
9. Qt UI and OpenGL map rendering.

This is convenient for the existing application, but experimentation with a fundamentally different presentation layer currently implies either:

- duplicating a substantial amount of MMapper's backend logic, or
- tightly embedding another engine into MMapper.

Neither is attractive.

The proposed separation is:

```text
                         MUME
                          |
                 Telnet / WebSocket
                          |
                          v
                +--------------------+
                |    MMapper Core    |
                |--------------------|
                | connection         |
                | Telnet / GMCP      |
                | text parser        |
                | room matching      |
                | map / World        |
                | pathfinding        |
                | session state      |
                +---------+----------+
                          |
                 GMCP-like Frontend API
                    (WebSocket first)
                          |
          +---------------+----------------+
          |               |                |
          v               v                v
       Godot          Web frontend     other client
      3D / UI        Babylon + HTML       / tools
```

MMapper remains the source of truth for everything it currently knows. Rendering does not have to treat all of MMapper's representation choices as authoritative visual constraints.

In particular, **MMapper room coordinates are a map layout, not necessarily a physical 3D world coordinate system**. A 3D frontend may use them as hints, derive a separate spatial embedding, apply local overlays, stack rooms, rescale subareas, or ignore coordinates entirely while still using the MMapper room graph and identifiers.

---

## 3. Goals

### 3.1 Primary goals

1. Expose MMapper session state to an external frontend through a small, stable protocol.
2. Allow the frontend to send normal player input through MMapper.
3. Keep Telnet, MCCP, GMCP negotiation and MUME-specific connection handling inside MMapper.
4. Preserve existing MUME GMCP package names and payloads wherever possible.
5. Expose MMapper-only capabilities through GMCP-style namespaced packages.
6. Make map topology available independently of the current integer-grid rendering coordinates.
7. Make the transport usable by native Godot and a future browser frontend.
8. Keep the initial implementation incremental and non-invasive to the existing Qt UI.
9. Preserve existing proxy and built-in-client behavior.
10. Make a later headless/backend-only MMapper mode possible without requiring it in the first patch.

### 3.2 Long-term goals enabled by this design

- Replaceable frontends.
- Multiple renderers sharing one semantic backend.
- A browser client without reimplementing the mapper first.
- MMapper as a backend child process bundled with another desktop application.
- Automated session replay and frontend tests.
- Gradual relocation of suitable semantic features from MMapper into MUME GMCP.
- A thinner MMapper bridge if MUME eventually becomes authoritative for more state.

---

## 4. Non-goals for the initial implementation

The first implementation should **not** attempt to:

- redesign the MMapper `World` model,
- replace the existing MMapper map renderer,
- solve 3D world layout inside MMapper,
- replace the current room coordinate system,
- expose every UI preference through the protocol,
- implement a remote Internet-accessible MMapper service,
- create a full RPC framework,
- introduce gRPC / Protobuf solely for this feature,
- move all existing Qt widgets onto the new protocol immediately,
- define a complete scripting API,
- solve multi-user control arbitration,
- or make the Godot client feature-complete.

The first useful milestone is much smaller:

> Connect an external client to MMapper, receive playable terminal output and structured GMCP / mapper state, display the current room / nearby map graph, and send commands back through MMapper.

---

## 5. Key architectural principle: GMCP is the semantic boundary

The frontend protocol should not invent a parallel representation of information that MUME already exposes through GMCP.

For example, if MUME emits a package that MMapper understands, the downstream frontend should ideally be able to receive the **same package name and the same JSON payload**.

Conceptually:

```text
MUME
  |
  | GMCP: Some.Package { ... }
  v
MMapper
  |  parse/cache/use internally
  |
  +-----------------------------> frontend
       Some.Package { ... }
```

MMapper may consume the package internally while also publishing it downstream.

This has three benefits:

1. The frontend learns the MUME semantic protocol, not a one-off MMapper translation.
2. Debugging is easier because server and frontend messages can be compared directly.
3. If the frontend later connects through a thinner backend or directly to a future MUME endpoint, much of its state handling remains useful.

### 5.1 Namespace policy

Use this rule:

**A. Existing MUME / standard GMCP packages**  
Forward unchanged whenever possible.

Examples include existing `Char.*`, `Group.*`, `Room.*`, and any other packages actually negotiated with MUME.

Two are exceptions and are not relayed at all: `Core.*`, which MMapper answers on its own
behalf (section 14), and `MUME.Client.*`, MMapper's private channel with MUME (section 8).

**B. Mapper-specific information**  
Use an explicit `MMapper.*` namespace.

Examples:

```text
MMapper.Session.*
MMapper.Terminal.*
MMapper.Map.*
MMapper.Path.*
MMapper.Input.*
```

**C. Features that may later belong in MUME**  
Design their payloads according to GMCP conventions and keep them narrowly semantic. Do not unnecessarily bake Qt, Godot, MMapper room pointers, rendering objects or UI state into them.

If such a feature is later standardized as a MUME GMCP package, the adapter can forward the server package and retire the synthesized mapper version.

### 5.2 Do not translate GMCP into a second domain vocabulary without need

Avoid this:

```text
MUME Char.Vitals
      -> MMapperPlayerStatusChanged
      -> frontend custom JSON
```

Prefer:

```text
MUME Char.Vitals
      -> MMapper consumes/caches it
      -> frontend receives Char.Vitals
```

MMapper-specific *derived* state can still be published separately.

---

## 6. Transport

### 6.1 Initial transport: WebSocket

Use a local WebSocket server in native MMapper builds.

Reasons:

- supported by native Godot,
- supported directly by browsers,
- straightforward in Qt,
- full duplex,
- message oriented,
- trivial to inspect and log,
- no browser-specific adapter is needed later,
- works equally well for JSON / GMCP-style text messages.

Suggested local default:

```text
ws://127.0.0.1:<configurable-port>
```

The server should be disabled unless explicitly enabled during early development.

### 6.2 WASM note

The MMapper WebAssembly build cannot act as a normal listening TCP/WebSocket server in the browser environment.

The frontend-server component should therefore be treated as a **native-host capability** and compiled/disabled appropriately for WASM.

This does not invalidate the architectural boundary. An in-process adapter could later expose the same message model to the existing MMapper web UI if useful.

### 6.3 Future transports

The semantic protocol should not depend on WebSocket internals. Possible later transports:

- `QLocalSocket` / Unix domain socket,
- stdin/stdout child-process framing,
- in-process C++ adapter,
- embedded library callback API.

Do not implement them initially.

---

## 7. Wire message format

To stay close to GMCP, define the logical message as:

```text
<package-name> <optional-json-payload>
```

Examples:

```text
Core.Hello {"client":"MMapper-Godot","version":"0.1"}
```

```text
Core.Supports.Set ["Char 1","Group 1","Room.Chars 1","MMapper.Map 1","MMapper.Terminal 1"]
```

```text
MMapper.Input.Command {"text":"north"}
```

This is deliberately the same conceptual representation as a GMCP package after Telnet framing has been removed.

### 7.1 Why not wrap every message in a custom JSON envelope?

This is possible:

```json
{"package":"Char.Vitals","data":{"hp":123}}
```

but it creates an unnecessary MMapper-specific framing layer.

Using GMCP-style text messages has several advantages:

- captures can be compared directly with GMCP logs,
- a generic GMCP parser can be reused,
- package routing is identical,
- promotion of a package to/from MUME is easier,
- the protocol remains human-readable.

Internally MMapper should still represent messages structurally:

```cpp
struct GmcpMessage {
    QString packageName;
    QJsonValue payload;
};
```

The WebSocket codec is only one serializer for this type.

### 7.2 Message ordering

WebSocket already preserves message order on one connection.

Where ordering matters across reconnect/debugging, MMapper-specific event payloads may optionally contain a monotonically increasing `seq` field. Do not modify existing MUME GMCP payloads merely to add sequence numbers.

---

### 7.x The vocabulary file and the golden frames

The names in this document are held in one machine-readable file, `protocol_vocab.json`
(`src/frontend/` in MMapper, written by `tools/protocol_vocab.py` from the X-macros in
`GmcpMessage.h` and `GmcpModule.h`, the replay switches of `FrontendReplayCache.cpp`, the wire
enums' `to_string_view` tables and `XFOREACH_XML_TAG`): every package and module, each package's
replay kind (`event`, `whole`, `merge-fields`, `keyed-set`, `set-change`), every wire enum's
strings, and the tag list. A copy is kept in Indemma's `data/protocol/`; `tests/protocol_smoke.gd`
holds `Protocol`'s constants to it and, with a sibling MMapper checkout, the copy to MMapper's
tables. A name the client has and MMapper has not goes in `data/protocol/proposed.json` with its
reason. indemma-libs' `TestFrontendFrames` (mumeproto) keeps one frame per builder in
`mumeproto/tests/golden/frontend/`, named for its package (`MMapper.Combat.Event.json`); where the host fills a
package differently it keeps two cases of the same shape, `<package>.gui-host.json` (MMapper's map) and
`<package>.core-host.json` (no map): `MMapper.Map.Position`, `MMapper.Room.Contents`, `MMapper.Session.State` and
`MMapper.Weather.Ground`. A state with two shapes keeps one case each (`MMapper.Question.State.open.json`, `.closed.json`). Each build's `TestFrontend::goldenFramesTest` checks that its own host gives its cases.
Indemma replays a copy (`tests/fixtures/protocol_frames/`) through the readers in `tests/protocol_frames_smoke.gd`.
Rewrite the golden frames with `MM_UPDATE_GOLDEN=1 ctest -R TestFrontendFrames` in indemma-libs, then copy both
folders.

## 8. Connection and capability handshake

A frontend connects and performs a GMCP-like handshake.

Example:

```text
Frontend -> MMapper
Core.Hello {"client":"MMapper 3D Prototype","version":"0.1","platform":"Godot"}

Frontend -> MMapper
Core.Supports.Set [
  "Char 1",
  "Group 1",
  "Room.Chars 1",
  "MMapper.Session 1",
  "MMapper.Terminal 1",
  "MMapper.Map 1"
]
```

MMapper should use subscriptions to avoid sending large or irrelevant message classes.

`MUME.Client` is not something a frontend can subscribe to usefully: it is MMapper's private
channel with MUME for remote editing and XML mode, and MMapper drops it before anything
downstream, a frontend included, sees it.

### 8.1 Initial state replay

A newly connected frontend must not need to wait for every game value to change before it becomes usable.

For **stateful GMCP packages**, MMapper should maintain the most recently known value and replay it after subscription where safe and meaningful.

For example:

```text
connect
  -> Core.Supports.Set
  -> latest Char.* state
  -> latest Group.* state
  -> current session state
  -> current mapped position
```

This is preferable to inventing one giant MMapper-specific `state.snapshot` object.

Large map data is an exception and should be explicitly requested.

As implemented, a `Core.Supports.Set`, `.Add` or `.Remove` is answered with the frontend's own
`MMapper.Session.State`, then the state MUME has described so far, then the latest
`MMapper.Time.State` and `MMapper.Weather.Ground`, the current `MMapper.Map.Position` and last
of all the latest `MMapper.Room.Contents` (after the position, as live: the objects belong to
the room it names), followed by the player's own latest `MMapper.Char.Equipment` and
`MMapper.Char.Inventory` and the `MMapper.Char.Container` of each of the last eight containers
listed, oldest first, each only if the frontend subscribes to its module. MUME seldom restates a
whole state, so what is replayed is what a
frontend watching from the start would have built up, in the shape of MUME's own full message:

- `Char.Name`, `Event.Darkness`, `Event.Moon`, `Event.Sun` and `Room.Info` describe the state
  on their own, and the last one received is replayed as it was sent. `Room.UpdateExits` is
  not folded into `Room.Info` yet, so a replayed room shows its exits as they were on arrival.
- `Char.Vitals` and `Char.StatusVars` carry only the fields that changed, so each is merged
  into what was already known and one message holding every field seen so far is replayed. A
  frontend that connects mid-fight therefore gets the maximums along with the latest hp.
- `MMapper.Char.Stat` and `MMapper.Char.Burden` state their figures whole and are replayed as last
  sent; `MMapper.Char.Score` is merged like `Char.Vitals`, because a one-line `score` restates only
  the pools and must not wipe out the last `info` sheet. `MMapper.Char.Wimpy`,
  `MMapper.Char.Needs` and `MMapper.Char.Affects` are whole too and replayed as last sent.
- `MMapper.Account.Menu` and `MMapper.Account.Chars` are replayed as last sent, and survive the
  character leaving the game (section 35).
- `Room.Chars` and `Group` send a complete `Set` now and then and change one member at a time
  in between. Every `Add`, `Update` and `Remove` is applied to the last `Set`, and the result is
  replayed as a single `Set`: an `Add` or `Update` for someone already listed merges into them,
  one for someone not listed adds them at the end, and a `Remove` takes them out. A change that
  arrives before any `Set` of its kind is dropped.
- `MMapper.Room.Door` is whole at each change and replayed as last sent; it is forgotten with the rest of the game's
  state when the character leaves the game. `MMapper.Char.Refused` and `MMapper.Char.Consider` are events and are never replayed.

Everything is forgotten when MMapper connects to MUME again. Events -- terminal output,
`MMapper.Xml.Element`, `MMapper.Combat.Event`, `MMapper.Weather.Event`,
`MMapper.Room.Container`, `MMapper.Char.Item`, the equipment or peeked inventory of someone
else, `Event.Moved` and the like -- are never replayed.

---

## 9. Terminal stream

The structured API does not replace the MUD terminal.

A client must still be able to show the complete textual game stream, including content for which no semantic package exists.

### 9.1 Proposed package

```text
MMapper.Terminal.Output {
  "text":"...",
  "format":"ansi",
  "encoding":"utf-8"
}
```

The `text` should represent the normal downstream terminal data **after** MMapper has handled transport-level concerns such as Telnet negotiation, MCCP and GMCP framing.

It may retain ANSI/terminal styling sequences if that matches the existing downstream-client stream.

The frontend must not receive raw Telnet IAC negotiation bytes.

As implemented, the package (module `MMapper.Terminal`) carries two more fields:

```text
MMapper.Terminal.Output {
  "text":"...",
  "format":"ansi",
  "encoding":"utf-8",
  "source":"mud",
  "goAhead":false
}
```

- `source` says who produced the chunk, so that a client can tell the game's output from
  MMapper's: `mud` (MUME's own output), `duplicate-prompt` (MUME's last prompt, sent again),
  `simulated-prompt` (a prompt MMapper made up), `simulated-output` (text MMapper shows in
  MUME's place), `mmapper` (MMapper's own messages, including the newline it adds so that a
  prompt does not run into the next line) or `no-longer-prompted`. The last carries no text
  and the proxy does not pass it on, so a frontend does not see it today.
- `goAhead` is true when the chunk is a prompt, or a twiddler, rather than a finished line:
  it does not end in a newline, and a telnet client would be sent GA (or EOR) after it.

### 9.2 Important implementation principle

Do not construct terminal output a second time specifically for the new frontend.

Find the existing point in the proxy/client pipeline where clean downstream terminal data is already available and mirror that stream to `FrontendHub`.

This reduces behavioral differences between:

- the existing proxy client,
- the built-in MMapper client,
- and the new frontend.

### 9.3 Sparing a frontend parts of the stream, and saying what was hidden

Added 2026-10-02.

#### `MMapper.Terminal.Filter` (module `MMapper.Terminal`), sent by a frontend and answered

```text
Frontend -> MMapper
MMapper.Terminal.Filter {"roomDescriptions":true}

MMapper -> that frontend
MMapper.Terminal.Filter {"roomDescriptions":true}
```

A frontend asks to be spared parts of its own `MMapper.Terminal.Output`. Two filters today:

| Field | Type | Meaning |
|---|---|---|
| `roomDescriptions` | bool | leave the description paragraph of every room display out of this frontend's terminal output |
| `stat` | bool | leave the lines of a typed `stat` reply (the ones MMapper reads into `MMapper.Char.Stat`) out of this frontend's terminal output; `MMapper.Char.Stat` still comes, the prompt stays, and no `MMapper.Terminal.Hidden` is sent for them. Since `hidden` 2 (FEAT.679) |

- **Per frontend connection.** Nothing is set when a frontend connects; the filter lasts until it
  disconnects and is not kept between connections, so a frontend sends it at attach, after its
  `Core.Supports.Set`. Any frontend may send it, driving or observing: it changes only what that
  frontend is sent.
- **Which streams.** Only that frontend's `MMapper.Terminal.Output`. MMapper's own client, a
  telnet client attached to MMapper and every frontend that did not ask are sent every chunk
  whole, as before; with the filter off a frontend's stream is byte for byte what it was.
- The payload is an object. A key it does not have is left as it is, a key MMapper does not know
  is ignored, and a known key must be a boolean. Anything else is answered with the error
  `invalid-filter` (section 23) and changes nothing.
- MMapper answers with the filter as it now stands, to the frontend that sent it (like every
  package, only if it subscribes to the module).

What `roomDescriptions` removes is exactly the text of MUME's `<description>` element inside a
`<room>`, with its colour and its line ends: MUME puts those inside the element, so the
description's chunks go whole. The room's name, the exits line, the people and objects, the
weather, the prompt and everything else stay, in the order they came, with **no empty line where
the description was**: a chunk of which only its line end or colour would be left is not sent. A
description that shares a line with other text (not seen) loses only its own words. A room MUME
gives no description of (brief mode, darkness) is untouched. A snooped room's description is
somebody else's output and is left in.

Nothing else changes: `Room.Info` (with `desc`), the `MMapper.Xml.Element` of the room with its
`description` child, `MMapper.Room.Contents`, `MMapper.Map.Position` and the mapper's own reading
are as before, and MMapper still parses the description.

#### `MMapper.Terminal.Hidden` (module `MMapper.Terminal`), event, not replayed

One per thing MMapper kept out of a terminal, so that a frontend can say so (Indemma: a line in
its Info tab) and show the text on demand.

```text
MMapper.Terminal.Hidden {"kind":"room.description","roomId":1234567,
                         "text":"The land gently rises and falls around here creating some\npleasant hills."}
MMapper.Terminal.Hidden {"kind":"quiet.command","id":"skills-1","command":"prac","count":14}
MMapper.Terminal.Hidden {"kind":"char.level","text":"MMXP 56 45370716 1029284 271013 0"}
```

| `kind` | Sent to | Fields | When |
|---|---|---|---|
| `room.description` | the frontends whose filter has `roomDescriptions` (the others were sent the text itself) | `text`: the description, colour removed, its lines joined by `\n`, none at the end; `roomId`: MUME's id of the room (`Room.Info` `id`) as MMapper knew it then, left out when it knew none | at the end of each room display that had a description (when `</room>` closed), after its terminal chunks |
| `quiet.command` | every frontend | `id` and `command`: of the `MMapper.Input.Quiet` (section 36); `count`: how many lines of its reply were kept from the terminal | once for each quiet command of which any line was hidden, just before its `MMapper.Input.Reply`, which carries the lines; they are not sent twice. None for a request that was refused or hid nothing |
| `char.level` | every frontend | `text`: the `MMXP` line | each time MMapper takes the reply to `info MMXP ...` out of the stream (`MMapper.Char.Level`), unless a quiet command asked for it: then the line is in that command's reply and notice |
| `char.abilities` | every frontend | `text`: the `MMAB` line | the same for the reply to `info MMAB <set> ...` (`MMapper.Char.Abilities`) |

A frontend ignores a `kind` it does not know; more may follow.

**Cost.** With the filter off for every frontend nothing is built that was not before. With it
on, a chunk that has a description in it is serialised a second time, and the frontend is sent
one `MMapper.Terminal.Hidden` with the text in place of the three to six
`MMapper.Terminal.Output` messages it would have had (each with nearly 100 bytes of package name
and JSON around its line): fewer bytes and fewer messages than without the filter, on every step.
A frontend that subscribes to `Room` has the text in `Room.Info`'s `desc` as well; the notice
carries it all the same, since a `look` sends no `Room.Info` and MUME's GMCP text need not be the
terminal's.

**The room id.** MMapper takes it from the last `Room.Info`. It is the room being displayed only
if MUME sends `Room.Info` before the room's text, which is not verified; a `look` in place is not
affected.

**Fallback.** An MMapper without `hidden` in its session state (section 11) answers
`MMapper.Terminal.Filter` with the error `unsupported` and filters nothing. `MMapper.Terminal.
Output` is flat text there as here: the description is not marked in it. A frontend can still
cut it itself, from what it is sent beside the terminal: the lines of `Room.Info`'s `desc`
(which arrives on entering a room), or the `description` child of the room's
`MMapper.Xml.Element` (which arrives after the room's last line, so the frontend would have to
hold a room display back until then). Matching terminal lines against `desc` is the workable
one: drop a `mud` line whose text, colour removed, is a line of the current room's `desc`.

Unverified: nothing was tried against MUME or with a frontend attached.

---

## 10. Input path

The frontend sends normal player input through MMapper.

Initial message:

```text
MMapper.Input.Command {"text":"north"}
```

Every line sent to MUME — whether from a classic telnet/built-in client, a frontend, or MMapper
itself — is published to subscribed frontends as `MMapper.Input.Echo`:

```text
MMapper.Input.Echo {"source":"telnet","text":"flee"}
```

- `source` is `"telnet"`, `"frontend"`, or `"mmapper"`.
- `text` is the line sent to MUME, omitted while `echo` is false (such as at a password prompt) so
  secrets are never echoed over the protocol.

A frontend that wants MUME's answer to a command without the player seeing either sends
`MMapper.Input.Quiet` instead (section 36): MMapper sends the line, keeps the reply out of the
terminal and returns it as `MMapper.Input.Reply`.

A frontend may name the line it sends (`id`, `sender`, `source`) and be told what became of it with
`MMapper.Command.State`: section 38.

MMapper should route this through the same command/input handling path used by the integrated client or downstream client where practical.

It should **not** simply write arbitrary bytes directly to the upstream socket if doing so would bypass:

- mapper commands,
- input normalization,
- aliases/hotkeys if they are part of the central client path,
- movement tracking hooks,
- logging,
- or other existing session behavior.

The exact insertion point should be chosen after repository inspection.

### 10.1 Raw vs semantic input

For v1, ordinary text commands are enough.

Do not require semantic commands such as:

```text
Move.North
Combat.Attack
Door.Open
```

The game command language remains authoritative.

Semantic UI actions can simply produce normal text commands:

```text
click north exit -> "north"
click door       -> "open gate"
```

Additional structured commands may be added later where they provide real value.

---

## 11. Session state

Expose MMapper-specific connection/session state separately from game character state.

Suggested package:

```text
MMapper.Session.State {
  "upstream":"connected",
  "mappingMode":"play",
  "mapLoaded":true
}
```

Possible values and fields should be derived from actual MMapper concepts rather than invented ahead of implementation.

As implemented, the package (module `MMapper.Session`) is:

```text
MMapper.Session.State {
  "itemCommands":7,
  "upstream":"connected",
  "mapLoaded":true,
  "mapName":"arda.mm2",
  "mapRooms":31872,
  "mapGeneration":0,
  "echo":true,
  "role":"driving",
  "game":"playing"
}
```

- `itemCommands` is the version of the item command set MMapper tracks, sent first
  (`makeSessionState()`, `FrontendMessages.cpp`); it is 7 since 2026-10-17 (MMapper branch `db/quiet-value-2026-10-17`). The versions and their verbs are
  in "Inventory observation metadata and command outcomes" (section 14).
- `upstream` is `connected` or `disconnected`: whether MMapper is connected to MUME.
- `game` is whether a character is in the game. MUME goes back to its account menu after a rent
  or a quit (to its login prompt, before accounts) with the connection open, so `upstream`
  alone cannot say the character has gone, and GMCP says nothing of it: `Core.Goodbye` is sent
  only before MUME closes the connection, and `Char.Name` only on login. MMapper reads it from
  MUME's lines (`src/parser/GameStateLines.cpp`) and from GMCP:
  - `playing`: GMCP `Char.Name` or `Room.Info` arrived.
  - `rented`: the rent line, "Erienal stores your stuff in the safe, and helps you into your
    chamber." (any innkeeper), or camp rent's "You finish building your camp and crawl into
    your tent to rest.".
  - `quit`: "Goodbye, friend.. Come back soon!".
  - `menu`: MUME's account prompt (`Account> `) or its login prompt ("By what name do you wish
    to be known?") with no rent or quit before it. The menu that follows a rent or a quit keeps
    `rented` or `quit`, which say more.
  - `void`: "You have been idle, and are pulled into a void." (FEAT.195): the character is out of its
    room but still in the game. The next command sent to MUME makes it `playing` again (MUME runs
    that command once the character is back); a `Room.Info` meanwhile does not, since MUME may
    describe the void itself. Nothing is forgotten on the way in or out (it neither leaves nor
    enters the game); quiet reads and trade requests are refused as `in the void`, since any command
    would bring the character back. After a longer idle MUME closes the connection (`upstream`
    `disconnected`) or shows its login prompt (`menu`).
  - `unknown`: nothing seen since MMapper connected to MUME, and always while `upstream` is
    `disconnected`.

  When `game` becomes `rented`, `quit` or `menu`, MMapper forgets what it would replay to a
  frontend that subscribes later (the GMCP state MUME described, `MMapper.Weather.Ground`,
  `MMapper.Room.Contents`, `MMapper.Char.Equipment`, `.Inventory` and `.Container`, and the core's
  `MMapper.Map.Position` with its sync), as it does when the MUME connection opens: none of it
  describes a character in the game any more. When the connection closes, it forgets the position, what lay in the room and
  what was carried. It
  keeps `MMapper.Account.Menu` and `MMapper.Account.Chars` (section 35), which describe the
  account, not the character, and are what a frontend shows while `game` is not `playing`. A
  frontend should do the same with what it shows -- the character's figure, the people in the
  room, the vitals -- until `playing` again, or the next `Room.Info`. The lines are MUME's from
  the powwow logs, which predate the account menu's return after a rent; what modern MUME prints
  there has not been checked live.
- **Only where MMapper has a map (the GUI build; FEAT.423 5c):** `mapLoaded`, `mapName`, `mapRooms` and
  `mapGeneration` below. The core has no map and leaves them out (ADR 0169). Indemma no longer reads them: its map is
  its own, and it does not compare MMapper's.
- `mapLoaded` is whether MMapper has a map with any rooms in it.
- `mapName` is the loaded map file's name without its directory, or `""` for a map never
  loaded or saved, so that a frontend reading the map from an export of its own can see which
  map MMapper is using.
- `mapRooms` is how many rooms that map has, as many as a full XML export of it has, so that a
  frontend can tell at once that its export is of another map, or of another state of it.
- `mapGeneration` is 0 when the map was loaded (or a new one started) and one more with every
  change to it since (a room added, removed or moved, an exit changed, any other edit, an undo),
  so that a frontend that noted it when it read its export can tell the export has fallen
  behind; changes that leave the map as it was do not count.
- `echo` is false while MUME has taken over echoing (telnet `WILL ECHO`), as it does at a
  password prompt: a frontend should then not show what is typed.
- `role` is `driving`, `shared`, or `observing`, and differs between connections.

MMapper allows a single active frontend to send `MMapper.Input.Command`:

- `driving`: no classic telnet or built-in client is attached; this frontend owns the downstream
  session and closing it ends the MUME connection.
- `shared`: a classic telnet or built-in client holds the downstream socket alongside this
  frontend; both may send commands to MUME (interactive `MMapper.Input.Command` is accepted in
  `shared` just as in `driving`). Closing the classic client hands the session to the shared
  frontend (`driving`); closing the shared frontend leaves the classic client and MUME running;
  the last one to quit ends the MUME connection. When `echo` is true, shared frontend commands are
  echoed to the classic client as `> <command>` (controlled by `connection.echoFrontendToClient`,
  default on).
- `observing`: another frontend already drives or shares the session; this frontend is read-only
  and its input is refused with the `read-only` error (section 23). When the active slot comes
  free it is offered to the frontend that has been connected longest.

The package is sent to each frontend on
subscribing, and again when the MUME connection opens or closes, when `game` or `echo` changes, when
a waiting frontend takes the session or transitions between `driving` and `shared`, and when a map is loaded or started, the map changes, or
a save gives it a new name. The map is announced at most once a second: the first change after
a quiet second goes out at once, and what follows within the second goes out together when it
is over, so mapping at speed or editing a whole selection costs one message a second.
`mappingMode` is not implemented.

Useful events may include:

```text
MMapper.Session.Connected
MMapper.Session.Disconnected
MMapper.Session.MapLoaded
```

None of these events is implemented. The state package is re-sent instead when the MUME
connection opens or closes and when a map is loaded (above), with the new `mapName`,
`mapRooms` and `mapGeneration`.

Prefer one stable state package plus events only when events are semantically important.

---

### Trade and viewer fields (2026-09-30)

```text
MMapper.Session.State {
  "itemCommands":7,
  "trade":1,
  "viewer":"unknown",
  ...
}
```

- `trade` is the version of the trade operations MMapper runs for `MMapper.Trade.Request`
  (section 34); it is 1 today, with the actions of the table there marked v1.
- `viewer` is MUME's `change viewer` setting as far as MMapper knows it: `external` once
  MMapper has set it (below) or the player's own `change viewer external` went out, `simple` or
  `off` when the player's own line set that, and `unknown` otherwise. It goes back to `unknown`
  when MMapper connects to MUME again. What MUME answers to the setting is not read; the value
  says what was asked, not what MUME confirmed.

The package is also sent again when `viewer` changes.

### Quiet command and hidden text fields (2026-10-02)

```text
MMapper.Session.State {
  "itemCommands":7,
  "trade":1,
  "quiet":1,
  "hidden":1,
  ...
}
```

- `quiet` is the version of the quiet command MMapper runs for `MMapper.Input.Quiet`
  (section 36). Version 2 adds the marked character read. Version 3 permits limited automatic combat reads. The key is absent from an MMapper without it, which also answers the
  request with the `unsupported` error (section 23): a frontend that finds no `quiet` sends its
  command through `MMapper.Input.Command`, as before.
- `hidden` is the version of `MMapper.Terminal.Filter` and `MMapper.Terminal.Hidden` (section
  9.3); 1: the filter `roomDescriptions` and the kinds `room.description`,
  `quiet.command` and `char.level`; 2 (FEAT.679): the filter `stat` as well. Absent from an MMapper
  without them. An MMapper with 1 ignores `stat` (a key it does not know), so a frontend sends it only
  where `hidden` >= 2.
- `commandState` is the version of the list of commands (`MMapper.Command.State`, section 38); it is 1 today and absent
  from an MMapper without the list.
- `packages` (ARCH.8 part 2) is the list of the packages, and package fields, this MMapper sends that a client can stop
  parsing MUME's text for, named without the `MMapper.` prefix; a field is `Package.field`. One name is added per
  package or field, when MMapper starts sending it, from one constant list (`g_sentPackages`,
  `FrontendMessagesSession.cpp`); nothing is ever removed. Today: `Account.Reply.prompt` (the `Account> ` prompt, section 35), `Char.Affects` (the timed states), `Char.Consider` (the verdict on `consider`), `Char.Needs`, `Char.Track` (hunting tracks and trail), `Char.Whois` (the reply to `whois`), `Comm.Group` (the group's channel), `Char.Refused` (every refusal of a command, section
  on `Char.Refused`), `Room.Social` (the socials of others) and `Xml.Element.verb` (the `verb` of `move_in` and `move_out`). This client
  keeps no text reading for any of them and no fallback for an older MMapper (ARCH.8 is closed), but for `Char.Whois`: where that package does
  not come (an older MMapper, a reply it does not understand) the plain lines of the reply are shown; the list is what a client may check. ARCH.8 part 2 ended with the account prompt: the login state (`game`, `login`) was MMapper's before it.

### The login prompt (2026-10-02)

```text
MMapper.Session.State {
  ...
  "echo":false,
  "game":"menu",
  "login":{
    "kind":"password",
    "text":"Account pass phrase:",
    "serial":3,
    "refused":{"reason":"wrong-password","text":"Wrong password."}
  }
}
```

- `login` is there only while MUME waits at a login prompt, so that a frontend can ask for the
  answer in a window of its own; it is absent otherwise, and from an MMapper older than this.
  MMapper reads it from MUME's lines (`src/parser/LoginLines.cpp`), never from what the player
  sends.
- `kind` is `name` ("By what name do you wish to be known?") or `password` ("Account pass
  phrase:", and older MUME's "Password:", "Character password:" and "Please enter your account
  password:"). A pass phrase prompt counts only right after a name prompt or another pass phrase
  prompt, blank lines and refusals between them allowed.
- `text` is the prompt as MUME printed it, trimmed.
- `serial` is one more for every login prompt MUME has printed since MMapper started. The state
  is sent again for other reasons (`echo`, the map), and after a refusal MUME prints the same
  prompt again: a frontend takes a new `serial` for a new prompt, and must not wipe what the
  player is typing when the `serial` is the one it has.
- `refused` is there when MUME asks again: `reason` is `wrong-password` ("Wrong password."),
  `no-such-name` ("No character or account by that name." and its second line) or `illegal-name`
  ("Illegal name, please try another."), and `text` is MUME's own words, its lines joined by a
  space.

It is a field of this package and not a package of its own so that it comes in one message with
`game` and `echo` and is replayed with them. On a line that is the name prompt MMapper reads the
login before the game state, so the first state that says `game` `menu` for it already carries
`login`: a frontend that acts on `menu` (Indemma's character select sends `list`) can tell the
login prompt, where that line would be taken for a name. `login` goes at the first line that is
neither a prompt, a refusal nor blank, when a character enters the game, and when the MUME
connection opens or closes. The package is sent again whenever MUME prints a login prompt and
when `login` goes.

A frontend sends its answers as `MMapper.Input.Command`, like any line. MMapper reports a line
sent to MUME to its own readers and log only while MUME's echo is on (`Proxy::virt_onSendToMud`),
so a pass phrase sent while `echo` is false reaches none of them, and no frontend. A frontend
should therefore ask for the pass phrase only while `echo` is false. The lines are from the
powwow logs of 2005-2006; what MUME prints today has not been checked live.

### Remembering the login (2026-10-04)

```text
MMapper.Session.RememberLogin {"remember":true}        frontend -> MMapper, driving frontend only
MMapper.Session.State { ..., "rememberedAccount":"dmitry" }          or null
MMapper.Session.State { ..., "rememberedAccount":null, "rememberUnavailable":"no keychain" }
```

- The request carries only the flag. With `remember` true MMapper keeps, in memory, what it
  itself relays to MUME while MUME waits at its own login prompts (`login` above): the line sent
  at the name prompt is the account, the line sent at the pass phrase prompt after it the pass
  phrase (a later one after "Wrong password." replaces it). Once MUME accepts them -- its account
  menu (`MMapper.Account.Menu` or `.Chars`), or a character in the game -- they become MMapper's
  own auto-login, as Preferences > General sets it: `account.accountName`, `accountPassword` and
  `rememberLogin` in its configuration, the pass phrase only in the system keychain
  (`PasswordConfig`). The next connection logs in by itself with GMCP `Char.Login`, without a
  prompt. What was held is dropped when MUME disconnects, when the driving frontend goes, and when
  the request is withdrawn; the request itself is spent with one login.
- With `remember` false MMapper drops what it held and turns its auto-login off
  (`rememberLogin` false); the keychain entry Preferences manages stays.
- `rememberedAccount` is in every `MMapper.Session.State`: the account MMapper logs in to by
  itself (auto-login on, a pass phrase stored, a keychain in the build), else null. Never the pass
  phrase. An MMapper without this sends no `rememberedAccount`, and a frontend offers nothing.
- `rememberUnavailable` is there only when remembering cannot be done: "no keychain" in a build
  with `WITH_QTKEYCHAIN=OFF` (the request is then refused with `MMapper.Session.Error`
  `remember-unavailable`, and nothing is stored, never in the plain configuration), or the
  keychain's own error when storing failed.
- The pass phrase is in no package, no log line and no replay cache (tests/TestFrontend.cpp
  `rememberLoginTest`). Errors: `read-only` from an observer, `invalid-remember` without a boolean
  `remember`.

## 12. Map API: graph first, coordinates second

This is one of the most important design constraints.

The MMapper `World` contains a graph plus a particular map layout. The protocol must not imply that the current grid coordinates are the only valid spatial representation of MUME.

A renderer should be able to treat:

```text
rooms + exits + IDs + metadata
```

as primary data, while treating:

```text
x/y/z MMapper coordinates
```

as one optional layout.

### 12.1 Stable room identity

Where available, expose both:

- MUME/server Map ID,
- MMapper internal/local room ID.

Example shape:

```json
{
  "id": 4711,
  "mapId": 812345
}
```

Exact naming should follow current MMapper terminology.

The frontend must not assume that a server Map ID always exists.

### 12.2 Room representation

Illustrative package payload:

```text
MMapper.Map.Room {
  "id":4711,
  "mapId":812345,
  "name":"A forest path",
  "terrain":"forest",
  "area":"The Shire",
  "exits":[
    {"dir":"north","to":4712,"flags":["road"]},
    {"dir":"east","to":4901,"flags":[]}
  ],
  "layout":{
    "kind":"mmapper-grid",
    "x":123,
    "y":-44,
    "z":0
  }
}
```

This is illustrative, not a requirement to duplicate current internal structs field-for-field.

### 12.3 Layout is explicitly non-authoritative for 3D

The documentation should state:

> `mmapper-grid` coordinates describe the classic mapper layout. They are not guaranteed to represent metric distance, unique physical occupancy, architectural scale, or a canonical 3D embedding.

A client may maintain a separate visual transform:

```text
room ID -> render transform
```

without modifying MMapper's logical graph.

Future layout types could include:

```text
mmapper-grid
user-overlay-3d
area-local-layout
server-layout
```

No such additional layout needs to be implemented in v1.

### 12.4 Region query instead of mandatory full-map transfer

A 3D client generally needs a neighborhood around the current room rather than every room immediately.

Suggested request:

```text
MMapper.Map.Region.Request {
  "requestId":"r17",
  "center":4711,
  "depth":8
}
```

Response:

```text
MMapper.Map.Region {
  "requestId":"r17",
  "center":4711,
  "rooms":[ ... ]
}
```

`depth` should mean graph distance unless a different mode is explicitly requested.

This is intentionally independent of coordinate distance.

### 12.5 Current position

Suggested mapper event:

```text
MMapper.Map.Position {
  "room":4711,
  "mapId":812345,
  "confidence":"confirmed"
}
```

Use actual MMapper path-machine/matching state if it has a more precise confidence model.

Do not force the frontend to infer the current mapped room from terminal text.

**One package for both builds (FEAT.423 step 5c).** Both MMapper builds send the same package, built by
indemma-libs `mumeproto` from the room their host gives (`mumeproto/Host.h`, `HostRoom`). A field is sent when the
host knows it, and left out (never zeroed) when it does not. The GUI build (MMapper's branch `mume3d`) fills the room
from its map and sends it whenever its path machine names a room; the core (mumecore, built into the game, ADR 0169)
has no map, fills it from what MUME reports at each room display (a `look` included), and adds its position sync. The
GUI's package:

```text
MMapper.Map.Position {
  "id":4711,
  "externalId":1203,
  "serverId":812345,
  "name":"A forest path",
  "area":"The Shire",
  "terrain":"FOREST",
  "ridable":true,
  "exits":{
    "n":{"externalId":1204,"serverId":812346,"ridable":true},
    "e":{"externalId":1210,"ridable":false,"hidden":true},
    "d":{"externalId":1300,"ridable":null},
    "w":{}
  },
  "fingerprint":"a7793e150db4",
  "layout":{"kind":"mmapper-grid","x":12,"y":-34,"z":2}
}
```

and the core's, for a room MUME gave its id for:

```text
MMapper.Map.Position {
  "serverId":812345,
  "name":"A forest path",
  "area":"The Shire",
  "terrain":"FOREST",
  "exits":{"n":{"serverId":812346},"e":{"hidden":true}}
}
```

Sent by both builds:

- `serverId` is MUME's own room id, the one GMCP `Room.Info` carries, and the key to prefer. It is left out, rather
  than sent as zero, when MUME gave none (GMCP off, a dark or blind display, a room the GUI's map has no id for).
- `name` and `area` are as the GUI's map has them, or as `Room.Info` or the room display gave them in the core (empty
  when neither did), and `terrain` is MMapper's terrain name in upper case (`FOREST`, `ROAD` and so on; `UNDEFINED`
  when not known).
- `exits` is always present and has one entry per exit the room has (in the GUI's map: an exit without `NO_EXIT`; in
  the core: an exit `Room.Info` lists), keyed by the side's letter (`n e s w u d`). Each holds what the host knows
  of the room it leads to: its `serverId` when MUME gave one, and in the GUI its `externalId` and `ridable` (as at
  the top level); an exit to a room the host does not know is `{}`. An exit to several rooms of the GUI's map names
  the one with the lowest `externalId`, as the fingerprint does. `hidden` is `true` for a hidden exit and left out
  otherwise: MUME's GMCP flag `hidden`, which the GUI's map keeps as the door flag `HIDDEN`. No door name is in it.

Sent only where MMapper has a map (the GUI build):

- `externalId` is the room's id in the loaded map file.
- `id` is a handle for this session only: it changes when the map is loaded again, so a frontend must never store it.
- `ridable` is what MMapper's map says of riding into the room (the export's `<ridable>`): `true` for `RIDABLE`,
  `false` for `NOT_RIDABLE`, and `null` when the map does not say. In an exit it is the room beyond's. It is there so
  that a frontend can warn before a ride MUME would refuse; the refusal itself, after the move, is
  `MMapper.Char.Refused` `noride`.
- `fingerprint` is a hash of what the room shows, the same as the `fingerprint` attribute the XML export writes on the
  room (below).
- `layout` is the room's place on MMapper's own grid. It is one arrangement of the graph, not its geometry (section
  12.3), and `kind` is always `mmapper-grid`.

Sent only by the core, where the position sync runs:

- `sync`, the **position sync (FEAT.414, ADR 0176)**. Once the game has given the core its map
  (`MumeCoreGodot.load_sync_map(path)`, the file's format at the top of indemma-libs `mumecore/src/frontend/FrontendSync.h`),
  the package carries `"sync":{"how":"tracked","room":"812","candidates":["812"],"count":1,"steps":3}`: `how` is
  `confirmed` (MUME named the room), `tracked` (one room fits since), `guess` (several fit and `room` matched the most
  evidence, or a single room is in doubt, so `count` can be 1: it was followed although something MUME showed contradicts
  it, or MUME gave a `serverId` the map lacks and the room was found away from where the step led) or `searching` (none,
  or more than 50; `room` empty); `room` and `candidates` (at most 5, best first) are
  the keys of the game's map file (Indemma's map ids); `count` how many fit; `steps` the room displays since MUME last
  named the room.

**How Indemma reads it, from either link.** The game keys rooms by MUME's id alone (ADR 0169): it places the body by
`serverId` (`MapMatch.resolve_room()`), else by `sync` (`MapMatch.place()`: tracked solid, guess as a spirit,
searching not moved; only confirmed rooms make lasting records), takes riding from its own map's `ridable` field, and
never reads the GUI map's `id`, `externalId`, `fingerprint`, `layout` or `ridable` (`tests/architecture_smoke.gd`
forbids reading MMapper's ids). A position with neither `serverId` nor a placing `sync` -- the GUI's map without
MUME's id, or the core without its sync -- places no body; the body stays unconfirmed until MUME names a room again.
Two positions without `serverId` are told apart by what they show (`MumeLink.room_token()`: name, area, terrain and
exits).

The fingerprint is the first 12 hex digits, in lower case, of SHA-256 over the UTF-8 of
`name "\n" description "\n" terrain "\n" letters "\n" targets`, where `description` is exactly
what the export's `<description>` holds, final newline included (`""` without one); `terrain`
is the word in the export's `<terrain>`, or `""` without one; `letters` are the one-letter
directions (`N`, `S`, `E`, `W`, `U`, `D`) of the exits the room has, sorted and joined by `,`
(`E,N,S,U`); and `targets` are, in the same order, the name of the room each exit leads to, or
`""` for an exit that leads to no room, joined by `"\n"`. An exit the room has is an `<exit>`
in one of those six directions without `<exitflag>NO_EXIT</exitflag>`, with or without a
`<to>`; an exit to several rooms names its first `<to>`, the lowest `externalId`. Doors, flags,
ids, area and coordinates are left out, and MMapper keeps names and descriptions in ASCII. So
the room above, with no description or exits, hashes `"A forest path\n\nFOREST\n\n"`, and
MMapper's test vector (`tests/TestMapStorage.cpp`, shared with Indemma) is:

```text
printf 'The Prancing Pony\nThe common room of the inn is warm and smoky, and a fire burns in the hearth.\nPipe-smoke hangs under the low beams.\n\nINDOORS\nE,N,S,U\nA Private Parlour\nThe Kitchen\nMain Street\n' | sha256sum
0eb3411b99c6bdb668446f32b4a034d3eadf9848b14b268b1f57e2aec33735d4  -
```

A room's fingerprint changes with any of those fields, the names of the rooms its exits lead to
included, and it is worked out on the map the room is in: `MMapper.Map.Position`'s, on the map
MMapper has loaded, equals the export's for a full export of that same map, and may differ for
a base-map export, which drops some of the rooms exits lead to. MMapper never reads the
attribute back.

There is no `confidence` in the GUI's package. It is sent whenever MMapper's path machine names the room
it thinks most likely, which it also does while it is still weighing more than one path, so a
frontend cannot tell a confirmed position from a likely one; the core's `sync.how` says how sure it is. The current
position is also replayed to a frontend when it subscribes (section 8.1), while MUME is connected.

### 12.6 Map changes

Initially, a simple invalidation event is sufficient:

```text
MMapper.Map.Changed {
  "rooms":[4711,4712]
}
```

The frontend can request those rooms again.

A more sophisticated delta protocol can be added later if profiling proves it useful.

Not implemented. What exists is coarser: `mapGeneration` in `MMapper.Session.State`
(section 11) says that the map has changed and how often, not which rooms, and there is nothing
yet to request them with. The core backend has no map and sends none of it (ADR 0169).

---

## 13. GMCP relay and synthesis rules

MMapper will see three categories of semantic information.

### 13.1 Direct server GMCP

If the game sent it and the frontend subscribed to it:

- MMapper may use it internally,
- cache stateful values,
- and relay it unchanged downstream.

### 13.2 Parser-derived information

Some useful state may still be inferred from text.

If MMapper already has a stable semantic representation for such data, it may expose it through `MMapper.*`.

The package should describe the fact, not the parser implementation.

Bad:

```text
MMapper.Parser.MatchedRegex42
```

Good:

```text
MMapper.Map.Position
```

### 13.3 Future server adoption

If MUME later provides equivalent structured data, prefer the server package.

A useful design test for every new `MMapper.*` package is:

> Could the same payload meaningfully be produced by the MUME server one day?

If yes, keep the schema game-semantic and avoid mapper/UI implementation details.

This does **not** mean every MMapper package should move to MUME. Local map edits, private annotations, layout overlays and local pathfinding are naturally mapper-side concerns.

---

## 14. Proposed initial package set

The exact set should be adjusted to existing MUME GMCP packages discovered in code.

### Standard / relayed

```text
Core.Hello
Core.Supports.Set
Core.Supports.Add
Core.Supports.Remove

<existing MUME GMCP packages exactly as received>
```

MMapper's upstream `Core.Supports.Set` is fixed in `MudTelnet::resetGmcpModules()`, so a
frontend can only ever receive a module MMapper itself requested. Asking for one MMapper does
not know is not an error: the module is accepted and simply never matches, since MUME never
sends it. That list now covers every module MUME documents -- `Char`, `Client`,
`Comm.Channel`, `Event`, `External.Discord`, `Group`, `MUME.Client`, `Room`, `Room.Chars` and
`Room.Known`. `Core` and `MUME.Client` are not relayed, because MMapper never forwards them:
MMapper answers a frontend's `Core.Hello` and `Core.Supports` on its own behalf and reports
the connection through `MMapper.Session.State`, and `MUME.Client` is requested for MMapper's
own use (section 8). A frontend may subscribe to either and is not refused, but it receives
nothing: every `Core.*` and `MUME.Client.*` message MUME sends, one MMapper does not know by
name included, is dropped before it is published. `Client`, which carries the download links
for MUME's Mudlet package and base map, is requested only because the list asks for every
documented module; no current frontend uses it.

A message MMapper does not recognise inside a module it does relay still reaches a frontend,
because subscription is resolved from the package name rather than from the message enum.

In particular, do not recreate `Group` or `MUME.Client` functionality under new MMapper names if the existing package already contains the needed information.

### MMapper-specific v1

Implemented:

```text
MMapper.Session.State
MMapper.Session.Error

MMapper.Terminal.Output

MMapper.Combat.Event

MMapper.Time.State

MMapper.Weather.Event
MMapper.Weather.Ground

MMapper.Room.Contents
MMapper.Room.Container
MMapper.Room.Event

MMapper.Char.Equipment
MMapper.Char.Inventory
MMapper.Char.Container
MMapper.Char.Item
MMapper.Char.Command
MMapper.Char.Stat
MMapper.Char.Score
MMapper.Char.Burden
MMapper.Char.Level
MMapper.Char.Abilities
MMapper.Char.Wimpy
MMapper.Char.Languages
MMapper.Char.Affects
MMapper.Char.Followers

MMapper.Account.Menu
MMapper.Account.Chars
MMapper.Account.Reply

MMapper.Xml.Element

MMapper.Input.Command

MMapper.Map.Position
```

Proposed, not implemented (no request/response package exists yet; see section 23):

```text
MMapper.Map.Room.Request
MMapper.Map.Room
MMapper.Map.Region.Request
MMapper.Map.Region
MMapper.Map.Changed
```

- `MMapper.Comm.Group` (module `MMapper.Comm`, ARCH.8 slice 6, implemented; `src/parser/CommGroup.*`): one event per message
  on the group's channel, never replayed, from the `<tell>` lines "X tells the group '...'" and "You tell the group '...'":
  `speaker` as MUME wrote it ("you" for the player's own), `text` (what was said, between the quotes) and `line` (the whole
  line). Listed in Session.State `packages` as `Comm.Group`; a client that sees it stops reading group tells off the
  speech markup (`src/runtime/hud/group_calls.gd`). Other channels (say, tell, yell) still arrive as MUME's markup and `Comm.Channel.Text`.

Planned by Indemma, not implemented: the client already has a labelled stub, and it is
MUME text that belongs in MMapper's parser (section 13.2).

```text
MMapper.Examine.Reply
```

- `MMapper.Room.Social` (module `MMapper.Room`, ARCH.8 slice 5, implemented; `src/parser/RoomSocial.*`): one event per
  social line MUME sends inside its `<social>` markup, never replayed: `actor` as MUME wrote it ("Bob", "The cityguard"),
  `social` (the command's name), `form` (alone, other, you, self), `text` (the line) and `target` where there is one ("you"
  for the player, the actor's own name for a social at themself). The name comes from a table of MUME's social lines
  (indemma-libs `mumetext/src/mumetext/SocialLines.inc`, written from Indemma's `data/socials/socials.json` by
  `tools/social_lines.py write`; `tests/test_social_lines.py` fails when the two differ); a `<social>` line no row matches is not told.
  The player's own socials are second person, name no one, and are not told. Listed in Session.State `packages` as
  `Room.Social`; a client that sees it stops reading `<social>` markup and the transcript for socials
  (`src/runtime/session/social_feed.gd`).
- `MMapper.Examine.Reply`: the reply to a `look` or `examine` paired with its command, as
  `MMapper.Room.Container` pairs container commands: `command`, `target`, `kind` (exit, mob,
  object, item or null) with `direction`, `charId` or `index`, `result` (described, absent, dark,
  closed, no-exit), `text` and `serverId`; an event published after the prompt that closes the
  reply, never replayed. Written down in Indemma's `docs/current/session-and-protocol.md`, "The collector" (TODO 6.7).

Optional after the basic path works:

```text
MMapper.Path.Request
MMapper.Path.Result
MMapper.Map.Search.Request
MMapper.Map.Search.Result
```

Out of scope initially:

```text
MMapper.Map.Edit.*
MMapper.Preferences.*
MMapper.Render.*
```

`MMapper.Xml.Element` carries one completed element of MUME's XML mode, which the parser
otherwise strips out of the stream before anything downstream sees it. It is parser-derived
information in the sense of section 13.2, and it is the only structured sight of several
facts MUME has no GMCP package for at all: `hit`, `damage`, `miss` and `avoid_damage`
bracket each blow, `character`, `player`, `enemy` and `familiar` name the people in it, and
`object` marks what is lying in the room. The payload is

```json
{
  "tag": "hit",
  "category": "combat",
  "text": "A dirty uruk barely slashes your body and tickles it.",
  "attributes": { "dir": "north" },
  "children": [ { "tag": "character", "category": "entity", "text": "A dirty uruk" } ],
  "truncated": false
}
```

where `tag` is the name as MUME spelled it, so an element a given build does not recognise
is still identifiable, and `category` classifies it (`unknown` for those). Nested elements
are reported inside their parent rather than separately, so a blow arrives together with its
participants. `attributes`, `children` and `truncated` are omitted when they are empty or
false.

The movement tags carry two more fields, `direction` and `verb`, which are MMapper's own reading
rather than MUME's markup:

```json
{
  "tag": "move_in",
  "category": "movement",
  "text": "A scholar has arrived from the south.",
  "children": [ { "tag": "character", "category": "entity", "text": "A scholar" } ],
  "direction": "south",
  "verb": "has arrived"
}
```

`verb` (ARCH.8 part 2, MMapper `readMoverVerb()`) is the mover's verb as the line has it, for
`move_in` and `move_out`: `leaves`, `has arrived`, `arrives`, or any other third-person verb
followed by the way (`swims`, `flies`, `gallops`). It is omitted for every other tag and for a
line of another shape; a line that names no way keeps it ("An old man leaves with a sigh." is
`leaves`, with no `direction`).

Where MUME sent the line with no movement markup round it (Indemma's live tests of 2026-10-03: 51
such lines, not one `<move_in>`), MMapper makes the element itself (`plainMovementElement()`),
completed as MUME's own would be, from a line outside a room display, a prompt and speech or
fight markup, of 120 characters or less and with no quote in it: "X leaves <way>[ ...].", "X
<verb> <way>[ ...]." for the beasts' verbs `flies`, `swims`, `rides`, `wades`, `climbs`,
`crawls`, `slithers`, `flutters`, `scurries`, `hops`, and "X has arrived|arrives from <the
way|above|below>[ ...].". A frontend therefore reads arrivals and departures from these elements
only, never from the terminal's text.

MUME documents a `dir` attribute only for `movement`, the player's own step; for `move_in` and
`move_out` -- someone else coming into or leaving the room -- the direction is only in the
line. MMapper therefore reads it there: the last of `north`, `south`, `east`, `west`, `up` and
`down` in the text, with `above` and `below` meaning up and down, and with the names inside the
element left out so that "The North Wind leaves south." is south. For `move_in` it is where
they came from and for `move_out` where they went; for `movement` it is MUME's `dir`. A `dir`
MUME does state always wins. The field is omitted when the line names no direction ("An old
man leaves with a sigh.") and for every other tag, and it is never put into `attributes`, which
stay exactly what MUME sent.

Every `move_in` and `move_out` whose line has a recognisable shape also names who moved, as a
`character` child, so that a client can match the line to one figure in `Room.Chars`. Where MUME
tagged the mover (the first `character`, `player` or `enemy` inside the element opens the line,
a leading `*` aside) its markup is left exactly as sent and nothing is added. Where it did not --
some creatures carry no name markup at all, and a line may tag only the mount, "... leaves west
riding `<character>a pony</character>`." -- MMapper reads the name out of the line and puts a
`character` child holding it first among the children:

```json
{
  "tag": "move_out",
  "category": "movement",
  "text": "Kohrn (koh) leaves west riding a pack horse.",
  "children": [ { "tag": "character", "category": "entity", "text": "Kohrn" } ],
  "direction": "west"
}
```

The name is the words before the verb: "X leaves north.", "X leaves east riding a hungry warg.",
"X leaves east sneaking.", "X leaves with a sigh.", "X has arrived from the south.", "X arrives
...", and any other third-person verb followed by the way, "A trout swims east.". A group label
at its end, "(koh)" or "[stolb]", is taken off as `MMapper.Combat.Event` names are; a player's
stars stay ("*Lysithea the Half-Elf* (o) has arrived from the west." names
"*Lysithea the Half-Elf*"). A line of any other shape gets no child, and a read name longer
than 80 characters is not trusted. The element's `text` is still MUME's line, and a name read
this way is left out of the direction's search as a tagged one is. A client therefore reads the
mover the same way whether MUME tagged it or MMapper read it: the first `character`, `player` or
`enemy` among the children, depth first.

Somebody else's flee is in `MMapper.Combat.Event`, not here: "X panics, and attempts to flee."
is `flee` `attempt`, and the way X went is the `move_out` that follows it ("X leaves north.").
"X flees head over heels." is `flee` `escaped` with no `detail`; no `move_out` follows it. MUME
writes "You flee north." only for the player; the logs hold no "X flees north.".

An element is published after the terminal output of the line that closed it, so a
client can line it up against text it has already been given; an element opened on an
earlier line arrives with the line that finally closes it. Nothing holds it back: the line is
handed to the parser as soon as its newline (or the prompt's go-ahead) arrives, and the element
is sent in the same pass. MUME's GMCP, such as the `Room.Chars` Remove a departure causes, is
relayed as soon as it is decoded, so the two reach a client in the order MUME sent them, with
no delay added by MMapper. It is an event and is therefore not part of the replayed state a
connecting frontend receives.

`MMapper.Time.State` (module `MMapper.Time`) is the game clock as MMapper's MumeClock knows
it. MUME sends no clock over GMCP -- only `Event.Sun` and `Event.Moon` as they change -- and
a renderer needs the hour between them to move a sun. It is parser-derived state in the
sense of section 13.2, and the kind of package MUME could one day send itself:

```json
{
  "year": 3030, "month": 9, "monthName": "Halimath", "day": 18, "weekday": "Highday",
  "hour": 15, "minute": 12, "precision": "minute", "secondsPerHour": 60,
  "season": "summer", "dawnHour": 5, "duskHour": 21, "phase": "day",
  "moon": { "phase": "waning-gibbous", "level": 10, "waxing": false,
            "position": "southwest", "visibility": "bright", "zenithMinute": 120 }
}
```

`month` and `day` count from 1. `precision` is MumeClock's confidence (`unset`, `day`,
`hour`, `minute`): below `hour` the hour is a guess and should not move a sun. `dawnHour` and
`duskHour` are the month's, as in MUME's `help calendars`. The moon is MMapper's model (MUME
sends no phase), with `level` running from 0 (new) to 12 (full) and `position` one of `east`,
`southeast`, `south`, `southwest`, `west` or `below`. `zenithMinute` is the minute of the day,
0 to 1439, at which the model has the moon highest; it rises six hours before that and sets
six hours after, which lets a renderer move it smoothly rather than in `position`'s steps. The
zenith comes about 49 minutes later each MUME day, and the moon is full when it is highest at
midnight, new when at noon, and waxing while it is highest after noon. `weekday` is MMapper's computation,
which MUME's `help day` does not agree with. It is published when the hour or the precision
changes and when the clock is set again, and not on every tick: a frontend runs its own clock
at `secondsPerHour` real seconds per MUME hour in between. It is state, so the latest one is
replayed to a frontend that subscribes.

`MMapper.Combat.Event` (module `MMapper.Combat`) is one event in a fight, read off a line of
MUME's text. GMCP carries the state of a fight -- `Char.Vitals` names the opponent and how it
is doing, `Room.Chars` says who fights whom -- but none of its events: which blow landed and
which was parried, who panicked and ran, who was bashed. MUME's XML brackets each blow in
`hit` or `miss` and names the people in it, and those elements still go out as
`MMapper.Xml.Element` (above), where a client can use them for its combat log and to know
who took part. But where a blow landed and how hard, and the flights, bashes and deaths, are
in the prose, so MMapper reads that once, as parser-derived information in the sense of
section 13.2, rather than every frontend keeping its own patterns against MUME's wording.
This package is the one to animate a fight from:

```json
{
  "kind": "blow", "outcome": "hit", "actor": "you", "target": "the one-eyed orc",
  "verb": "pound", "part": "left arm", "severity": "extremely hard", "effect": "shatter",
  "text": "You pound the one-eyed orc's left arm extremely hard and shatter it."
}
```

`kind` is one of `blow`, `flee`, `refused` (a move or an attack MUME refused, with the
reason), `bash`, `backstab`, `condition` (incapacitated, mortally wounded, stunned; blind,
poisoned, bleeding, entangled), `death`, `cast` (a delayed action starting, going off, being
broken or refused), `self` (the player's own state changing in a way the prompt may not show),
`affect` (a lasting effect taking hold, wearing off or being renewed, or a heal landing),
`rescue` (somebody taking a fight off somebody else) and `assist` (somebody joining a fight on
somebody's side); `rescue` and `assist` since FIX.16 step 3; `skill` (a delayed skill that is no spell) since FEAT.522, `special` (a creature's own attack told in one line) since FEAT.551, and `ride` (somebody getting on or off a mount) since FEAT.550. A client should
ignore a `kind`, `phase` or `detail` it does not know. `actor` and `target` name people
as MUME wrote them, `you` for the player, with any group label such as `(K)` taken off. Only
the fields a kind uses are sent, and a field the line said nothing for is omitted rather than
sent empty:

- `blow` always has `outcome`, one of `hit`, `parry`, `dodge` and `miss`, and in most forms a
  `verb` naming the attack (it is omitted where the line names none: a called shot, a held-off
  opening, and the spells listed below without one). A hit may also have `part` ("left arm"),
  `quality` before the verb ("barely", "strongly", "deeply"), `severity` after the part ("very
  hard") and `effect` ("shatter", "tickle"; "fragment" for "... and reduce it to small
  fragments.", the top tier in its other wording), with verbs in their base form: "slash", not
  "slashes"; "charge" is a mounted charge. A beast's bite or sting may name no part: "A huge
  tarantula bites you!", "Mormaeg stings you.". A `parry` made by blocking or by someone
  stepping in has `detail` `block` or `intercept`; for an intercepted blow `target` is the one
  who stepped in. A trailing `[Damage:N]` is taken off `text`, and a group label in square
  brackets is taken off names like one in parentheses.

  `phase` `attempt` is the swing that opens a fight ("You approach X, trying to pound him.",
  "A mother eagle quickly approaches, trying to hit you."), whose outcome is not known yet and
  is left at `hit`; where it lands comes as a line of its own. Also `attempt`:

  | Line | `outcome` | `actor` / `target` | `detail` |
  |---|---|---|---|
  | You approach X, but he manages to keep you at bay. | `parry` | you / X | `keep-at-bay` |
  | You try to keep X at bay, but fail. / X tries to keep you at bay, but fails. / X tries to keep Y at bay, but fails. | `hit` | the one kept off (who gets through) / the one who tried | `keep-at-bay` |
  | X strikes for a weakness in your armour! / X aims for a gap in your armour! / You strike for a weakness in X's armour! | `hit` | the striker / the one aimed at | `armour-gap` |

  Since FIX.16 step 5 a missile weapon made ready is an `attempt` too, `outcome` `hit`, `verb`
  `shoot`, and in `effect` the weapon as MUME named it without its article (as the tunic below
  is); the shot itself, if it comes, is an ordinary blow ("You strongly shoot the sage's body
  and tickle it."):

  | Line | `actor` / `target` | `effect` | `detail` |
  |---|---|---|---|
  | A dark orkish archer is aiming a vicious bow at you. (X is aiming Y at you.) | X / you | `vicious bow` | `aim` |
  | X nocks a missile in an orkish shortbow. | X / (none) | `orkish shortbow` | `nock` |
  | You load a metal-cased bolt into your crossbow. (You load X into your Y.) | you / (none) | `crossbow` | `load` |

  The logs have no aiming line with somebody else as the target, nor a room line for somebody
  loading a crossbow, so neither is read. A client that does not know these details sees an
  opening with no target; it should not swing at nobody.

  A fumble, "Ooops! You fumble... and hit yourself HARD!" or "X fumbles and hits himself
  HARD.", is a `hit` with `verb` `hit`, `detail` `fumble` and the same name as `actor` and
  `target`.

  A blow a shimmering tunic turned aside is a `dodge` with `detail` `shimmer`, and `effect`
  the tunic as MUME named it ("ebony tunic", "frayed tunic", "grey tunic", "tunic"): "Your
  ebony tunic shimmers as a mother eagle fails to hit you.", "Your tunic shimmers and a great
  warg fails to engage you." (`target` `you`), and for somebody else "A lithe orc tries to
  engage *a noble Elf*, but his ebony tunic shimmers and shifts him.". `verb` `engage` is the
  opening of a fight turned aside, and has `phase` `attempt`.

  An attack spell that lands is a `hit` with the spell in `detail`, `actor` the caster and
  `target` the one struck; a side the line does not name is omitted:

  | `detail` | `verb` | The caster's line (`actor` `you`) | The victim's (`target` `you`) | The room's |
  |---|---|---|---|---|
  | `lightning bolt` | hit | The lightning bolt hits X with full impact. (no `actor` unless the player's own spell is going off: below) / The impact of your lightning bolt kills X. | X sends a powerful lightning bolt at you, you stagger from the impact. | X staggers back as the lightning bolt sent by Y hits him. / A lightning bolt from Y shatters X. |
  | `earthquake` | | The earth trembles beneath your feet! (no `target`) | Some debris falls on you from above. (no `actor`) | X makes the earth tremble and shiver. (no `target`); The earth trembles and shivers. (felt from nearby: neither) |
  | `dispel evil` | | As you call upon Elbereth, X shivers in pain. / X is dissolved by your goodness. | X makes your evil soul suffer with his goodness. | X cries 'Elbereth Gilthoniel' and makes Y shiver in pain. / X completely dissolves Y with her goodness. |
  | `harm` | | As you call on ancient powers, X twists in great pain. | X raises his voice and calls great pain upon you. | X raises his voice and ancient powers make Y twist in pain. |
  | `colour spray` | spray | You spray X with many-coloured rays of bright light. / Your spray of light rips X apart completely, killing him. | X sprays you with piercing rays of many-coloured light. | X sprays Y with painfully bright, concentrated rays of light. / As X completes his incantations, Y's body is ripped apart by rays of light. |
  | `shocking grasp` | grasp | You grasp at X, shocking him. / Y dies as you shock him. | You get a shock as X grasps at you. | Y looks shocked as X grasps at him. / X looks pleased as he shocks Y to death. |
  | `chill touch` | touch | | You feel drained of life as X touches you. | X chills Y who suddenly seems less lively. (also "seem") |
  | `smother` | | | Your lungs seem to burst as X squeezes the air out of them. | As X reaches towards him, Y chokes and shivers in pain. |
  | `fireball` | burn | Your fireball completely envelops X in flames. / Your fireball hits X with full force, causing an immediate death. | X's fireball completely envelops you, causing infernal pain. | X throws a fireball at Y, completely enveloping him in flames. / The fireball sent by X hits Y with full force, causing an immediate death. |
  | `magic missile` | strike, hit | You strike X with a magical missile. / Your magic missile hits X. / Your magic missile blows the life force away from X, killing him. | X's magic missile hits you. / A magic missile sent by X hits you, causing some pain. | X throws a glowing magical missile at Y. / Y falls to the ground in a lifeless heap, as X's magic missile hits him. |
  | `burning hands` | burn | You burn X. / You burned X to death. | X burns you. | X burns Y. / X reaches out for Y and burns him to death. |
  | `call lightning` | | With a crack of thunder, you call down lightning on X. / As you call down lightning, X is scorched to death. | A loud crack of thunder can be heard as X calls down lightning on you. / X calls down lightning from the sky, killing you. | X strikes Y with a mighty bolt of lightning from the sky. |
  | `black breath` | | Your exhalation of a black wind withers and weakens all in its path... (no `target`) | | |

  "The lightning bolt hits X with full impact." names no caster. It is the caster's own line:
  in the logs it follows the player's "You start to concentrate..." and "Ok.", and no weaker
  strength of it occurs. Since 2026-09-30 (MMapper `e82479ff`) its `actor` is `you` only while
  the player's own spell is going off -- from the player's `cast` `started` (a stored spell
  recalled too) to the prompt, and on to the prompt after that one, since MUME also sends
  prompts during a cast -- and is omitted otherwise: the caster is then unknown, and a client
  should have only the target react. Before, it was always `you`. In the 2003-2006 logs, where
  their prompts could be found, 1,973 of 1,979 of these lines come out as `you` under that rule.
  `call lightning` and `black breath` are read since the same date; the room's call lightning
  line and the killing of the player are only in the 2003-2006 logs. The earthquake's "You fall, and hit yourself!" is `self`
  `fell`. The burn between two others leaves out the things MUME says burn ("A small campfire
  burns here, ...", "... burns down your throat, ...", "... burns your eyes.", "X burns a
  cobweb."). Before this table, `burning hands` had no `detail`.

  A `blow`'s `detail` and `phase`, in one place (each is described above with its lines).
  `phase` is omitted for a blow that was struck, and is `attempt` for one whose landing is not
  known yet or is a line of its own: the opening approach, a held-off or got-through opening, a
  called shot, a tunic turning an `engage` aside, and a missile weapon made ready. There is no
  other `phase` for a `blow`. An `attempt` with `outcome` `hit` has not landed: a client swings
  and waits for the blow's own line; an `attempt` that was held off or turned aside keeps its
  `parry` or `dodge` and has landed as that. `detail` is omitted for an ordinary blow, and
  otherwise says how it was stopped or what it was:

  | `detail` | `outcome` | `phase` | What it is |
  |---|---|---|---|
  | `block` | `parry` | none | stopped by a shield: "X blocks your attempt to stab his head.", "You block X's attempt to cleave your head.", "The icy grasp of X blocks your attempt!" |
  | `intercept` | `parry` | none | somebody stepped in to take it: "X intercepts Y's blow."; `target` is the one who stepped in, not the one it was meant for |
  | `shimmer` | `dodge` | none, or `attempt` with `verb` `engage` | a shimmering tunic turned it aside; `effect` is the tunic |
  | `keep-at-bay` | `parry` or `hit` | `attempt` | an opening held off (`parry`), or got through (`hit`, `actor` the one who got through) |
  | `armour-gap` | `hit` | `attempt` | a called shot at a gap in the armour; where it lands is its own line |
  | `fumble` | `hit` | none | the attacker hit themself: `actor` and `target` are the same |
  | `aim`, `nock`, `load` | `hit` | `attempt` | a missile weapon made ready, `verb` `shoot`, `effect` the weapon |
  | a spell: `lightning bolt`, `fireball`, `magic missile`, `burning hands`, `colour spray`, `shocking grasp`, `chill touch`, `smother`, `harm`, `dispel evil`, `earthquake`, `call lightning`, `black breath` | `hit` | none | an attack spell that landed, from the table above; the caster's release rather than a swing |

  A `parry` or `dodge` with no `detail` is an ordinary parry or dodge ("... but your parry is
  successful.", "You swiftly dodge X's attempt to slash you."), and a `miss` never has one.
- `flee` has a `phase` of `attempt`, `failed` or `escaped`, and the direction fled in, where the
  line names it, in `detail`. `attempt`: "X panics, and attempts to flee.", "You flee head over
  heels.", and the escape skill's "You seek to escape...". `failed`: "PANIC! You couldn't escape!", "PANIC! You can't quit the
  fight!", "You try to flee, but cannot!", "You failed to escape the fight!", "You can't seem
  to escape the roots!" (or "a clump of roots"), and for somebody else "X panics, but can't
  stop fighting to flee." and "X tried to escape but failed.". `escaped`: "You flee north.",
  "You successfully escaped the fight!", "X escaped the fight.", and "X flees head over
  heels." (somebody else's flee seen from the room, which names no way; for the player the same
  words are the `attempt`). Somebody else's way out is not here but in the `move_out` element
  ("X leaves north.") that follows their `attempt`. `phase` `disengaged` (since FIX.16 step 3)
  is somebody leaving the fight without leaving the room, the room's line for `disengage`: "X
  seems to avoid the fight.", `actor` X. Before step 3 that line was sent as an `attempt`; the
  help files file it under disengage, not the escape. MUME's room line for somebody's escape
  under way is not in the logs; the `<E S C A P E>` some players see is their client's.
- `cast` has a `phase` of `started`, `step`, `done`, `broken` or `refused`, and in `detail` the spell
  uttered where the line gives it (someone else's `done`: "X utters the words 'cure light'",
  and for a spell of one word "X utters the word 'pabraw'"). When the observer does not know
  the caster's language MUME garbles the name, one fixed incantation per spell, and since FIX.16
  step 3 MMapper names the spell from a table of them (Indemma `docs/current/session-and-protocol.md`, "The combat feed";
  the old section 6.5 is `git show docs-archive-d6:docs/combat-messages.md`): "X utters the words 'diesilla barh'" has `detail` `lightning bolt`, "X utters the word
  'pabraw'" `harm`. The table: diesilla barh lightning bolt, zabrahpdjatz earthquake, qahijf
  gsfal colour spray, eugszr zzur dispel evil, yufzbarr fireball, mosailla paieg burning hands,
  noselacri blindness, judicandus dies cure light, pabraw harm, braqt eaaf block door,
  judicandus gzfuajg cure serious, gpaqtuio ofags shocking grasp, bfzahp ay bfugtizgg breath of
  briskness, gwahpzf smother, waouq wuggurz magic missile, grzzs sleep, gaiqhjabral sanctuary,
  pzar heal, eabratizgg darkness, qfzahz yaae create food, qpurr hajqp black breath, safhar
  portal (weakest: cure light, portal, blindness, cure serious). Words the table does not know
  stay in `detail` as heard, and `text` always has them as MUME sent them. `detail` is also
  the spell where the line names it (the older "You start casting burning hands [quickly]."
  form, with the speed in `quality`), or the reason for a refusal (`resting`, "You can't
  concentrate enough while resting."; `mana`, "Alas, not enough mana flows through you...";
  since FIX.16 step 3 `no-target`, "What should the spell be cast upon?" (MUME also sends it as
  "... cast UPon?"), and `no-spells`, "Try learning some spells first!"; no `detail` for
  "Impossible! You can't concentrate enough."). "You quickly recall your stored spell..." is the player's `started`
  with `quality` `quick` and `detail` `stored`. A spell that backfires is `broken` with
  `detail` `backfire`: "Your spell backfired! You feel drained." (also "exhausted", "your life
  draining away", and after "You have a sudden lapse of memory... " or "You mispronounced the
  magical words... "), and somebody else's "X's spell backfires, and he squeals in
  surprise!". The player's own start is "You
  start to concentrate...", "You muster all of your concentration..." or "Struggling against
  the Yellow Face, you try to concentrate..."; it breaks on "Aye! You cannot concentrate any
  more...", "Argh! You cannot concentrate any more...", "You were not able to keep your concentration while moving.", "You lost your
  concentration." (or "!"), "Ack! You can't concentrate anymore..." and "The cruel light of
  the sun made you lose your concentration!". MUME has no line for the player's own spell
  going off -- only what the spell does, different for each -- but it sends no prompt while a
  delayed action runs, only the twiddlers' spinner. So the first `<prompt>` after the player's
  own `started`, with no `broken` or `refused` in between, is published as `cast` `done` with
  `actor` `you` and an empty `text`, just before that prompt's `MMapper.Xml.Element`.
  Between the two, each turn of that spinner is a `cast` `step` with `actor` `you` and the
  spinner's character in `text` (`\`, `|`, `/` or `-`): MUME draws it as one character and a
  backspace, a chunk of its own with go-ahead about every quarter second (the powwow movies
  record "prompt \^H", "prompt |^H", ... 250 ms apart, `gaar_roflmao.mov:1528`). Steps come
  only for the player's own cast, from its `started` until the `done`, `broken` or refusal
  that ends it, and not at all for a player who has the spinner turned off, so a client
  counts them to advance a ring and stays indeterminate without them. A step is an event,
  sent after the twiddler's `MMapper.Terminal.Output`, and never replayed; the twiddler itself
  is still passed on and treated as before.

  Since FEAT.522 (2026-12-05) the player's own `started` and `done` carry the spell in `detail`,
  read from the player's own `cast` command as MMapper forwarded it (whoever sent it): each word
  typed between the quotes is the start of the spell's word in that place (`cast 'cu cr' bob` is
  `cure critic`, `c 'fireb'` `fireball`); a name that fits more than one spell (`'cure'`) names
  none. The commands wait in order, each for MUME's answer (a start or a refusal), and one left
  unanswered for 30 s is dropped. "You quickly recall your stored spell..." keeps `stored` and the
  older "You start casting X." its own word where the command named none. The client never parses
  the typed command. A cast from an item has no incantation, and is one cast: the player's own
  "You start reciting a purple scroll." and "You attempt to use the power of a pale blue stone."
  are `started` with the item in `effect` (without its article) and no `detail`; "You recite a
  purple scroll which dissolves." is its `done` (no second `done` at the prompt; the spell's lines
  that name no caster are the player's until the next prompt); somebody else's "X begins to recite
  a purple scroll." is `started` with `actor` X and `effect`. Somebody the room display shows
  already casting ("X is standing here trying to concentrate.", also "(glowing)" and ", riding
  a warhorse"; "X is standing here reciting a scroll.", `effect` `scroll`) is `started` with
  `quality` `midway`: a client starts the casting look, ended by the spell landing or its own
  timeout.
- `skill` (since FEAT.522) is a delayed skill that is no spell, `detail` the skill, with a
  `phase` of `started`, `step` (a stage reached, `quality` its name), `done` or `broken`; `effect` is the thing worked on
  where the line names it (a door, a corpse, a kit), without its article. A client plays the skill's own animation, not a
  cast's ring (the user, 2026-12-05). The player's own end is the first prompt after its start,
  as for a cast (`done`, `actor` `you`, empty `text`), but for `focus`, whose middle lines come with prompts. A lost
  concentration ("Argh! You cannot concentrate any more...") during a skill is that skill `broken`, not a cast. Somebody
  else's end is told only where the table has one. A line that names nobody and is not the player's own rite comes
  without `actor`: a client draws it on nobody.

  | `detail` | `started` | `broken` (and others' `done`) |
  |---|---|---|
  | `bandage` | You try to bind your wounds. | X fails to bind his wound. (`done`: X successfully binds his wound.) |
  | `smear` | You begin smearing the thick paste onto your wounds. ; X begins smearing some thick paste onto his wounds. | |
  | `pick` | Using your lockpicks, you try to pick the lock... ; the room display's "X is standing here picking a lock." (`actor` X, `quality` `midway`); also "enable the lock", "You begin to try to pick the lock..." | You stop trying to pick the lock. ; You failed to pick the lock. (`done`: X skilfully picks the lock of the door.) |
  | `search` | You begin to search... (search and flush alike; also "You begin to search the camp to the north.") | |
  | `track` | You carefully examine the ground around you, looking for tracks... ; X carefully examines the ground around him, looking for tracks... (`actor` X) | |
  | `hide` | You attempt to hide yourself. | |
  | `bash` | the player's own `bash` command (MUME prints no start), `text` the command | |
  | `reveal` | You start to search for a chain. | |
  | `butcher` | You start butchering the corpse. ; X starts butchering the corpse. | X stops butchering the corpse. (`done`: X finishes butchering the corpse.) |
  | `scalp`, `drain` | You start taking the scalp from the corpse. ; You start draining the blood from the corpse into your skin. ; and X's | |
  | `pyre` | You gather wood and prepare a pyre. ; X gathers wood and prepares a pyre. | (`done`: Flames rise quickly as X sets fire to the corpse.) |
  | `crush`, `mix` | You start crushing the plant. ; You start mixing the contents of a herbal kit. ; and X's | You stop mixing the contents of a herbal kit. |
  | `push` | You put all your weight against the rock, trying to open it. ; You try to help the rock open. ; and X's | |
  | `corrupt` | With a powerful magical gesture, ... `step` (X's first told is `lightning`: the gesture opens a focus too): `aura`, `resist`, `lightning`, `contest` | (`done`: With a thundering noise, a mithril circlet is twisted into ... ; X cackles as ...) |
  | `focus` | A nucleus of pure energy coalesces in front of you... `step`: `collapse`, `light` | (`done`: You extract the matter from the Void and create your focus.) |
  | `backstab` | (kind `backstab`, `attempt`) | (`done` at a prompt that brought no result: the victim left) |
  | `busy` | no line: the player's own spinner turned 8 times (2 s) with no prompt, no cast, no skill above and no `shoot` or `load` command under way | |

  Its Log tag is `combat.skill` alone, not `combat`, so these lines rank as before.
- `bash` has no `phase` for a bash that landed (`actor` bashed `target`, who is down; also
  "The cave-worm whips its tail around, sending X sprawling!", and "The scaly beast slaps its tail at X and sends him sprawling.", `target` `you` for "... at you and sends you sprawling."; both have `detail` `tail`). `phase` `dodged` is a bash
  that missed, which MUME always tells as the one who tried it losing their balance, so
  `actor` is on the ground and `target` is not: "You dodge a bash from X who loses his
  balance[ and falls].", "You evade X's bash, causing him to fall flat on his face.", "Y
  avoids being bashed by X who loses his balance.", and for the player "As X avoids your
  bash, you topple over and lose your balance." (or "fall to the ground"). `phase`
  `recovered`, with `target` `you` and no `actor`, is "Your head stops stinging.", which the
  logs show a few rounds after the player was sent sprawling (624 of 723 times; 5 after the
  player's own bash), read as the player getting over it, and "You have recovered from being
  bashed!". Somebody else getting over it is `recovered` with `target` that one: "X seems to
  have recovered his senses.".
- `backstab` has no `phase` for a stab that landed: "Suddenly X stabs you in the back." (and
  ", you die."), `target` `you`; since FIX.16 step 3 also the player's own, "X makes a strange
  sound, as you place Y in his back." (and "... but is suddenly very silent, ...", which kills),
  `actor` `you`, `target` X; and somebody else's killing one, "X places Y in the back of Z,
  resulting in some strange noises, a lot of blood and a corpse.", `actor` X, `target` Z. Since
  step 3 the rest of the set:

  | `phase` | MUME's words | `actor` / `target` | `detail` |
  |---|---|---|---|
  | `attempt` | You begin to move silently to the back of your victim... | you / | |
  | `attempt` | X tries to sneak behind you! / X tries to sneak behind Y... | X / you or Y | |
  | `failed` | Oops, your victim seems to have sensed a danger! / Oops, your victim caught you by surprise! | you / | `sensed` / `caught` |
  | `failed` | X easily avoids your backstab. / X tried to sneak up and backstab you, but you avoid it easily. | you / X, or X / you | `avoided` |
  | `failed` | X fails to backstab you. / X fails to backstab Y. / You fail to backstab X. (from the user's memory, 2026-12-22; no log has it) | X / you or Y, or you / X | `absorbed`: it landed and did no damage |
  | `refused` | You can't backstab a fighting person, too alert! / Backstab whom? / For a successful backstab you need to be wielding a suitable weapon. | you / | `fighting` / `no-target` / `weapon` |

  The player's own `attempt` carries as `target` the word typed after `backstab` (`2.orc`), since the line names nobody.
  A client that knew only the landed backstab should treat one with a `phase` as not landed.
- `rescue` (since FIX.16 step 3) has `actor` the rescuer and `target` the one rescued, and no
  `phase` for a rescue made: "Heroically you come to X's rescue!" (`actor` `you`), "You are
  rescued by X, you are confused!" (`target` `you`), "X heroically rescues Y.". `phase`
  `failed` is "You fail the rescue." (`actor` `you`); `refused`, with `actor` `you`, is "Who do
  you want to rescue?" (`detail` `no-target`) and "But nobody is fighting him?" (`not-fighting`).
- `assist` (since FIX.16 step 3) has `actor` the one joining and `target` the one whose fight it
  is, and no `phase`: "X joins Y's fight.", "X joins your fight." (`target` `you`), the player's
  own "You assist X." (`actor` `you`). These are what the `assist` command and `order 'assist'`
  produce. `phase` `refused`, `detail` `no-target`: "Who do you want to assist?".
- `refused` has `actor` `you` and the reason in `detail`; `target` names what was in the way
  when the line does: the door's name as MUME gave it for `door-closed`, the mount for
  `mount-exhausted` and `thrown`. These are the refusals MMapper's path machine already drops
  a queued move for:

  | `detail` | MUME's words |
  |---|---|
  | `fighting` | No way! You are fighting for your life! |
  | `exhausted` | You are too exhausted. / You are too exhausted to ride. |
  | `mount-exhausted` | A pack horse (my) is too exhausted. |
  | `mount-refuses` | Your mount refuses to follow your orders! |
  | `thrown` | ZBLAM! A trained horse (my) doesn't want you riding him anymore. |
  | `resting` | Nah... You feel too relaxed to do that. |
  | `sitting` | Maybe you should get on your feet first? |
  | `sleeping` | In your dreams, or what? |
  | `door-closed` | The door seems to be closed. / The bars seem to be closed. |
  | `no-exit` | Alas, you cannot go that way... |
  | `climb` | The ascent is too steep, you need to climb to go there. / If you still want to try, you must 'climb' there. |
  | `climb-failed` | You failed to climb there and fall down, hurting yourself. |
  | `swim` | You need to swim to go there. |
  | `swim-failed` | You failed swimming there. |
  | `deep-water` | You can't go into deep water! / You cannot ride into deep water! |
  | `cannot-ride` | You cannot ride there. / OOPS! You cannot go there while riding! |
  | `ice` | You unsuccessfully try to break through the ice. |
  | `boat` | Your boat cannot enter this place. |

  Since FIX.16 step 3 `refused` also carries the refusals of an attack (`kill`, `hit`, and a
  spell whose target has gone), which are not moves and which the path machine does not read:

  | `detail` | MUME's words |
  |---|---|
  | `no-target` | Nobody here by that name. / You don't see any X here. (`target` X, the name typed) |
  | `no-line-of-sight` | Alas! There was no clear line of sight to him! |
  | `no-space` | Alas! There is no fighting space left to reach him! |
  | `already-fighting` | You're already fighting! / You're already fighting him! |
  | `melee` | Alas! You failed to reach him through the melee. |
  | `victim-gone` | Your victim has disappeared! |

  Since the rest of FIX.16 step 3 and step 5, also:

  | `detail` | MUME's words |
  |---|---|
  | `while-fighting` | You can't do that while fighting. (a command a fight rules out; filed by the help matrix under kill and hit, typed after scan, score or order in the logs) |
  | `already-standing` | Do you not consider fighting as standing? ("stand" typed in a fight) |
  | `not-fighting` | You are not fighting. (disengage out of a fight) |
  | `nobody-fighting-you` | Nobody was fighting you. (disengage; filed as a refusal by the help matrix, but it may be disengage done, since disengage works only when nobody is hitting the player: unverified) |
  | `already-loaded` | But your crossbow is already loaded! (`target` the weapon, `crossbow`) |

  After `victim-gone` the player's own spell did not go off: the next `<prompt>` is not
  published as `cast` `done`. A client that stumbles its figure on a refused move should not on
  these. A client should treat an unknown `detail` as a refusal it has no words for. Before this
  field existed `refused` meant `fighting` only.
- `special` (since FEAT.551) is a creature's own attack told in one line that is neither a blow nor a spell; `detail` says
  which, `actor` is the creature, `target` the one it is aimed at (`you`, a name, or omitted where it is aimed at nobody):

  | `detail` | MUME's words | `target` |
  |---|---|---|
  | `web-start` | A great, dark spider looks maliciously at you and starts threading webs! | you |
  | `web` | A great, dark spider quickly begins to weave a tight, sticky web around your body! / ... around X's body! | you, X |
  | `wind` | An ebon wraith breathes a black and withering wind! | |
  | `shriek` | An ebon wraith utters a piercing shriek. | |
  | `roar` | A cave-lion issues a thundering roar as it lands a massive paw on you! / ... on X! | you, X |
  | `howl` | A pack leader turns his muzzle upwards and starts a long, wolfish howl! (his, her, its) | |
  | `far-howl` | You hear the long howl of a wolf from the east. (north, south, west, above, below; sometimes in capitals) | |
  | `whip` | The Balrog entangles you with its great whip, tearing your flesh! | you, X |
  | `tail` | The scaly beast slaps its tail around, making the ground tremble. | |

  A `far-howl` has no `actor` and carries `direction`, the way it came from: `north`, `south`, `east`, `west`, `up` or
  `down` ("above" and "below", as the death cry heard from the next room gives them). `direction` is sent only where
  there is one. A `web-start` and the `web` that follows it are one attack. "You lose faith and feel weaker!" after a
  `wind` is not read. A tail slap that knocks somebody down is a `bash` with `detail` `tail` on the wire, never a `special`; a client that
  wants the tail's sound derives it from that `detail` (Indemma's CombatFeed sends it on `special` as well).
- `ride` (since FEAT.550) is somebody getting on or off a mount, told in one line; `detail` says which, `actor` is the rider (`you` for the
  player), `target` the mount as MUME names it (label off):

  | `detail` | MUME's words |
  |---|---|
  | `mount` | You pick up a pack horse's reins and start riding him. / You grab on to a hungry warg's fur and start riding it. / You are now riding X. / N picks up X's reins and starts riding him. / N grabs on to X's fur and starts riding it. / N mounts on X, and begins riding him. (the comma before "and" is in some lines) |
  | `dismount` | You stop riding X. / N dismounts from X, and stops riding him. |
  | `unseated` | You stop riding X as he falls. / N dismounts from X as he falls to the ground. |

  "You stop riding X." after "ZBLAM! X doesn't want you riding him anymore." is a throw: the `refused` event `thrown` comes first and a
  client may take the stop line for `unseated` (Indemma's CombatFeed does, once). Speech, tells and narrates never match.
- `death` names who died in `actor`; the player's own "You are dead! Sorry..." has `actor`
  `you`.
- `self` has a `phase` of `stunned` (also "An extremely bright flash of light stuns you!", a
  thrown pouch of powder), `sleepy`, `stood` or `fell` ("You fall, and hit yourself!", which
  an earthquake does, with `detail` `earthquake` since FIX.16 step 3; "You lose your balance
  and fall!", with none), or `remounted` ("You find and remount a pony, and begin to ride
  again." after a ZBLAM, the mount in `target`; FIX.868: the client reads it, MMapper's pattern
  is still to be added).
- `condition` has the condition in `detail`, and `actor` `you` for "You are incapacitated and
  will slowly die, if not aided." and "You are mortally wounded and will die soon if not
  aided.". Only MUME's prognosis may follow the condition ("and will ...", "but will ..."),
  so "You are stunned by the shine..." is not one. "You are stunned and cannot realize what
  is going on!" stays `self` `stunned`. A harmful state landing is a `condition` too, `actor`
  the one it is on (`you` when the line names nobody):

  | `detail` | MUME's words |
  |---|---|
  | `blind` | X seems to be blinded! / You have been blinded! |
  | `poisoned` | X's body turns numb as the poison speeds to his brain! / Your body turns numb as the poison speeds to your brain! / The venom enters your body! / The venom runs into your veins! / X is shaken with spasm as the venom enters his body! / You suddenly feel a terrible headache! |
  | `bleeding` | X bleeds from open wounds. / You bleed from open wounds. / You wish that your wounds would stop BLEEDING so much! |
  | `entangled` | You fight the web to get free, but just become more entangled. / You try to break free, but stay entangled to foul spider webs. / Thick, sticky cobwebs stick to your limbs, preventing you from moving. / X struggles to free himself from the thick cobwebs. |

  Where MUME tells such a state ending, it is an `affect` `down` with the same `detail`.
- `affect` with `detail` `heal` has since FEAT.522 the heal's strength in `effect` where the
  line tells it: `cure light` ("Your scratches and bruises disappear."), `cure serious` ("You
  begin to see scars fade away ..."), `cure critic` ("You can feel the broken bones within you
  heal ..."), `heal` ("A warm feeling fills your body.", "You heal yourself.", "X heals Y."),
  `stone` ("You feel a surge of healing power flow through you."); none for "X looks better."
  and "X glows briefly as healing energy flows into him.".
- `affect` is a lasting effect on somebody, `actor` the one it is on (`you` when the line names
  nobody; for "You heal X." and "X heals Y." the one healed), the effect in `detail`, and a
  `phase` of `up` (it took hold; a heal landing), `down` (it wore off) or `refresh` (renewed
  while still on). The lines, as the logs and MUME's help show them:

  | `detail` | `up` | `down` | `refresh` |
  |---|---|---|---|
  | `armour` | A blue transparent wall slowly appears around you. | You feel less protected. | Your magic armour is revitalised. (also "revitalized") |
  | `shield` | You feel protected. | Your magical shield wears off. | Your protection is revitalised. (also "revitalized") |
  | `sanctuary` | You start glowing. / X is surrounded by a white aura. (also "dim", "brilliant") | The white aura around your body fades. | Your aura glows more intensely. |
  | `bless` | You begin to feel the light of Aman shine upon you. | The light of Aman fades away from you. | You feel a renewed light shine upon you. |
  | `strength` | You feel stronger. | You feel weaker. | The duration of the strength spell has been improved. |
  | `breath of briskness` | An energy begins to flow within your legs as your body becomes lighter. | Your legs feel heavier. | The energy in your legs is refreshed. |
  | `shroud` | You are surrounded by a misty shroud. | You feel yourself exposed. | Your misty shroud is renewed. |
  | `sense life` | You feel your awareness improve. | You feel less aware of your surroundings. | Your awareness is refreshed. |
  | `detect magic` | You become sensitive of magical auras. | Your perception of magical auras wears off. | Your awareness of magical auras is renewed. |
  | `night vision` | (see below) | Your vision blurs. | |
  | `detect invisibility` | (see below) | The detect invisible wears off. | |
  | `battle glory` | Hearing the horn blow, you feel your urge to battle increase! | You feel your newfound strength leaving you again. | |
  | `blood of sauron` | (not known) | The warm taste of blood in your mouth vanishes. | |
  | `protection from evil` | You have a righteous feeling! | You feel less righteous. | |
  | `watch room` | You feel aware of this place. | Your awareness decreases. (also with the room's key before it: "[xanscasoebb] Your awareness decreases.") | |
  | `orkish draught` | The draught burns down your throat, and a fiery feeling fills your limbs. | As the warmth of the draught recedes from your limbs, you feel less energetic. | |
  | `tiredness` | You feel your muscles relax and your pulse slow as the strength that welled within you subsides. | You feel your muscles regain some of their former energy. | |
  | `haggardness` | You feel a sudden flash of dizziness causing you to pause before getting your directional bearings back. | You feel steadier now. | |
  | `lethargy` | You feel a sudden loss of energy as the power that once mingled with your own vanishes. (also "has now vanished.") | You feel your magic energy coming back to you. | |
  | `depression` | Alas, you realize that yet again the mighty knowledge of drowned Numenor has / been lost... Despair settles on you. (MUME breaks the line; the first half, or the whole on one line, is the event; also "realise") | Your heart feels lighter. | |
  | `disorientation` | A haze seems to cloud your eyes, blurring your vision, making it difficult for you to see anything clearly. | You feel less disoriented. | |
  | `panic` | (a flight; no line of its own) | You feel bolder. | |
  | `heal` | Your scratches and bruises disappear. / You begin to see scars fade away and a feeling of health comes over you. / You can feel the broken bones within you heal and reshape themselves. / A warm feeling fills your body. / You feel a surge of healing power flow through you. / You heal yourself. / You heal X. / X heals himself. / X heals Y. / X glows briefly as healing energy flows into him. / X looks better. | | |
  | `poisoned` | | A warm feeling runs through your body, you feel better. | |
  | `entangled` | | You break free as the cobwebs around you go up in flames. | |
  | `blind` | | You feel a cloak of blindness dissolve. / Your vision returns! | |

  The `detail` is MUME's own name for the effect as `stat` lists it, in lowercase, except for
  the two that are also conditions: an event says `poisoned` and `blind`, `stat` says `poison
  (type: psylonia)` and `blindness`. `MMapper.Char.Affects` (below) brings the two together.

  "Your eyes tingle." is not read: it is what night vision says taking hold, and detect
  invisibility, and what a cure blindness says on somebody who sees, so the line does not tell
  which effect it is. Those two are known from `stat` and from their `down` lines.

  The wordings since 2026-10-01 (detect magic and below, the renewals of shroud and sense
  life, the z in "revitalized") are from the powwow action files (`pow/magic.pow`,
  `pow/send/tmp/magic.pow`) and logs, each cited in `CombatLines.cpp`; `disorientation` and
  `blood of sauron` are in the action files only, in no log, and none has been seen live.

  **After-effects** (FEAT.677; the community table, `data/ui/effect_timings.json`, ADR 0184): one line ends an
  effect and starts the one that follows it, and gives two events, the `down` of the first and then the `up` of
  the second, with the same `text` (`afterEffectOf()` in `CombatLines.cpp`):

  | Line | `down` | `up` | The after-effect ends with |
  |---|---|---|---|
  | You feel less hasty. | `haste` | `haste recovery` | Your muscles feel normal again. |
  | Your energy wanes as your second wind fades. | `second wind` | `winded` | You feel less winded. |
  | Your new-found clarity fades and is replaced by a slight headache. | `heightened senses` | `faded senses` | The prickly feeling behind your eyes dissipates. |
  | The dark aura surrounding you fades. | `dark aura` | `faded dark aura` | The last vestiges of darkness surrounding you dissipates. |

  The after-effects' names are MMapper's, not seen in a `stat`; none of these lines has been seen live.

  Only a change is told, not a state: an effect already on when a frontend connects, or one
  MUME does not announce, gives no event. `MMapper.Char.Affects` is the state: what these
  events and `stat` add up to for the player's own character.

`text` is the line as it was recognised, without the prompt's twiddler characters. What a
player's settings change is what MUME shows at all -- misses can be turned off -- so a missing
event is not evidence that nothing happened. An event is published after the terminal output
of its line and before that line's `MMapper.Xml.Element`s, and like them it is not replayed to
a frontend that connects later.

`MMapper.Weather.Event` and `MMapper.Weather.Ground` (module `MMapper.Weather`) are the rest
of what MUME says about the weather. GMCP gives the sky where the character stands as the
prompt's symbols in `Char.Vitals` (`weather`, `fog`, `light`) and the sun, the moon and the
Necromancer's Darkness as `Event.*`; everything else is prose, most of it inside MUME's
`<weather>` elements and the snow lying in a room inside the room's `<terrain>`. MMapper reads
it once, as parser-derived information in the sense of section 13.2.

`MMapper.Weather.Event` is one such line:

```json
{ "kind": "fog", "level": "light", "changing": true, "direction": "north",
  "text": "You see some fog coming from the north." }
```

`kind` is `lightning` (seen), `thunder` (heard, not seen), `fog`, `storm`, `snow`, `frost`,
`ice`, `darkness` or `unknown`, and only the fields a kind uses are sent. `level` is the state
the line gives, or with `changing` the state a change is heading for: snow `none`, `some`,
`lot`, `deep`; frost `none`, `slight`, `frosty`, `very`, `frozen`; ice `none`, `film`, `some`,
`thick`, `frozen`; fog `light` (drifting in), `dense` or `none`; the Darkness `start`,
`present` or `end`; and `none` for lightning that has stopped. `direction` is the side fog
drifts in from, which MUME picks at random, or the side a storm elsewhere was seen or heard
from ("Lightning lights the sky, followed by a rolling thunder from the north."). A storm has
`precipitation` `rain` or `snow` when its line says ("The sky cracks and booms, and snow falls
on you."). `magic` is true for weather someone changed with a spell, which MUME ends "How very
strange!" or "Quite strange!". `text` is always the line, colour removed; a line of a
`<weather>` or `<terrain>` element that none of this recognises is sent as `unknown` with its
text. Only those two elements are read, so the spell and the attacks named lightning are not
taken for weather. It is an event, published before the element's own `MMapper.Xml.Element`,
and not replayed.

`MMapper.Weather.Ground` is what lies where the character stands:

```json
{ "snow": "lot", "frost": "none", "ice": "none", "entered": true,
  "room": { "serverId": 12345, "externalId": 678 } }
```

`room` names the room as `MMapper.Map.Position` does, each id when the host knows it: `externalId` only where MMapper
has a map (the GUI); in the core (ADR 0169) `room` is `{ "serverId": 12345 }` alone, and left out when MUME gave no
id. Indemma resolves `room.serverId` in its own map, else takes the room the body stands in.

A room display says everything about its ground -- a room shown without a snow line has no
snow -- so each display starts it afresh, and the frost and ice lines that follow it, before
its prompt, complete it; a frost or ice line with no display before it is a change where the
character stands (`entered` false). It is published at the prompt that ends the display or the
change, which follows MMapper moving the player, so `room` names the room the latest
`MMapper.Map.Position` did, with the same identities, and is omitted when there is no current
room. Each part is `unknown` when the display could not say: in dense fog or darkness MUME
replaces the room with a line saying so. It is state, so the latest one is replayed to a
frontend that subscribes.

`MMapper.Room.Contents` and `MMapper.Room.Container` (module `MMapper.Room`, not MUME's own
`Room`) are what lies in the room and what the player learns of its containers. MUME has no GMCP
package for a room's objects: its room display lists them after the description, as plain lines
mixed with the people there, and it never says there whether a chest is open or locked. That is
only told in its replies to commands aimed at the chest -- "Ok.", "\*click\*", "It seems to be
locked." -- which do not name what they are about and are the same words it uses for doors.
MMapper reads both once, as parser-derived information in the sense of section 13.2.

`MMapper.Room.Contents` is the room's object list:

```json
{
  "serverId": 12345, "externalId": 678, "seen": true, "entered": true,   // externalId: not in the core backend
  "objects": [
    { "index": 0, "line": "A wooden chest stands in the corner.", "name": "wooden chest", "count": 1,
      "container": true, "keyword": "chest", "target": "chest",
      "state": { "open": false, "locked": true, "pickproof": null, "empty": null,
                 "known": 1790000000 } },
    { "index": 1, "line": "A large torch lies here among the dust.", "name": "torch", "count": 1,
      "container": false, "keyword": "torch", "target": "torch",
      "state": { "open": null, "locked": null, "pickproof": null, "empty": null, "known": 0 } },
    { "index": 2, "line": "A large stone chest is here.", "name": "large stone chest", "count": 1,
      "container": true, "keyword": "chest", "target": "2.chest",
      "state": { "open": null, "locked": null, "pickproof": null, "empty": null, "known": 0 } }
  ]
}
```

The lines are the ones MMapper already gathers from each room display for its map (the text of
the `<room>` element that is neither its name, its description, its `<terrain>` nor its exits),
colour removed. A line equal to the `desc` of someone in `Room.Chars` (a final full stop, a
status MUME adds at the end such as `(linkless)`, accents -- `Room.Chars` says "Dúnadan" where
the display may say "Dunadan" -- and letter case aside), or holding a `<character>`, `<player>`, `<enemy>` or `<familiar>` element, is
a person and is left out; what remains are the objects, in MUME's order, and `index` counts them
from 0 -- the order MUME counts in when a command says `2.chest`. `name` is the text of the
`<object>` element MUME put inside the line, and null when the line carried none. Current MUME
does mark ground objects up inside `<room>`: in Indemma's live logs of 2026-10-03 and 2026-10-11
every object line had one (`street-lamp`, `torch`, `weapons rack`, `corpse of a rooster`,
`bulletin board`), and every line without one was a person not recognised as such. The text is
MUME's noun phrase for the object, without article and often without adjectives -- not
necessarily the short description an inventory listing shows ("a large torch"). The elements
are paired with the lines in their order, people's lines included (a player "wielding a
`<object>`backsword`</object>`" uses that one up), and a line holding nested elements takes the
outer one. `count` is how many identical objects a line stands
for when MUME folds them together (`[ 3] A torch lies here.` or `A torch lies here. [3]`, neither
seen in the logs yet); it is 1 otherwise.

`container` is MMapper's classification: the line names one of corpse, chest, backpack,
skeleton, pouch, sack, crate, cabinet, rack, peg, bookshelf, cart, cage, quiver -- each seen in
the logs heading a container's listing -- or coffer, casket, strongbox, trunk (not a tree's), box,
barrel, cask, keg, urn, coffin, sarcophagus, cupboard, wardrobe, basket, bag or remains, as a
whole word. The first such word is a container's `keyword`. Any other object with a `name` has
the head noun of that name as its `keyword`, lowercased: the last word of its first phrase
(`rack` for `weapons rack`, `corpse` for `corpse of a rooster`), what follows `of` after a
measure (`boots` for `a pair of boots`), hyphenated words kept whole (`street-lamp`). An object
with neither has a null `keyword`; nothing is guessed from a line MUME did not mark up.
`target` is what a command sent now has to say to reach the object: the keyword numbered among
the objects before it that answer to it -- by their keyword or a word of their name, a folded
line counting `count` times -- so `torch` for the first, `2.torch` for the second. It is null
without a keyword. MUME's own first keyword
may differ (`stonechest`), and its keyword lists are not published, so the target is a
display-order candidate (see `targetEvidence` below).

A line that shows what lies in or on another object -- "In the rack is a cudgel.", "On the throne,
there are a piece of cheese, a torch, and a hunting knife." (the Halls of Mandos, FIX.1129) -- is not
an object of its own. It makes the object it names (the nearest one before it whose keyword or a
word of its name is the line's noun) a container, with that noun as its `keyword`, and the
`<object>` names on the line become that container's `holds`: `[{ "name", "count", "text" }]`,
in MUME's order, as a look into it would list them. `holds` is left out where the display showed
nothing in or on the object. Where no earlier object answers to the noun, the line stays an object
with a null `target`. Things on such a line are taken through their container (`get torch
throne`), never as `get torch`.

`state` is what replies to the player's commands have shown of a container this session: `open`,
`locked`, `pickproof` and `empty` are `true` or `false` once a reply said so, and `null` until
then, and `known` is when the latest such reply came, in Unix seconds, or 0. It is kept per room
(MUME's room id, or the room's name and description where MUME gives none) and per line, identical
lines told apart by their order, so it is still there when the player comes back. It is only
MMapper's memory: MUME resets zones, and someone else may have opened or emptied the chest since.

It is published at the prompt that ends each room display -- a move or a `look` -- which comes
after MMapper has moved the player, so `serverId` and `externalId` name the room the latest
`MMapper.Map.Position` did, with the same identities; both are omitted when there is no current
room, `serverId` when MUME gave none, and `externalId` where MMapper has no map (the core, ADR 0169); Indemma matches the
objects to the body's room by `serverId` alone, and gives objects without one to a room without one. It is published again, with `entered` false, at the
prompt after a reply that changed what is known of a container there. `seen` is false when the
display could not show the room (darkness, dense fog), and the list is then empty without meaning
the room is. It is state, so the latest one is replayed to a frontend that subscribes, after
`MMapper.Map.Position`.

A listing may come cut short (FIX.1333): `MMapper.Room.Container`, `MMapper.Char.Equipment`, `.Inventory`, `.Container`,
`.Stat`, `.Score` and `.Languages` then carry `"complete": false`. The key is there only then, never as `true`. It says that
the reply ended at MUME's pager, or that a page was shown twice, so that rows may be missing or counted twice.
`.Stat` also carries it when its effects list was cut short by a game line, on the same grounds as the `info` sheet's
missing `effects` (see `MMapper.Char.Score`, FIX.2120). A frontend
may add and update from such a listing. It must not conclude from it that something is gone or that the list is now known.
Indemma keeps the whole list it has; without one it goes on asking (equipment, inventory) or shows what came (containers).

`MMapper.Room.Container` is one reply to a container command, paired with the command:

```json
{ "target": "2.chest", "action": "unlock", "result": "no-key", "index": 2,
  "text": "You don't have the proper key." }
```

```json
{ "target": "chest", "action": "look", "result": "contents", "index": 0,
  "items": [ { "name": "a gold ring", "count": 1, "text": "a gold ring" },
             { "name": "azure scrolls", "count": 3, "text": "three azure scrolls" } ],
  "text": "chest (here) :\na gold ring\nthree azure scrolls" }
```

MMapper sees every line on its way to MUME, from its own client and from a frontend's
`MMapper.Input.Command` alike (lines typed while MUME has echo off, such as a password, are not
looked at), and notes the ones that are container commands: `open`, `close`, `unlock`, `lock`
and `pick` a container, `look in` or `examine` one, `get` from one and `put` into one, with the
abbreviations MUME takes (`op chest`, `exami chest`, `unl 2.chest`). MUME answers in the order
commands were sent, so a reply is paired with the oldest command still waiting that could have
caused it. Door commands (`open exit w`, a target that names no container, or a direction after
it) wait in the same line so that their `Ok.` is not taken for a chest's, but nothing is
published for them. A command is given up on after three prompts without its reply; a lock
being picked, after sixty.

`target` is what the player wrote, `action` one of `open`, `close`, `unlock`, `lock`, `pick`,
`look`, `get` and `put`, and `result` what the reply said:

| result | MUME's words (from the logs) | action |
|---|---|---|
| `opened` | `Ok.` | open |
| `closed` | `Ok.`; `It is closed.`, `A large cabinet is closed.` | close; look, get, put |
| `already-open` | `It's already open!`, `But it's already open!`, `It isn't even closed!`, `But it's open!`, `You have to close it first, I'm afraid.` | open, unlock, lock, pick |
| `already-closed` | `It's already closed!`, `But it's already closed!` | close |
| `locked` | `It seems to be locked.`; `*click*`, `It's already locked!`; `You manage to enable the lock.` | open; lock; pick |
| `unlocked` | `*click*`, `It's already unlocked, it seems.` | unlock |
| `no-key` | `You don't have the proper key.`, `You do not have the proper key for that.` | unlock, lock |
| `key-broke` | `As you unlock the stonechest there is a sharp crack, and you are left holding only the handle of the key.`, `The fragile key breaks in your hands.` | unlock |
| `picking` | `Using your lockpicks, you try to pick the lock...` | pick |
| `picked` | `The lock finally yields to your skill.` | pick |
| `pick-failed` | `You failed to pick the lock.` | pick |
| `pick-stopped` | `You stop trying to pick the lock.`, or losing concentration while picking | pick |
| `pickproof` | `You seem to be unable to pick this lock.` | pick |
| `empty` | `Nothing.` under a listing's header; `... contains nothing.`; `You can't find anything in the chest.` | look; get |
| `contents` | `chest (here) :` and the items under it; `You get a gold ring from a marble chest.` (and `There was 3 gold coins.`); `You put ... in ...` | look; get; put |
| `not-found` | `You don't see any cabinet here.`, `You can't find a corpse.`, ... | any |
| `cannot` | `That's not a container.`, `That's impossible, I'm afraid.`, `You cannot.`, `You can't seem to spot any keyholes.`, ... | any |

A `picking` event is followed later by the one that ends it, and the key breaking comes as a
second event after the `unlocked` of the same unlock. `items` lists what a look showed inside, or
what was taken out or put in, each with the `name` without a leading count, condition or glow,
the `count` MUME's words gave (`three azure scrolls` is 3), and MUME's own `text`; it is omitted
when there are none. Items in a listing are its lines that start in lowercase; a sentence that
breaks in (someone else looting, a blow) ends the listing. `index` is the object in
`MMapper.Room.Contents` the command reached, counted the way `2.chest` counts, and is omitted
when that cannot be told. A listing of the player's own containers (`backpack (used) :`,
`pouch (carried) :`) is not published here, and neither is a get or put whose container is not
in the room's list, since MUME looks in the player's own bags first. `text` is the reply,
twiddlers removed, a line per line. The sentences are from one configuration's logs; `You manage
to enable the lock.` is taken to mean a lock picked shut, which MUME's help does not confirm. It
is an event, published after the terminal output of the reply's last line (a listing or a get at
the next blank line, sentence or prompt), and not replayed; what it says about the container
rides along in the next `MMapper.Room.Contents`.

`MMapper.Char.Equipment`, `MMapper.Char.Inventory`, `MMapper.Char.Container` and
`MMapper.Char.Item` (module `MMapper.Char`, not MUME's own `Char`) are what the player wears and
carries. MUME sends none of it over GMCP. It prints it as text instead: the replies to
`equipment`, `inventory`, `look in` or `examine` a container, a look at a person, and the one-line
replies to wear, remove, wield, hold, light, get, put, drop and give. Each listing names itself in
its first line and ends with a blank line and the prompt, so MMapper reads it whatever command,
alias or client asked for it, with no command queue. This is parser-derived information in the
sense of section 13.2. The payloads are shaped so that a frontend would change little if MUME ever
published items itself.

A listing opens on one of these header lines, colour and twiddlers removed and spaces trimmed:

| header | package | what it is |
|---|---|---|
| `You are using:` | `MMapper.Char.Equipment`, `owner` `"you"` | the player's own equipment |
| `<someone> is using:` | `MMapper.Char.Equipment`, `owner` the name | a look at a person or mob |
| `You are carrying:` | `MMapper.Char.Inventory`, `peek` false | the player's own inventory |
| `You attempt to peek at the inventory:` | `MMapper.Char.Inventory`, `peek` true | a thief's peek, after the look at its owner |
| `<keyword> (used\|carried\|here) :` | `MMapper.Char.Container` | a look into a container |

The lines after the header are its items. The listing is closed by a blank line, by the prompt, or
by a line that cannot be an item. An equipment line starts with a label in angle brackets. An
inventory or container item starts in lowercase, or is `Something.` for an object the player
cannot see. A sentence that breaks in, such as someone looting or a blow, closes the listing and is
read on its own. `Nothing.` (or `You don't see anything.` for a peek) is an empty listing. A
listing still open after 4096 lines is taken for one whose end went by unseen, and it is dropped
rather than published half read.

Every item has the same fields:

- `name`: without a leading count, the condition or the flags.
- `count`: from MUME's number word. `two azure scrolls` is 2; only container listings group
  objects like this, and an inventory repeats the line instead.
- `condition`: what the parentheses after the name say (`flawless`, `worn out`, `brand new`), or
  null. `(invisible)` is taken as a flag, not a condition.
- `flags`: what follows the name after semicolons, in MUME's words (`it glows blue`,
  `it has a soft glowing aura`, `it is lit`, `it is invisible`), and `[]` when there are none.
- `text`: the line as MUME wrote it, runs of spaces made one.

`MMapper.Char.Equipment`:

```json
{ "owner": "you",
  "items": [
    { "slot": "wielded", "label": "wielded", "name": "an engraved broadsword", "count": 1,
      "condition": "flawless", "flags": ["it glows blue"],
      "text": "<wielded> an engraved broadsword (flawless); it glows blue" },
    { "slot": "belt", "label": "worn on belt", "name": "a sable pouch", "count": 1,
      "condition": null, "flags": [], "text": "<worn on belt> a sable pouch" } ] }
```

`label` is MUME's label without its brackets, as MUME wrote it, and `slot` the id it maps to.
`twoHanded` is `true`, and present only then, for `wielded two-handed` and
`as two-handed weapon`. Repeated slots (two fingers, two necks, two wrists, several things on the
belt) keep MUME's order. The belt itself (`worn as belt`) and the things fastened to it
(`worn on belt`) share the slot `belt`, and `label` tells them apart. The labels, with the number
of lines that start with each one in the powwow logs' `.txt` files (1999-2012; one player's
configuration), are:

| MUME label | slot | lines in the logs |
|---|---|---:|
| `worn on belt` | `belt` | 41,776 |
| `worn on finger` | `finger` | 18,385 |
| `worn around neck` | `neck` | 14,613 |
| `worn on wrist` | `wrist` | 11,543 |
| `worn as belt` | `belt` | 11,084 |
| `worn about body` | `about` | 10,889 |
| `worn on legs` | `legs` | 10,854 |
| `worn on feet` | `feet` | 10,849 |
| `worn on body` | `body` | 10,825 |
| `worn on head` | `head` | 10,719 |
| `worn on arms` | `arms` | 10,587 |
| `worn on hands` | `hands` | 10,534 |
| `worn on back` | `back` | 10,416 |
| `wielded` | `wielded` | 9,673 |
| `worn as shield` | `shield` | 6,979 |
| `used as shield` | `shield` | 2,485 (older wording) |
| `wielded two-handed` | `wielded`, `twoHanded` | 1,273 |
| `worn across back` | `across_back` | 914 (a quiver, a longbow, a sheath) |
| `held` | `held` | 388 (a light is held in this era: `a lantern; it is lit`) |
| `worn on forearm` | `shield` | 203 (a buckler) |
| `worn around wrist` | `wrist` | 37 (older wording) |
| `used as light` | `light` | 36 (2005 test server only) |
| `as two-handed weapon` | `wielded`, `twoHanded` | 33 (2005 test server only) |
| `as right weapon` | `wielded` | 16 (2005 test server only) |
| `worn about waist` | `waist` | not seen; kept from the cross-workstream table |
| anything else | the label lowercased, spaces as `_` | |

A label that is not in the table is kept, not refused, because the logs stop in 2012 and MUME may
word slots differently today.

`owner` is `"you"` for the player's own equipment, which is state: the latest one is replayed.
For anyone else it is the person as MUME named them, with a trailing group label such as `(S)`
taken off. That is an event and is not replayed.

`MMapper.Char.Inventory`:

```json
{ "owner": "you", "peek": false,
  "items": [ { "name": "a sturdy chain mail hauberk", "count": 1, "condition": "flawless",
               "flags": [], "text": "a sturdy chain mail hauberk (flawless)" } ] }
```

The items are shaped as in `MMapper.Char.Equipment`, without `slot` and `label`. The player's own
inventory (`peek` false, `owner` `"you"`) is state and is replayed. A peek is someone else's
inventory: `peek` is true, and `owner` is the owner of the equipment shown just before it in the
same reply, or null when the reply did not name one. A peek is an event.

`MMapper.Char.Container`:

```json
{ "keyword": "backpack", "where": "used", "closed": false,
  "items": [ { "name": "azure scrolls", "count": 2, "condition": null, "flags": [],
               "text": "two azure scrolls" } ] }
```

- `keyword` is MUME's own first word for the container, which may differ from what was typed:
  `exami chest` answered `stonechest (here) :`. A corpse keeps its whole phrase
  (`the corpse of *an Elf*`).
- `where` is `used` (worn), `carried` or `here` (in the room).
- A look answered `It is closed.` or `A large cabinet is closed.` gives `closed` true and no items.
  The keyword then comes from the look command MMapper saw on its way to MUME; that look expires
  at the next real prompt. `where` is null because another instance may have been listed. A door's
  `The door is closed.` is not taken for a container.

Container listings with unambiguous query selectors are cached by `target`.
The last eight are replayed, oldest first. Unassociated listings are not cached.
Item commands, successful item events, new room displays and disconnection invalidate this cache. A container in the room is also reported in `MMapper.Room.Container` when a container
command caused the listing; this package is the player's view of what is inside.

`MMapper.Char.Item` is one line that changed, or refused to change, what the player wears or
carries:

```json
{ "action": "wear", "item": "a sable pouch", "place": "belt", "slot": "belt",
  "text": "You fasten a sable pouch on your belt." }
```

`action` and `text` are always sent. The other fields are sent only when the line says them:

- `item`: as MUME named it. `drop` names it by keyword, as in `the key`.
- `container`: what the item came out of or went into (`a leather backpack`, `your keyring`).
- `place`: where on the body, in MUME's words less `your` and `on` (`belt`, `right finger`,
  `about body`, `around neck`). For a wield in both hands it is `two-handed`.
- `slot`: the slot id the place maps to (`right finger` gives `finger`, `arm` gives `shield`).
- `other`: the person given to or received from, with the group label taken off.
- `reason`: why a line was refused.

| action | MUME's words (from the logs) |
|---|---|
| `wear` | `You wear a forest green cloak about your body.`, `You fasten a sable pouch on your belt.`, `You fasten a bejewelled shield on your arm, becoming very impressive.`, `You put a ruby ring on your right finger.` |
| `wield` | `You wield a mighty dwarven axe, looking evil-minded.`, `You wield an oak staff as two-handed weapon, having no clue which end is up.` |
| `hold` | `You hold a wooden pipe.`, `You grab a blue stone.` |
| `light` | `You light a lantern.` |
| `remove` | `You stop using an engraved broadsword.`, `You take a water skin off the belt.` |
| `get` | `You get a flask of orkish draught from a leather backpack.`, `You get a copper penny.`, `You remove a crude metal key from your keyring.` |
| `put` | `You put a lembas wafer in a leather backpack.`, `You put a Tharbad gate key on your keyring.` |
| `drop` | `You drop the key.` |
| `give` | `You give the ticket to the keeper of Elrond's stable.` |
| `receive` | `Stolb (S) gives you a red ruby.` |
| `refused` | see the reasons below |

| reason | MUME's words |
|---|---|
| `slot-taken` | `You are already wearing something on your legs.` (with `place` and `slot`) |
| `hands-full` | `You are already holding too much.` |
| `two-hands` | `You need two hands free to wield that.` |
| `too-many` | `You can't carry that many items.`, `You can't get a sable pouch, you are carrying too many items already.` |
| `too-heavy` | `You can't carry that.`, `You can't get a frozen corpse, it's too heavy.` |
| `cursed` | `You can't remove the black sword. It appears to be cursed.` |
| `wont-fit` | `A leather backpack won't fit in a large sack.` |
| `not-carried` | `You don't have a sword.`, `You are not carrying that.` |
| `not-worn` | `You aren't wearing a shield.`, `You are not holding that item.` |
| `cannot` | `You can't put an engraved broadsword in a fragrant-smelling bag.`, `You can't wear ...` |

Lines that begin the same way but move nothing are not matched. Examples are
`You get a shock as ...`, `You hold on tight ...`, `You grab the handle ...` and
`You don't have the proper key.`. A `gives you` inside a tell is not matched either.

The event is an event and is not replayed. The next listing is the state, so a frontend may apply
events optimistically (the pouch leaves the inventory for the belt) and take the next listing as
the correction.

All four packages are published after the terminal output of the line that completes them: the
blank line, the sentence or the prompt that closes a listing, or the reply line itself. The
sentences are matched by their stable core, because MUME's output depends on the player's settings
and the logs mix in a client's own lines.

### Inventory observation metadata and command outcomes

The bridge adds `snapshotId` (a UUID string) and complete listing `text` to item snapshots.
Each row has `index`, `handle` (`snapshotId:index`) and `selector: null`. These are observation
references, **not persistent MUME object IDs**. Equal names remain separate rows. New listings
create new handles; replay preserves the original handles. Selectors are not guessed from prose.

Container snapshots add `contentsKnown`: false for a closed container, true for a parsed listing
(including an empty listing). `target`, when present, is the exact selector from an isolated
`look in`/`examine` command, e.g. `2.pouch`. It describes that query, not a durable object identity.
Any second outbound command before the prompt makes association uncertain; no target is attached.
Queries should be serialized and repeated after item moves. Closed containers have unknown
location; previous same-named listings cannot establish it. Listings allow up to 4096 lines.

`MMapper.Room.Contents` adds `snapshotId`, `roomKey` and per-object `handle`, `selector: null`,
and `targetEvidence: "display-order-unverified"`. The old `target` remains for compatibility
but is only a display-order candidate. Grouped `look` output does not prove `n.keyword` order;
automatic drag operations must not treat it as verified evidence. Unseen ground remains unknown.
Room characters continue to use `Room.Chars`; group membership alone does not establish presence.

`MMapper.Char.Command` is a non-replayed event under the existing `MMapper.Char` subscription:

```json
{"id":"bridge-uuid","command":"get helmet","action":"get","status":"pending",
 "successes":0,"refusals":0,"replies":[]}
```

It is emitted when an exact `get`, `put`, `drop`, `give`, `wear`, `remove`, `wield`, `hold` or
`light`, `open`, `close`, `equipment`, `inventory`, `look` or `examine` command reaches the outbound observer. All clients use the same path. The same ID
receives an outcome at the next real Telnet prompt (never a twiddler/backspace):

| status | meaning |
|---|---|
| `observed` | Recognized replies with the expected action and no recognized refusal. |
| `refused` | Recognized refusal and no recognized successful reply. |
| `partial` | Both successful replies and refusals, e.g. a bulk command. |
| `unknown` | No recognized matching reply, or session/XML tracking ended. |
| `ambiguous` | Another outbound command overlapped, or the evidence bound was exceeded. |

`successes` and `refusals` count recognized replies. `replies` preserves their action, item,
container, recipient (`other`), slot, reason and raw text. Later overlap makes the final outcome
ambiguous even if earlier replies were observed. Incoming gifts cannot confirm `get`. Unknown
abbreviations/aliases count as interference but do not create tracked operations. Tracking is
bounded to 64 pending commands and 4096 replies per command. `text` contains at most 32 diagnostic lines of at most 1024 characters each; unrelated diagnostic text never proves success.

`observed` is evidence, not an atomic transaction guarantee: MUME does not echo IDs. Frontends
must check the intended item/source/destination against replies, reconcile fresh snapshots,
and stop on unknown, refused, partial or ambiguous results. If no prompt arrives, wait for
the line's `MMapper.Command.State` (section 38) or the bridge's own end and refresh before retrying. The bridge expires observations after 15 seconds and keeps the command window ambiguous until a real prompt drains it; the client keeps no clock of its own. Elapsed time never implies success. `MMapper.Input.Command`
does not accept request IDs; the bridge ID identifies the actual outbound command after mapper
handling. Pending mutations (not read-only queries) and successful item events invalidate cached personal/ground
observations. Clients must invalidate their copies on these events too. Disconnect clears caches.

`MMapper.Session.State.itemCommands >= 2` advertises mutation and query outcomes. Version 3 additionally confirms bare room `examine` queries and supplies container listing presentation metadata. Version 4 also tracks `use` commands through the final prompt; unrecognized results are `unknown` with diagnostic text, not assumed successful. Version 5 adds `eat`, `taste`, `drink`, `sip`, `butcher`, `scalp`, `cook`, `read`, `consider`, `light`, `snuff`, `fill`, `lock` and `unlock` tracking with the same conservative outcome rules. Starting a delayed action does not prove success. Version 6 adds `pour` command tracking; unrecognized liquid-transfer prose remains `unknown`. Version 7 (2026-10-17, Indemma FEAT.25 step 3) adds `empty`, `recite` and `whet` with the same rules: no reply of theirs is read yet, so each ends `unknown` with the game's lines. Version 8 (2026-12-23, Indemma FIX.1520) adds `quaff`, which "Ok." answers (MUME never names the potion), and `draw`, which a drawn or wielded weapon answers; "You remove X." is a `remove` in `MMapper.Char.Item`. For queries,
`observed` requires the corresponding own equipment/inventory listing, associated container
listing, or room snapshot for an exact `look` / `examine` (including an explicit unseen state). Snapshots are published before the final
command outcome, so a client can re-resolve its next step from fresh state. A closed container
listing is an observed state, not proof that its contents are empty. `open`/`close` accept
recognized isolated acknowledgements; unfamiliar wording remains unknown.

MUME has no server request IDs or physical item IDs. Local bridge IDs, matching prose and
prompt boundaries cannot provide perfect attribution in delayed or unsolicited output.
Serialize frontend commands, inspect reply evidence, and stop on uncertainty. Container
selectors may be location-qualified, e.g. `equipment.2.pouch` or `inventory.backpack`.

Container snapshots include `listingMode`: `separate` for an isolated `examine`, `grouped` for
an isolated `look in`, or `unknown` without reliable association. Interleaving clears both target
and presentation evidence. Both old `backpack (used) :` headers and current
`In your backpack (worn on back):` headers are recognized. Repeated examine rows retain their
individual positions and handles; grouped look rows retain the server count. Clients may stack
identical rows visually, but must not derive command ordinals from grouped/reordered display rows.
`get all <container>` and `get all.<keyword> <container>` use the same command observation flow;
multiple distinct item names may match one keyword. Mixed success/refusal yields `partial`.

Container replay uses `target` (last eight), never keyword alone. Unassociated
listings clear that cache and are published without being cached. A closed reply replaces the
previous observation for its selector even though its location is unknown. A new room display also clears container replay caches.

Ground → inventory is one `get`; inventory → ground is one `drop`. Ground → container requires
separate `get`, reconciliation, and `put`; ground → head similarly requires `get` then `wear`.
MMapper reports individual operations. For item moves the frontend owns sequencing, timeouts
and cancellation, as above: a drag stays the client's. Trade operations (section 34) are the
exception: there MMapper sends the commands, answers MUME's pager, runs the steps one at a
time and times them out, and the frontend only asks and shows the outcome.

### The character's figures: `MMapper.Char.Stat`, `.Score` and `.Burden`

GMCP's `Char.Vitals` and `Char.StatusVars` carry the pools, experience, mood and alertness, but not
OB, DB, PB, armour, wimpy, the coins, the abilities, the language or the affects. MUME prints those
only in its replies to `stat`, `score` and `info`, and MMapper reads them there (`CharLines.cpp`,
parser-derived information in the sense of section 13.2) and publishes three packages under the
existing `MMapper.Char` module. Each reply names itself by its first line, so it is recognised
whoever sent the command -- the player, an alias, or a frontend sending it quietly through
`MMapper.Input.Command` -- and it stays in the terminal as usual. Each package is published after
the terminal output of the line or prompt that completes its reply.

Rules for all three: numbers are JSON numbers (thousands separators removed); a figure the reply
did not state is left out, never sent as zero or null; words are MUME's own. All three are state:
replayed to a frontend that connects later (Stat and Burden as last sent, Score merged) and
forgotten when MMapper connects to MUME again or the character leaves the game.

The shapes come from the powwow logs (1999 to 2017) and one January 2026 log. The 2026 log confirms
`stat` and `score`; the `info` sheet is known only from the older logs, so current MUME may word it
differently. Lines a mapper proxy added to those logs (Pandora's `Timers:` and `Countdowns:`
sections, `(up for - 04:56)` and `(unknown time)` after an affect) are tolerated and dropped.

MUME wraps a long sentence of these replies over two lines, more often as the numbers grow: `You
have scored 76,308,853 experience points and you have 459,609 travel` / `points.`, or a welcome
list whose tail `Rivendell, and the Shire.` stands on a line of its own (Indemma FIX.219, the user's
paste of 2026-10-16). Every sentence of `stat` and of the `info` sheet before its effects list ends
in `.`, `!`, `?`, `:` or `)`, so inside an open reply MMapper holds a line that does not and reads it
joined to the next by one space; a reply that ends on such a line (a blank line or the prompt next)
is read as it is. `stat`'s lists, the effects list and the languages table are not joined.

**`MMapper.Char.Stat`** -- the reply to `stat`: `OB: 60%, DB: 62%, PB: 60%, Armour: 66%. Wimpy: 120.
Mood: wimpy.`, then `Needed: 1,136,776 xp, 0 tp. Gold: 103. Alert: normal.` (at the highest level
only `Gold: 519. Alert: normal.`), then `Affected by:` and one `- name` per affect, up to the blank
line.

| Field | Type | From |
|---|---|---|
| `ob`, `db`, `pb` | number | percent, may be negative |
| `armour` | number | percent; 0 for `Armour: none.`; left out for the old `Armour: 3/8.` |
| `wimpy` | number | hit points |
| `mood` | string | `wimpy`, `aggressive`, `prudent`, `berserk`, `normal` (lowercase) |
| `alert` | string | `normal`, `paranoid` |
| `neededXp`, `neededTp` | number | left out at the highest level |
| `gold` | number | `Gold:`, or `Lauren:` in some logs |
| `wp` | number | old wording `Wp: 97.` only |
| `condition` | array of strings | `Condition: hungry thirsty.` gives `["hungry","thirsty"]`; left out when not said |
| `affects` | array of strings | always sent; empty when the reply had no list; a closing full stop removed |
| `wounds` | array of strings | always sent; the list's wounds, whole: `a light wound at the head (clean)` |
| `text` | string | the reply, one line per line |

```json
MMapper.Char.Stat {"affects":["hunger"],"alert":"normal","armour":0,"condition":["hungry"],"db":-45,
 "gold":0,"mood":"wimpy","neededTp":0,"neededXp":999,"ob":7,"pb":0,"text":"OB: 7%, DB: -45%, ...",
 "wimpy":36,"wounds":[]}
```

**`MMapper.Char.Score`** -- `reply` says which command gave it. `score` answers with one line,
`523/523 hits, 53/53 mana, and 155/155 moves.` (older: `hit`, no comma before `and`), which gives
the pools only. `info` answers with the whole sheet (the head of the sheet first, then the figures).

Its head says who the character is. Each field is sent only when its line was there in a wording
MMapper knows; a line in another wording still keeps the sheet open. None of these lines counts as a
figure: a sheet of the head alone is not published.

| Line (old wordings in brackets) | Fields |
|---|---|
| `You are a male Eriadorian.` | `sex` (`male`, `female`, `neuter`), `race` (`Eriadorian`, `Black Numenorean`, `Tarkhnarb Orc`) |
| `You are 19 years and 6 months old.` (`You are 55 years, 11 months and 29 days old.`) | `age` {`years`, `months`, `days`}, each only if stated |
| `You have played 4 hours (real time). Session: 10 mins.` (no `Session:` in old sheets) | `played`, `session`: MUME's words (`4 hours`, `2 months, 21 days and 17 hours`; `10 mins`, `1 min`) |
| `This ranks you as Idwar the Man Adventurer (level 2).` (`... as Ennor VI (level 58).`, `... as Sardar (level 26).`) | `name` (the first word), `title` (the rest: `the Man Adventurer`, `VI`; absent when there is none), `level` |
| `You are five feet nine and weigh eleven stone and eleven pounds.` | `height`, `weight`: MUME's words (`five feet nine`, `eleven stone and eleven pounds`) |
| `Perception: vision 40, hearing -31, smell -60. Alertness: normal.` (`Perception: vision 0 hearing -24 smelling -24.`) | `perception` {`vision`, `hearing`, `smell`} (signed numbers), `alertness` (lower case: `normal`, `paranoid`; `MMapper.Char.Stat` has it as `alert`) |
| `You are a well-meaning person, always glad to help your friends.`, `You must have been sent to Arda to free it from the sorrows that weigh upon it.`, `You are totally corrupted by the Evilness of Morgoth!`; in any other wording, the `You ...` sentence straight after the perception line | `alignment`, the sentence |
| `You are welcome in Fornost.`, `You are welcome in Bree, Fornost, the Grey Havens, Rivendell, and the Blue Mountains.` | `welcome`, an array of the places in MUME's order and words (`the Blue Mountains`); several lines add up |

Not read: `You are not welcome in ...`, the old `Your height is 5 feet, 9 inches and you weigh 9 stone,
8 pounds.` and `You are a citizen of: GoblinTown`, and a rank line without `(level N)`.

The figures:

| Line (old wordings in brackets) | Fields |
|---|---|
| `Your base abilities are: Str:19 Int:18 Wis:16 Dex:13 Con:14 Wil:14 Per:12.` | `abilities` {`str`,`int`,`wis`,`dex`,`con`,`wil`,`per`} |
| `Offensive Bonus: 93%, Dodging Bonus: 53%, Parrying Bonus: 93%.` | `ob`, `db`, `pb` |
| `Your armour provides an average protection of 77%.` (`Your armour absorbs, on average, 90% of damage.`); `You are not wearing any armour.` | `armour` (0 for none) |
| `You have 318/318 hit, 81/117 mana, and 135/135 movement points.` (`You have 4/633 hit, and 90/133 movement points.`) | `hp`, `maxhp`, `mana`, `maxmana`, `mp`, `maxmp` |
| `Your mood is wimpy. You will flee if your hit points go below 315.` / `... You will fight to the death.` | `mood`, `wimpy` (0 for the death) |
| `You have scored 49,186,097 experience points and you have 301,832 travel points.` | `xp`, `tp` |
| the line after the experience line, unless it is one of the others: `You have gained some renown ... (20 wp).`, `You are not known for any acts of war.` | `renown` (less its `(N wp)`), `wp` |
| `You are not known for any acts of war.`, wherever it stands | `war`, the sentence (so it is in `renown` too); absent for every other renown line |
| `You need 813,903 exp. points and 0 travel points to reach the next level.` (`You have reached the highest level.` gives neither) | `neededXp`, `neededTp` |
| `You have 262 gold coins, 14 silver pennies, and 59 copper pennies.`, `You have 0 copper.` | `gold`, `silver`, `copper` (each only if named) |
| `You are speaking Westron.` (`You are trying to speak Westron.`, `You are speaking in orcish.`) | `language` |
| `You will swim if necessary.` | `swim`, the sentence |
| `You will climb if necessary.`, `You will try to climb even under unsafe conditions.`, `You will climb only when it is reasonably safe to do so.` | `climb`, the sentence |
| `You are subjected to the following temporary effects:` and `- name` lines | `effects`, `wounds` |

`effects` and `wounds` are sent only when the whole list was read (the list itself, or the prompt
reached after the sheet's figures): then an empty array means none. A sheet whose effects list was
cut short lacks both keys and may still lack `"complete": false`, which speaks of MUME's pager only:
a game line came inside the list and a further row followed it, or the line changes an effect
(fleeing, a bleed or wound line, an effect starting or ending), or more than 40 such lines or 200
lines of reply came (FIX.2120). A frontend reads an `info` Score without `effects` as saying nothing
about effects or wounds. The coins line alone (`You
have 1,000 gold coins.`) does not open a sheet, since it may answer something else. A swim or climb
sentence that opens a sheet is the reply to `swim` or `climb` (`climb` answers `You will try to climb
even under unsafe conditions.`): it is published, but its line is not tagged `info`, so the Log ranks it
as it ranks `You won't climb anymore.` (FIX.143). `text` is the reply.

Naming: as the rest of the message, lower-case keys with camelCase where two words meet (`neededXp`),
never snake_case; grouped figures are objects (`abilities`, `age`, `perception`), lists are arrays
(`effects`, `wounds`, `welcome`). The replay cache merges the message's top-level fields: a newer sheet
replaces `age`, `perception` and `welcome` whole, and a one-line `score` leaves the head standing.

The user's live `info` of 2026-10-02 (a level-2 character; worked out by hand from the code, not printed
by a build), then a sheet from the 2017 logs without its head, then a one-line `score`:

```json
MMapper.Char.Score {"abilities":{"con":16,"dex":17,"int":11,"per":15,"str":18,"wil":15,"wis":9},
 "age":{"months":6,"years":19},"alertness":"normal",
 "alignment":"You are a well-meaning person, always glad to help your friends.",
 "armour":19,"copper":70,"db":-24,"effects":[],"height":"five feet nine","hp":52,
 "language":"Westron","level":2,"mana":64,"maxhp":52,"maxmana":64,"maxmp":126,"mood":"wimpy",
 "mp":126,"name":"Idwar","neededTp":59,"neededXp":1522,"ob":20,"pb":26,
 "perception":{"hearing":-31,"smell":-60,"vision":40},"played":"4 hours","race":"Eriadorian",
 "renown":"You are not known for any acts of war.","reply":"info","session":"10 mins",
 "sex":"male","silver":3,"text":"You are a male Eriadorian.\n...","title":"the Man Adventurer",
 "tp":241,"war":"You are not known for any acts of war.",
 "weight":"eleven stone and eleven pounds","welcome":["Fornost"],"wimpy":13,"wounds":[],"xp":1478}
MMapper.Char.Score {"abilities":{"con":14,"dex":13,"int":18,"per":12,"str":19,"wil":14,"wis":16},
 "armour":77,"climb":"You will try to climb even under unsafe conditions.","copper":59,"db":53,
 "effects":["shield","strength","armour","tiredness"],"gold":262,"hp":318,"language":"Westron",
 "mana":81,"maxhp":318,"maxmana":117,"maxmp":135,"mood":"wimpy","mp":135,"neededTp":0,
 "neededXp":813903,"ob":93,"pb":93,"renown":"You have gained some renown in battles against the
 minions of the Dark Lord.","reply":"info","silver":14,"swim":"You will swim if necessary.",
 "text":"You are a male Dwarf.\n...","tp":301832,"wimpy":315,"wounds":[],"wp":20,"xp":49186097}
MMapper.Char.Score {"hp":523,"mana":53,"maxhp":523,"maxmana":53,"maxmp":155,"mp":155,
 "reply":"score","text":"523/523 hits, 53/53 mana, and 155/155 moves."}
```

**`MMapper.Char.Burden`** -- `info`'s `Your equipment weighs one hundred fourteen pounds. Heavy, but
we will manage...` (older: `You are carrying 130 pounds of equipment. Heavy, but we will
manage...`), published as soon as the line is read. `pounds` is a number (the words read as one;
0 for `weighs nothing`), `word` MUME's comment when there is one -- `Peanuts.`, `A tad
uncomfortable, but no problem.`, `Heavy, but we will manage...`, `That is REALLY heavy!`, `Every
single move is sheer torture...`, `You are trying to forget the pain...`, which go by the weight
against the character's strength, not by pounds alone -- and `text` the line.

```json
MMapper.Char.Burden {"pounds":114,"text":"Your equipment weighs one hundred fourteen pounds. Heavy,
 but we will manage...","word":"Heavy, but we will manage..."}
```

In Indemma, `src/runtime/session/char_sheet.gd` (`CharSheet`) keeps all three with their times for the
character sheet (TODO 10.4); `CharItems.burden()` and `CharVitals.wimpy()` (the wimpy mark on the
player's hit-point bar) read their own copies.

### MMapper.Char.Level: level, experience and travel points

MUME's `info` takes a format made of literal text and keys (help `info_format`): `%l` level,
`%x` experience, `%X` experience to level, `%t` travel points, `%T` travel points to level, `%,`
toggles thousand separators, `%.` a newline, `%%` a percent sign. MMapper defines one format
for a frontend to send, the constant `CHAR_LEVEL_REQUEST` in `src/parser/CharLines.h`:

```text
info MMXP %l %x %X %t %T
```

MUME answers with one line, `MMXP 56 45370716 1029284 271013 0` (with separators,
`MMXP 56 45,370,716 1,029,284 271,013 0`, when the player's setting has them on; both are read,
so the request does not send `%,`, which would toggle whatever the setting is). MMapper takes
that line out of the terminal stream (it reaches neither `MMapper.Terminal.Output` nor
MMapper's own client, nor the stat and info readers; the blank line and prompt after it pass
as usual) and publishes

```json
{ "level": 56, "xp": 45370716, "neededXp": 1029284, "tp": 271013, "neededTp": 0,
  "text": "MMXP 56 45370716 1029284 271013 0" }
```

under module `MMapper.Char`. `neededXp` and `neededTp` are what the next level still needs
(the names match `MMapper.Char.Stat` and `.Score`); a character levels only when both are met,
so `neededXp` <= 0 with `neededTp` > 0 means the experience is there and the travel points are
not. A figure MUME did not print as a number (what `%X` and `%T` print at the highest level is
not known) is left out; `level` is always there, or the line is not read. State: replayed as
last sent; forgotten on a new MUME connection. The format is MMapper's own, so no log holds a
reply; that the keys print bare numbers is seen in the powwow logs ("info %t" answered by
"46523", `archives/log-2006.02.06-18.58.18.txt:183090`). Not seen live.

A frontend sends the request as an ordinary `MMapper.Input.Command {"text": "info MMXP %l %x
%X %t %T"}`; it goes through MMapper's normal input path. MUME has no key for the experience at
which the current level began, so an experience bar's floor still has to come from elsewhere
(a watched level-up: the new level begins at the old `xp` + `neededXp`).

A frontend that sends the request as `MMapper.Input.Quiet` (section 36) instead of
`MMapper.Input.Command` has the prompt hidden too: the line counts as that command's reply.
Each time MMapper takes the line out for a request that was not a quiet command, it says so in
`MMapper.Terminal.Hidden` (`char.level`, section 9.3).

### MMapper.Char.Abilities: the unmodified, unaffected and reference abilities

Besides the current abilities (the `info` sheet's), MUME's `info` format has three keys for other
sets (https://mume.org/help/abilities): `%b` the unmodified abilities (before age, training and
temporary effects), `%G` the unaffected ones (age and training, but no spell or wound) and `%B` the
reference ones (as the character was created or last fully rerolled). Each prints one line, `Str:18
Int:14 Wis:11 Dex:15 Con:18 Wil:11 Per:10` (the user's paste of 2026-10-16). MMapper defines one
request per set, the constants `CHAR_ABILITIES_*_REQUEST` in `src/parser/CharLines.h`:

```text
info MMAB unmodified %b
info MMAB unaffected %G
info MMAB reference %B
```

The reply, `MMAB unmodified Str:18 Int:14 ...`, is taken out of the terminal stream as the `MMXP`
line is (hidden kind `char.abilities` in `MMapper.Terminal.Hidden` when no quiet command asked) and
published under module `MMapper.Char` with one key, the set:

```json
{ "unmodified": { "str": 18, "int": 14, "wis": 11, "dex": 15, "con": 18, "wil": 11, "per": 10 } }
```

An ability MUME did not print as a number is left out; a line with no ability is not read. State:
merged, each set as last sent; forgotten on a new MUME connection. The Indemma character sheet
asks for each set with its own button, quietly (FEAT.30).

### MMapper.Char.Languages: the languages and how well each is known

```json
MMapper.Char.Languages {"languages":[{"name":"Westron","knowledge":60,"speaking":false},{"name":"Orkish","knowledge":100,"speaking":true}],"speaking":"Orkish"}
```

The reply to a bare `change language` (mume-help languages.txt), which MUME also prints after
`change language <name>`: "You have the following knowledge in these languages:", then a row per
language, `   60   Westron`, with a `*` before the one spoken, to a blank line or the prompt.
`knowledge` is MUME's figure (0-100); `speaking` is null when no row was starred. Kept for replay
as the whole list. `change language` alone may go as a quiet command (section 36); with a language
named it changes the one spoken and is refused there. `info`'s "You are speaking Westron." stays
`MMapper.Char.Score`'s `language`. (MMapper e43fa361, TODO 11.11.)

### MMapper.Char.Improved: a skill improved by use (an event)

```json
MMapper.Char.Improved {"skill":null,"text":"Yes! You're beginning to get the idea."}
MMapper.Char.Improved {"skill":"awareness","text":"You feel your awareness improve."}
```

MUME's line when using a skill improved it. "Yes! You're beginning to get the idea." names no skill
(`skill` null: the one just used, which a frontend knows better than MMapper); "You feel your
<skill> improve." names it. Not replayed. (MMapper 76e09730.)

### MMapper.Char.Wimpy: the wimpy as last stated

```json
MMapper.Char.Wimpy {"wimpy":120}
```

The hit points below which the character flees, a number; 0 for none. MUME states it in three
places and MMapper publishes this one package for all of them, so that a frontend has one
figure and need not work out which of several replayed replies was the last:

- the reply to `change wimpy 120`, `Wimpy set to: 120` (the powwow logs' wording, some two
  thousand lines, 2005-2006; not seen live, and no log has what MUME says to a refused
  figure), published as soon as the line is read;
- `stat`'s `Wimpy: 120.`, published after that `MMapper.Char.Stat`;
- `info`'s `You will flee if your hit points go below 315.` (0 for `You will fight to the
  death.`), published after that `MMapper.Char.Score`.

A `stat` or sheet that does not state the figure publishes none. Module `MMapper.Char`. State:
replayed as last sent; forgotten when MMapper connects to MUME again or the character leaves
the game. `MMapper.Char.Stat` and `.Score` keep their own `wimpy` fields.

### MMapper.Char.Needs: hunger and thirst

```json
MMapper.Char.Needs {"hungry":true,"thirsty":false}
```

MUME says hunger and thirst only in words: each tick while the character needs food or drink (`You begin to feel
hungry.`, `You are hungry.`, the same for thirsty), and the lines of eating and drinking end them (`You eat a large
biscuit.`, `You are full.`, `You drink the water.`, `You do not feel thirsty.`). GMCP Group carries `hungry` and
`thirsty` only at login. MMapper reads those lines (`parseNeedLine`, `src/parser/CharNeeds.cpp`), keeps what they last
said (`CharNeedsTracker`) and publishes it whole when it changes. `hungry` and `thirsty` are booleans, each left out
until a line has spoken of it (unknown is not "not needed"); the same line again publishes nothing. Module
`MMapper.Char`. State: replayed as last sent; forgotten when the character leaves the game or MMapper connects to MUME
again. Listed in `Session.State` `packages` as `Char.Needs`; a client that sees it in the list stops reading the need
lines (the client's `CharNeeds`), keeping that text reading only for an MMapper that does not list it. The timed
states are `MMapper.Char.Affects` below (listed as `Char.Affects`): MUME gives no durations, only `since` and
`refreshed` where a line told them.

### MMapper.Char.Affects: the effects on the character

MUME gives no durations and no list of what is on a character, except when asked with `stat`.
MMapper keeps the list for the player's own character (`CharAffectsTracker`,
`src/parser/CharAffects.cpp`) and publishes it whole at each change:

```json
MMapper.Char.Affects {"affects":[
  {"name":"armour","refreshed":1790842600,"since":1790842000,"source":"line"},
  {"name":"poison","since":1790842300,"source":"line"},
  {"name":"sanctuary","refreshed":1790842650,"source":"line"},
  {"name":"noquit","source":"stat"}]}
MMapper.Char.Affects {"affects":[]}
```

| Field | Type | Meaning |
|---|---|---|
| `name` | string | the effect's normalised name (below) |
| `since` | number | unix seconds at which MUME's line said it took hold; left out when no such line was seen |
| `refreshed` | number | unix seconds at which MUME's line last said it was renewed; left out when none did; cleared when the effect takes hold anew |
| `source` | string | `line` when one of MUME's lines told of it (taking hold or renewed), `stat` when only `stat`'s list did |

The entries are in the order they became known. The times are MMapper's clock when the line
was read, not MUME's.

What feeds it:

- an `MMapper.Combat.Event` of kind `affect` with `actor` `you`: `up` adds the effect with
  `since` (for one already listed, sets `since` anew and drops `refreshed`); `refresh` sets
  `refreshed` (for one not listed, adds it without `since`: it was on before anything was
  seen); `down` removes it. `heal` is not a lasting effect and is left out.
- a `condition` event with `actor` `you` and `detail` `blind` or `poisoned` adds the effect
  like an `up`; the same line again while it is listed changes nothing ("You suddenly feel a
  terrible headache!" repeats while the poison lasts). `bleeding` and `entangled` are not
  kept: `stat` does not list them and MUME says nothing when they end (bar the cobwebs
  burning), so an entry would never go away. They stay events.
- each `stat` (`MMapper.Char.Stat`'s `affects`) sets the list right: what it lists and was not
  known is added with `source` `stat` and no times; what was listed and it does not list is
  dropped; what both know keeps its times and source. `info`'s effects list is not used for
  this, since a sheet cut short would read as "no effects".

It is published after the event or the `MMapper.Char.Stat` that changed it, and only when
something changed, except that the first `stat` after a reset publishes even an empty list:
from then on the list is known, not merely empty. Module `MMapper.Char`. State: replayed as
last sent to a frontend that connects later; the tracker runs whether or not a frontend is
attached. Forgotten -- the tracker emptied and nothing replayed -- when MMapper connects to
MUME again and when the character leaves the game (a rent, a quit, MUME's menu), so another
character entering starts with nothing known; no closing empty list is sent, as for the
other `MMapper.Char` state.

**Names.** One table (`charAffectName()` in `CharAffects.cpp`) gives the name both sources go
by: `stat`'s word in lowercase, without what `stat` puts in brackets after it, and the two
event words turned into `stat`'s:

| `stat` lists | event `detail` | `name` |
|---|---|---|
| `poison (type: psylonia)`, `(type: arachnia)`, `(type: venom)`, `(type: poison)` | `poisoned` | `poison` |
| `blindness` | `blind` | `blindness` |
| `watch room (xanscasoebb)` | `watch room` | `watch room` |
| `disease (type: flu)` | | `disease` |
| `Orkish draught` | `orkish draught` | `orkish draught` |
| `Battle Glory`, `Blood of Sauron` (as the powwow file names them) | `battle glory`, `blood of sauron` | the same, lowercase |
| `stored spell fireball` | | not an effect: left out |

Every other name is the same word in both: `armour`, `shield`, `strength`, `bless`,
`sanctuary`, `sense life`, `breath of briskness`, `shroud`, `detect magic`, `night vision`,
`detect invisibility`, `protection from evil`, `tiredness`, `haggardness`, `lethargy`,
`depression`, `disorientation`, `panic`. Names known from `stat` only, with no line read:
`noquit`, `novoid`, `nosneak`, `potion`, `growth`, `chill touch`, `smother`, `sleep`,
`invisibility`, `miruvor`, `antidote`, `hunger`, `Mandos sleep for 89 days` (as it comes,
lowercase). The poison's type and a watched room's key stay in `MMapper.Char.Stat`'s
`affects`; several watched rooms are one `watch room` here, so one of them fading takes the
entry off until the next `stat`.

Limits: an effect that took hold before MMapper was watching, or by a line MMapper does not
read (night vision and detect invisibility taking hold, panic, noquit, novoid), is known only
after a `stat`; an effect whose `down` line was missed stays until the next `stat`. A
frontend that wants the list right asks with `stat` (quietly, through
`MMapper.Input.Command`) after it attaches and when it doubts. Not seen live.

**Bleeding and wounds** (added 2026-10-11, the user: "Bleeding did not trigger effects notification,
wound only appeared when i typed stat myself"; "wound should show what kind of wound"). Two kinds of
entry have rules of their own:

- `{"name":"bleeding","since":…,"refreshed":…,"source":"line"}`: the player is bleeding. It switches on
  at the player's first bleed line ("You bleed from open wounds.", "You wish that your wounds would stop
  BLEEDING so much!", "You really wish that your wounds wouldn't BLEED so much!", "You bleed from your
  many wounds."), and each later bleed line renews `refreshed`. MMapper drops the entry when a line says
  the player's wound is bound up, securely bound or successfully bound ("poorly bound" leaves it on), or
  when a `stat` or `info` lists no wound, or only bound ones. Other people's bleed lines never set it.
  MUME never says bleeding stopped, and since FEAT.423 step 5d MMapper does not end it by time (it sent the
  list again without it 90 s after the last bleed line before): **the frontend** takes it as stopped when
  no bleed line has come for **90 seconds** (`refreshed`, else `since`, is 90 s old; Indemma's
  `CharAffects.BLEED_QUIET_SECONDS`, a guess: the tick interval was not measured). The entry stays in
  MMapper's list, and its replay, until a bind, a `stat` or the character leaving ends it; a later bleed
  line renews `refreshed` (its `since` stays the first one's).
- One `{"name":"wound","source":"stat","severity":"deep","location":"left foot","state":"poorly bound",
  "dirty":false,"bandaged":true}` per wound, from `stat`'s (or `info`'s) "- a deep wound at the left
  foot (poorly bound)". `severity` is light, deep, serious, critical or grievous; `location` has no "the";
  `state` is MUME's word (clean, dirty, poorly bound, bound up, securely bound), "bound" after a line that
  said the wound was bound but not how well, "" when MUME gave none; `dirty` is true for "dirty";
  `bandaged` for every bound state. Each `stat`, and each `info` with its effects list, replaces the
  wounds. A line binding or cleaning the player's wound updates the one wound it can tell apart (the only
  one it fits, otherwise the most severe, unbound wounds first for a bind); that wound then has `source`
  "line" and `refreshed`. A line never adds a wound `stat` did not list.
  "You don't have any wounds to bind." (event `effect` "none unbound") drops every wound that is not bound, and the
  bleeding. It does not say the player has no wound: a bound one stays until a `stat` or `info` no longer lists it (in a
  log of 2019-09-27 a `stat` right after the line still lists two, "(bound up)").

These wound lines also come as `MMapper.Combat.Event` with kind `affect`, detail `wound`, no phase, and
`effect` set to the new state.

### MMapper.Char.Followers: who follows the character and takes its orders

MUME has no list of a character's followers and GMCP says nothing of the bond: a charmed mob,
a led mount or a summoned creature is known only from the lines that make the bond, strain it
and end it, and the answer to an `order` names neither the order nor, mostly, who took it.
MMapper keeps the list (`CharFollowersTracker`, `src/parser/CharFollowers.cpp`) and publishes it
whole at each change:

```json
MMapper.Char.Followers {"followers":[
  {"here":true,"kind":"charmie","label":"one","lastOrder":"assist","lastRefused":"ride donk",
   "name":"a mother eagle","since":1790842000,"state":"refusing"},
  {"here":false,"kind":"mount","label":"my","name":"a trained horse","since":1790841000,
   "state":"lost"}],
 "leader":{"you":true},"players":[],
 "reply":{"failed":["a mother eagle"],"order":"ride donk","result":"failed","who":"followers"}}
MMapper.Char.Followers {"followers":[],"players":[]}
```

| Field | Type | Meaning |
|---|---|---|
| `name` | string | the name as MUME writes it, the label taken off, a sentence's capital article made small: `a mother eagle`, `Harle the Hobbit` |
| `label` | string | the player's label for it (`one` of `a mother eagle (one)`); `""` when none is known |
| `kind` | string | `charmie`, `mount`, `summoned`, `unknown` (below) |
| `here` | bool | in the player's room, as far as the lines told |
| `state` | string | `following`, `refusing`, `lost`, `left`, `dead` (below) |
| `since` | number | unix seconds (MMapper's clock) at which the line that made the bond was read; left out for a follower known only from a later line |
| `lastOrder` | string | the last order given that it did not refuse; left out when none |
| `lastRefused` | string | the last order it refused; left out when none |
| `reply` | object | only in the message an `order`'s answer caused: `order` (what was ordered, `""` for a bare `order followers`), `who` (`followers`, or the word one follower was named by, lowercase), `result`, `failed` (the names of those that refused, always an array) |

The entries are in the order they became known; at most 16 are kept (the oldest `lost` one
makes room).

**States.**

| `state` | Set by | Left by |
|---|---|---|
| `following` | `A mother eagle starts following you.`; an order it took; being seen in the room again after `lost` | |
| `refusing` | `You failed to control a mother eagle (one).` | the next order it does not refuse; a bond made anew |
| `lost` | `ACK! A raging bear didn't follow you, you lost it.` (`here` false; the bond holds); the player's own death | `X has arrived from the north.` or a room line `X (one) is standing here.` (back to `following`, `since` unchanged) |
| `left` | `A wild dog stops following you.`, `A wild dog hates your guts!` | sent once; the follower is in no message after |
| `dead` | `A mother eagle (one) is dead! R.I.P.`, `An enslaved shadow (one) disappears into nothing.` | sent once; the follower is in no message after |

A follower that left or died is in exactly one message, with that state, and is not replayed.
A mount being mounted says `A trained horse (my) stops following you.` and so goes `left`: a
ridden mount is no follower (the riding is in `Room.Chars` and the prompt), and leading it again
(`You stop riding ...` / `... starts following you.`) is a new bond with a new `since`. A
frontend must not read a mount's `left` as a loss.

**Kinds.** `mount`: one of the mounts the logs show led (trained horse, pack horse, mountain
mule, hungry warg, pony, horse, warhorse, horse of the Rohirrim), or anything the player was
seen to ride (`You pick up X's reins, and start riding him.`, `You stop riding X.`), whatever
its name. `summoned`: `an enslaved ...` (the shadow a spell raises). `charmie`: any other name
that begins with an article. `unknown`: a follower whose name has no article (`Harle the
Hobbit`), known only because it refused an order.

**Players.** `Stolb (S) starts following you.` is a player joining the player's walk, not a
follower that takes orders. MMapper tells the two by the name: an NPC's begins with an article
(`a`, `an`, `the`), a player's does not. A player is kept by name, label taken off, in
`players` (below) and never in `followers`. A named NPC without an article is therefore listed
in `players` when it starts following, and moves to `followers` at its first `You failed to
control X.`. Somebody else's follower (`An enslaved shadow now follows Farseer (F).`), somebody
else's orders (`Zmej issues the order 'bash'.`, `Farseer (F) gives an enslaved shadow (one) an
order.`) and what cannot be named (`Something starts following you.` in the dark) are not read
as the player's.

**Orders.** MMapper sees every command on its way to MUME (its own client's and a frontend's
`MMapper.Input.Command` alike) and pairs MUME's answers with the oldest `order` still waiting,
as it does for containers. The answer is complete at the prompt after it, and that is when the
message with `reply` is published:

| `result` | MUME said |
|---|---|
| `ok` | `Ok.`, and nobody refused |
| `failed` | one `You failed to control X.` for each follower that refused (`failed` names them), before the `Ok.` for `order followers`, after it for `order one sleep` |
| `none-here` | `You have no loyal subjects here.` (no follower's entry is changed by it) |
| `syntax` | `Order who to do what?` |
| `asleep` | `In your dreams, or what?` |

After an `Ok.`, each follower that is `here` and did not refuse gets `lastOrder` and, if it was
`refusing`, goes back to `following`: all of them for `order followers ...`, the one named (by
its label or by the start of a word of its name) otherwise. A refusal with no order of the
player's waiting still sets `refusing`, and is published at once without `reply`. `label eagle
one` is queued too: its `Ok.` sets the label and is not taken for an order's. A waiting command
is given up on after 3 prompts and 10 seconds without an answer.

**Labels.** Known from the name's suffix in MUME's lines and from the player's two-word `label`
command. Lines any creature can say (arriving, leaving, standing in the room, dying, joining
the group) are matched by name and label both, so that another `a wild dog (buh)` is not the
follower `a wild dog`; lines only a follower says (`stops following you`, `failed to control`)
may bring a new label; the `ACK!` line never shows one and goes by the name.

**Following, the leader, players and protect.** The same message carries the other side of
following (MMapper's `main` since 2026-10-01; a frontend must work without these fields, which
an MMapper before them never sends):

```json
MMapper.Char.Followers {"followers":[],"following":"Grayelf",
 "leader":{"name":"Grayelf","you":false},"players":["Budrin"],
 "protect":{"protecting":["Kazadoe"]}}
MMapper.Char.Followers {"followers":[],"leader":{"you":true},"players":["Budrin"]}
MMapper.Char.Followers {"followers":[],"players":[],"protect":{"protecting":[]}}
```

| Field | Type | Meaning |
|---|---|---|
| `following` | string | whom the character follows, label taken off (`Grayelf`, `a black sorcerer`); left out when nobody |
| `leader` | object | who leads: `{"name": X, "you": false}` when the character follows X; `{"you": true}`, without `name`, when it follows nobody and a player or a bound follower follows it; left out when nobody is known to lead |
| `players` | array of strings | the players that follow the character, in the order they began; always there, at most 32 |
| `protect` | object | `{"protecting": [names]}`: whom the character said it will try to protect, `[]` for nobody; left out until a line of this session stated it. MUME has no line saying who protects the player, so there is no such field |
| `groupLeader` | object | who leads the character's group by MUME's group sentences (FEAT.681): `{"grouped": true, "name": X, "you": false}`, `{"grouped": true, "you": true}` when the character leads, `{"grouped": false, "you": false}` after it left the group or the group was disbanded; left out until a group sentence of this session was read |

| Line | Effect |
|---|---|
| `You now follow X.` | `following` = X |
| `You follow X.` (the move after the leader; X one capitalised word) | `following` = X when it was not: a bond made before MMapper watched |
| `You stop following X.`; `You will not follow anyone else now.` (`follow self`) | `following` gone |
| `X doesn't want you to follow him.` (sent away, `You stop following X.` comes next), `X doesn't want you to follow him!` (refused), `Sorry, but following in 'loops' is not allowed.` | none here; `MMapper.Char.Refused` `follow` `sent-away`, `unwilling`, `loop` |
| `X starts following you.`, `X now follows you.` (X without an article) | X added to `players` |
| `X stops following you.`; `X now follows Y.` | X removed from `players` |
| `You will now try to protect X.` | X added to `protecting` |
| `You will no longer try to protect X.` | X removed |
| `You will try to protect:` and the indented names after it | `protecting` replaced by the names, at the line or prompt that ends the list |
| `You aren't trying to protect anyone.`; `Very well, you concentrate on your own health.` (`protect self`) | `protecting` = `[]` |
| `You can only protect those in your group.` | none here; `MMapper.Char.Refused` `protect` `not-grouped` |
| `You are now a member of X's group.` (also `X' group.`, and X with its label: `Ugúlukk (ugu)'s group.`) | `groupLeader` = X |
| `X transfers group leadership to you.` | `groupLeader` = the character |
| `You transfer group leadership to X.` | `groupLeader` = X |
| `You are no longer a member of the group!`; `You leave the group.` | `groupLeader` grouped false |
| `X disbands his group.` (also `her`, `its`) | `groupLeader` grouped false, unless another than X is known to lead the character's group |

MUME answers `follow` and `protect` in these sentences and never with `Ok.`, so the player's
commands are not paired with anything: `follow X`, `follow self`, `protect X` (which turns the
protection of X on or off), a bare `protect` (the list, and the way to resynchronise) and
`protect self` can be sent by a frontend through `MMapper.Input.Command`, and the state changes
when MUME's sentence is read. Several characters can be protected at once.

Indemma (`FollowersState`, `GroupState.leader_id()`; `docs/current/session-and-protocol.md`, "Group fight",
"Leader, Follow and Protect"): `groupLeader` says who leads the group, nobody where it says grouped false; without it
`leader` says, ahead of GMCP Group's own `leader`; a click sends
`follow <name>`, `follow self` or `protect <name>` (again to stop) and waits until the field
changes, until one of the three refusals above is read off the terminal's text, or five seconds. Since ARCH.8 part 2
the refusals arrive as `MMapper.Char.Refused` with `action` `follow` or `protect`, and the terminal's text is no
longer needed for them.

**Fights in a room** are not part of this package or of any MMapper one: MUME's own
`Room.Chars` gives each character's `fighting` (a name, another character's id, `you`, or
null), and MMapper relays it verbatim. The room lines `X is here, fighting Y.` are not parsed.

Module `MMapper.Char`. State: replayed to a frontend that connects later as the followers still
bound, without `reply`, with `following`, `leader`, `players` and `protect` as they are; the tracker runs whether or not a frontend is attached. Forgotten, with
nothing sent, when MMapper connects to MUME again and when the character leaves the game (a
rent, a quit, MUME's menu), like `MMapper.Char.Affects`.

Limits: every wording is from the powwow logs of 2005-2006 and none was seen live; what MUME
says when a charm wears off was not found, so a follower whose charm ended silently stays
listed until it is seen to leave or die (a `none-here` reply while entries are `here` is the
hint); `here` is not updated when the player leaves by a way that prints neither an arrival nor
an `ACK!` line (a flee, a teleport); an unlabelled follower can be taken for another creature
of the same name; an `Ok.` to some other command sent just before an `order` can be taken for
the order's; `following`, `players` and `protect` end only on the lines above, so a leader, a
following player or a protected one that quits, rents or dies without such a line stays listed,
and the player's own death changes none of them (unverified what MUME does); `You follow X.`
teaches an NPC leader's name never, since a room's description can read `You follow the trail
up to a hill.`; in the dark (`You now follow someone.`) nothing is recorded; that `Very well,
you concentrate on your own health.` ends all protection rests on one sequence in the logs.

### MMapper.Char.Consider: MUME's verdict on `consider`

The reply to `consider <character>` compares the two sides' level and their attack through the other's defence (MUME's
help: not hit points, special attacks or damage). MUME answers with a sentence comparing the levels and an advice
sentence, either of which may be wrapped over lines:

```
A Dúnadan soldier is at a significantly higher level than you.
You would need a lot of luck, great equipment, powerful spells, and supportive
allies!
```

`MMapper.Char.Consider` (module `MMapper.Char`) is that reply, graded by its advice (`src/parser/CharConsider.cpp`,
`ConsiderReader`; Indemma FEAT.58, FIX.235). MMapper gathers it from the player's `consider` to the advice's last line
or the prompt; a pager pause is no prompt; a whole sentence before the reply that is none of it (someone arriving) is
passed over. A level sentence that came without advice is reported alone at the prompt. Out of a reply, a lone advice
line is still a verdict, without target. An event, never replayed. The answer to `consider <object>` is a block of item
text and is no verdict. "Easy.", "The perfect match!", "A perfect match!", "You would need some luck!" and (live,
2026-10-17) the `allies` sentence are in the user's logs; the other rungs are the classic Diku ladder and were not seen
live. Of the level sentence the logs show "slightly higher", "slightly lower" and (live) "significantly higher".

```json
MMapper.Char.Consider {"grade":8,"level":"significantly-higher","target":"soldier","text":"A Dúnadan soldier is at a significantly higher level than you. You would need a lot of luck, great equipment, powerful spells, and supportive allies!","verdict":"allies"}
MMapper.Char.Consider {"grade":4,"target":"elf","text":"The perfect match!","verdict":"even"}
```

Listed in `Session.State` `packages` as `Char.Consider` (ARCH.8 slice 4): a client that sees it in the list takes the verdict
only from this package and stops gathering the reply from the terminal text (the client's `ExaminePopup.consider_stub()`),
keeping that reading only for an MMapper that does not list it.

| Field | Type | Meaning |
|---|---|---|
| `verdict` | string | `pushover`, `trivial`, `easy`, `fairly-easy`, `even`, `some-luck`, `lot-of-luck`, `great-equipment`, `allies`, `deadly`, `mad`, `hopeless`; `unknown` for an advice sentence not on the ladder yet, or none; always present |
| `grade` | number | the verdict's place on that ladder, 0 first; -1 for `unknown`; always present |
| `text` | string | MUME's reply, colour removed, its lines joined by spaces: the level sentence and the advice, or either alone; always present |
| `level` | string | the level sentence's comparison as a code (`slightly-higher`, `significantly-higher`, `slightly-lower`, `same`); left out when MUME sent none |
| `target` | string | what the player typed after `consider` (`orc`, `2.orc`), when the command went through MMapper; left out when not seen |

### MMapper.Char.Track: hunting tracks and trail

MUME's `track` and `pursue` output: room track listings, empty-room replies, active trail readings, automatic or manual
follows, and trail endings. `MMapper.Char.Track` belongs to module `MMapper.Char` and is an event package: it is never
replayed.

```json
MMapper.Char.Track {"kind":"room","tracks":[{"who":"a big orc","enemy":false,"count":2,"quality":"plain","bloody":true,"dir":"east","from":false,"age":"less than 1 hour"}]}
MMapper.Char.Track {"kind":"none"}
MMapper.Char.Track {"kind":"trail","who":"*Elrond*","enemy":true,"quality":"clear","bloody":false,"dir":"north","from":false,"age":"less than 2 hours"}
MMapper.Char.Track {"kind":"follow","dir":"north","pursued":true}
MMapper.Char.Track {"kind":"end","why":"found","who":"*Elrond*","enemy":true}
```

Listed in `Session.State` `packages` as `Char.Track`. Directions are full lowercase English
words: `north`, `east`, `south`, `west`, `up`, `down`.

| `kind` | Fields | Meaning |
|---|---|---|
| `room` | `tracks`: array of track entries | Result of bare `track` in the current room |
| `none` | none | Bare `track` found no tracks in the current room |
| `trail` | `who`, `enemy`, `quality`, `bloody`, `dir`, `from`, `age` | Active trail reading from `track <target>` or follow-up |
| `follow` | `dir`, `pursued` | Character followed tracks toward `dir` (`pursued` is true for `pursue`/forced follow) |
| `end` | `why`, optional `who`, optional `enemy` | Trail ended; `why` is `found`, `lost`, `cannot`, `stopped`, or `no-trail` |

Track entry fields (in `tracks[]` for `room` and top-level for `trail`):

| Field | Type | Meaning |
|---|---|---|
| `who` | string | Creature or player name as MUME printed it (including `*...*` for enemies) |
| `enemy` | boolean | Whether `who` was marked as an enemy (`*...*`) |
| `count` | integer | Number of prints on `room` entries (`0` means MUME omitted the count with double-space plural `tracks`) |
| `quality` | string | `apparent`, `clear`, `plain`, `vague`, `faint`, or empty string `""` |
| `bloody` | boolean | True when the line included `, bloody` |
| `dir` | string | Lowercase direction: `north`, `east`, `south`, `west`, `up`, or `down` |
| `from` | boolean | True for incoming tracks (`coming from ...`), false for outgoing (`leading ...`) |
| `age` | string | MUME's age clause (for example `less than 1 hour`) |

### MMapper.Char.Whois: what MUME says of a player

MUME's reply to `whois NAME`, read into fields. An event package of module `MMapper.Char`, never replayed, sent once at
the prompt that ends the reply, whether or not the reply went through MUME's pager. It is sent only for a `whois` the
player asked (the reply must begin with the asked name; case and accents do not count) and only when the first sentence
is understood; the terminal text comes as always. The reply's lines are
not sent as `MMapper.Log.Line`; a line that turns out to be no whois, or stands between the pages and is not the reply's
(`You are hungry.`, a tell, a blow), is.

```json
MMapper.Char.Whois {"asked":"bramur","name":"Bramúr","fullname":"Bramúr, Polisher of Unlit Lanterns","title":"Polisher of Unlit Lanterns","level":67,"about":"Beorning Beekeeper","seen":"Is playing from *.example.","text":["He knits socks for crows."],"complete":true}
MMapper.Char.Whois {"asked":"tolmir","name":"Tolmir","fullname":"Tolmir IX","title":"IX","sex":"male","about":"Beorning","level":43,"age":{"years":112,"months":17,"days":40},"height":"nineteen feet one","weight":"twenty-two stone","fellowship":"Tolmir walks the road alone; no fellowship eases their burden.","resets":[{"what":"full reroll","when":"now"}],"text":["He whistles at crows."],"complete":true}
```

Listed in `Session.State` `packages` as `Char.Whois`. `name`, `fullname`, `about`, `text` and `complete` are always
there; every other field is left out when MUME did not say it.

| Field | Type | Meaning |
|---|---|---|
| `asked` | string | the name as the player typed it |
| `name`, `fullname`, `title` | string | the name alone, name and title as MUME wrote them, and the title alone |
| `about` | string | race, or race and class, as MUME wrote it (`Ent`, `Beorning Beekeeper`, `Ent (Gardener)`) |
| `sex` | string | `male`, `female` or `neuter`, in the long form only |
| `level` | integer | read from words or digits |
| `retired` | boolean | true when the first sentence ends in `[Retired]` |
| `seen` | string | the sentence on playing or the last login |
| `age` | object | `years`, `months`, `days`, integers, each only when said; `eleventy-two` is 112 |
| `height`, `weight` | string | in MUME's words |
| `fellowship` | string | the sentence about a fellowship |
| `resets` | array | `{what, when}`: `full reroll`, `limited reroll`, `practice reset`, `age reset`, and when |
| `text` | array of strings | every line not read into a field, in order, as written, indentation kept |
| `complete` | boolean | false when the pager was left before its end |

The sentences on age, build, fellowship and resets are read only in the long form (`X is a male Beorning.`), so far seen
only in answer to `info NAME` at the account menu, which this package does not read; in the
short form everything under the first lines is the player's own description and stays in `text`.

### MMapper.Char.Refused: a command MUME refused

MUME refuses in prose, one sentence per reason, and the sentence seldom names the command. `MMapper.Char.Refused`
(module `MMapper.Char`) is every refusal MMapper reads, in one shape, so that a frontend learns refusals from this
package and never from the terminal's text (ARCH.8 part 2). It comes from three places (`src/parser/CharRefused.cpp`,
`refusalOfLine()`): the table of sentences no other reader takes, a door's refusals taken from the answer paired with
the door command, and the refusals the fight reader reads (`refusedFromCombat()`: `MMapper.Combat.Event` kind
`refused`, and `rescue`, `assist`, `backstab`, `cast` with phase `refused`). A sentence another package also tells
stays there too: those Combat.Events, the follow, protect and order answers of `MMapper.Char.Followers`, a practice
refused (`MMapper.Guild.Practised`); a refusal about a chest is `MMapper.Room.Container` only. One line is never two
`MMapper.Char.Refused`: a ride refused ("Oops! You cannot go there riding!", "You cannot ride there.", "OOPS! You cannot
go there while riding!") is the table's `noride`, with the side, and also `MMapper.Combat.Event` `refused`
`cannot-ride`.

```json
MMapper.Char.Refused {"action":"rest","reason":"fighting","text":"Rest while fighting? Are you MAD?"}
MMapper.Char.Refused {"reason":"afraid","text":"You are too afraid."}
MMapper.Char.Refused {"action":"move","dir":"n","reason":"noride","text":"Oops! You cannot go there riding!"}
MMapper.Char.Refused {"action":"open","dir":"e","reason":"door-locked","text":"It seems to be locked."}
MMapper.Char.Refused {"action":"cast","reason":"mana","text":"Alas, not enough mana flows through you..."}
MMapper.Char.Refused {"reason":"fighting","text":"No way! You are fighting for your life!"}
MMapper.Char.Refused {"action":"follow","reason":"unwilling","target":"An old man","text":"An old man doesn't want you to follow him!"}
```

| Field | Type | Meaning |
|---|---|---|
| `reason` | string | a stable code (below); always present |
| `text` | string | MUME's line, colour and twiddlers removed; always present |
| `action` | string | the frontend's action the sentence belongs to: `move`, `flee`, `rescue`, `assist`, `kill`, `bash`, `kick`, `backstab`, `cast`, `disengage`, `stand`, `rest`, `sleep`, `wake`, `ride`, `lead`, `dismount`, `order`, `camp`, `track`, `time`, `look`, `charge`, `butcher`, `whet`, `open`, `close`, `lock`, `unlock`, `pick`, `follow`, `protect`, `practise`, `shoot`. Left out when the sentence answers several commands ("You are too afraid.", "They aren't here.", "No way! You are fighting for your life!"); a frontend takes it for the answer to the command it sent last |
| `target` | string | who or what the line names, as MUME wrote it (`A pack horse (my)`, `a huge stone giant`, a door's keyword), or the thing missing (`shield`, `knife`, `lance`, `whetstone`, `key`); left out when none |
| `dir` | string | one letter, `n e s w u d`: for a `move`, the oldest move MUME had not answered yet (MMapper's move queue); for a door, the side the command named. Left out when not known |

Reasons: `already` (the state asked for is the state: already standing, resting, asleep, awake, riding, not riding,
already fleeing, already following, already bashed, already fighting, a crossbow already loaded, a door already open,
closed, locked or unlocked), `fighting` (a fight rules it out), `not-fighting`, `position` (sitting, for a cast;
not standing, for a practice), `resting`, `sitting`, `sleeping`, `exhausted`, `helpless` (stunned, incapacitated,
mortally wounded, dead), `slept` (a magical sleep), `self` (a bare rescue by the one attacked), `queued` (MUME keeps
the command: "You will attempt to flee!"), `busy`, `no-target`, `no-space`, `no-line-of-sight`, `melee`,
`victim-gone`, `afraid`, `silenced`, `mana`, `concentration` ("Impossible! You can't concentrate enough."),
`no-skill`, `no-item`, `noride`, `no-control`, `unwilling` (a mount that will not be led, a player who will not be
followed), `sent-away` (a leader who sends the follower away), `loop` (a follow that would make a loop), `not-grouped`
(protect someone outside the group), `riding`, `guarded`, the move refusals of `MMapper.Combat.Event` under their
own names (`mount-exhausted`, `mount-refuses`, `thrown`, `door-closed`, `no-exit`, `climb`, `climb-failed`, `swim`,
`swim-failed`, `deep-water`, `ice`, `boat`), `door-moving`, `door-iced`, `door-blocked`, `door-locked`, `door-heavy`
(too heavy to bash down), `dark`, `water`, `not-here`, `unknown`. A frontend treats a code it does not know as
`unknown`. The list is MMapper's `refusedReasons()`, which its tests pin.

An event: sent once, to the frontends subscribed to `MMapper.Char`, and never replayed. The table's sentences are from
the powwow logs of 2005-2006 and matched whole; none was seen live. MMapper's test `charRefusedEveryRefusalTest` feeds
every refusal line of Indemma's `data/ui/action_rules.json` and asserts its package.

### MMapper.Room.Event: something happening in the room that is not a fight

Since FEAT.522 (2026-12-05; module `MMapper.Room`, an event, not replayed). Read off one line of
MUME's text, as `MMapper.Combat.Event` is (indemma-libs `mumetext/RoomEvents.*`); the lines and
their evidence are in indemma-knowledge `readings/spell-effects-2026-12-05/catalogue.md`.

```json
{"kind": "travel", "phase": "portal", "detail": "up", "target": "tzadyeomoo",
 "text": "There is a portal up, leading to 'tzadyeomoo'."}
```

`actor` and `target` name people as `MMapper.Combat.Event` does (`you` for the player, the group
label off); `actor`, `target` and `detail` are left out where the line says nothing for them.

| `kind` | `phase` | Lines | Fields |
|---|---|---|---|
| `travel` | `portal-open` | A shimmering portal appears, giving hints about the other side of it. (older: A shimmering wall of colours has appeared floating above the ground, ...) | none |
| `travel` | `portal` | There is a portal up, leading to 'key'. / There is a portal here, leading to 'key'. / There is a portal here. | `detail` the exit (none for "here"), `target` the key |
| `travel` | `portal-sense` | You sense a portal leading here [from 'key']. | `target` the key |
| `travel` | `depart` / `arrive` | X slowly fades out of / into existence. (`detail` `fade`, a teleport) / X suddenly disappears. / X suddenly appears. (`detail` `sudden`, a summon or other magic) | `actor` X |
| `travel` | `summoned` / `transferred` | X has summoned you! / X has transferred you! (or ".") | `actor` X, `target` `you` |
| `travel` | `recalled` | Your vision is troubled and you feel disoriented. | none |
| `create` | `mushroom` | A magic mushroom suddenly appears. / X magically creates a mushroom. | `detail` `magic mushroom`, `actor` X where named |
| `stealth` | `sneak-move` / `sneak-arrive` | X leaves west sneaking. / X has arrived from the north sneaking. (from above, below: `up`, `down`) | `actor`, `detail` the direction |
| `stealth` | `hide-leave` | X leaves his hiding place. / You leave your hiding place. | `actor` |
| `ward` | `thinner` | Your icy ring feels thinner than before. (the wearer only) | `actor` `you`, `detail` `icy ring` |
| `ward` | `shatter` | X's icy ring shatters. / Your icy ring shatters. (the room sees it) | `actor`, `detail` `icy ring` |

The mushroom is tested before any "suddenly appears", so "A magic mushroom suddenly appears." is
never an arrival. MUME shows no new room for it: MMapper adds "A magic mushroom lies here." to the
room's objects and publishes `MMapper.Room.Contents` at the next prompt with `entered` false; the
next room display says what is really there. "X suddenly falls twisting to the ground and, while
falling, suddenly disappears." is a fall room, not magic, and is no event. No closing line of a
portal is known. Only the wearer is told of an icy ring wearing thin; middle stages, if MUME has
any, are not in the logs.

A campfire is no `MMapper.Room.Event`, but changes the room's objects the same way, `entered` false:
"You finish gathering the wood into a pile and set it on fire." / "X finishes gathering the wood into
a pile and sets it on fire." lists "A small campfire burns here, its low flames giving off only a
little light." (`name` and `keyword` `campfire`), or relights the small campfire already listed; "You
cover a campfire." / "X covers a campfire." turns a burning one into "... its embers barely giving off
any light."; "A campfire slowly decays into dust." and "The small campfire flickers and diminishes into
ashes." take it off the list. Nothing is added in a room the last display could not show.

### Watched rooms (watch room)

Since FEAT.522: while watch room is up, MUME puts the watched room's lines among the player's own,
each with `[name] ` before it (the name given to `cast 'watch room' <key> [name]`, else the key).
MMapper tells them apart once, before any reader of the player's room: a name is known from the
player's `cast 'watch room'` command, or any name between the spell's "You feel aware of this
place." and its end. Such a line still goes to `MMapper.Terminal.Output` as it came, and to the Log
(`MMapper.Log.Line`, route `watch`, field `watch` the name, `plain` without the prefix, tag
`watch`, priority 2 whatever the rules say), and to nothing else: no door, heal, blow, move
element or other package is made of it. "[name] Your awareness decreases." ends that name and is
the player's own `affect` `down` `watch room`. A line MMapper did not learn the name of (MMapper
started while the spell was already up) is read as before.

### MMapper.Room.HandRaised: a player in the room asks to be grouped

Added 2026-10-15 (Indemma FEAT.42). MUME's `raise` social is how a player asks a leader to group them: "Tipp raises his
hand." (storage/logs-survey; the user's powwow `pow/group.pow`, `#action >+group ^$1 raises $2 hand`). MMapper reads
the line (CharFollowers.cpp, `parseHandRaised()`, matched whole after the twiddlers) and sends an event, not replayed:

```text
MMapper.Room.HandRaised {"keyword":"Tipp","name":"Tipp","text":"Tipp raises his hand."}
```

- `name`: who, as the line names them; `keyword`: the first run of letters of the name, the word `group` takes
  ("Misfit" for "-Misfit the Mountain Troll- raises his hand."); `text`: the line, colour removed.
- Not sent for a name with an article (an NPC) or an enemy's `*an Orc*`, who cannot be grouped, nor for the player's
  own "You raise your hand.".
- Not sent when the name holds a `>`: a prompt run into the line without a GO-AHEAD ("!O cSW HP:Fine>Tipp raises his
  hand.", seen in MUME logs) would give a wrong keyword, and taking the text after the `>` would let an emote ("Bar
  >Tipp raises his hand.") ask for someone else. A missed hand costs one typed `group` (decided by Fable, 2026-11-12).
- Indemma shows a small "group" button beside that figure (GroupAsks); only the player's click sends `group <keyword>`.

### MMapper.Room.Door: the doors of the current room

GMCP `Room.Info` and `Room.UpdateExits` say which exits have a door and whether it is closed or broken. They do not
say that a door is locked, covered with ice or held by a spell; MUME says that in prose, mostly in answer to a
command and without naming the door. `RoomDoorTracker` (`src/parser/RoomDoors.cpp`) puts the two together and
publishes the doors of the room the character stands in, whole at each change:

```json
MMapper.Room.Door {"doors":[{"dir":"w","name":"door","since":1790000010,"state":"iced"}],"room":5988992}
MMapper.Room.Door {"doors":[{"dir":"e","since":1790000030,"state":"closed"},
                            {"name":"trapdoor","since":1790000031,"state":"broken"}],"room":12925987}
MMapper.Room.Door {"doors":[],"room":77}
```

| Field | Type | Meaning |
|---|---|---|
| `room` | number | MUME's id of the room (`Room.Info` `id`); left out when MUME gave none |
| `doors` | array | always present; those with a side first, in the order n e s w u d, then the others as they became known |
| `dir` | string | one letter; left out when no line or command gave the side |
| `name` | string | the door's keyword, lowercase; left out when MUME has not shown it (below) |
| `state` | string | `open`; `closed` (shut, not known to be locked); `locked`; `iced` (a layer of ice keeps a hand from it); `blocked` (will not open: a block door spell, or "That's impossible, I'm afraid."); `broken` (bashed in or broken by a spell: an exit with no door to shut); `molten` (the ice has melted; the door under it is most likely shut); `unknown` (something was done to it and the lines do not say what it is now) |
| `since` | number | unix seconds (MMapper's clock) at which the state last changed |

What is read: `Room.Info` and `Room.UpdateExits` (an exit's `name`, the flags `closed` and `broken`, `false` for an
exit taken away); the marks of the exits line (`[north]` closed, `(north)` open, `#north#` broken); MUME's answers
to the player's `open`, `close`, `lock`, `unlock` and `pick` at a door, paired with the command ("Ok.", "*click*",
"It seems to be locked.", "It's already open!", "That's impossible, I'm afraid." ...); and the lines that tell of a
door by themselves: "The X seems to be closed." (with the side of the move it refused), "The X is open." / "The X is
closed." after a look at a side, "The X is opened / closed from the other side.", "The X closes quietly.", "N opens /
closes / unlocks / locks the X.", "The X gave away under the pressure." (`broken`), "The X is filled with a bright
light." (`broken`), "The exit east seems to blur for a while." and "The X seems to blur for a while." (`blocked`;
`unknown` when a rock's explosion came just before), "The will blocking the X resisted your spell." (`blocked`), and
the Unqalome ice: "The door slams shut, and a thick layer of ice covers it.", "A thick layer of ice covers the
door.", "The ice layer is too thick and prevents you from reaching it.", "You aim your spell at the ice layer.",
"Some of the ice melts down." (`iced`) and "The ice layer is completely molten!" (`molten`).

A plain "closed" from MUME (the flag, the mark, "It's already closed!") does not replace `locked`, `iced`, `blocked`
or `molten`; open and broken always replace what was there. A line that names no door goes to the only iced door,
else the door the player's last door command aimed at, else the room's only door, else an entry with neither `dir`
nor `name`.

**Hidden doors.** MUME forbids actions "that automatically inform your client about the names of hidden doors"
(news of 25 July 2006). The tracker has no access to MMapper's map. A `name` is sent only when MUME itself sent it
to the player in this room on this visit (as an exit's `name` in `Room.Info` or `Room.UpdateExits`, or in a line), or
when the player typed it in a door command and MUME's answer was about that door (not "You don't see any icewall
there."). The word `exit` is never a name, a typed word never replaces a name MUME gave, and everything is forgotten
when the room changes, the typed name too.

State: sent when the doors changed, replayed as last sent, forgotten when the character leaves the game. Another
room (another `Room.Info` `id`) starts empty; a door-less room after a room with doors is one message with an empty
`doors`, and door-less rooms in a row send nothing. It is published when MUME's `Room.Info` arrives, which may be
before the `MMapper.Map.Position` of the same room: `room` says which room it is.

Not seen live. Unverified: that "That's impossible, I'm afraid." always means a blocked door; that a door that gave
way or was filled with light is what GMCP flags `broken`; what a rock's blur leaves; whether `Room.Info` names a
secret door before the player found it.

There should be **no renderer-specific package** such as `Godot.*`.

---

## 15. FrontendHub inside MMapper

> **As built (note added 2026-09-29).** Sections 15 to 19 are the original design and plan, kept
> as written; their phases carry no done marks. No `FrontendHub`, `WebSocketFrontendServer` or
> `MapperFrontendAdapter` exists. What was built is in MMapper's `src/frontend/`:
> `FrontendServer` (the WebSocket endpoint: sessions, the driving slot, publishing, fed by
> `GameObserver`, which carries MMapper's parser and map signals, `src/observer/gameobserver.h`),
> `FrontendSession` (attaches a driving frontend to the downstream session through a
> VirtualSocket pair, as the built-in client joins), `FrontendSubscriptions` (one frontend's
> `Core.Supports` modules), `FrontendReplayCache` (the state replayed to a frontend that connects
> mid-session), `FrontendMessages` (the builders of the `MMapper.*` packages) and
> `FrontendMapIdentity` (the map identity of `MMapper.Session.State`). `mainwindow.cpp` creates
> the server. The tests are `tests/TestFrontend.cpp`. The map request/response work of phases 7-9
> (room query, region query, map invalidation) is not built.

Introduce a semantic publishing component conceptually similar to:

```cpp
class FrontendHub : public QObject {
    Q_OBJECT

public:
    void publish(const GmcpMessage &message);
    void publishTerminal(QStringView text);

signals:
    void inputCommandReceived(QString command);
    void requestReceived(const GmcpMessage &request);
};
```

The exact design should follow project conventions.

Responsibilities:

- maintain connected frontend sessions,
- track package subscriptions,
- serialize/deserialize GMCP-style WebSocket messages,
- relay semantic messages,
- replay cached state where appropriate,
- route frontend requests into MMapper services,
- enforce connection/security configuration.

It should **not** own the map, path machine, game connection or parser logic.

---

## 16. Separate semantic model from WebSocket server

Avoid putting MMapper logic directly into `QWebSocketServer` callbacks.

Prefer layers like:

```text
Frontend services / adapters
            |
       FrontendHub
            |
   GmcpMessage model
            |
   WebSocketFrontendTransport
            |
      QWebSocketServer
```

This makes a later in-process or child-process transport possible without changing game semantics.

Possible interfaces:

```cpp
class FrontendTransport {
public:
    virtual ~FrontendTransport() = default;
    virtual void send(const GmcpMessage &) = 0;
};
```

Do not over-engineer the first patch; the important part is to prevent WebSocket framing from becoming the application API.

---

## 17. Integration points to locate in the existing repository

Before coding, inspect the current codebase and identify the actual owners of these responsibilities.

Do **not** create parallel implementations before finding them.

The implementation agent should locate:

1. Upstream MUME connection abstraction(s).
2. Current Telnet protocol processor.
3. MCCP handling.
4. GMCP parse/dispatch code.
5. `MUME.Client` GMCP handling.
6. Group GMCP handling.
7. The rewritten proxy/client-server pipeline introduced around 25.06.
8. Existing WebSocket upstream support.
9. The exact stream sent to an external proxy client after Telnet processing.
10. The exact stream displayed by the integrated client.
11. The common path used to send a user command toward MUME.
12. Current room / path-machine state owner.
13. `World` / room access APIs.
14. Signals emitted when the current room changes.
15. Signals emitted after map mutations.
16. Existing serialization helpers for room IDs, directions, flags and terrain.
17. Existing unit/integration test infrastructure around parser, network and map code.

Search terms likely to be useful:

```text
GMCP
MUME.Client
Group
Telnet
MCCP
Proxy
WebSocket
QWebSocket
clientToServer
serverToClient
World
RoomId
MapId
PathMachine
```

Use real current class names in the implementation. Do not force the illustrative names in this document onto the codebase.

---

## 18. Implementation plan for Codex / Claude

### Phase 0 — repository reconnaissance

Produce a short implementation note before modifying code.

It should identify:

- the upstream connection path,
- server-to-client terminal path,
- client-to-server command path,
- GMCP dispatch point,
- current-room event source,
- map read APIs,
- map mutation notifications,
- relevant CMake targets and Qt modules,
- WASM conditional compilation patterns.

Also identify whether Qt WebSockets is already a linked dependency due to MUME WebSocket upstream support.

**Deliverable:** `docs/frontend-protocol-implementation-notes.md` or equivalent developer notes.

### Phase 1 — message model and codec

Add a minimal structured type for a GMCP-style message if an equivalent does not already exist.

Requirements:

- package name,
- optional JSON payload,
- parser for `Package.Name <json>`,
- serializer back to the same form,
- strict enough to reject malformed frontend input cleanly,
- no dependency on UI classes.

Reuse existing GMCP parsing utilities if possible.

Tests:

- package without payload,
- object payload,
- array payload,
- primitive JSON if GMCP code allows it,
- Unicode,
- malformed JSON,
- whitespace behavior.

### Phase 2 — local WebSocket frontend server

Implement a small native-only server component.

Configuration for early development may be command-line only, e.g. conceptually:

```text
--frontend-ws 127.0.0.1:4243
```

Requirements:

- bind loopback only by default,
- reject unsupported/malformed messages without crashing,
- handle connect/disconnect cleanly,
- receive `Core.Hello`,
- receive `Core.Supports.Set`,
- maintain subscriptions,
- expose received messages to `FrontendHub`,
- send published messages to subscribed clients.

Do not expose on `0.0.0.0` by default.

For WASM, omit/disable the listener cleanly.

### Phase 3 — terminal output bridge

Mirror the clean downstream terminal stream into:

```text
MMapper.Terminal.Output
```

Acceptance test:

- run MMapper against MUME or a replay/fake connection,
- connect a tiny WebSocket test client,
- terminal output seen by the normal client and frontend should correspond,
- no Telnet negotiation bytes should appear in the frontend terminal message,
- GMCP subnegotiation must not leak into terminal text.

### Phase 4 — command input bridge

Handle:

```text
MMapper.Input.Command {"text":"..."}
```

Route the command through the normal existing input path.

Acceptance test:

- send `look`,
- MUME receives the normal command,
- mapper/parser hooks still observe the command as they do for the integrated client,
- response returns through `MMapper.Terminal.Output`.

### Phase 5 — GMCP downstream relay

At the central GMCP dispatch point, publish server GMCP to frontend subscribers.

Requirements:

- preserve package name,
- preserve JSON meaning,
- do not wrap or rename existing packages,
- keep existing internal consumers unchanged,
- cache clearly stateful packages where appropriate for initial replay.

Do not guess which packages are safe to cache. Start with the ones already represented as persistent state inside MMapper.

### Phase 6 — mapper position

Expose current mapper position as:

```text
MMapper.Map.Position
```

Use the current canonical path-machine/current-room state.

Include server Map ID when known.

Emit after actual MMapper position changes, not merely after a movement command was typed.

### Phase 7 — room query

Implement:

```text
MMapper.Map.Room.Request
MMapper.Map.Room
```

Return a renderer-neutral room description.

Minimum fields:

- local room ID,
- server Map ID if present,
- terrain,
- area if cheaply available,
- exits and destination IDs,
- classic MMapper x/y/z coordinates as an explicitly named layout.

Add other metadata only when it is already stable in the current world model and useful to a client.

Do not expose raw C++ enum integers unless they are explicitly standardized by the protocol. Use stable strings or documented protocol values.

### Phase 8 — region query

Implement graph-neighborhood retrieval.

Start with breadth-first traversal by exit graph depth.

Request:

```text
MMapper.Map.Region.Request
```

Response:

```text
MMapper.Map.Region
```

Requirements:

- configurable depth,
- sane maximum depth / room count,
- cycle-safe traversal,
- deterministic serialization order where practical for testability,
- no assumption that coordinates are contiguous.

### Phase 9 — map invalidation

Hook into existing map-change notifications and publish a coarse:

```text
MMapper.Map.Changed
```

Initially it is acceptable to tell the frontend to refresh a set of affected rooms.

Do not build a complicated map delta language yet.

### Phase 10 — state replay on frontend connect

After `Core.Supports.Set`, provide current known state for supported stateful packages.

At minimum:

- session state,
- current mapper position,
- cached relevant GMCP state.

Do not automatically transmit the entire world map.

### Phase 11 — headless viability cleanup

Only after the protocol works with the regular application, inspect which dependencies prevent running the backend without the main UI.

The goal is not necessarily to deliver headless mode in the same PR.

Document the smallest follow-up required for something conceptually like:

```text
mmapper --headless --frontend-ws 127.0.0.1:4243
```

This is useful for bundling MMapper behind a Godot desktop application later.

---

## 19. Suggested code organization

Use the existing project structure and naming conventions, but conceptually keep these responsibilities separate:

```text
frontend/
  GmcpMessage / codec
  FrontendHub
  WebSocketFrontendServer
  FrontendSession
  MapperFrontendAdapter
```

`MapperFrontendAdapter` here means the adapter from mapper state/services to frontend messages; it must not refer to Godot.

An alternative is to place the components in the current network/client namespace if that fits the repository better.

The architectural requirement is more important than the directory name.

---

## 20. Threading

Respect current MMapper thread ownership.

The frontend server must not read mutable `World` structures from an arbitrary WebSocket callback thread if the current model expects access on another thread.

Prefer:

- Qt queued signals,
- immutable snapshots already used by current rendering/asynchronous tasks,
- or a request marshalled onto the correct owner thread.

The implementation agent should first determine current thread guarantees around `World` and parser state.

Do not add coarse global locking around the whole map just for the frontend feature.

---

## 21. Security

The first implementation is intended for a trusted local frontend.

Therefore:

1. Bind to loopback only by default.
2. Do not silently expose the command API to the LAN.
3. Treat every frontend with command permission as equivalent to keyboard access to the MUME session.
4. Validate message sizes.
5. Put reasonable limits on map region requests.
6. Do not send stored passwords or keychain contents through the protocol.
7. Reject browser origins / remote binds appropriately if remote mode is introduced.

A future explicit remote mode should add authentication and preferably TLS/reverse-proxy guidance.

Do not block the local POC on designing Internet-grade authentication.

---

## 22. Protocol versioning

Use GMCP package versions through `Core.Supports.*` rather than adding a global version to every message.

Example:

```text
"MMapper.Map 1"
"MMapper.Terminal 1"
```

Compatibility rules:

- adding optional JSON fields is backward compatible,
- clients must ignore unknown fields,
- removing/renaming fields requires a package version increment,
- changing field meaning requires a package version increment,
- existing MUME GMCP packages keep their own server-defined semantics.

---

## 23. Error handling

Prefer protocol errors over disconnect for normal bad requests.

Suggested generic package:

```text
MMapper.Error {
  "requestId":"r17",
  "code":"invalid-room",
  "message":"Unknown room id 123"
}
```

Do not include stack traces or internal object addresses.

Malformed framing / abusive message sizes may close the connection.

As implemented, the package is `MMapper.Session.Error` (module `MMapper.Session`), with a
`code` and a human-readable `message` and no `requestId`, since no request/response package
exists yet:

```text
MMapper.Session.Error {"code":"read-only","message":"Another client owns the session; this connection may only observe it"}
```

| `code` | Sent when |
|---|---|
| `malformed` | the frame names no package |
| `invalid-supports` | a `Core.Supports.Set`, `.Add` or `.Remove` payload is missing or is not an array. Entries in the array that are not strings, or that cannot be read as `Module version`, are skipped without an error and the rest are applied |
| `unsupported` | the package is not one a frontend may send: anything but `Core.Hello`, `Core.Supports.*` and `MMapper.Input.Command` |
| `read-only` | an observing frontend sent `MMapper.Input.Command` (section 11) |
| `invalid-command` | `MMapper.Input.Command` has no object payload, or no `text` string in it |

Like every package, an error only reaches a frontend subscribed to its module, so a frontend
that wants to see its mistakes subscribes to `MMapper.Session`. The connection is closed only
for a frame larger than 64 KiB.

---

### `invalid-trade` (2026-09-30)

| `code` | Sent when |
|---|---|
| `invalid-trade` | an `MMapper.Trade.Request` or `.Cancel` has no object payload, or no non-empty `id` string (at most 128 characters) in it |

`unsupported` no longer covers `MMapper.Trade.Request` and `MMapper.Trade.Cancel`, which a
frontend may send.

### `invalid-quiet` and `invalid-filter` (2026-10-02)

| `code` | Sent when |
|---|---|
| `invalid-quiet` | an `MMapper.Input.Quiet` has no object payload, or no non-empty `id` string (at most 128 characters) in it |
| `invalid-filter` | an `MMapper.Terminal.Filter` has no object payload, or a known key in it is not a boolean |

`unsupported` no longer covers `MMapper.Input.Quiet`, which the driving frontend may send, nor
`MMapper.Terminal.Filter`, which any frontend may send.

### `unknown-command` (2026-12-22)

| `code` | Sent when |
|---|---|
| `unknown-command` | an `MMapper.Command.Drop` names no line that is in the list (section 38) |

An observing frontend's `MMapper.Command.Drop` is answered with `read-only`.

## 24. Logging and developer diagnostics

Add a debug category that can log:

```text
frontend RX: Core.Hello ...
frontend RX: MMapper.Map.Region.Request ...
frontend TX: MMapper.Map.Region ...
```

Avoid logging sensitive login/password content from `MMapper.Input.Command`.

A useful optional development feature later would be a GMCP/session recording that can replay the frontend event stream without connecting to MUME. This is not required for v1 but the protocol should make it easy.

---

## 25. Test strategy

### Unit tests

- GMCP-style codec.
- subscription matching.
- room serialization.
- graph-region traversal.
- unknown room handling.
- Unicode payloads.
- protocol size limits.

### Integration tests

Use an existing fake/replay connection infrastructure if available.

Test:

1. frontend connects,
2. sends hello/supports,
3. receives session state,
4. receives terminal text,
5. receives relayed GMCP,
6. sends `look`,
7. upstream command path is invoked,
8. current-room update emits `MMapper.Map.Position`,
9. region request returns the expected graph.

### Regression requirements

Existing behavior must remain unchanged when the frontend server is disabled:

- external Telnet client proxy mode,
- integrated client,
- GMCP group manager,
- remote editing,
- native desktop map,
- WASM build.

---

## 26. Acceptance criteria for the first useful POC

The POC is complete when all of the following are true:

1. MMapper runs normally with the frontend endpoint enabled.
2. A trivial external WebSocket client can connect.
3. The client receives playable terminal output.
4. The client can send `look`, movement commands and arbitrary normal MUME commands.
5. Existing MUME GMCP packages can be observed downstream without being renamed.
6. The client receives the current mapped room ID / Map ID.
7. The client can request the current room and a nearby graph region.
8. Room data includes classic mapper coordinates but the protocol documents them as a layout rather than canonical physical geometry.
9. Existing MMapper UI/proxy functionality still works.
10. No Godot-specific code exists inside MMapper.

At that point a Godot client can be built almost entirely as a presentation layer.

As built (2026-09-29): criterion 7 and integration test 9 of section 25 are not met, since the
room and region requests are not implemented; criterion 8 holds only for the current room, whose
`MMapper.Map.Position` carries its `layout` as an `mmapper-grid`. Indemma went ahead without them: it reads
the map from MMapper's XML export and checks it against `MMapper.Session.State`'s map identity and
`MMapper.Map.Position`'s fingerprint. Since 2026-11-29 (ADR 0169) it does neither: the baked map is Indemma's own,
and a position names its room by `serverId` alone.

---

## 27. Expected Godot consumer model (informative only)

Godot implementation is not part of this specification, but the intended usage validates the API shape.

A Godot client would roughly do:

```text
connect WebSocket
     |
Core.Hello / Core.Supports.Set
     |
     +--> terminal -> console widget
     |
     +--> Char/Group/MUME GMCP -> HUD/state
     |
     +--> MMapper.Map.Position -> current render focus
     |
     +--> MMapper.Map.Region -> local room graph
     |
     +--> local 3D embedding / asset placement
```

Input:

```text
keyboard / aliases / clickable UI
           |
           v
MMapper.Input.Command
           |
           v
        MMapper
           |
           v
          MUME
```

The 3D renderer may keep an independent visual layout keyed by stable room identity.

For example:

```text
room 4711 -> MMapper grid (100, 50, 2)
          -> 3D visual transform (4.7, 0.0, -2.1)
```

There is no requirement for those spaces to be identical.

---

## 28. Why this boundary also helps a future web client

A browser application can use the same semantic contract:

```text
HTML / terminal / Babylon.js
             |
          WebSocket
             |
         backend
```

Initially the backend may be native MMapper.

Later a Go or other backend could implement the same downstream contract if desired. Because the majority of game semantic messages are real GMCP packages rather than MMapper-specific translations, migration cost is reduced.

The renderer and the session backend become independent choices.

---

## 29. Why this boundary also helps an eventual MMapper-native 3D renderer

If a native OpenGL 3D renderer is later implemented directly inside MMapper, it should consume the **same conceptual state/events** internally, even if it does not literally go through a WebSocket.

This encourages a useful separation:

```text
MMapper Core
   |
   +--> Qt 2D renderer
   +--> native 3D renderer
   +--> external FrontendHub
```

The protocol work is therefore not wasted if the final renderer returns to C++/OpenGL.

---

## 30. Possible future evolution toward MUME

This design intentionally avoids treating MMapper as the permanent owner of all semantic data.

Today:

```text
MUME text/GMCP
      |
   MMapper
   parses + enriches + maps
      |
   frontend
```

A future MUME version might expose more structured packages:

```text
MUME richer GMCP
      |
   MMapper becomes thinner
      |
   frontend unchanged for those packages
```

Or, for some clients:

```text
MUME richer GMCP
      |
   frontend directly
```

MMapper will still have legitimate local responsibilities such as custom maps, notes, layout, pathfinding and offline/world editing. The point is not to remove MMapper, but to avoid coupling a new frontend to information that could naturally become server-provided later.

When designing new semantic packages, prefer concepts that the game could plausibly define, and isolate genuinely local mapper concepts under `MMapper.*`.

---

## 31. Open design questions for the MMapper maintainer

These should be resolved after inspecting current code rather than guessed by the frontend prototype:

1. What is the best existing insertion point for commands from the integrated client?
2. Is there already a canonical internal representation of a GMCP package that can be reused directly?
3. Which incoming GMCP packages are considered stateful and safe to replay?
4. Is there already an observer/event boundary around the path machine/current room?
5. What map snapshot API is safest with the current Copy-on-Write world model?
6. Should region depth traverse all exits or exclude selected special/random exits by default?
7. Is a server Map ID sufficiently stable to expose as the preferred cross-installation identity when present?
8. Which current mapper-only parsed values are good candidates for future MUME GMCP additions?
9. Should the frontend endpoint live in the existing proxy subsystem or as a sibling service?
10. How much work remains to make the core runnable without constructing the main Qt UI?

None of these questions blocks the basic architecture.

---

## 32. Recommended first PR scope

Keep the first change reviewable.

A good first PR may contain only:

1. frontend GMCP-style message codec,
2. local WebSocket server,
3. `Core.Hello` / `Core.Supports.Set`,
4. `MMapper.Terminal.Output`,
5. `MMapper.Input.Command`,
6. relay of existing MUME GMCP messages,
7. `MMapper.Map.Position`,
8. tests.

Then add map room/region queries in a second PR.

This already proves the backend/frontend separation without forcing map serialization design into the networking patch.

---

## 33. Final design rule

When deciding where a piece of logic belongs, use this test:

> Does this code understand MUME/session/map semantics, or does it only decide how those semantics are presented to the player?

If it understands MUME protocol, room matching, graph topology, map state or pathfinding, it probably belongs in MMapper/core.

If it decides how a forest looks, how a room animates, how lighting changes, whether a level fades out, how a HUD is arranged, or how the camera moves, it belongs in the frontend.

The frontend should be free to replace MMapper's visual representation without needing to replace MMapper's knowledge of the game.

---

## References / current context

- MMapper repository: https://github.com/MUME/MMapper
- MMapper documentation: https://docs.mume.org/MMapper/
- MMapper 25.06 release notes: GMCP-based parser/group-manager modernization, `MUME.Client` remote editing, rewritten proxy pipeline and WebSocket upstream support.
- MMapper 26.04 release notes: WebAssembly/WebGL2 client and further graphics/client refactoring.
- MUME April 2025 game news: introduction of GMCP `Group` and `MUME.Client` modules.
- GMCP is used here as a semantic/message-model convention; the downstream WebSocket transport does not include Telnet GMCP negotiation bytes.

## 34. Trade, guilds and viewed texts

Added 2026-09-30 with MMapper d9d627fd (`src/parser/TradeLines.*`, `src/frontend/TradeMessages.*`,
`src/frontend/TradeOperations.*`). The design is in Indemma's `docs/current/session-and-protocol.md`, "Shops and guilds"; the MUME evidence in `git show docs-archive-d6:docs/shops-and-guilds.md`.

### 34.1 MUME's pager

MUME's pager line, `*** Return: continue, b: back, r: redisplay, q: quit (73%) ***` (also `b: back
one page`, `q:quit`, and `, >: bottom` before the percentage), has no newline and comes on a GA, so
the telnet line filter hands it to the parser as a prompt. MMapper recognises it by its words and
treats it as no prompt:

- A GA chunk whose whole text (colour removed) is the pager line is a **pager**; every other GA
  chunk is the **real prompt**. Twiddlers (backspace chunks) are neither, as before.
- A pager keeps every open reply open (the item listings, `stat`/`info`, the trade tables), does not
  finish `MMapper.Char.Command` outcomes, does not end a container reply, does not count as the
  prompt that tells the player's spell went off, and does not replace the last prompt MMapper
  repeats after its own messages. Should MUME wrap it in `<prompt>` tags (not seen), the container
  and cast readers ignore that prompt element too; the room state machine's move on `</prompt>` is
  not guarded (a pager inside a room display is not expected).
- Without a GA the pager arrives glued to the front of the next line; MMapper takes it off that
  line before any reader sees the line (a carriage return and spaces wiping it are taken off with
  it; otherwise the one space after the closing stars).
- The first line sent to MUME after a pager is the pager's answer, whoever sent it (Return, `q`,
  `b`, `r`, or anything else), and is not counted as a command by any tracker: the item command
  tracker's per-prompt count, the container tracker and the trade readers' own command queue.
- Every pager line is published internally as `GameObserver::sig2_pager {percent, text}` (no
  package of its own; package B's runner uses it), and every real prompt as `sig2_realPrompt`,
  emitted after every reader of that prompt has published what it completed.

The terminal output is unchanged: the pager still reaches the terminal and
`MMapper.Terminal.Output` as a chunk with `goAhead: true`. The one exception is the pager of a
quiet command's reply (section 36), which is kept out of both and which MMapper answers.
`sig2_pager` says which it was (`hidden`).

Unverified live: whether MUME sends a GA after the pager (the logs cannot show it; both cases are
handled), and whether it wraps it in any XML.

### 34.2 Money

Every amount is sent twice: as copper (`...Copper`, a JSON number) at 1 gold = 20 silver = 2,000
copper (help `coins.txt`; a silver is 100 copper), and as MUME's words (`...Text`). The reader takes
digits (`1,000`) and number words (`forty-seven`, `one hundred and five`, `a`), `gold`/`silver`/
`copper` and the elven `lauren`/`celeb`/`busc`, the short `1g 2s 5c`, `coins`/`coin`/`pennies`/
`penny`, and joins with `,`, `and` or nothing: `4 gold 17 silver`, `two gold and 11 silver`,
`fifteen gold, eleven silver, and forty-seven copper`, `12 gold coins, 5 silver pennies, and 94
copper pennies`. Inside a tell the first amount is taken. A figure that is no amount is left out.

### 34.3 Packages

All are built from MUME's replies whoever asked (the player, an alias, MMapper's trade runner),
left in the terminal as they are (unless the command was a quiet one, section 36: the readers read its reply all
the same). Field names are camelCase; an unstated optional figure is left
out, never sent as zero; `text` is always the reply as MUME wrote it (colour removed), one line per
line. A reply opens on its first line, lets up to eight foreign lines through (someone arriving, a
tell), and closes at its blank line, at the start of another reply, or at the real prompt.

A blank line right after MUME's pager does not close a shop list or a practice table: it is
what MUME puts before something else it says while the pager waits, and the next page goes on
with the table.

The tables and the deals are **published at the real prompt** that ends them (before
`sig2_realPrompt`), since only then is it known whether the pager cut them: `paged` is true when a
pager came while the table was open, and `complete` is false when no line of the table came after
the last pager before the prompt (the pager was quit). A practised line is published at once, an
inn quote once its "You have enough money" line has come (a `rent` can end the session before the
next prompt), or at the prompt without it.

#### `MMapper.Shop.List` (module `MMapper.Shop`), event, not replayed

MUME's reply to `list [filter]` (seen 2005-2006 only; no 2013-2026 log has one):

```
You can buy:

 470. forty-one blood-encrusted helms (flawless, new) up to 4 gold 17 silver.
-----
 636. thirty-two reinforced leather helms (flawless, new) up to 4 silver 41 copper.
```

| Field | Type | Meaning |
|---|---|---|
| `keeper` | string | always empty: the list does not name the keeper |
| `query` | string | the words after `list`/`li`/`lis` in the command this reply answers, oldest unanswered first; empty for a bare `list` or when none was seen going out |
| `rows` | array | one per row, below |
| `empty` | bool | true for `There are no such things for sale.` (then `rows` is empty) |
| `paged`, `complete` | bool | see above |
| `text` | string | the reply |

Each row: `number` (the stock number), `count` (words or digits; 1 for `a`/`an` or no count),
`name` (MUME's, plural when count > 1), `singular` (made by English rules, with a table of
irregular plurals, from the last word before any ` of `: `pairs of boots` gives `pair of boots`;
a best guess, MUME never prints it in the list), `condition` and `age` (the bracket's two words,
empty when there is no bracket), `priceCopper` (left out when the words are no amount) and
`priceText` (the "up to" ceiling, not a fixed price), `group` (how many `-----` came above the row;
its meaning is not known).

```json
MMapper.Shop.List {"complete":true,"empty":false,"keeper":"","paged":false,"query":"helm",
 "rows":[{"age":"new","condition":"flawless","count":41,"group":0,"name":"blood-encrusted helms",
 "number":470,"priceCopper":9700,"priceText":"4 gold 17 silver","singular":"blood-encrusted helm"}],
 "text":"You can buy:\n\n 470. forty-one ..."}
```

Not read yet (never seen): the itemized `list <number>` (the design's `pieces`), which comes out
as an ordinary list if its rows look like the list's, and nothing otherwise.

#### `MMapper.Shop.Deal` (module `MMapper.Shop`), event, not replayed

| Field | Type | Meaning |
|---|---|---|
| `kind` | string | `buy`, `sell`, `miss`, `closed`; `value`, `mend`, `resize` (the reply to `shop.value`, `shop.mend`, `shop.resize`); `refused` is reserved, never sent yet |
| `keeper` | string | as named in the tell (`An armourer`, `Kormock the orkish armourer`); left out for `miss` |
| `amountCopper`, `amountText` | number, string | the tell's amount; left out when it named none |
| `items` | array of strings | `buy`: one per `You now have ...` line; `sell`: the `You sell ...` list split at commas and the final `and` |
| `said` | string | the tell, the words inside the quotes, wrapped lines joined with a space; left out for `miss` |
| `text` | string | the tell and the item lines; for `value`, `mend`, `resize` every line of the reply |
| `item`, `request` | string, string | `value`, `mend`, `resize`: the item the request named and the request's `id`, so that the reply is matched to what asked for it |
| `mendCopper`, `mendSaid` | number, string | `value` at an artisan: the mending quote said with the price (`'Mending will cost you six copper'`); left out without one |

- `buy`: a keeper's tell with an amount (`'That'll be two gold and 11 silver, please.'`, `'May it
  serve you well! I'll take 4 gold 17 silver'`, `'Hand over fifty-seven gold! Now!'`) followed by
  one or more `You now have <item>.` before the prompt. `You now have 10,300,000 experience points`
  is not an item. A tell with an amount and no item line is not published.
- `sell`: a tell with an amount (`'Here you have 38 gold and 18 silver coins for that.'`) followed
  by `You sell <list>.`, which wraps; a `You sell` line without a tell is still a `sell`, without
  an amount.
- `miss`: `There is no such thing for sale.`
- `closed`: a tell containing `Sorry, we are closed` (said unprompted on entering).

- `value`, `mend`, `resize`: published by the operation, not by the passive reader, at the prompt that ends
  it and before its `done` (Indemma FIX.351, FEAT.188). Every `X tells you '...'` of the reply is joined over
  its wrapped lines. `value`: `said` and `amountCopper` are the first tell naming money that is not a mending
  quote (a tell beginning `Mending will cost you`), which goes to `mendCopper`/`mendSaid`; with no such tell,
  `said` is the other tells as said. `mend`, `resize`: `said` is every tell, joined by newlines, and the amount
  the sum of the money they name (`mend all` bills each item: `'That will be 11 copper, please.'`, then `'It should be
  done shortly. ...'`); a resize's `X resizes <item> to fit you.` (no tell) comes first in `said` and its item in
  `items`, before the bill `'The total comes to 8 copper.'`. A refusal (`'I can't mend that.'`, `Mend what?`) names no
  money. Wording from the user's MUME logs, 2005-2026.

Several deals before one prompt come out in order.

#### `MMapper.Guild.Teacher` (module `MMapper.Guild`), event, not replayed

`prac` beside a guildmaster: `You have eleven practice sessions left.`, `Erestor can teach you the
spells below.`, a blank line, the heading (`Spell         Sessions  Knowledge  Difficulty  Advice`,
or without its first word, or the 2015 `Sessions  Knowl.  Diffic.  Advice`), and a row per entry.

| Field | Type | Meaning |
|---|---|---|
| `teacher` | string | from the "can teach" line; empty when the table came without one |
| `kind` | string | `spells` or `skills`, from the "can teach" line or the heading's first word; left out when neither said |
| `sessionsLeft` | number | the "practice sessions left" line before it in the same prompt window, digits or words, may be negative; left out without one |
| `rows` | array | `name`, `used`, `most` (sessions taken and the most this teacher gives), `knowledgePct`, `difficulty` (`Easy`, `Normal`, `Hard`, `Very hard`, ...), `advice` (MUME's words) |
| `paged`, `complete`, `text` | | as above |

A room with two teachers gives two packages.

#### `MMapper.Guild.Practised` (module `MMapper.Guild`), event, not replayed

`You took 10 out of 11 sessions in this skill. Your knowledge is now 64%.`, published at once:
`name`, `used`, `most`, `knowledgePct`, `text`. Or a refusal, `You have to stand in order to
practice anything.`: `refused` (the sentence), `name`, `text`. MUME's line does not name the
skill; `name` is the argument of the oldest `prac <name>` (also `pra`, `pract`, `practice`,
`practise`) sent and not yet answered, as typed, and left out when none was seen. Other refusals
(out of sessions, the wrong guild, "cannot teach you more") have not been seen and are not read.

#### `MMapper.Char.Skills` (module `MMapper.Char`), state, replayed as last sent

`prac` away from a guild: the general table, the only place MUME lists the character's own skills.

| Field | Type | Meaning |
|---|---|---|
| `sessionsLeft` | number | as in `Guild.Teacher` |
| `rows` | array | `name`; `knowledge` (`Bad` ... `Superb`); `trained` (false when the knowledge word carries the `*` that help `train.txt` describes; never seen in a log, so where the `*` stands is a guess); `difficulty`; `class` (`None`, `Magic User`, `Cleric`, `Thief`, `Warrior`); `mana` (spells only) and `casting` (`Very short`, `Short`; spells only) |
| `paged`, `complete`, `text` | | as above |

The heading `Skill / Spell  Knowledge  Difficulty  Class  Mana  Casting time` opens it, with or without the 2026
dashed rule under it; columns are two or more spaces apart, except that `Difficulty` and `Class` were one space
apart in the 2006 heading. The 2006 table wrote the mana and the casting time in one column (`30, Very short`); both
forms are read. The `*` of a skill that is not being trained stands before the knowledge word (`Concussion weapons
  * Fair`, a 2006 log). The table is read whoever sent the `prac`: the player, an alias, or a frontend
(`MMapper.Input.Command`, or `MMapper.Trade.Request` `guild.list`, which away from a teacher completes with this
package). MMapper never sends `prac` by itself: a frontend that wants the skills before the first fight asks once
after login, with `MMapper.Input.Quiet {"text":"prac"}` (section 36), which keeps the table out of the terminal
and answers MUME's pager. Replayed as last sent; forgotten with the rest of the replay cache.

The page `help train` prints an example table under the same heading, and MMapper publishes it as this package, one
row and no `sessionsLeft` (the live game, 2026-12-30). MUME's own table follows its sessions line, so Indemma drops a
package without `sessionsLeft` (`MumeLink.dispatch`).

#### `MMapper.Inn.Offer` (module `MMapper.Inn`), event, not replayed

The innkeeper's quote to `offer` or `rent`: `'It will cost you 12 gold coins, 5 silver pennies, and
94 copper pennies per day.'` (the tell wraps) and `You have enough money for at least five years!`.

| Field | Type | Meaning |
|---|---|---|
| `keeper` | string | from the tell |
| `perDayCopper`, `perDayText` | number, string | the daily cost |
| `lastsText` | string | `You have enough money for ...`, whole; left out when it did not come |
| `confiscated` | string | a tell mentioning confiscated equipment, whole; its words at an inn are not known |
| `said` | string | the tell |
| `retireAsksRepeat` | bool | true for MUME's answer to the first `rent retire`, `If you retire now, you will not be able to unretire for 7 days. If you really want to retire, please repeat that request.` (wrapped); that package has only this and `text` |
| `text` | string | the lines read |

#### `MMapper.Char.Trophies` (module `MMapper.Char`), event, not replayed

`trop`: `*** TROPHY *** (Number Killed, Knowledge, Mobile)` or `(Kills, Knowledge, Name)`, often
centred, a blank line, rows of one to three `kills,  pct%,  name  |` entries (an empty cell is
skipped), then a blank line and `Total kills: 63 (53 distinct).` or `Total matching kills: 27 (25
distinct)` for `trop <filter>`. The list is long, so it is the pager's main case.

| Field | Type | Meaning |
|---|---|---|
| `rows` | array | `name` (without the `#`), `kills`, `knowledgePct`, `player` (true for a `#` name) |
| `totalKills`, `distinct` | number | from the closing line; left out without it |
| `paged`, `complete`, `text` | | as above |

### 34.4 Requests and operations

#### Requests

A frontend asks MMapper to hold a short conversation with MUME:

```text
MMapper.Trade.Request {"id":"<client id>","action":"<action>", ...arguments}
MMapper.Trade.Cancel  {"id":"<client id>"}
```

`id` is the frontend's own, a non-empty string of at most 128 characters; MMapper echoes it in
every `MMapper.Trade.Operation` of that request and never interprets it.

| action | arguments | what MMapper sends | v1 |
|---|---|---|---|
| `shop.list` | `filter?` (string: MUME's own `list` words) | `list` or `list <filter>` | yes |
| `shop.buy` | `number` (stock number, 1 or more), `count?` (1-20, default 1) | `buy <number>` or `buy <count> <number>` | yes |
| `shop.sell` | `items` (1-50 selector strings, e.g. `2.sword`) | `sell <selector>`, one step per item | yes |
| `guild.list` | | `prac` | yes |
| `guild.practise` | `name` (string), `times` (1-100, or `"limit"`) | `prac <name>`, once per step | yes |
| `inn.offer` | | `offer` | yes |
| `inn.rent` | | `rent` | yes |
| `inn.retire` | | `rent retire`, then `rent retire` again | yes |
| `char.trophies` | | `trop` | yes |
| `shop.pieces` | `number` (stock number) | `list <number>` (a Shop.List with `pieces`) | yes |
| `shop.value`, `shop.mend`, `shop.resize` | `item` (a selector string, e.g. `2.jerkin`) | `value <item>`, `mend <item>`, `resize <item>` | yes (2026-11-11) |
| `shop.show` | | | no: `refused` `unsupported` |

Every other action is refused as `unsupported`. Strings that are empty where a value is
needed, longer than 100 characters, or hold a control character (a newline included), and
numbers out of range, are refused as `invalid arguments`.

A request is refused, with one `MMapper.Trade.Operation` of status `refused`, when:

| `reason` | when |
|---|---|
| `unsupported` | the action is not one of v1's |
| `invalid arguments` | an argument is missing, of the wrong type or out of range |
| `observing` | the frontend is not the driving one (sent only to it) |
| `not connected` | MMapper is not connected to MUME |
| `not in the game` | `MMapper.Session.State.game` is not `playing` |
| `in the void` | the character is in the void, where any command would bring it back |
| `echo off` | MUME has taken over echoing (a password prompt) |
| `busy` | another operation is running: one at a time overall, since only one frontend drives |
| `pager open` | MUME's pager is showing a reply the runner does not own (the player's) |

A `Cancel` for an operation that is not running is ignored: its last status has gone out. An observing frontend's `Cancel` is answered with the `read-only` error.

#### Operations

```text
MMapper.Trade.Operation {"id":"r7","action":"shop.sell","status":"running",
                         "step":2,"steps":3,"reason":"","text":[],
                         "unanswered":false}
```

Not replayed. Sent when the request is accepted (`running`, step 1), when each further step
goes out (`running`), and once at the end with one of the other statuses. Every field is always
present.

- `step` is the step in progress or, at the end, the last one tried (1-based; 0 when refused
  before any step). `steps` is how many steps the action has: 1 for most, the number of items
  for `shop.sell`, `times` for `guild.practise`, 2 for `inn.retire`, and 0 when not known ahead
  (`guild.practise` with `"limit"`).
- `status`:

| status | meaning |
|---|---|
| `running` | a step's command has been sent or is about to be |
| `done` | every step had the reply it wanted, or `guild.practise` reached its limit |
| `refused` | not started (the table above), or MUME refused the first step |
| `stopped` | ended early by something else: no clear answer to a step that costs or gives something, MUME refused a later step, a foreign line, the player's input, too many pages, the session released, the link lost, the character leaving the game, echo changing |
| `failed` | the command was not seen reaching MUME within 5 seconds, or a reading step had no recognised reply in its time |
| `cancelled` | the frontend's `MMapper.Trade.Cancel` |

- `reason` is empty for `running` and a plain `done`, else one of: the refusals above;
  `closed` (the shop's closed line), `no such thing` (MUME's miss), `refused` (a keeper's or
  teacher's refusal); `limit reached` (practise at the teacher's most, or no sessions left);
  `overlapping command`, `player input`, `too many pages`, `session released`, `disconnected`,
  `left the game`, `echo changed`; `no clear answer`, `no reply`, `timeout`; `cancelled`. An older
  core also says `not rented`.
- `unanswered` is true when the operation ended with its last command given to MUME, or still
  able to go, and its answer not read. The action may have gone through:

| ending | status, reason | `unanswered` |
|---|---|---|
| no clear answer: `shop.buy`, `shop.sell`, `shop.mend`, `shop.resize`, `guild.practise`, `inn.rent`, `inn.retire` | `stopped` `no clear answer` | true |
| no clear answer: every other action | `failed` `no reply` or `timeout` | true |
| ended early | `cancelled`, or `stopped` with `player input`, `overlapping command`, `disconnected`, `session released`, `echo changed`, `left the game`, `too many pages` | true |
| not started | `refused`, `step` 0 | false |
| not seen reaching MUME within 5 seconds | `failed` `timeout` | false |
| MUME's own refusal | `refused`, or `stopped` after the first step | false |

  An accepted operation gets exactly one final status. A step that costs or gives something ends
  at most 5 seconds after its command left; a paged list can take longer. An answer that comes
  after it is published as its reader's package, a `Shop.Deal` without `request`, and corrects the
  line's `MMapper.Command.State` (section 38); the operation's final status stays as it was.
- `text` is what MUME said during the last step, as plain lines (at most 32 lines of at most
  1024 characters), for `refused` after a step, `stopped` and `failed`; empty otherwise. The
  readers' own packages carry the full replies.

What a frontend does with it:

- Only the action asked for stays locked while the operation runs, and nothing is asked again by
  itself.
- It keeps no clock of its own: the action unlocks at its final status or, for an answer that comes later,
  takes the words of the line's corrected `MMapper.Command.State` (section 38).
- After `unanswered` true on an action that costs or gives something it says that the action may
  have gone through and what to check, and does not give the last line of `text` as the reason.
- Its own endings (it gave up, it cancelled before an answer, the link went) are unanswered too.
- An older core sends no `unanswered`. For such an action every `failed` and `cancelled`, and
  every `stopped` other than by MUME's refusal, may then have gone through.

What each step wants. MMapper waits for the step's own words (section 38); another line with a
prompt does not end the step, though the line's `MMapper.Command.State` may say `unclear` meanwhile:

- `shop.list`: `MMapper.Shop.List`, or the shop's miss (an empty result, `done`).
- `shop.buy`, `shop.sell`: `MMapper.Shop.Deal` of kind buy or sell; its miss, closed or refused
  kinds end the operation.
- `shop.value`, `shop.mend`, `shop.resize`: the keeper's own words (`done`, `text` sent, the Shop.Deal before
  it); the keeper's closed line or a miss is `refused`.
- `guild.list`: `MMapper.Guild.Teacher`, or `MMapper.Char.Skills` away from a teacher.
- `guild.practise`: `MMapper.Guild.Practised` without a refusal. It stops after `times` steps,
  when used sessions reach the teacher's most, or when the teacher's table said no sessions are
  left; with `"limit"`, a refusal after the first step is the limit too (`done`).
- `inn.offer`: `MMapper.Inn.Offer`.
- `inn.rent`: the character leaving the game (`game` becomes `rented`).
- `inn.retire`: step 1 wants MUME's "please repeat that request" (`MMapper.Inn.Offer` with its
  retire flag); only then is step 2 sent, which wants the character leaving the game.
- `char.trophies`: `MMapper.Char.Trophies`.

A real prompt that comes before any line of the reply (MUME's prompt already on its way) is
not judged; the step waits for the next. What a player, a mob or the world says meanwhile is no answer: only a `<tell>`
by somebody `Room.Chars` lists as an npc is read as a keeper's words (FIX.1330).

#### How MMapper runs them

- Commands go through the same path as the driving frontend's `MMapper.Input.Command`, so
  mapper commands, `MMapper.Char.Command` and the readers see them. MMapper keeps one list of
  what it sent (section 38). Any other line
  going out while an operation runs stops it (`stopped`, `overlapping command`): the client
  must hold its own refreshes sent through `MMapper.Input.Command` (inventory, `info`) until the
  operation ends. A quiet command (section 36) is refused as `busy` meanwhile.
- The player's own input is never queued. If the player types while the runner's reply is at
  a pager, MMapper first answers the pager with `q`, stops the operation (`player input`) and
  then sends the player's line.
- Pager: in a step's reply, MMapper answers MUME's pager with Return once per new percentage
  (MUME shows the same percentage again after other output; that is not answered), or when a
  whole page of new lines came with the same percentage. After 20 pages it answers `q` and
  stops (`too many pages`). A pager in a reply the player asked for is the player's.
- Each step has 5 seconds from its command (and from each pager answer), a hidden read too; then it
  ends as the table above says, answering a pager it holds with `q`. The clock stands still while MUME's
  spinner turns. Nothing is retried.
- A lost link, the session released, the character leaving the game (except the rent that
  `inn.rent` and `inn.retire` want) and a change of echo stop the operation; what has not gone
  out is not sent.
- `Cancel` stops the steps not yet sent and answers a pager the runner holds with `q`; a
  command already sent still gets MUME's reply, which the readers publish as usual.

### 34.5 The viewer

MUME's viewer is for long texts (`help -v`, `view <message>` at a board, mail), not for
ordinary output taller than the screen, which goes through the pager. With `change viewer
external`, MUME sends each viewed text whole as GMCP `MUME.Client.View` (or MPI), which MMapper
opens in a window of its own.

```text
MMapper.View.Text {"title":"...","text":"..."}
```

- The viewer is claimed while the driving frontend subscribes to `MMapper.View`; an observing
  frontend's subscription never claims it, so it cannot take viewed texts away from a telnet
  player. The claim is worked out again on every `Core.Supports.*`, when the driving frontend
  changes and when a frontend disconnects.
- While claimed, every viewed text is published as `MMapper.View.Text` (not replayed) and
  MMapper opens no viewer window.
- On the first real prompt after the character enters the game, if the viewer is claimed,
  MMapper sends `change viewer external` once for that login, unless the player has set the
  viewer during this MUME connection. It waits for a prompt with no operation running and no
  pager open.
- MMapper watches the player's own lines going out (`cha[nge] vie[wer] <value>`, any
  abbreviation of `external`, `simple` or `off`), reports the value in
  `MMapper.Session.State.viewer`, and does not set it again in that MUME connection.

Not verified live: what MUME answers to `change viewer external`, and whether MUME ends its
pager line with a GA.

---

## 35. The account menu

Before a character is in the game, and again after a rent or a quit, MUME shows its account
menu, and GMCP says nothing: the menu, the account's characters and the menu's refusals are
only text. MMapper reads them (`src/parser/AccountLines.cpp`) and publishes three packages in
module `MMapper.Account`. Nothing is taken out of the terminal. The shapes are MUME's from the
powwow logs (2005-2006, e.g. `powwow/logs/moria.gjurza.mov`); current MUME, with the user's
settings, has not been checked, and its wording or columns may differ.

The menu comes after the pass phrase and after `menu`, and ends at the prompt `Account> `
(`moria.gjurza.mov:10-27`):

```text
Account menu

  Add <name>    - Add an existing character <name> to your account.
  Create <name> - Create new character with name <name>
  Play <name>   - Log the character <name> into MUME
  Time          - Display game time

  List [<sort>] - Lists all your characters
                  The optional <sort> parameter can be one of
                    side, race, level, alphabetic, custom
  Move <name> [up|down] [-]n
                - Move a character around in the custom list
  Pass          - Change account pass phrase
  Help          - Displays account help
  Menu          - Displays this menu
  Bye           - Leave the account menu (logs you out)

Account> 
```

An older menu (`old/bns/feagwa~1.txt:91-108`) has `Merge <acc>` and no `Menu`, so the
commands are read, not assumed. `list [<sort>]` (at the menu) and `account [<sort>]` (in the
game, `archives/log-2005.09.05-19.23.16.mov:25653`) answer with a table in fixed columns
(`moria.gjurza.mov:31-51`):

```text
Characters in account "dmitry"
Name         Rce Lvl   Logon Area     Rent    Delete Host
Porien            Mc  8 days Valinor    free   never <host>
Azazello     orc 100  7 mths DolGldr    free retired <host>
Gjurza       orc W40  8 days OrcCave  9 mths   never <host>
Abramovich   zau  34  8 days Misties 11 yrs    never <host>
```

The name column was 14 wide in 2005 (`Name          Rce`) and 13 in 2006; every other column
keeps its place from the header's `Rce`, which is where MMapper reads the row from. A host too
long for the line wraps onto a line of its own, which is skipped. Values seen: race `orc`,
`dwa`, `elf`, `bn`, `man`, `zau`, `tro`, `hob`, or blank (Porien, a Maia); Lvl a class letter
(`W`, `M`, `C`, `T`) before the level, the level alone (`100`, `40`), or `M` / `Mc` with no
number; Logon `86 mins`, `37 hrs`, `8 days`, `7 mths`, or `playing` with the Area blank
(`archives/log-2005.09.05-19.23.16.mov:25659`); Area 7 letters (`OrcCave`, `Rivendl`, `GH`,
`Lórien`); Rent `free`, `forever`, `unknown`, `73 days`, `9 mths`, `11 yrs`; Delete `never`,
`retired`, `11 mths`, `89 days`.

#### `MMapper.Account.Menu`, state, replayed as last sent

```text
MMapper.Account.Menu {"commands":[{"name":"add","usage":"Add <name>","help":"Add an existing
  character <name> to your account."},...,{"name":"move","usage":"Move <name> [up|down] [-]n",
  "help":"Move a character around in the custom list"},...],
  "sorts":["side","race","level","alphabetic","custom"]}
```

- `commands` in the menu's order: `name` the command word, lowercase; `usage` as printed;
  `help` its text, continuation lines joined with single spaces (left out when there is none).
- `sorts` the orders `list` takes, where the menu names them (left out otherwise). MUME's
  answer to a bad sort names one more, `logon` (`archives/log-2005.12.08-21.41.09.mov:36`).
- Published at `Account> ` (a line, a prompt, or glued to the next line), once the menu had a
  command.

#### `MMapper.Account.Chars`, state, replayed as last sent

```text
MMapper.Account.Chars {"account":"dmitry","chars":[
  {"name":"Porien","lvl":"Mc","logon":"8 days","playing":false,"area":"Valinor","rent":"free",
   "delete":"never"},
  {"name":"Gjurza","race":"orc","lvl":"W40","class":"W","level":40,"logon":"8 days",
   "playing":false,"area":"OrcCave","rent":"9 mths","delete":"never"}]}
```

- `account` from `Characters in account "..."`, left out if that line was not seen.
- `chars` in the reply's order, which is the sort asked for. The fields are the columns,
  named after the header, as MUME prints them: `race`, `lvl` (the column whole), `class` and
  `level` (where `lvl` is a letter and a number, or a number), `logon` (how long ago; left out
  while `playing` is true), `area`, `rent`, `delete`. A blank column is left out.
- The Host column is never published. The terminal still shows it, as MUME sent it.
- Published at the blank line after the rows (or the prompt). An account with no characters
  gives an empty `chars`.
- `sub` (since 2026-10-02): the subrace column, as printed (`dún`, `roh`, `eri`, `fir`, `nol`,
  `sil`, `tar`, `cav`), where MUME's list has the column ("Name  Rce Sub Lvl ...") and the row
  has one. `race` may have a dash (`h-e`).
- `more` and `percent` (since 2026-10-02): MUME's pager stopped the list ("*** Return:
  continue, b: back, r: redisplay, q: quit (84%) ***"). The message then holds the rows so far,
  with `"more":true,"percent":84`; both are left out otherwise. When the player answers the
  pager the rows after it (which come with no title and no header) continue the same list, a
  page shown again replaces the rows it repeats, by name, and the list is published whole at
  its end. MMapper sends nothing to the pager: a frontend offers the Return (an empty
  `MMapper.Input.Command`) or `q` as the player's own action, and sends no menu command
  while `more` stands, since the pager would read it.

#### `MMapper.Account.Reply`, event, not replayed

```text
MMapper.Account.Reply {"kind":"wait","seconds":360,
  "text":"You must wait  6 mins before you can log in this character!"}
MMapper.Account.Reply {"kind":"unknown","command":"look","text":"Unknown account command 'look'"}
```

- `wait`: `play` refused until a character's rent cooldown ends (`lbfort.gjurza.mov:29`;
  units `sec`, `secs`, `min`, `mins`), `seconds` the wait.
- `unknown`: MUME did not know the command (`2vs2_kolbas.mov:131`).
- `prompt` (ARCH.8 part 2, slice 7, implemented; listed in `Session.State` `packages` as `Account.Reply.prompt`): MUME
  printed its `Account> ` prompt and waits for an account command. `text` is the prompt's word, `Account>`. Sent at every
  such prompt, alone or glued to the line after it (a glued refusal follows as its own reply). A client that sees it
  listed takes the end of a reply it gathers from the terminal (Indemma's `info <name>`) and the prompt line to cut from
  it, and no longer looks for the prompt in MUME's text; without the listing it keeps doing so. Not a message for the
  player.

Menu and characters are two packages because they come at different times: the menu after
every login and `menu`, the characters only when `list` (or `account`) is sent, and a frontend
replaying one must not wait for, or wipe, the other. Both are kept when `game` leaves
`playing` (section 11) and forgotten when MMapper connects to MUME again.

A character-select screen subscribes to `MMapper.Account`, sends `list` itself while `game` is not
`playing` and `Account> ` has been seen, shows `chars`, and sends `play <name>` / `create
<name>` as input; `MMapper.Account.Reply` `wait` explains a refused `play`, and
`MMapper.Session.State` `game` = `playing` says the character is in.

## 36. Quiet commands

Added 2026-10-02 (indemma-libs: `mumetext/QuietCapture.*`, `mumeproto/CommandRunner.*`).

**Dialog boundaries (FEAT.868).** With `quiet` 5, `bracket: true` also covers quiet `examine <target>`,
`show <number>`, `prac`, `stat` and `score`. Use `container: true` on a bounded examination to require a
complete container listing for that exact target. On trade requests the read actions are `shop.list`,
`shop.pieces`, `shop.value`, `guild.list`, `inn.offer` and `char.trophies`. Each pair has a five-second
deadline and costs two of three instant slots per five seconds. Count stat itself as a third slot.
The verified closing marker confirms processing (`processed`). Only a recognized whole answer confirms
success (`complete`). A failed or interrupted read never authorizes replaying a transfer or purchase.
Use ordinary reads on older connections and when the pair cannot safely start. A requested bounded
container read can be refused before sending if the core is busy or its marker allowance is exhausted.

Some things MUME says only in answer to a command: the practice table (`prac`), the figures of
`stat` and `info`. A frontend that wants them without the player asking sends the command as a
**quiet command**: MMapper sends the line to MUME itself, answers MUME's pager until the reply is
whole, keeps the reply out of the terminal and out of `MMapper.Terminal.Output`, and hands it to
the frontend. MMapper's own readers still read every line of it, so the packages made from such a
reply (`MMapper.Char.Skills` or `MMapper.Guild.Teacher` from `prac`, `MMapper.Char.Stat` from
`stat`, `MMapper.Char.Score` from `info`) are published exactly as for a typed command. A frontend
keeps reading those; the returned text is for whoever wants it.

A command the player never sees must not act. MMapper therefore sends as a quiet command only
the **commands that read and change nothing** (36.7, one table in `QuietCapture.cpp`); anything
else is `refused` as `not allowed`, whole, with nothing sent. Beyond that list nothing in the
mechanism knows of any particular command: how a reply is told, hidden and returned is the same
for all of them. It gives a frontend nothing it could not already send through
`MMapper.Input.Command`, and less: it only takes MMapper's word for which output is the reply.

### 36.1 Request and reply

With `quiet >= 2` a frontend can ask for a compact refresh with
`MMapper.Input.Quiet {"id":"unique-request-id","text":"info","sheet":true}`.
The core generates the formatted command and pairs the reply with its own delimiters.
Only a complete successful matching reply can supply the optional `sheet` object on
`MMapper.Input.Reply`. The request ID and logical text `info` remain unchanged.
The optional text keys are `citizen` and `warFame`. Numeric keys are `playedHours`,
`ob`, `db`, `pb`, `armour`, `wimpy`, `hp`, `maxhp`, `mana`, `maxmana`, `mp` and `maxmp`.
Unavailable fields are absent. Keep citizenship separate from the list of welcoming towns.
Only apply a vital together with its maximum when neither has been updated by GMCP since
the request went out. Ordinary `info` remains the source of the full sheet and works on version 1.
With `quiet >= 3`, an automatic read (`auto: true`) may run during combat for an exact
`info`, the marked sheet, `stat` or the existing level query `info MMXP %l %x %X %t %T`.
The core allows at most three such reads in any five seconds, one at a time.
Player input, delayed actions, paging and trades still take priority. Older clients keep
their existing gate. The character sheet gets HP, mana, movement and bonuses from one
marked reply. No automatic `score` or alias dump is needed for these figures.
[MUME news 2693](https://mume.org/news/game/2693.php) lists the instant commands and
warns that a stat read immediately after a mood change can show the previous bonuses.

A verified, complete, unpaged marked reply may include two positive integers.
`checkpoint` is the marker's own departure number. `wireThrough` is the latest tracked
departure at validation. Their difference counts later sends, including core commands.
MUME may already have processed some of them. Neither number establishes command
success, the number still queued, or whether an interrupted action took effect.
Compare only within the same connection. Never retry an action on this evidence.
Run `python3 tools/queue_checkpoints.py all-log-file` on a capture to see these observations.


```text
MMapper.Input.Quiet {"id":"k1","text":"prac"}

MMapper.Input.Reply {"id":"k1","text":"prac","status":"done","reason":"",
                     "lines":["You have 0 practice sessions left.","Skill / Spell   ...", ...],
                     "paged":true,"complete":true}
```

Module `MMapper.Input`: a frontend that wants the reply subscribes to it (`"MMapper.Input 1"`).
Not replayed. Exactly **one** `MMapper.Input.Reply` answers each request, when it is over; there
is no `running` message and no cancel. Every field is always present.

Request:

| Field | Type | Meaning |
|---|---|---|
| `id` | string | the frontend's own, non-empty, at most 128 characters; echoed, never interpreted |
| `text` | string | one line for MUME, at most 100 characters once trimmed, and one of the commands of 36.7 |

Reply:

| Field | Type | Meaning |
|---|---|---|
| `id`, `text` | string | as asked (`text` trimmed) |
| `status` | string | `done`, `refused`, `failed` or `stopped` |
| `reason` | string | empty for `done`; else below |
| `lines` | array of strings | the reply as MUME wrote it, colour removed, one line per line, blank lines inside it kept and those around it left out; what had come when it ended early; empty when refused |
| `paged` | bool | MUME's pager cut the reply and MMapper answered it |
| `complete` | bool | the reply came whole, to its prompt (`status` is `done` and no line was dropped: at most 2,000 lines are kept) |

| `status` | `reason` | when |
|---|---|---|
| `done` | | the reply came, to its prompt |
| `refused` | `invalid arguments` | `text` is missing, not a string, or longer than 100 characters |
| `refused` | `not allowed` | `text` is not one of the commands of 36.7: any other command; `practice`, `score`, `stat`, `time`, `exits` or `inventory` with an argument; an empty line; a line with a line break or any other control character; a line with a `;` in it. Refused whole, never cut: nothing is sent |
| `refused` | `observing` | the frontend is not the driving one (sent only to it) |
| `refused` | `not connected`, `not in the game`, `echo off` | as for `MMapper.Trade.Request` (section 34.4) |
| `refused` | `busy` | a trade operation or another quiet command is running or waiting: one thing at a time |
| `refused` | `pager open` | MUME's pager is showing a reply of the player's: the command would answer it |
| `refused` | `not idle` | MUME was not idle (36.2); refused at once, nothing was sent |
| `refused` | `fight` | `quiet` 3: an automatic read without `hold` that cannot go at once while anyone in the room fights; nothing was sent |
| `stopped` | `fight` | `quiet` 3: a fight began while an automatic read without `hold` waited in the queue; nothing was sent |
| `failed` | `timeout` | no reply within five seconds of the command reaching MUME, or of the last pager answer; or the line never reached MUME (MMapper kept or rewrote it on the way) |
| `failed` | `no reply` | the window closed with no line of a reply (another line went to MUME, and the next prompt came bare) |
| `failed` | `overlapping command` | another line reached MUME between MMapper's sending the command and its reaching MUME; nothing was hidden, MUME's answer is in the terminal |
| `stopped` | `player input` | the player sent a line while MMapper held the reply's pager: MMapper quit the pager first |
| `stopped` | `too many pages` | more than 20 pages; MMapper quit the pager |
| `stopped` | `disconnected`, `session released`, `left the game`, `echo changed` | as for trade operations |

The readers' packages of the reply (`MMapper.Char.Skills` and the like) are published at the
reply's prompt, **before** `MMapper.Input.Reply`, so a frontend that hears `done` has them.
Between them and the reply comes one `MMapper.Terminal.Hidden` of kind `quiet.command`
(section 9.3) when any line of the reply was kept from the terminal: `id`, `command` and the
`count` of lines. So the order is: the readers' packages, the notice, `MMapper.Input.Reply`.

A payload that is no object, or has no non-empty `id` string of at most 128 characters, is
answered with the error `invalid-quiet` (section 23).

### 36.2 When the command is sent

MMapper sends it only when no reply of anybody else's is still to come, so that what follows the
command is the command's:

- no trade operation and no other quiet command (else `busy`), and MUME's pager not showing
  (`pager open`); and
- MUME **idle** (else `not idle`): no line of the list (section 38) waits for its answer, MUME's last output was a real
  prompt, and half a second has passed since the last line was sent; or nothing was sent and nothing came for five
  seconds.

A queued read is checked again before dispatch. During combat the core refuses an automatic read that cannot go unless the caller explicitly requests a hold.

### 36.3 What is hidden

MUME does not bracket its output by command, so MMapper tells the reply from the stream. The
**window** opens when the command has reached MUME and closes at the first real prompt after a
line of the reply. The text between two prompts is one **block**. It is held until its prompt (or pager) and then judged
as a whole (FIX.1406):

- A command whose answer has words of its own (`stat`, `score`, `info`, `practice`, `list`, `trophy`, `inventory`,
  `equipment`, the `info MMXP` and `info MMAB` lines, the languages) takes only the lines its reader knows, all lines of
  the listing. Any other text in the block is shown, and the window stays open until the answer comes or the time is over.
- For the others (`look`, `examine`, `exits`, `time`, `who`, `show`, and `info` or `equipment` with a format) a block that
  begins with an empty line is unasked: it is shown and the window stays open. Any other block of plain text is the answer.

Within a block each chunk is judged by what it is, with MUME's XML mode saying which lines are other traffic:

| Chunk | Terminal | In `lines` |
|---|---|---|
| a line of plain text that belongs to the answer (above), outside every element that marks other traffic (emphasis elements such as `<highlight>` do not) | hidden | yes |
| a line of plain text that does not | shown | no |
| a blank line, outside such elements | hidden | yes (those before the first and after the last line of the reply are left out) |
| a line of a room display (`<room>`, `<name>`, `<description>`, `<exits>`, ...), or inside or wholly covered by `<tell>`, `<say>`, `<narrate>`, `<shout>`, `<yell>`, `<song>`, `<pray>`, `<emote>`, `<social>`, `<movement>`, `<move_in>`, `<move_out>`, `<hit>`, `<damage>`, `<avoid_damage>`, `<miss>`, `<magic>`, `<weather>` or `<achievement>`; a tell that wraps is covered on each of its lines | shown | no |
| a line that cannot be told: the fight reader made an event of it and no element marks it, or an element of other traffic covers only part of it | as the answer's text once the answer has begun, else shown | likewise |
| MUME's pager, once a line of the reply has come | hidden; MMapper answers it with Return | no |
| MUME's pager before any line of the reply | shown; not answered (it cuts somebody else's reply) | no |
| a real prompt before any line of the reply | shown; the window stays open (the prompt of other traffic) | no |
| the real prompt after a line of the reply | hidden, unless a line or a pager was shown since the last prompt that was shown; closes the window | no |
| a twiddler (MUME's spinner) | shown | no |

Nothing else is ever kept from the terminal. When MMapper cannot tell, the line is shown.

Once another line has gone to MUME after the command (the player's, an alias's), the next real prompt after a block of
plain text that does not begin with an empty line closes the window, with or without a line of the reply: MUME answers in
order, so that line's reply comes after the command's prompt, and is never in the window.

The `MMXP` line (the reply to `info MMXP ...`, section 14) is kept from every terminal whoever
asked, and no reader is given it. When a quiet command asked for it, it is a line of that
command's reply all the same (it is in `lines`), so that the prompt after it ends the reply and
is hidden too.

A hidden prompt is still a prompt to every reader (listings close, `MMapper.Char.Command`
outcomes finish), and its `MMapper.Xml.Element` is still published, as are the elements of hidden
lines; only the terminal text is not. GMCP is unaffected.

### 36.4 How MMapper runs it

- The command goes through the same path as the driving frontend's `MMapper.Input.Command`.
  It must reach MUME as it was given: a line MMapper keeps for itself or
  rewrites is never seen going out, the window is never opened, and the request fails as
  `timeout` with nothing hidden.
- **Pager**: MMapper answers the pager it hid with Return, once per new percentage, or when a
  whole page of new lines came with the same percentage, as for trade operations (section 34.4);
  after 20 pages it answers `q` (`stopped`, `too many pages`). A pager the terminal was shown is
  never answered.
- **The player's typing** is never queued and never swallowed. A line the player sends while the
  quiet command runs goes at once and does not stop the command; its reply follows the command's
  prompt and is shown. Only while MMapper holds the hidden pager would the player's line answer
  it: MMapper then answers the pager with `q` first, ends the request as `stopped` (`player
  input`) with what had come, and closes the window at once.
- **Trade operations** (section 34.4) and quiet commands are one runner: while either runs, a request for
  the other is `refused` as `busy`. `MMapper.Trade.Cancel` does not reach a quiet command.
- **Time**: five seconds from the command reaching MUME, and from each pager answer; then
  `failed` `timeout`, answering a pager it holds with `q`. The window is closed the moment the
  request is over, however it ended, so a reply that never comes cannot keep the player's text
  out for longer than that (MMapper looks four times a second: 5.25 seconds at most). Nothing is
  retried.
- No rate limit: each request is one line to MUME, one at a time, and a frontend can already send
  lines without one.

### 36.5 What can go wrong, and which way

Hidden wrongly, and returned in `lines` as if of the reply:

- **Plain text MUME sends unasked and unmarked while the window is open**, for a command without words of its own
  (`look`, `examine`, `exits`, `time`, `who`, `show`) and only when the text does not begin with an empty line. The window
  closes there: the request is `done` with that line, and the real reply is then shown in the terminal and read as usual.
- **A reply of the player's own that was still to come when the command was sent.** MMapper waits for MUME to be idle to
  rule this out; it is fooled only when the reply comes later than five seconds.

Shown, though it was the reply's (the request then ends as `failed` or with fewer `lines`):
a reply MUME wraps in an element of other traffic (so `look`, `exits` and whatever else prints a
room are not for this request); a line that cannot be told; a reply that comes after its window
closed; a listing in words its reader does not know; and everything when a request is refused or over.

### 36.6 Unverified

Nothing was tried against MUME. Not known: whether MUME sends a GA after its pager line (without
one the pager reaches MMapper only glued to the next line, nobody can answer a hidden one, and
the request fails as `timeout`, the player then being at MUME's pager unawares); what MUME does
with a line that answers its pager and is neither Return nor `q`; whether any listing command
wraps its reply in an element; whether MUME ever answers two lines with one prompt, or one line
with none. `MumeXmlParser::parse()` has no test harness of its own; the tests drive the readers
and the runner the way it does.

### 36.7 Which commands

A hidden command that acted would be an action the player never saw. So MMapper lets through only
the commands of one table (`g_quietWords`, indemma-libs `mumetext/QuietCapture.cpp`; `quietCommandAllowed()`),
by MUME's help as read on 2026-10-02 (below) commands that read and change nothing:

| Command | Accepted spellings | Arguments | What it reads |
|---|---|---|---|
| `practice` | `pr`, `pra`, `prac`, `pract`, `practi`, `practic`, `practice` | **none** | the practice table. With a skill it spends a practice session, so `prac <skill>` is refused |
| `score` | `sc`, `sco`, `scor`, `score` | **none** | hits, mana, moves. `score report` tells the room the figures, so it is refused |
| `info` | `inf`, `info` | allowed (the format: `info MMXP %l %x %X %t %T`) | the character sheet, or the format filled in |
| `stat` | `stat` | **none** (the help has none) | the fighting figures |
| `equipment` | `eq`, `equ`, ... `equipment` | allowed (the format) | what is worn |
| `inventory` | `i`, `in`, `inv`, ... `inventory` | **none** (no help page of its own) | what is carried |
| `time` | `ti`, `tim`, `time` | **none** (the help has none) | the game's time |
| `who` | `wh`, `who` | allowed (a group, `number`) | who is on |
| `trophy` | `tro`, `trop`, `troph`, `trophy` | allowed (sorting, filters) | the kills |
| `exits` | `ex`, `exi`, `exit`, `exits` | **none** (the help has none) | the room's exits |
| `examine` | `exa`, `exam`, ... `examine` | allowed (the thing) | a description, a container's contents |
| `look` | `l`, `lo`, `loo`, `look` | allowed (`look in pack`, `look north`, `look 2.map`) | the room, a thing, a side |
| `list` | `li`, `lis`, `list` | allowed (the filter) | a shop's stock |
| `show` | `show` | allowed | what MUME shows of the thing named |
| `change language` | `cha lang` to `change language` | **none**: with a language it changes the one spoken | the languages known |

- The line is trimmed, and its **first word** is looked up without regard to case. It must be the
  command's full word or the word cut short, no shorter than MUME's help gives for that command
  (`pr(actice)`, `sc(ore)`, `inf(o)`, `stat`, `eq(uipment)`, `i(nventory)`, `ti(me)`, `wh(o)`,
  `tro(phy)`, `ex(its)`, `exa(mine)`, `l(ook)`, `li(st)`, `show`). A shorter form is another command to
  MUME (`s` is south, `sta` stand, `e` east, `whe` where) and is refused; MMapper matches against
  these words only, never against MUME's whole command list, which it does not know.
- **What was read.** The spellings and the shortest forms are from
  https://mume.org/help/commands. What each command does is from its own page,
  `https://mume.org/help/<word>`, read on 2026-10-02 for these twelve: `practice`,
  `score`, `info`, `stat`, `equipment`, `time`, `who`, `trophy`, `exits`, `examine`, `look` and
  `list`; each says the command only shows something, with the two exceptions the table names
  (`practice <skill>`, `score report`). **`inventory` has no page of its own**: what its address
  shows only names it, beside `equipment`, as what shows what is carried. It is in the table on
  that sentence and on the command list.
- What follows the word is the command's arguments and is sent as it is, but only where the help
  gives the command arguments that read: `info` and `equipment` (a format), `who` (a group,
  `number`), `trophy` and `list` (sorting, filters), `look` and `examine` (a thing, a side, a
  container). `practice`, `score`, `stat`, `time`, `exits` and `inventory` must stand alone:
  the first two act with an argument, and for the other four the help has none, so none can be
  confirmed to be harmless.
- `value` is not in the table: a keeper is asked with `shop.value` (section 34.4), which the player sees.
- Refused as `not allowed`, whole and with nothing sent: every other first word (`drop`, `say`,
  `kill`, `north`, `cast`, `rent`, `buy`, ...); an empty line; a line with a line break or any
  other control character; a line with a `;` anywhere in it. MMapper's frontend input path sends a
  line to MUME as one line and does not split at `;` (only MMapper's own client window does, at
  its configurable separator, `;;` by default), and MUME is not known to chain commands; `;` is
  refused all the same, so that "prac; drop all" can never be half sent, whatever a client or a
  later MMapper makes of it.
- Not in the list, though asked for: `practise` (MUME's help has only `practice`) and `affects`
  (MUME's command list has no such command). Read-only by MUME's help but not asked for, and left
  out until someone needs them: `weather`, `where`, `consider`, `levels`, `whois`.
- `look` and `examine` change nothing by MUME's help, which says nothing of who is told. Known
  from play and not from the help: a character that is looked at may be told so, and so may the
  room. A frontend that looks at
  people on its own account does something they can notice.
- To let another command through, add a row to the table; nothing else knows the list.

## 37. The prioritised Log (`MMapper.Log`)

Added 2026-10-10 (TODO 9.7b; the user's design). MMapper keeps sending every line on
`MMapper.Terminal.Output`, unchanged: that is the full transcript. In parallel it gives every line it
read from MUME a **priority from 0 to 10** and sends the lines above 0 on `MMapper.Log.Line`; the
client's Log shows only that stream. A line no rule knows gets **2**, so nothing is lost: the user
sets its priority with a click in the client, which sends a rule back to MMapper. MMapper applies
the rules; the client only edits them.

| Priority | What |
|---|---|
| 10 | tells and group tells (group tells also on screen) |
| 8 | narrates, yells, shouts |
| 6 | says, songs, emotes |
| 4 | damage, doors, group changes, important things happening to you or your group |
| 3 | other known important lines |
| 2 | every line no rule knows |
| 1 | known lines of little use (socials) |
| 0 | blocked: room info, the prompt, the pager, basic combat (blows, misses, parries, dodges), shop, guild, inn, stat, score, info and the player's own item listings (another's equipment or peeked inventory, from an examine or look, at 2 like the rest of that reply: `d.tag.items.other`/`.group`, FIX.189), plain replies such as `Ok.`, other dialogs' lines, creatures coming, going and fleeing (`move`, `combat.flee`; a groupmate's at 2, the player's own flee at 4; the user, 2026-10-11) |

### 37.1 Tags

The parser records for each chunk what its readers made of it (one `LineFacts` record, emitted after
every reader at the end of `MumeXmlParser::parse()`); rules match on these tags. A chunk hidden from
the terminal (a quiet command's reply, the MMXP level line) and twiddler chunks get no record.

`prompt`, `pager`, `quiet`, `room`, `room.desc`, `combat`, `combat.<kind>` (blow, flee, bash, death,
cast, condition, affect, rescue, assist, refused), `combat.<outcome>` (hit, parry, dodge, miss),
`login`, `account`, `container`, `door`, `refused`, `items`, `item`, `stat`, `score`, `info`,
`followers`, `shop`, `guild`, `inn`, `trophies`, `comm`, `comm.<kind>` (tell, gtell, narrate, yell,
shout, say, song, pray, emote, social), `move`, `magic`, `achievement`, `weather`, and `text` when
nothing else claimed the line. A message of communication over several lines is one record, and both
`text` and `plain` join them as one line: MUME's line breaks follow the player's line width.
An `items` line of the player's own listing (and of every container) is about `you`; one of
someone else's (`<Name> is using:`, a peek) has the owner among its names, so it is `other` or `group`.

### 37.2 Rules

Two layers: the shipped defaults (`:/log/rules.json`, indemma-libs `mumeproto/resources/log/rules.json`)
and the user's rules, kept by the host: the GUI's file `MMapper-log-rules.json` beside MMapper's settings
file, written atomically with a `.bak`; the core's memory, for one run (the game keeps them and sends them
again).

```json
{"version":1,
 "disabled":["d.ok"],
 "rules":[
  {"id":"d.gtell","tags":["comm.gtell"],"priority":10,"route":"screen"},
  {"id":"d.blow","tags":["combat.blow"],"priority":0},
  {"id":"d.hurt","text":"That really HURT!","priority":4,"route":"screen"},
  {"id":"d.sun.troll","text":"The sun rises in the east.","when":{"race":["troll"],"outdoors":true},"priority":10,"route":"screen"},
  {"id":"u17","text":"<N> pats you on the head.","priority":1,"created":"2026-10-10T21:04:00Z"}]}
```

- `text`: a template matched against the whole trimmed plain line. `<N>` a name, `<O>` a phrase
  (both `(.+?)`), `<Q>` quoted words (`[^']*`), `<#>` a number, `*` anything; runs of spaces match any
  whitespace; `\` escapes. `regex` (unanchored) is for hand-written defaults only.
- `tags`: all present; `notTags`: none present.
- `when`: `inFight` (a blow by or at you in the last 8 s), `grouped`, `race` (list, from
  Char.StatusVars), `outdoors` (the current room is not no-sundeath), `hpBelow` (fraction of max),
  `hpDrop` (fraction of max lost since the previous prompt, as Char.Vitals told it when the line came),
  `who` (`you`, `group`, `other`). A rule with an unknown `when` key is loaded inactive and listed under
  `inactive`. **`outdoors` is accepted and ignored** by both MMapper builds (FEAT.423 decision 4: the game
  has the map): such a rule is ranked as if it did not have it, and does not count as a `when` condition
  in the precedence. The shipped defaults keep it on the four rules that ask it (`d.s.sun_prewarn_troll`,
  `d.s.sun_rise_troll`, `d.s.weather_clear`, `d.s.weather_clouds`). The game does not evaluate it yet:
  how it would (what a line ranked by such a rule becomes indoors, and how the game learns a default
  rule's `when`) waits on a design decision.
- Result: `priority` 0-10 and `route` `log` (default) or `screen`.
- Precedence: the user layer beats the defaults (`disabled` switches default rules off); within a
  layer a `text`/`regex` rule beats a tags-only rule; then more `when` conditions; then the longer
  literal text; then the newer rule.
- A file with a higher `version` is read and never overwritten.

### 37.3 Packages (module `MMapper.Log`, subscribed as `MMapper.Log 1`; Session.State says `log: 1`)

```text
MMapper.Log.Line {"seq":812,"text":"<ANSI>","plain":"Kili tells the group 'heal'","priority":10,
                  "route":"screen","tags":["comm","comm.gtell"],"about":"group","rule":"d.gtell"}
MMapper.Log.Rules {"version":1,"file":"<settings folder>/MMapper-log-rules.json","user":[...],
                   "disabled":["d.ok"],"defaults":312,"inactive":[{"id":"d.swim","reason":"when.swimming"}]}
MMapper.Log.SetRule {"requestId":"r5","rule":{"text":"<N> pats you on the head.","priority":1},"sample":"Kili pats you on the head."}
MMapper.Log.DeleteRule {"requestId":"r6","id":"u17"}
MMapper.Log.RuleSaved {"requestId":"r5","ok":true,"id":"u17","samplePriority":1}
MMapper.Log.Explain {"text":"Kili pats you on the head."}
MMapper.Log.Explained {"text":"Kili pats you on the head.","template":"<N> pats you on the head.",
                       "tags":["text"],"names":["Kili"],"priority":2,"rule":null}
```

- A watched room's line (section 14, "Watched rooms") has `route` `watch` and `watch`, the room's
  name; no rule ranks it.
- `Line` is an event (not replayed), sent only for priority 1-10, one package per line as soon as the
  line is ranked (since FEAT.423 step 5d; before it they were batched per prompt window, flushed at the
  prompt, the pager, or after 250 ms). A frontend that wants batches makes them. Only lines from MUME are
  classified.
- `Rules` is state: replayed on subscribe and sent again after every change. It lists the user layer
  in full and only the count of defaults. `file` is there only where the host keeps the rules in a file (the GUI).
- `SetRule` without an `id` adds a rule (MMapper names it `u<n>`); with one it replaces it. Only the
  driving frontend may set or delete; others get the existing `read-only` error. `RuleSaved` errors:
  `invalid-rule`, `unwritable`, `newer-file`. Deleting a default (`d.*`) adds it to `disabled`.
- `Explain` asks for a line's suggested template and the rule that ranked it (MMapper keeps the last
  1000 classified lines). The template replaces quoted speech with `<Q>`, numbers with `<#>`, and known
  names (the line's names, `*starred*` names, the room's and the group's characters) with `<N>`.
  A line older than that buffer gets a template with `tags: []`.

### 37.4 Defaults

Made by `indemma/tools/research/log_rules_seed.py` into `src/resources/log/rules.json` from the table
above (tag rules), `storage/logs-survey/situation-rules.json` (priority kept; states mapped to `when`,
rules needing states MMapper lacks loaded inactive) and the triage's "do not show" lines (priority 0)
and "must have" lines (priority 3, route `screen` where the triage said so), as templates.

## 38. The list of commands (`MMapper.Command`)

Added 2026-12-22 (FEAT.715 step 2, ADR 0520; `CommandList.cpp` in mumeproto, `CommandWords.cpp` in mumetext).

MMapper keeps one list of every line that goes to MUME. The frontend names a line when it sends it and is told each change of its state.
It subscribes with `MMapper.Command 1`; `MMapper.Session.State` says `commandState: 1` where the list exists. Without it, nothing changes.

### 38.1 `MMapper.Input.Command`, the optional fields
```json
{"text": "buy 3", "id": "c-17", "sender": "button", "source": "shop"}
```
- `text` as before. The three others are optional; a client that sends only `text` works as today.
- `id`: a string of 1 to 128 characters, made at the press. Missing, empty, too long, or still in the list: the core makes its own. The line
  is sent in every case.
- `sender`: `typed` (also when missing or unknown), `button`, `alias`, `action`, `script`, `dialog`, `read`. `source`: free name of the window or script.
- Line breaks in `text` make several lines, each with its own state. The first has `id`, the next `id#2`, `id#3`. The core does not split at `;`.
- An empty line and the answer to a pager are sent but are not in the list.
- The line leaves at once, in the order given. Nothing here holds or reorders it.

### 38.2 `MMapper.Command.State`, event, sent to a frontend that attaches for each line still listed
```json
{"id": "c-17", "text": "buy 3", "sender": "button", "source": "shop", "costs": true,
 "state": "unclear", "reason": "no answer", "mayHaveHappened": true, "ground": "",
 "answer": [], "ageMs": 5012, "sentMs": 3}
```
| Field | Meaning |
|---|---|
| `id`, `text`, `sender`, `source` | as given. Two more senders come from the core: `core` (its own settings) and `other` (another program on the same core) |
| `costs` | the core's table: buy, sell, mend, resize, rent, practise with a name, give, drop, quit, with MUME's abbreviations |
| `state`, `reason` | the table below |
| `mayHaveHappened` | whether MUME may have done it: true for sent, done, unclear |
| `ground` | for done: `words`, `state` (the character left the game) or `order` (only "it was answered", not "it worked"). For refused: `words`. Otherwise empty |
| `answer` | the lines taken as its answer, without colour, at most 32 of at most 1024 characters. Words heard before stay: a price after `rent`, unknown words before the real answer |
| `answerCut` | true, only when the answer had more lines than that |
| `ageMs` | how long ago it was asked for, when this was sent |
| `wireSequence` | Optional departure number assigned when a tracked line leaves the core, starting at one for a new command list. Absent for lines that never left. |
| `sentMs`, `answeredMs` | time from asking to leaving, and to the answer; absent until then |
| `operation` | only for a line of a trade request: `{"id", "action", "step", "steps", "done", "refused", "unclear"}`. `id` is the request's, the line's own id is `<request id>#<step>`; `steps` is 0 when practising up to the limit. The three counts are lines of this request by state now |

A hidden read (`MMapper.Input.Quiet`) is in the list with the request's id and the sender `read`.

| State | Reasons | Ends? |
|---|---|---|
| `waiting` | `leaving` (inside the core, not at the border yet; normally 0 ms), `earlier command` (a later step of a dialog) | no |
| `sent` | empty, or `busy` while MUME's spinner turns | no |
| `done` | empty; `quote` (`value` and `offer`: only a price was named, nothing was traded); `partly refused` (`get all`: some taken, some not) | yes |
| `refused` | `no such thing`, `closed`, `refused`, `asks to repeat` (the first `rent retire`) | yes |
| `dropped` | `never left` (it cannot come to the border any more; said after 5 s), `taken back`, `cancelled` (its dialog ended), `answered the pager` (the pager ate it), `list full` (a line of the core's own, not sent), or an end below | yes |
| `unclear` | `unknown answer` (its turn, but no known words: they are in `answer`), `fits two commands` (see Corrections), `no answer` (5 s), `passed over` (a later line was answered first), `list full`, or an end below | may be corrected |

The ends: `disconnected`, `left the game`, `echo changed` (a password is being typed), `session released`. They turn `sent` into `unclear`
and `waiting` into `dropped`, or into `unclear` if the core cannot prove that the line stays back. `rent` and the second `rent retire`
are `done` by `state` only when MUME says that the character was put up, `quit` only at MUME's goodbye. A death says neither: they become
`unclear`, `left the game`. A first `rent retire` is forgotten after one minute or a change of room.

**The border: `sent` and `dropped`.** A line is `sent` from the moment the proxy puts its bytes into the core's outgoing buffer, which
the host empties with `takeToMud()`. Nothing is taken back from there: a slow, blocked or lost connection makes it `unclear` with
`mayHaveHappened` true, even if the host never wrote it. `dropped` means that the bytes did not reach MUME as a command and never will: a later step still held, a line refused
or kept before the border, or one eaten by a pager. The core never sends a line after it said `dropped`. While anything is still
between the list and the border, no line there is called `dropped`.

**When it is sent.** Once when the line enters the list, at every change of `state` or `reason`, and when an `unknown answer` gets more words. Only that line is sent, whole.

**Corrections.** A line that is `unclear` keeps listening for its own words, for 5 s after its clock ran out or its last change. A late answer then turns
it into `done` or `refused` with the same `id`, also after its `Trade.Operation` has ended. So a client must accept a change after
`unclear`; after `done`, `refused` and `dropped` nothing more comes. After an end nothing corrects a line any more.
If the words fit an older `unclear` line that costs and a newer line too, the older one stays `unclear`. A newer line that costs becomes
`unclear`, `fits two commands`, with the words in `answer`; a newer one that costs nothing takes the answer.

**Dialogs.** `unclear` does not end a step at once. The step listens until its own words come (the dialog goes on, the list is corrected)
or its 5 s are over; only then `Trade.Operation` says `no clear answer` and the later steps are `dropped`. Exception: at unknown words of the keeper
to `mend` or `resize` the operation is `done` with those words, while the line stays `unclear`. A series stops at the first refusal; the later steps
are `dropped`, `cancelled`. Only the first `rent retire`, `refused` with `asks to repeat`, goes on (and counts in `refused`).

**A client that attaches or subscribes later** gets one `Command.State` for each line still in the list, oldest first. A line leaves the list 5 s
after its last change, without a message.

**Never in the list:** what is typed before the character is in the game (name, password, account menu) and while MUME hides the typing.
Those lines are sent, and no `Command.State` comes for them, whatever id they had. A client must not wait for one there.

`MMapper.Char.Command` now carries the same `id` as the line's `Command.State`; for a line that is not in the list it is not sent.

### 38.3 `MMapper.Command.Drop`, sent by the driving frontend
```json
{"id": "shop-4#3"}
```
Takes back a line that is still `waiting` for an `earlier command`: it becomes `dropped`, `taken back`, and its dialog stops there. Any other
line cannot be taken back; the asker gets its `Command.State` again as it stands. An id that is not in the list gives `Session.Error`
`unknown-command`; from a client that only watches, `read-only`.

### 38.4 How an answer finds its line
At each prompt the text since the last one is judged. 1. Known words of an open line, the oldest first (`rent` hears a price and stays open). 2. A block that begins with
an empty line is unasked. 3. Otherwise it is the turn of the oldest sent line: cheap and without known words `done` by order, any
other `unclear`. A bare prompt answers only `look <direction>`, `flee`, `change`, `dismount`, `kill`, `bash`, `roll`. Lines with their own mark (tells, fights, movement,
weather) answer nothing, except when they begin with "You" or are a room's text and the line has no known words (`say`, `north`, `kill`).
"Ok." is no answer to a shop, inn, guild or reading command. The clock is 5 s from leaving; it stands still while the spinner turns or
the player reads a pager.

Known words in this step: list, buy, sell, value, mend, resize, prac, offer, rent, trophy, stat, score, info, inventory, equipment, get, put, drop,
give, wear, remove, wield, hold, light, eat, drink, butcher, open, close, and refusals of the other item commands. `mend` and `resize` are `done` only when
the keeper named money. All others are by order.

### 38.5 Examples (only what changes is repeated)
**1. Typed `look`**
```
> Input.Command {"text":"look","id":"t-1","sender":"typed"}
< Command.State {"id":"t-1","text":"look","sender":"typed","source":"","costs":false,"state":"waiting","reason":"leaving",
                 "mayHaveHappened":false,"ground":"","answer":[],"ageMs":0}
< Command.State {... "state":"sent","reason":"","mayHaveHappened":true,"ageMs":1,"sentMs":1}
< Command.State {... "state":"done","ground":"order","answer":["The Common Room", ...],"ageMs":95,"sentMs":1,"answeredMs":95}
```
**2. Buy, answered late** (trade request `shop-4`)
```
> Trade.Request   {"id":"shop-4","action":"shop.buy","number":3}
< Trade.Operation {"id":"shop-4","status":"running","step":1,"steps":1, ...}
< Command.State   {"id":"shop-4#1","text":"buy 3","sender":"dialog","source":"shop","costs":true,"state":"waiting","reason":"leaving",
                   "operation":{"id":"shop-4","action":"shop.buy","step":1,"steps":1,"done":0,"refused":0,"unclear":0}, ...}
< Command.State   {... "state":"sent", ...}
  5 s without an answer
< Command.State   {... "state":"unclear","reason":"no answer","operation":{... "done":0,"unclear":1}}
< Trade.Operation {"id":"shop-4","status":"stopped","reason":"no clear answer","unanswered":true, ...}
  1 s later: An armourer tells you 'That will be 2 gold.' / You now have a helmet.
< Command.State   {... "state":"done","ground":"words","answer":[both lines],"operation":{... "done":1,"unclear":0}}
```
**3. A hidden `prac`, the lamp-lighter first**
```
> Input.Quiet     {"id":"q-9","text":"prac"}
< Command.State   {"id":"q-9","text":"prac","sender":"read","costs":false,"state":"waiting","reason":"leaving", ...}
< Command.State   {... "state":"sent", ...}
  (empty line) / The lamp-lighter lights the lamp. / prompt:   shown in the terminal, no Command.State
  the table / prompt
< Command.State   {... "state":"done","ground":"words", ...}
< Input.Reply     {"id":"q-9","status":"done","lines":[the table], ...}
```

## 39. MUME's questions (`MMapper.Question`)

A question of MUME's that lists its choices (`[yes/no]`, `(y/n)`) and now waits for an answer. The frontend subscribes with
`MMapper.Question 1`. It is a state: a frontend that attaches later gets an open question.

```json
{"open": true, "id": 3, "text": "Are you sure you want to leave retirement?", "choices": ["yes", "no"]}
{"open": false, "id": 3}
```
`id` counts up. `choices` are as MUME wrote them. The answer is sent as `MMapper.Input.Command`, like any line.
While the question is open MMapper sends MUME nothing by itself, however long that lasts: automatic reads wait with the reason
`question open`, and a series (`MMapper.Trade.Request` with several steps) stops with it before its next line. The player's own
lines, buttons and reads go out.
