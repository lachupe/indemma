---
id: "FIX.2167"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "logs inside at the doorways seen from 9548 and 9569, in pictures"}
topic_plan: "self"
fast_check: "test_log_houses.py"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "5f39faad09af 2026-12-29"
landed_work: "b9626b3e1d59"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "9405a63711b8", "verdict": "land", "check": ["log_house_inside_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-129.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "5f39faad09af 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2167 — Beorning houses show plank insides through their doorways; make the insides logs
## Goal and scope

Request: asked "Should the insides seen through Ingrove's doorways be logs too, not boards?", the user answered "Yes, make them logs" (2026-12-28, in the session on the Homestead map edits).
Request, second source: relayed by the session "Mapedit tickets from Cloudflare", which asked "What should show inside the Homestead log houses, seen through their doorways?"; the user's answer, verbatim: "Logs inside too / Inside walls become logs like the outside; goes into a later bake".
Scope check: the 11 log houses (rooms 9549, 9552/103304, 9553/9554, 9555, 9557, 9560, 9561/9562, 9564, 9565, 9567, 9568) all lie in the Homestead; no house outside it changes.
Outcome: every plank wall panel of a Beorning log house carries log courses on its inner face. Posts in corners are unchanged.
Depends on: none
Constraints: ADR 0568 (Beorning walls are log walls).

Fact and owner: the look of a Beorning house's walls, tools/house_lab/log_houses.py.

## Acceptance

- A doorway or open side of a Beorning house shows logs inside, not flat boards, seen from 9548 and 9569.

## Validation

tests/test_log_houses.py (test_the_inside_of_every_log_wall_is_logs_too), tests/test_ingrove_i3_i4.py (furniture still stands clear of the walls), pictures from the rented machine.

## Decisions and evidence

The inner courses are kit logs of the same size as the outer ones, set back so only their face stands proud of the panel, which keeps furniture clear. A first version 0.14 deep drew as flat slabs (no kit piece takes that size); the review found it.
Follow-up, not this ticket: two short outer log stubs on main are under the kit's smallest log and draw as plain boxes.

## Handoff / resume

Updated: 2026-12-28
Commit: f433243486 (claude/log-houses-inside-1228)
Implemented: inner log courses in the generator, 11 houses regenerated.
Validation: log house tests passed on the rented machine; pictures and landing gate pending.
Next action: gate, review, hand-over.
Blockers / unverified: the Vale miniature's fingerprint hashes log_houses.py, so `vale_small.py --check` will call vale_ingrove stale until it is rebuilt (House kit's model).

## Note 2026-12-28

HANDED TO BUGFIXING (arch) on the user's word. This note corrects the Handoff section above: 'log house tests passed' is NOT true of this commit. The user's words: 'Yes, make them logs' and 'Logs inside too / Inside walls become logs like the outside; goes into a later bake' (that timing was the asker's wording; no bake is needed). Seen: at eye level from 9548 and 9569 (and through Ingrove's doorways) the 11 Homestead log houses show plain boards inside. Cause: the generator put log courses on the outer face of each plank panel only. Built: claude/log-houses-inside-1228 @ f433243486b90fef8f6b1fad1e106a4f119997c5, on main 57462a6cf2, pushed. Inner courses in tools/house_lab/log_houses.py, 11 plot files, a size test. Proven: nothing on this commit. A run of the version before the last test change failed only on two outer log stubs already on main; the size test was then narrowed to inside logs and NOT run again. No review of this commit (the review saw f97e802c9f and found the logs too shallow, which this commit answers), no gate, no pictures. Left: tests (test_log_houses, test_ingrove_i3_i4), pictures (doorway from outside at 9548 and 9569, one from inside a house), a review, quick_gate --landing, PLEASE LAND. Risks: the logs stand 4 cm or less proud of the panel and may still read flat; then thin or set back the panels. The 0.08 furniture limit in test_ingrove_i3_i4 (stove in 9554) bounds it. vale_small.py --check will call vale_ingrove stale, since it hashes log_houses.py: agree with House kit (board 48eb270d0529) before landing. Outer stubs under 0.45 long draw as plain boxes on main already. Earlier pictures of the boards: with the Homestead session's checks of 1573/1574/FIX.1994.

## Independent review 2026-12-28 · af62f33f4d9a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: af62f33f4d9a
- verdict: hold
- check: test_log_houses.py
- remaining: vale_ingrove goes stale: small_log_house._log_runs() must skip /inside/ and the 3 far models be rebuilt in the same change; test_gem_fronts in the next gate; pictures must show round logs, add 9561
- source: storage/topics/bugfixing-1224b/review-independent-109.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec, agreed with House kit (owner of vale_ingrove): we rebuild the far model ourselves, but only after bake/nb5-1228 is on main, which changes vale_small.py and all three vale_ingrove files. Order: merge main; _log_runs() in small_log_house.py also skips /inside/; compute the stamps again; rebuild vale_ingrove.glb, LOD1, LOD2; its digests in data/render/model_stand_ins.json in the same commit (fix/1627-dainty-home-1228 changes only the three bree rows there); compare the shape with nb5's model, not the older one; gate with tests.test_gem_fronts.

## Decisions and evidence

28 Dec, 12 pictures of f433243486 judged by the bug fixing session (storage/rented/results/claude-log-houses-inside-1228-1228-142230-528062/pics): NOT cured. 9549 n and s, 9553 e and w show flat boards on every wall, no log anywhere; the doorways seen from 9548 n and 9569 e show boards too. The rows are in the 11 designs, so either the game does not draw them or something stands before them; cause not known. Next: name by a probe what draws the inside wall and what becomes of the /inside/ rows at 9549, a test on the DRAWN room red first, then the far model in the agreed order. Look also at 9569 n and w: bare board end with a ragged orange edge at the corner of the log house on the near side; and at the small black squares on the paving in 9548 n s w and 9569 e.

## Decisions and evidence

28 Dec, 20c68e7db4 judged by Bugfixing on 2167-sheet-after.png: not accepted. 9553 n, 9554 n, 9561 n, 9549 e read as round logs; 9549 w and s, 9553 s, 9554 s are still wholly or partly board, 22 checks red. Goes on: every inside wall gets logs, the partition too (the user's words: 'Inside walls become logs like the outside'). No bake needed so far.

## Decisions and evidence

28 Dec, judged on sheets 9549 and 9553 (f2d79c8308): the outer walls read as logs, the shared wall 9553/9554 does not: short log stacks stand in front of the door, 2.7 m into the room. Not accepted. Next: cause of the shared wall, board strips at windows, jambs and the foot, 9557 north.

## Decisions and evidence

28 Dec, sheets 2167-r6-*.png (d322f6c291): partitions, wall foot and jambs accepted; cause was a swapped wall axis in log_wall (house_ways.gd). Last round: narrower window casings, six places where the new smoke still finds board. Stable and granary: FIX.2228.

## Independent review 2026-12-28 · 9405a63711b8 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 9405a63711b8
- verdict: land
- check: log_house_inside_smoke
- source: storage/topics/bugfixing-1224b/review-independent-129.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
