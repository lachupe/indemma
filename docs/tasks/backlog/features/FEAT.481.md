---
id: "FEAT.481"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
---

# FEAT.481 — Transcript mode: a full-screen transcript over the room view, the HUD's fight pieces on top, for intense PK

## Goal and scope

The user, 2026-12-03 (exact words), after FEAT.480 (the fight line as MUME's prompt): "Honestly, this goes in direction,
where i think opening up a full screen transcript and showing just some of the ui goodies will provide the battle interface
everyone always wanted. Without 3d. Haha" -- "It might be trully viable if someone gets into intense PK situation. Old habits
require old solutions. Yes, please. I mean we just need additional transcript mode with full screen below other widgets, but
covering the room view. And may be room info getting reduced, but that later. The slots need to hide, quick actions not show
up, fight prompts goes down to the lowest line text needs space." -- "Are we sure capable of showing walls and walls of
quickly flying text?"

A transcript mode, switched by a key and a menu entry: the transcript (ConsolePanel's main view) fills the screen under the
other widgets and covers the room view; the avatars, the group column, the effects and the lower-right corner stay on top;
the action slots hide, the quick actions don't show, and the fight line (FEAT.480) moves to the lowest line. The 3D view
stops drawing while it is covered (no world cost under the text). Room info reduced: later, not here.

## Acceptance

- One switch in and out; the layout is one HUD mode (Hud's layout owner), not per-widget flags.
- In the mode: the slots and quick actions are hidden, the fight line is the bottom line, the transcript uses the rest.
- The world view is not rendered while covered, and comes back as it was.
- Flood: a measured run of fast coloured text (at least 200 lines a second for 60 s, MUME's colours, a PK-like mix) at
  1920x1080 keeps frames inside the frame budget and memory flat, with today's 1000-line scrollback; the result is
  written down. If it fails, the transcript's append and trim path is fixed first (it appends once a frame and trims with
  remove_paragraph(0); full-width reflow of a RichTextLabel is the suspect).

## Validation

A layout smoke for the mode; the flood run as a perf probe (warns, never a hard red, AGENTS.md principle 2).

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: measure the flood first (its own slice), then the mode, after the UI package and FEAT.480
Blockers / unverified: the transcript has never been measured under a flood
