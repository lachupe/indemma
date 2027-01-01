---
id: "FIX.2360"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "29a42101-26b3-5da6-908d-7615aaec9d97"
verification: {"scenario": "in pictures of 21851, 21890 and 21807 the mallorns pass through openings in the flet deck"}
topic_plan: "self"
fast_check: "tests/dressing_flet_keep_out_smoke.gd"
deep_check: "pictures on the rented machine"
implementers: ["29a42101-26b3-5da6-908d-7615aaec9d97"]
stage: "in-progress"
branch: "fix/flet-mallorns-1230"
worktree: "mume3d-red-woods"
assignment: {"session": "29a42101-26b3-5da6-908d-7615aaec9d97", "name": "29a42101-26b3-5da6-908d-7615aaec9d97", "machine": "archalpha", "worktree": "mume3d-red-woods", "branch": "fix/flet-mallorns-1230", "started": "2026-12-29T23:23:17Z"}
---

# FIX.2360 — Cerin Amroth: mallorns stand again, trunks through openings in the flet deck
## Goal and scope

Request: the user, 2026-12-30, on the session's proposal to stand the mallorns again with openings in the platform:
"Ok, bring them back and lets see how it looks like."
Outcome: the mallorns a943d715f8 dropped under elven flets stand again; the flet deck is cut round each trunk. The
commit's other parts (shrine, golden crowns, low side trees) stay.
Depends on: none
Constraints: walking space and ladder on the flet stay unblocked. Not to be landed before the user has seen pictures.

Fact and owner: none (`tools/facts.py who dressing_keep_outs.gd` names no fact).

## Acceptance

- A mallorn under a flet stands unless its trunk would cross the flet's exit lanes, its middle or its ladder opening.
- The flet deck has an opening round each mallorn trunk that passes it.
- Other tall trees under flets stay dropped.
- The user gets pictures of rooms 21851, 21890 and 21807.

## Validation

`tests/dressing_flet_keep_out_smoke.gd`, `tests/props_smoke.gd`; visual: pictures of 21851, 21890 and 21807 for the user.

## Decisions and evidence

Openings are a client mesh cut, no baked data. Side trees need no change (low band 2.4-5.4 m).
Stored dressing needs a re-bake before the mallorns show in play.
User approved ("Ok", 2026-12-30): "keep the mallorns where they crowd the flowers and beehive, and keep the ladder clear".
Flowers and beehive clearing spares mallorns under a flet; the ladder still clears them.
Open: the reading's own "tree" prop still clears mallorns (1, 1, 2 in 21851, 21890, 21807); rule unchanged.
Findings: `storage/tmp/flet-mallorns-1230/notes.md`.

## Handoff / resume

Updated: 2026-12-30 CET
Commit: f8e4bc1b66
Implemented: mallorns stand under flets, also among flowers and beehive; deck opening round each standing trunk.
Shown/hidden: 21851 4/3, 21890 4/2, 21807 4/2.
Validation: both smokes pass at f8e4bc1b66 with runtime dressing forced; no quick gate.
Next action: the user looks at the pictures; do not land before that.
Blockers / unverified: pictures show trunks through the deck but no visible opening rim; stored packs not re-baked.

## Note 2027-01-01

Closing review 1 Jan on main b23d4ebf76: mallorns stand again in the pictures of 21851, 21890 and 21807. Missing: the user's look at them, and one picture from a flet.
