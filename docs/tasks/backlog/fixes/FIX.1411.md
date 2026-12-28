---
id: "FIX.1411"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The figure follows the drawn climb 8695-8749 both ways"}
topic_plan: "self"
fast_check: "a smoke of the walked line"
deep_check: "path_walk_smoke"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "98eadd96-ad25-5797-8023-ee0843e66119", "Bake", "Bug fix tickets", "Tickets Verification", "d869c508-761f-535d-9205-e0d6efccbc04"]
landed: "74f375af77ae 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1411 — A steep-path climb drawn as a ledge or ladder is not walked: the figure goes straight up the path's line (8695 to 8749)
## Goal and scope

Outcome: a figure going up or down a steep path that is drawn as a ledge, ladder or stair follows what is drawn (8695 to 8749), as on every other climb.

## Acceptance

- From 8695 to 8749 the figure walks the drawn climb, both ways, and does not pass through rock or air.
- One rule for every such climb; climbs that were right stay as they are.

## Validation

The fast check of the route above.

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

## Evidence 2026-12-22

Found by the review of FIX.1305 (REVIEW-9.md finding 2 in <storage>/topics/stabilize-1221), read at walker.gd:1031 and computed on the preview world4: on the climb of a steep path the figure ignores the ledge's course and walks the path's straight line; its side brushes the rock for 1.8 of 13.5 units, its middle never. The ladder drawn there before was not walked either, so nothing gets worse with FIX.1305. Wanted: the figure takes the drawn climb, as it does on a way between two rooms. walker.gd is held by House Kit branches today.

## Note 2026-12-24

Branch fix/1411-refix-1224 @ 1f06c0996f: walker.path_points now walks the drawn ledge/ladder piece (WayShape.walked) in place of the path line at its crossing, both ways; ladder faces play the climb (shared face_spans/climb_later). Added a check in tests/path_climbs_smoke.gd and a sentence in docs/current/ground-and-ways.md. UNRUN: no Godot, tests, lint or gate, no look at 8695-8749; the joins between the path line and the piece's ends are unverified. Not closed.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
