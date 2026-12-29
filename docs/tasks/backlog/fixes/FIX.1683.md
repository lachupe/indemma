---
id: "FIX.1683"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "8048 east: no diagonal split across the four arched window recesses; 1709 west: one plaster tone across the north wall, no seam, the right wall not near white"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Picture check of 8048 east and 1709 west from the views in the Origin section"
deep_check: "The same two views after the fix, read as a pair"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1683"]
track: "House kit track"
user_word: {"quote": "Please, go over status board questions, alerts and similar. Close, remove, finish everything that is not relevant any longer", "day": "2026-12-29", "source": "chat with session Orga Small; applied to FIX.1683 (neither fault shows, checked 12-26) and FIX.1984 (no fault for a player, checked 12-27)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-29"
---

# FIX.1683 — Small faults seen in the closing pictures of 25 Dec
## Goal and scope

Request: the small faults the closing review of 25 Dec found in the pictures, not covered by another ticket (review: storage/topics/feat-633/review-43/claude-1221/closing-review-1225.md).
Outcome: each room below looks as its own picture shows it fixed; nothing else changes.
Depends on: none
Constraints: House kit track (docs/plan/house-kit-track.md).

Fact and owner: none new

## Acceptance

- 8048 east: the four arched window recesses show one stone tone, with no hard diagonal split between a cream half and a grey half (storage/topics/feat-633/review-43/claude-1221/after-bake-1225/pics/a4-8048-east.png).
- 1709 west: the plaster of the north wall keeps one tone; no seam a third of the way from the right pillar, right of the third window, and the right wall is not near white (storage/topics/feat-633/review-43/claude-1221/after-bake-1225/pics/a4-1709-west.png).

Capture rooms: 8048 1709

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

## More seen on the bake of 25 Dec

Seen in storage/topics/feat-633/review-43/claude-1221/after-bake-1225/pics, not looked into: Tharbad, a small hut stands askew on top of the north gate and a dark zigzag trench line runs through the land north of the wall (a5-11540-town-above-high.png); 1880 Michel Delving, a hard-edged grey slab in the grass before the house (a6-1880-ground-orbit.png); 3858 Fornost stables, a black void behind the door (a2-3858-eyes-west.png); 1709 Grey Havens, a bare hall with a stray cone (a4-1709-west.png).

## Spikes at Tharbad's docks

11597 seen from above: brown sawtooth spikes along the yard's walls, a zigzag line at the water and a brown block at the right (storage/rented/results/feat-tharbad-rest-1224-1225-010419-1011689/pics/n11597_orbit.png). By reading: single triangles of FrameLand.step_face, and the retaining face; not from a House kit branch.

## Tharbad's north gate seen from above, 2026-12-25

Picture s-93651-user.png (rented run fix-sentry-floor-1685-1225-1225-021809-2451552, main plus FIX.1685): a round green door in a pale oval ring stands free on the ground west of the sentry house 93651, near 11214; it belongs to no house there. The sentry house also cuts into the town wall's south-west tower. Cause of both not looked for yet.

## Tharbad's north gate seen from above, 2026-12-25

Picture s-93651-user.png (rented run fix-sentry-floor-1685-1225-1225-021809-2451552, main plus FIX.1685): a round green door in a pale oval ring stands free on the ground west of the sentry house 93651, near 11214; it belongs to no house there. The sentry house also stands very close to the town wall's tower. Cause of both not looked for yet.

## Moved out 2026-12-25

The round green door by 11214 and 93651 is now FIX.1730.

## Decisions and evidence

2026-12-26, Bugfixing: neither fault shows any more. 8048's arched recesses are one tone each at 9, 13 and 22 h; 1709 west is one plaster tone, no seam, no spire in the floor. What removed the split tone was not traced. No code change. Pictures: storage/rented/results/fix-1473-bank-shards-trunks-1226-1226-030834-1096340, ...-013518-4141112. Proposed for closing on the user's word.

## Closed by the user, 2026-12-29

> Please, go over status board questions, alerts and similar. Close, remove, finish everything that is not relevant any longer

Source: chat with session Orga Small; applied to FIX.1683 (neither fault shows, checked 12-26) and FIX.1984 (no fault for a player, checked 12-27). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
