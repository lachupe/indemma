---
id: "FIX.2067"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2067 — Floating tells sit a bit higher above the action bar
## Goal and scope

Request: the user, 2026-12-27: "move the tells notification area a bit higher"
Outcome: the floating messages (tells, group tells, `#tells`) end 8 % of the window's height higher than now, clear of the action bar. Width, side and order stay.

Fact and owner: src/runtime/hud/hud.gd, where it places `messages` (now ending at `strip_top - margin`)

## Acceptance

- The lowest floating line ends 8 % of the window's height above its old place, at every window size.
- Five one-line messages do not run into the prompt field above them at 1920x1163 and 1280x720.

## Validation

- check: bottom_bars_smoke

## Decisions and evidence

- "A bit" read as 8 % of the height (about 90 pixels in the user's window): the session's choice, easy to change.

## Handoff / resume

Next action: Sonnet worker in worktree mume3d-tell-names, own commit on feat/tell-names-1227.
