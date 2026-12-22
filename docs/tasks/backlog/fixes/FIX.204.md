---
id: "FIX.204"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.204"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.204 — follow_protect_smoke red on main: the group stands across the top as cards since HUD v1 slice 2
## Goal and scope

`follow_protect_smoke` (fast tier) is red on main (`/home/aza/mume/storage/long-6525a62f2/base-fast/follow_protect_smoke.log`): "the leader's frame says leads and
following: leads · following", "`following` arriving ends the wait: leads · following", "and waits; the frame says
what is still so". Owned path: `tests/follow_protect_smoke.gd`.

## Acceptance

- The leader's and the one followed's frames say "leads" and "following" in the HUD as shipped; the test green.

## Validation

`./run.sh --headless --script tests/follow_protect_smoke.gd`: 93 checks, "follow protect smoke OK", exit 0.

## Decisions and evidence

First bad commit (bisect --first-parent 2eec44c91..414237e1e): 46609469c "Merge hud-v1-s2"; bisected inside its
second parent (21dcda73c..bd99987ce): **2f5f7bd40** "HUD v1 slice 2: the own-status block and the group across the
top". The HUD shows the group across the top as cards (GroupFrames `across`, Kind.CARD) from the user's mockup
(2026-10-10); GroupFrames.place_tags() stacks the bond words one under the other only on a column's FULL frame and
joins them with " · " elsewhere. That commit moved follower_frames_smoke to the column mode (`across = false`) but
left this test expecting a FULL frame with "leads\nfollowing".

Verdict: **stale test**. The test keeps the shipped HUD (across) and expects Kind.CARD and "leads · following" in the
three checks, citing 2f5f7bd40; tests/follower_frames_smoke.gd still checks the column's stacked words. No game
code changed (group_frames.gd belongs to package fast-hud and is untouched).

## Handoff / resume

Updated: 2026-10-15 (CEST)
Commit: on branch mume-da/fast-reds2 (the commit named "FIX.204")
Implemented: test only; no game code changed.
Validation: `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/follow_protect_smoke.gd`: 93 checks, exit 0; the branch's quick gate.
Next action: none
Blockers / unverified: none; nothing drawn or shown changes.
Proposed TODO / changelog text: "follow_protect_smoke green again (FIX.204): the group's cards across the top (HUD v1
slice 2, 2f5f7bd40) say 'leads · following' on one line."
