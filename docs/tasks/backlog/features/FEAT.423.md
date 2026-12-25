---
id: "FEAT.423"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.423 — One home for our MMapper additions: the text parsing and the frontend protocol as libraries both MMapper builds use
## Goal and scope

Our additions to MMapper live twice: in the MMapper branch for Indemma (the GUI build, `mume3d` on lachupe, last GUI
commit 1ffda956) and in the stripped core (`exp/core-backend`, built into the game as `mumecore`, ADR 0170). The core
was cut from `mume3d` (no GUI, map, path machine, MMapper commands, settings, emoji; then no I/O of its own), and each
cut edited the shared parser and frontend files; FEAT.414's sync was written on the core only. So every change is merged
by hand from one branch to the other, the two copies drift (2026-11-30: 22 frontend and 17 parser files differ, about
+700 / -6,700 lines), and on 2026-11-30 a landing pushed the core over `mume3d` by mistake.

The user (2026-11-30): extract the parser and frontend additions, "the stuff that gets extended and changed a lot,
like parser messages and some text handling logic" and "the websockets frontend protocol definition", into one or two
libraries, built once, "so that there is a single place where the protocol and text definitions are standing", used by
both the MMapper build for Indemma and `mumecore`.

**Names** (see "Names"): EXT = `indemma-libs`, LINES = `mumetext`, PROTOCOL = `mumeproto`. Nothing is created before the user's go. Below: LINES = the text library, PROTOCOL = the protocol library, EXT = their
repository.

## Names (the user picks one set; nothing is created before)

The user, 2026-11-30: "actually start with 'mume', libs are mume specific". The two libraries MMapper already has are
`mumecore` (the core library, ADR 0170) and `mumesync` (the position sync, FEAT.414): so "core" and "sync" are taken.

**Chosen 2026-11-30:** the repository is `indemma-libs` (the user: "Use indemma-libs for repo"). The libraries are
`mumetext` and `mumeproto` (set A's; the user named only the repository, so these stand unless the user changes them).

| Set | Repository | Text library | Protocol library | Notes |
|---|---|---|---|---|
| A (recommended) | `mume-libs` | `mumetext` | `mumeproto` | one word each, like mumecore and mumesync; CMake targets the same |
| B | `mume-shared` | `mume-text` | `mume-protocol` | spelled out; CMake targets mume_text, mume_protocol |
| C | `mumekit` | `mumelines` | `mumelink` | the game's words: lines read from MUME, the link to the client |

Whatever is picked also names the C++ namespace and the folder each MMapper branch adds as a submodule.

## What is extracted (measured 2026-11-30 on 1ffda956)

The files added under src/parser and src/frontend: 89 files, about 47,500 lines with src/resources/log/rules.json.

1. **LINES, the text side: moves almost as it is.** Every parser line reader (CombatLines, TradeLines, CharLines,
   CharAffects, CharFollowers, CharNeeds, CharRefused, ItemLines, RoomDoors, RoomContents, RoomSocial, ContainerLines,
   AccountLines, LoginLines, GameStateLines, WeatherLines, ExitLooks, CommGroup, SocialLines.inc, LineTags, LineText,
   LineReader, XmlElement, QuietCapture, ...), rules.json with LogRules and ImportantLog, protocol_vocab.json. They
   include Qt Core, MMapper's small helpers (global/macros.h 42 times, TextUtils 13, parserutils 8, Consts, utils,
   RuleOf5, Signal2) and a few value types (map/roomid, ExitDirection, coordinate, RoomFingerprint, mmapper2room's
   enums, proxy/GmcpMessage). Only ChunkFrame and TradeLines call the game observer: those calls move to the adapter.
2. **PROTOCOL, the message side: moves behind one interface.** FrontendMessages* (Account, Char, Room, Session, Time,
   Xml), FrontendJson, FrontendPublishers, FrontendReplayPolicy, FrontendSubscriptions, CommandRunner. They read rooms
   (map/RoomHandle), the MUME clock and the game observer, which differ between the two builds, so PROTOCOL defines a
   small host interface (a room by id with the fields the messages send, the time, the game events), and each build
   implements it.
3. **Stays in each build: the transport and the hooks.** FrontendServer and FrontendSession (WebSocket server in the
   GUI build, the in-process peer and FrontendSync in the core), the proxy seams, and the hooks in upstream files
   (mumexmlparser, abstractparser, gameobserver, GMCP: about 34 upstream files, a few lines each).

## Shape

- EXT is its own small git repository with two CMake targets, LINES and PROTOCOL (PROTOCOL links LINES), their tests
  (the MMapper tests of those files move with them), and a copy of the few helpers and value types they need, so they
  build without MMapper. Licence: GPL-2.0-or-later, as the code came from MMapper; the game already ships the GPL
  source offer (ADR 0178).
- Both MMapper branches add EXT as a git submodule and `add_subdirectory` it; each keeps only its adapter (the host
  interface over its own map, clock and observer) and its transport. Indemma's tools/release/native.sh and
  tools/build_native.sh build it through MMapper-core as today.
- A change to a game line or a protocol message is one commit in EXT plus a submodule bump in each MMapper branch, which
  cannot conflict. The merge direction rule stays until then: `mume3d` into `exp/core-backend`, never back.

## Steps (one branch each, gate, hand over)

Changed 2026-11-30 (ADR 0188): all four MMapper-side libraries live in indemma-libs, the core included.

1. Done: mumetext (the line readers and their 14 tests), indemma-libs 1fb8f14.
2. Done: mumesync (the position sync and TestMumeSync), indemma-libs 9e1fde2.
3. mumecore: MMapper's core (exp/core-backend) into indemma-libs with its tests and its standalone program, using
   mumetext and mumesync from the same repository; the MMapper commit it was taken from written down. Indemma's
   tools/native_libs.py, build_native.sh and release/native.sh then take the core from indemma-libs (with FEAT.427, the
   wrapper's rename); exp/core-backend is frozen.
4. The GUI build (MMapper `mume3d`) adds indemma-libs as a submodule, uses mumetext, deletes its copies; MMapper ctest
   green; the user's mapper builds.
5. Design the PROTOCOL host interface (a short note, reviewed before code), then move mumeproto (with LogRules,
   rules.json, ImportantLog and the trade messages' JSON test); both builds implement the adapter; ctests, the game's
   protocol smokes and one live check (the user's call) green.
6. land.sh and the MMapper lines in task records learn indemma-libs (its SHA where a change is only there).

## Acceptance

- One copy of every line reader, rules.json, protocol_vocab.json and every protocol message, in EXT; neither MMapper
  branch holds its own.
- A new game line added in EXT reaches the GUI build and the game's core by a submodule bump only.
- Both MMapper builds and their tests pass, and the game reads the same packages as before (protocol smokes).

## Validation

EXT's own tests; MMapper ctest on both branches; Indemma's quick gate with the rebuilt libmume_core; the protocol
smokes; a live check when the user asks for one.

## Decisions and evidence

- 2026-11-30, the user: mumecore moves into mume3d-libs too ("Move into mume3d-libs"), and the game's wrapper is
  renamed mumecore_godot (FEAT.427); ADR 0188.
- 2026-11-30, the user: go; repository lachupe/mume3d-libs created (public: the public MMapper fork includes it as a
  submodule, so it must be fetchable by anyone who clones MMapper). Names: set A's mumetext and mumeproto.
- Step 1 done (indemma-libs main, "mumetext: MUME's line readers moved out of MMapper"): the 26 readers and 14 test
  programs, Qt Core only, all passing. Host seams that changed: ChunkFrame takes a ChunkFrameListener (pager, quiet
  window ended, real prompt) instead of the GameObserver; RoomContentsTracker::receiveChars takes the Room.Chars change
  and its payload bytes instead of GmcpMessage; publishTradeReplies stays in MMapper. MMapper's helpers are copied
  under mumetext::text. LogRules and rules.json moved to step 5 (their test needs ImportantLog); TestTradeLines' JSON
  checks of the trade messages stay in MMapper as a protocol test until then.

- 2026-11-30, the user: the repository is mume3d-libs; mumetext and mumeproto stand for the libraries.
- 2026-11-30, the user: two libraries (text and protocol) in one place, used by both builds; names wait for the
  project rename; plan written, work starts after the user's go.
- Measured 2026-11-30: added files and their includes (git diff from the upstream base 7cc85eec8 to 1ffda956); the two
  branches' differences in src/parser and src/frontend (1ffda956 against 7bcd9e9a).
- Estimate: step 1-3 about half a day for one worker, step 4-5 about a day.

- 2026-11-30, the user reviewed the mumeproto design note (mume3d-libs docs/mumeproto-design.md): two libraries, no
  mumeevents; one Map.Position for both paths (the core leaves MMapper's own ids empty); Session.State and LoginMemory
  are their own items; no outdoors() (the game decides); bleeding expiry and Log batching move to the game.
- Step 5a done (indemma-libs feat/mumeproto-5a): the game observer (the two copies merged), the MUME clock and
  GmcpMessage live once in mumeproto. The user accepted two deviations from the note:
  - mumeproto is not standalone: it compiles against its host's own foundation (global/, map/) through
    MUMEPROTO_HOST_DIR and MUMEPROTO_HOST_LIBS; the helpers stay in each build ("fits the use case"). 5b-5e follow it.
  - The clock ticks on the same HostTimer hook as the trade pacing (two timers through the hook, not one); the clock
    signals sig_startEpochChanged and the host writes the config ("let it be").

- Step 5b done (indemma-libs feat/mumeproto-5b): the files both builds had the same live once in mumeproto:
  CommandRunner, ViewerClaim, FrontendReplay{Cache,Policy,State}, FrontendSubscriptions with GmcpModule (out of
  proxy/), TradeMessages, the Account, Char and Xml builders (mumeproto/FrontendMessages.h) and the shared JSON helpers
  (mumeproto/FrontendJson.h; roomRef/putRoomRef stay per build). CommandRunner paces itself on the HostTimer hook
  (250 ms while busy); FrontendServer's m_runnerTimer is gone. TestCommandRunner and TestTradeMessages run in
  indemma-libs. Golden frames and protocol_vocab.json unchanged.
- Step 5c done (indemma-libs feat/mumeproto-5c): the host interface, mumeproto/Host.h (FrontendHost: currentRoom()
  gives a HostRoom, mapIdentity() the loaded map, GUI only). HostRoom: serverId, name, area, terrain and exits
  (exists, hidden, the room beyond) always; id, externalId, ridable, fingerprint and grid from the GUI's map
  (MMapper src/frontend/FrontendHostRoom); sync from the core (mumecore frontend/FrontendHostRoom over RoomPosition).
  The Room, Session and Time builders and FrontendPublishers (the package table, the session state it follows, the
  effects with the bleeding's end on the HostTimer hook, Time.State, the room snapshots) live once in mumeproto; each
  FrontendServer is the PublisherTarget (transport, per-connection Session.State, LoginMemory) and connects its own
  handlers (the Log, LoginMemory, the core's sync) first. One MMapper.Map.Position (decision 2): a field is sent when
  the host knows it; the GUI now lists every exit (`{}` for one to no mapped room, where it left it out) with
  `hidden` (its map keeps MUME's flag as the door flag HIDDEN), as the core does. The golden frames are one set in
  mumeproto/tests/golden/frontend/ (TestFrontendFrames): 20 packages, a gui-host and a core-host case for
  Map.Position, Room.Contents, Session.State and Weather.Ground, all 24 byte for byte the frames the two builds made
  before; each build's TestFrontend checks its host gives its cases. Indemma: the spec's 12.5 describes the one
  package with its optional fields; the reader (MapMatch: serverId, else sync) already took it from either link and
  is unchanged in code; protocol_frames_smoke replays both host cases, holds their shapes alike and places the body
  from either; the fixtures are the new golden set.
- 2026-11-30, the user accepted 5c's one change on the wire ("Accept, hand over"): the GUI MMapper now lists every exit
  of the room in Map.Position, an exit to a room not on its map as `{}` (it used to leave it out), and marks hidden
  exits from MUME's GMCP flag, as the built-in core already did.
- Step 5d done (indemma-libs feat/mumeproto-5d c95dcf4; the MMapper commit is in the `MMapper:` field): LogRules, ImportantLog,
  rules.json (mumeproto's own resource, `:/log/rules.json`) and LoginMemory live once in mumeproto, on the host's
  storage: Host.h gains account(), keychainAvailable(), saveAccount() (the GUI's configuration and keychain, the core's
  memory) and loadUserRules(), saveUserRules() (the GUI's MMapper-log-rules.json, now MMapper's FrontendLogRulesFile;
  the core's memory). The three jobs the note gives the game:
  - `outdoors` (decision 4): both builds accept and ignore it (the GUI no longer reads its map's sundeath flag);
    rules.json keeps it on its four rules (d.s.sun_prewarn_troll, d.s.sun_rise_troll, d.s.weather_clear,
    d.s.weather_clouds; the GUI's content, which ranks the same as the core's). The game does NOT evaluate it yet:
    it cannot know a default rule's `when` (Log.Rules sends only their count) nor what such a line becomes indoors,
    so that waits on the user (a package shape or a copy of the rules; see Blockers).
  - the bleeding's end (decision 5): FrontendPublishers' bleed timer is gone, and CharAffectsTracker no longer ends the
    bleeding by time (not even lazily at the next event): Char.Affects keeps `bleeding` with `refreshed` until a bind
    or a stat. The game ends it: CharAffects (src/runtime/session/char_affects.gd) drops a bleeding whose `refreshed`
    (else `since`) is BLEED_QUIET_SECONDS (90, the old timeout) old, in take_package() and in tick(), which a
    SceneTree timer (_watch_bleeding()) calls when that time comes.
  - the Log window (decision 5): ImportantLog ranks and publishes each line in receiveFacts(); WINDOW_MS, its timer and
    the pager flush are gone. The game needs no batching: Lines always came one package each and the Log view
    appends one entry at a time (ImportantLog.add_line(), ConsolePanel.add_log_entry()).
  HostTimer now carries exactly two timers: the clock's tick and the trade pacing. No package changed shape; the
  golden frames are unchanged. Spec: the header's changes, the bleeding entry, 37.2 and 37.3.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: indemma-libs feat/mumeproto-5d c95dcf43522b8a7e7d2016ff45677ff9e3cff4f0 (main fast-forwards to it); Indemma feat/mumeproto-5d
MMapper: https://github.com/lachupe/MMapper.git feat/mumeproto-5d 3c86edede7d5109713c9cce32c303e131c680623
Implemented: steps 1-4, 5a, 5b, 5c (landed 185bdde85) and 5d (see Decisions and evidence), except the game's own
  `outdoors` evaluation.
Validation: indemma-libs ctest 28/28 (fresh build dir; TestLogRules and TestLoginMemory now mumeproto's); MMapper ctest
  22/23 (fresh build-5d, RelWithDebInfo, tests, websocket and qtkeychain on; TestClient defaultCharacterEncodingIsUtf8
  fails the same at base); off-screen GUI start (Xvfb, software GL, gdb, a copy of the user's config naming adra.xml):
  stopped by SIGUSR1, quit through QCoreApplication::quit, exited normally, map sha unchanged; on the 5d native library
  (build_native.sh --clean --only=mumecore_godot) mumecore_godot_smoke 25, link_transports_smoke 19,
  protocol_frames_smoke 131, protocol_frames_contract_smoke 56, protocol_smoke 40, trade_windows_smoke 122,
  place_trade_smoke 17, char_affects 33, client_actions 39, effect_bubbles 61, effects_strip 106, examine_popup 100,
  highlight 99, important_log 37, log_hookup 16, log_rent 10, log_rule_editor 38, remember_login 11, action_rules 2395,
  input_routing 228 (with the map) pass; hud_lower_right_smoke ("the notices stand over the ongoing states", a
  layout check) and quiet_looks_smoke (17 level-check checks) fail the same with the base CharAffects.
  tools/quick_gate.sh: python 84/84, tests 4 of 5 (hud_lower_right_smoke, the layout check above, failing on main
  too); so tools/handover_check.sh refuses until that check is fixed on main (not this step's).
Next action: step 5e (FrontendHub out of FrontendServer; both transports become adapters); first the user's call on
  how the game evaluates `outdoors`.
Blockers / unverified: the game's `outdoors` (decision 4) needs a design call: how the game learns that a Line was
  ranked by a rule with `when.outdoors` (a field on MMapper.Log.Line, or the defaults' `when` in Log.Rules, or a copy of
  rules.json) and what such a line becomes when the room is not outdoors (hidden, or the rank without that rule, which
  only MMapper can work out); until then trolls get the sunrise lines indoors too, as the core already did. No live
  MUME session with 5a-5d (the GUI's new `{}` and `hidden` exits seen in tests only); a
  reused native/build-mumecore needs --clean once (stale moc)

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
