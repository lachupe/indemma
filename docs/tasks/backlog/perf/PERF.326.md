---
id: "PERF.326"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Cut per-line C++ parsing CPU time on recorded combat and shop logs by at least 3x with identical emitted packages and transcripts"}
worker_size: "medium"
topic_plan: "docs/plan/runtime-cpu-track.md"
fast_check: "indemma-libs ctest suite and mumecore_godot_smoke"
deep_check: "Timed replay of a recorded multi-thousand-line MUME combat and shop session through MumeCore before and after"
track: "Performance track"
---

# PERF.326 — Speed up mumetext and mumecore line parsing: PCRE2 JIT, literal hash table, single plainOf pass, and no duplicate VirtualSocket telnet pass
## Goal and scope

Request: the user, 2027-01-02: "Do a complete review of our CPU time in runtime. Currently just by reading code, mostly godot script, but also C++ / Seek ineffcencies, bad data structures use, constant cpu hogs, waits, wasted potential and bad smell".
Outcome: cut per-line C++ CPU cost in `indemma-libs` (`mumetext`, `mumecore`, `mumesync`, `mumeproto` `LogRules`) by enabling PCRE2 JIT (`.optimize()`), replacing >150 static literal regexes with $O(1)$ hash lookups + fast punctuation/prefix guards, passing pre-cleaned plain text once instead of 9–11 redundant ANSI/twiddler regex passes, bulk-decoding UTF-8 spans in `MumeXmlParser::parse`, bypassing the duplicate `UserTelnet` -> `VirtualSocket` -> `FrontendSession` no-op telnet pass, and making `FrontendSync::observationOf` lazy on `Confirmed` `serverId` moves.
Depends on: none.
Constraints: runtime C++ libraries (`indemma-libs` + `tools/build_native.sh --only=mumecore_godot` — zero rebake). Must preserve 100% of `indemma-libs` unit tests (`TestCombatLines`, `TestLineReaders`, `TestLogLines`, `TestTradeLines`, `TestItemLines`, `TestRoomDoors`, `TestCharLines`, `TestXmlElements`, `mumesync` tests) and `mumecore_godot_smoke` / `link_transports_smoke`. Read `indemma-libs` instructions before editing it.

Fact and owner: shared C++ parser and protocol contract (`docs/specs/mmapper_frontend_protocol_spec.md`, ADR 0470).

## Acceptance

- Compiled `QRegularExpression` patterns in `mumetext` and `mumeproto` (`LogRules.cpp`) enable PCRE2 JIT (`.optimize()`), and exact literal patterns in `CombatLines.cpp` (`g_affectLines`, `g_refusals`, `g_skillLines`) and `CharRefused.cpp` dispatch through $O(1)$ hash/string tables rather than linear regex scans.
- `MumeXmlParser::parse` bulk-decodes UTF-8 spans between XML delimiters instead of allocating a `Utf16StringBuilder` per codepoint, and passes pre-cleaned plain text once so downstream `mumetext` trackers do not re-run `plainOf()` and `removeTwiddlers` regexes 9–11 times per line.
- Terminal output in `MumeCore` / `FrontendSession` no longer UTF-8 encodes, `IAC`-doubles, writes to `VirtualSocket`, and re-parses every MUD chunk through a second `AbstractTelnet` state machine only to discard it in `FrontendSession::virt_sendToMapper()`.
- `FrontendSync::observationOf` skips UTF-16 -> UTF-8 name/description string allocations when `serverId` immediately confirms the room in `Sync::onRoom`, and `Sync::fit()` / `TextMatch::editDistance()` pre-normalize `seen` once and band Levenshtein rows to `O(n * limit)` without per-call heap vector churn.
- Timed replay of a recorded multi-thousand-line combat + shop MUD log through `MumeCore` runs at least 3× faster with byte-identical emitted packages.

## Validation

- `indemma-libs` `ctest` suite (all `mumetext`, `mumeproto`, `mumesync`, `mumecore` tests)
- `tests/mumecore_godot_smoke.gd`
- `tests/link_transports_smoke.gd`

## Decisions and evidence

- Static runtime CPU review of 2027-01-02 (`docs/plan/runtime-cpu-track.md`):
  - `mumetext/src/mumetext/CombatLines.cpp` (~372 `QRegularExpression`s), `CharRefused.cpp` (60), `RoomDoors.cpp` (22), `CharFollowers.cpp` (22), `RoomEvents.cpp` (19), `TradeLines.cpp` (~18), `CharLines.cpp` (~15), `ContainerLines.cpp` (12), `ItemLines.cpp` (6–26), `AccountLines.cpp` (5, called even while `isInGame()`), `mumeproto/src/mumeproto/LogRules.cpp` (108): zero `.optimize()` calls anywhere; ~700 PCRE2 bytecode evaluations per unmatched line; >150 exact literal strings compiled as regexes; 9–11× redundant `line_text::plainOf()` + `removeTwiddlers` regex runs on `chunk.plain`.
  - `mumecore/src/parser/mumexmlparser.cpp:58-68, 357-395`: per-codepoint `Utf16StringBuilder` (`std::u16string`) construction in `appendCodepoint`.
  - `mumecore/src/proxy/proxy.cpp:462` & `mumecore/src/frontend/FrontendSession.cpp:74-95`: every MUD chunk runs through `UserTelnet::onSendToUser` -> `VirtualSocket` -> `FrontendSession::onReadyRead` (`AbstractTelnet`) -> empty `virt_sendToMapper` (`// Discarded on purpose`).
  - `mumecore/src/frontend/FrontendSync.cpp:54-83`, `mumesync/src/mumesync/Sync.cpp:99-162, 316-322`, `TextMatch.cpp:31-58, 102-128`.
- Note on closure (ADR 0521): if landed solely in `indemma-libs` + rebuilt `libmumecore_godot.so`, follow `docs/agents/issue-tracker.md` (`indemma-libs:TestName` / `tools/land_stages.py libs` or paired branch here).

## Handoff / resume

Updated: 2027-01-02 CET
Commit: none
Implemented: nothing yet
Validation: not run
Next action: Fable confirms whether to split `indemma-libs` regex/telnet cleanup and `mumesync` cleanup or land together as one `indemma-libs` PR + `mumecore_godot` rebuild.
Blockers / unverified: none

## Note 2027-01-02

Fable, 2027-01-02: optimize() gains nothing per line: Qt 6 JIT-compiles each pattern at first use. Drop that item; the 3x target needs a timed replay of a recorded session before any work (no measurement exists yet).

## Note 2027-01-02

The user, 2027-01-02, on patterns compiling at first use: "First use might happens much later, right? I prefer to be ready". So the patterns are compiled at the core's start (this replaces Fable's note of today that dropped the item): the gain is no compile pause at a pattern's first line in play, not speed per line. The patterns are file-level constants in about 36 files of mumetext and mumeproto; the start pass must reach those tried only in some states (shop, inventory) too.

## Note 2027-01-02

2027-01-02 Fable: patterns ready at core start is written in the libraries, branch perf/regex-ready @ d66fdbb (pushed, not landed). 1181 patterns prepared in 32-54 ms on the link thread before the dialer; first combat line 14-19 ms -> 0.2-1.1 ms. Independent review (Opus) of 24899bf: land, two concerns, both closed in d66fdbb (TestMumeCore fails if prepareAll is not called; no pattern built after start except from data). Open before hand-over: build the game's native extension from the branch and run the game's session tests; MMapper not built and does not call prepareAll yet. TestQuestion fails on origin/main too.
