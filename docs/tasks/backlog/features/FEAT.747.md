---
id: "FEAT.747"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "C++ libraries and sync"
verification: {"scenario": "A line cut over two reads and changed by a rule is traced to both reads, the joint, the rule and its place on screen, with times"}
topic_plan: "self"
fast_check: "tests/inspector_smoke.gd"
deep_check: "tools/play_server.py check"
implementers: ["930ca363-2328-486c-9f19-35345df82498", "C++ libraries and sync"]
review: {"reviewer": "indemma-reviewer", "model": "Claude Opus 5.6", "day": "2026-12-24", "sha": "47ea69342495", "verdict": "land", "check": ["inspector_smoke", "indemma-libs:TestMumeCore"], "source": "<storage>/reviews/FEAT.747-2026-12-24.md", "topic": {}, "recorded_by": "unregistered"}
stage: "baking"
branch: "feat/trace-line-1223"
worktree: "mume3d-trace"
stage_note: "package nb1225"
assignment: {"session": "930ca363-2328-486c-9f19-35345df82498", "name": "C++ libraries and sync", "machine": "archalpha", "worktree": "mume3d-trace", "branch": "feat/trace-line-1223", "started": "2026-12-23T22:03:59Z"}
---

# FEAT.747 — Trace a line on screen back to MUME's bytes: every read, joint, reader, rule and place, with times
## Goal and scope

The user, 2026-12-23: "game sends 2 tcp packets, you receive them, separately (due timings), read in separately, they are placed togehter in
mmapper core, then you get them as one - you keep the info about that one and if possible about BOTH parts. On the screen I see highlight
<<< BASHED >>>, i want you to be able to tell, that this was 2 packets, joined, as this original text, with this line endings, got processed by
this and that actions, converted in this text. show on the screen. Everything with timestamps. I want you to have all this information at your
hands". Then: "check if the tcp part is possible without much fuss. If not, keeping information about raw bytes (concatenated) would already be ok".

Outcome: `trace WORDS` (and `trace` of a line by its number) answers the whole way of one line, each step with its time, in a running game, a test
session and a saved moment. It works in both directions: from words on screen back to the bytes, and from bytes to all they caused.

Not included: network packets as such. A program sees reads, not packets, and the link to MUME is encrypted. Two packets that arrive within
the same poll (about 1 ms) are one read, and the trace says "one read". No packet capture, no administrator rights.
Depends on: FEAT.744 (MUME's bytes with their places). Two repositories, indemma-libs first.
Constraints: ADR 0534 (one client connection, listening only, secrets masked), ADR 0213 and 0481 (one line engine decides what a line does).

Fact and owner: client.inspector, `src/runtime/app/game_hands.gd:GameHands`

## Design (proposal from reading the code, not yet built)

1. Reads. `LinkThread._poll_stream()` hands each read to the core on its own. Each `Indemma.Wire` piece is one read; it gets the link thread's
   time of the read (today the time is taken later, when the main thread records it).
2. The joint. `AbstractTelnet` counts the unpacked bytes; `TelnetLineFilter` keeps for each line the places of its first and last byte and its
   ending (CRLF, LF, prompt by GA, backspace). The places name the reads, so "two reads, joined after byte 5230" needs no guess.
3. What the core made. The parser works line by line, on one thread, and calls its readers directly. While a line is worked on it is the
   current origin, and `FrontendServer::sendTo` stamps each package with it. A line held back (`QuietCapture::Release`) or a reader that waits
   keeps the origin of what it held, so a package made later still names its line. GMCP passed on takes the places of its own block.
   A package no byte caused (a timer, a command) says so.
4. The stamp travels beside the package, never inside its payload: `MumeCore::takePackages()` gains it, no reader of a package sees it.
5. What the client did. The line engine's verdict (kind, rule, level, highlight, gag) is kept with the entry, as are what became of it: tab and line
   number, notice, floating text, sound, action, a gag or a move. The text before and after conversion are both kept.
6. Nothing of this is made or kept unless the record runs (developer options, a connected client). Secrets are masked as in FEAT.744.

Open: which readers keep a line for later (GameObserver's subscribers have to be gone through one by one), and the cost with the record on.

## Acceptance

- A line cut over two reads is traced to both, with the time of each, the joint's place, the original bytes and the line ending.
- A highlighted line names the rule that made it, the text before and after, and where it stood on screen, with times.
- A gagged line and a line moved elsewhere are traced as well: "nowhere, because of rule X".
- Every package made from text names its line; none is matched by content or time. A package without a line says what caused it.
- The same answer comes from a saved moment.
- With the record off nothing is counted, stamped or kept.

## Validation

- indemma-libs: TestMumeCore (places over every cut of a session, with and without MCCP), a test for held lines
- `tests/inspector_smoke.gd`, `tests/mumecore_godot_smoke.gd`, `tests/test_play_server.py`
- Deep: `tools/play_server.py check` with a line sent in two parts and a highlight rule. Never on the edit machine.

## Remaining limit

Accepted in review: a rule that sends a pass phrase later (after a wait) shows its own text to a connected client in its ran step before the inspector knows the phrase. That client can already ask for the rules, so it gains no new reach. Later traces and saved files mask it.

## Independent review 2026-12-24 · 47ea69342495 · indemma-reviewer

- reviewer: indemma-reviewer
- model: Claude Opus 5.6
- day: 2026-12-24
- sha: 47ea69342495
- verdict: land
- check: inspector_smoke, indemma-libs:TestMumeCore
- remaining: real MUME traffic not seen; cost while recording not measured in play
- source: <storage>/reviews/FEAT.747-2026-12-24.md
- recorded_by: unregistered

## Independent review 2026-12-24 · 47ea69342495 · indemma-reviewer

- reviewer: indemma-reviewer
- model: Claude Opus 5.6
- day: 2026-12-24
- sha: 47ea69342495
- verdict: land
- check: inspector_smoke, indemma-libs:TestMumeCore
- source: <storage>/reviews/FEAT.747-2026-12-24.md
- recorded_by: unregistered
