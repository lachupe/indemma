---
id: "FIX.1337"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "One spoken line heard from markup, channel package and group package is one entry in either order; a hyperlink shows its words and nothing of its address"}
topic_plan: "self"
fast_check: "tests/ansi_strip_smoke.gd, tests/wave4_text_core_smoke.gd, tests/session_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
landed: "c39a0437cd86 2026-12-22"
landed_work: "c39a0437cd86"
implementers: ["650beea8-1922-568e-b4e9-39c31cd8a06e", "mume-c6"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["session_smoke", "wave4_text_core_smoke", "ansi_strip_smoke"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "c39a0437cd86 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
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

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: session_smoke, wave4_text_core_smoke, ansi_strip_smoke
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
