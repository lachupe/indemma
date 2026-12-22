---
id: "FIX.1337"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-c6"
verification: {"test": "One spoken line heard from markup, channel package and group package is one entry in either order; a hyperlink shows its words and nothing of its address"}
topic_plan: "self"
fast_check: "tests/ansi_strip_smoke.gd, tests/wave4_text_core_smoke.gd, tests/session_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["650beea8-1922-568e-b4e9-39c31cd8a06e", "mume-c6"]
stage: "handed-over"
branch: "fix/upstream-2612-client@c39a0437"
worktree: "mume3d"
stage_note: "gate passed on this commit; also run against the new core library: mumecore_godot, protocol_decoder and session smokes pass. Lands before the libs."
assignment: {"session": "650beea8-1922-568e-b4e9-39c31cd8a06e", "name": "mume-c6", "machine": "archalpha", "worktree": "mume3d", "branch": "fix/upstream-2612-client@c39a0437", "started": "2026-12-21T22:08:09Z"}
---

# FIX.1337 — MUME's own channels are listened to: one spoken line stays one line, and a hyperlink shows its words, not its address
## Goal and scope

The user, 2026-12-21: "Review the C++ libs we use. [...] The review the WHOLE code we use in indemma. For the pieces that we use shared with mmapper - try to avoid changes whatsoever. However warn for real critical things."

Outcome: the client is ready for the core of MMapper 26.12, which enables each channel MUME lists (Comm.Channel.Enable) and passes
`<link href>` on as an OSC 8 hyperlink. This change lands before or with that core.

- MUME then sends the same speech twice, as marked-up text and as Comm.Channel.Text. The comms feed keeps it as one entry, whichever comes
  first, and the same words said twice stay two.
- MUME's channel names (says, tells, tales, songs, yells, prayers, emotes, socials) go to their chips.
- strip(), scrub() and the terminal leave a hyperlink's address out and show its words.

Constraints: indemma-libs code is also built into the MMapper fork, so its own suites and the fork's ctest both hold.

Fact and owner: a spoken line heard from several sources, owner src/runtime/session/comms_feed.gd `_is_other_copy`; the end of an escape sequence, owner src/runtime/session/ansi_text.gd `escape_end`.

## Acceptance

- A tell, say, narrate, song, yell, prayer, emote or social heard both ways is one entry in the right channel, in either order.
- The same words said twice, or by two speakers, are separate entries.
- A hyperlink shows its text in its colour in the terminal and nothing of its address anywhere.

## Validation

tests/ansi_strip_smoke.gd and tests/wave4_text_core_smoke.gd. A live look at the Comms tab once the new core has landed.

## Decisions and evidence

That MUME sends Comm.Channel.Text only for enabled channels is upstream's comment in GmcpUtils; it was not checked live.

## Handoff / resume

Updated: 2026-12-21 Europe/Berlin
Commit: none
Implemented: on a branch, being gated
Validation: none
Next action: gate and hand over.
Blockers / unverified: none

## Note 2026-12-22

Handed over; the coordinator (Orga) takes it into the package nobake1222c, then libs main to 309c8a90, then MMapper mume3d to e56e83e2.
