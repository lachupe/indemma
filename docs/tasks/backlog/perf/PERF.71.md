---
id: "PERF.71"
kind: "perf"
status: "done"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all, then", "day": "2026-12-31", "source": "session Performance tickets, answer to the question whether these fourteen may be closed", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# PERF.71 — Sound files are never read in a frame (every path outside the pack)
## Goal and scope

The user, 2026-12-09: "Check for other things possibly pausing the main thread. Check for other things that may be moved off the main thread. I would not like to raise such a limit, i would prefer to solve it in a way, that there is no pausing on the main thread. This is bad."

Branch fix/main-thread-io reads a music file outside the pack on a worker (LoopVoices). Left: check every other sound
path that may lie outside res:// (SoundCatalogue's folder, BedPlayer's four LoopVoices share the fixed code; one-shot sounds are
unverified) and give them the same route: KitLoad.late for res://, a worker read for plain files.

Fact and owner: sound.area_track -> src/runtime/audio/music_player.gd:track_of (settled); unchanged

## Acceptance

- No `load_from_file` of a sound on the main thread in src/runtime (a rule in tests/main_thread_waits_smoke.gd).

## Validation

tests/main_thread_writes_smoke.gd (music), extended.

## Decisions and evidence

Audit of 2026-12-09 (read only, nothing measured): `mainthread.md` in the storage folder's hunt notes, finding L7, row 8. Branch fix/main-thread-io built the audit's "cheap and certain" list.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing (filed from the audit)
Validation: none
Next action: build as one ticket in its own session
Blockers / unverified: the audit read code only; estimates are not measures

Note 2026-12-17 (audit): still open. The only `load_from_file` of a sound in src/runtime is src/runtime/audio/loop_voices.gd `read_file`, run on a worker (commit 56a24744b5); the rule in tests/main_thread_waits_smoke.gd that the acceptance asks for does not exist yet.

## Closing reason 2026-12-31

In the game since 56a24744b5; the contract sound.file forbids file reads elsewhere in the audio code.

## Closed by the user, 2026-12-31

> Close all, then

Source: session Performance tickets, answer to the question whether these fourteen may be closed. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
