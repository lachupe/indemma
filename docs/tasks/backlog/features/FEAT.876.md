---
id: "FEAT.876"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the Group button in the lower right column opens the Group window and nothing stands beside the cards"}
topic_plan: "self"
fast_check: "menu_smoke, group_frames_smoke, hud_smoke, group_cards_drag_smoke"
deep_check: "landing gate and pictures"
---

# FEAT.876 — The Group button moves from the group cards into the people group of the lower right button column
## Goal and scope

Request: the user, 2026-12-28: "group button also takes a bunch of place. May be it belongs LEFT UP of the avatar", corrected at once: "No, place it with the other tools and buttons in the right lower corner, in the group it most belongs to".
Outcome: Group stands in the lower right column (side_column.gd) in the group of Who, Where, Whois and Comms; the room kept for it beside the group cards is given back.
Changes the place FEAT.812 gave it.

## Acceptance

- The button opens and closes the Group window from its new place, with picture, key hint and pressed state like its neighbours.
- No button and no empty room beside the group cards or in the top row, with a group and without one.
- The column fits at 1280x720 and at a large interface scale; pictures go to the user.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
