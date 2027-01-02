---
id: "FIX.2536"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "bugs-lorien"
verification: {"scenario": "one modelled trunk up to mid_to"}
topic_plan: "self"
fast_check: "mallorn_city_smoke"
deep_check: "the picture at 22531 facing east"
review: {"reviewer": "lorien-reviewer-2", "model": "opus", "day": "2027-01-02", "sha": "62096dfa0e09", "verdict": "land", "check": ["mallorn_city_smoke"], "source": "fresh agent, twice: 0970f2b967 and the tip; one trunk and stair at every distance, one box for all forms", "topic": {}, "recorded_by": "5c235dbf-c890-43d7-a356-d05fe72d88a6"}
implementers: ["5c235dbf-c890-43d7-a356-d05fe72d88a6", "bugs-lorien"]
stage: "handed-over"
branch: "fix/lorien-nobake-0102@62096dfa0e"
worktree: "mume3d-bugs-lorien-0102"
stage_note: "Reviewed land at the tip. Landing gate: 5 of 7 smokes, 33 of 34 python modules; the reds (far_levels_smoke rivendell_small, old_kit_smoke and test_old_kit_list 101801) are not touched by the branch; plain main fails far_levels on the same check and test_old_kit_list on the same room on that machine. handover_check refuses for those and for the store's own-rock files."
assignment: {"session": "5c235dbf-c890-43d7-a356-d05fe72d88a6", "name": "bugs-lorien", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-bugs-lorien-0102", "branch": "fix/lorien-nobake-0102@62096dfa0e", "started": "2027-01-02T11:04:32Z"}
---

# FIX.2536 — The great mallorn's trunk in Caras Galadhon is a smooth grey block from forty metres
## Goal and scope

Request: a trunk in the gold wood that reads as a smooth grey block (list of FIX.2533, picture lorien-22531-e.png)
Outcome: from a room's own ground the trunk of a great mallorn has its roots and bark; the coarse trunk stands only where the difference cannot be made out
Depends on: none
Constraints: a room's words decide the look
Cause: CityBatches.trees() draws the modelled bole (8797 triangles, foot 11.6 m wide) up to near_to, 48 m, and then bole-far (140 triangles, foot 7.8 m wide, no roots). The engine measures the distance to the middle of the mesh, 22 m up, so the change comes 42 m from the foot, where the trunk fills a third of the picture. The model has far levels of its own that are never used.

Fact and owner: the city's trees, `src/runtime/world/city_batches.gd`

## Acceptance

- A great tree of the city is drawn with its modelled trunk up to mid_to, and exactly one trunk is drawn at every distance.
- The stair of the great tree and its steps change together with its trunk.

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

## What the block at 22531 is, 2027-01-02

Not a trunk. 22531 is In the Shadow of a Bridge, and the scene dump finds the bridge model of 21966 at 6384, 1760 straight over the room; the picture is unchanged by the trunk fix. The grey block is most likely the pier of that white stone bridge seen from the water, named by its place, not by hiding it. Bridges are the water session's. What this ticket cures is another real fault found on the way: between 48 and 250 m the six great trees wore an enlarged wood-tree trunk and lost their stair. Proof: mallorn_city_smoke check_trunks, green 2027-01-02. The title is wrong for that fault.

## Independent review 2027-01-02 · 62096dfa0e09 · lorien-reviewer-2

- reviewer: lorien-reviewer-2
- model: opus
- day: 2027-01-02
- sha: 62096dfa0e09
- verdict: land
- check: mallorn_city_smoke
- source: fresh agent, twice: 0970f2b967 and the tip; one trunk and stair at every distance, one box for all forms
- recorded_by: 5c235dbf-c890-43d7-a356-d05fe72d88a6

## The grey block has its own ticket, 2027-01-02

FIX.2562 holds the grey block at 22531 with its evidence, for the bridge work. This ticket is about the trunks and the stair only.
