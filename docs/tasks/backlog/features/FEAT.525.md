---
id: "FEAT.525"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.525 — The watch-room panel
## Goal and scope

Everything that arrives with a watch key goes to its own panel beside the Log instead of the Log.

Kind and size: FEAT. Size: small-medium.

Scope:
  panel placed next to the Log; lines with **timestamp**, **scrollback**; **one window for all keys**, the
  key shown on every line, the **window title shows the current key only**; the remote lines never move figures or doors
  in the player's room. No picture-in-picture view.

The user's words: "we may add an extra panel for the watch room? it will take place though. i.e. add a watchroom
  <key x> panel next to logs, where everything you get with this key is redirected from the log. with timestamp,
  possibility to scroll up etc. Someone may repeatedly watch different rooms though - keep all in one window with key
  shown per alt, and window title showing current only?"

Fact and owner: none new; reads the row added by FEAT.520

## Acceptance

- no watch-key line appears in the Log; every line in the panel has a timestamp and its key; watching a
  second room keeps the first room's lines in the same window and the title shows the new key; the panel scrolls back;
  the panel does not cover the Log or the transcript; panel and Log do not both show a line.

## Validation

quick_gate on the branch. Acceptance is rules a correct result satisfies, never map state. Perf tour (Mobile) and the user's look as the ticket says; no bake unless the gate's stale-from stage says so. Size limits only warn.

## Decisions and evidence

Source: indemma-knowledge, readings/spell-effects-2026-12-05/ (visual-design.md, start with its "Decisions"; review.md, Fable's review, order in its section 4, the user's verbatim answers at its end; tickets-draft.md, where this was FEAT.525).
Rules for every ticket of this set: all effects written by us (own shaders, CPU particles), no packs; the muted style of the user applies throughout; the facts registry row for "what an event looks like" arrives with FEAT.520.
Dependencies: FEAT.522 (prefix handled once in MMapper).

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none yet (record only)
Implemented: nothing; ticket written from the study.
Validation: none yet
Next action: pick up when its dependencies allow.
Blockers / unverified: none

## Refresh 2026-12-22

Ready: its dependency FEAT.522 is done (159a7eb931, 2026-12-10).
