---
id: "FIX.2067"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "1cb99d09-4418-5005-b37b-87790bdf2f35"
verification: {"test": "bottom_bars_smoke: the lowest floating line ends 7.5 % of the height higher and five lines clear the prompt field"}
topic_plan: "self"
fast_check: "tests/bottom_bars_smoke.gd"
deep_check: "landing gate"
implementers: ["1cb99d09-4418-5005-b37b-87790bdf2f35"]
stage: "in-progress"
branch: "feat/tell-names-1227"
worktree: "mume3d-tell-names"
assignment: {"session": "1cb99d09-4418-5005-b37b-87790bdf2f35", "name": "1cb99d09-4418-5005-b37b-87790bdf2f35", "machine": "archalpha", "worktree": "mume3d-tell-names", "branch": "feat/tell-names-1227", "started": "2026-12-27T12:58:11Z"}
---

# FIX.2067 — Floating tells sit a bit higher above the action bar
## Goal and scope

Request: the user, 2026-12-27: "move the tells notification area a bit higher"
Outcome: the floating messages (tells, group tells, `#tells`) end 7.5 % of the window's height higher than now, clear of the action bar. Width, side and order stay.

Fact and owner: src/runtime/hud/hud.gd, where it places `messages` (now ending at `strip_top - margin`)

## Acceptance

- The lowest floating line ends 7.5 % of the window's height above its old place, at every window size.
- Five one-line messages do not run into the prompt field above them at 1920x1163 and 1280x720.

## Validation

- check: bottom_bars_smoke

## Decisions and evidence

- "A bit" read as 7.5 % of the height (about 87 pixels in the user's window; at 8 % five lines reached 2 pixels into the prompt field): the session's choice, easy to change.

## Handoff / resume

Next action: Sonnet worker in worktree mume3d-tell-names, own commit on feat/tell-names-1227.
