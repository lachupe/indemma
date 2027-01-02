---
id: "FIX.2559"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No tree stands on the drawn track seen from 184 and 202"}
topic_plan: "self"
fast_check: "named by the worker"
deep_check: "landing gate and pictures from 184 and 202"
requests: ["4c49142f365f308a8f25920c22edc152", "047f64875a1c61be573736088b9108a4"]
track: "Bugfixing"
---

# FIX.2559 — Trees stand in the middle of a road: south of the Old Sturdy Bridge (184) and on the trail north of 202
## Goal and scope

Request: the user's two reports from the game, 2027-01-02:
- 4c49142f365f308a8f25920c22edc152, room 184 (Old Sturdy Bridge): "Why is there a tree right in the middle of the road?"
- 047f64875a1c61be573736088b9108a4, room 202 (Trail through the Forest): "Also a tree in the middle of the road"
Outcome: no tree stands on the drawn track of a road or trail, unless the room's own words put it there.

## Acceptance

- From 184 looking north no dead tree stands on the track at the south end of the bridge.
- From 202 looking north no tree stands on the track.
- Trees on a drawn track are counted over the whole map, before and after; the ones words ask for are named.
Capture rooms: 184, 202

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

## Facts found 2027-01-02

- Pictures: `<keep>/finds/request-pictures/4c49142f365f308a8f25920c22edc152.webp` (a bare dead tree between the wheel ruts, just south of the
  deck) and `<keep>/finds/request-pictures/047f64875a1c61be573736088b9108a4.webp` (a leafy tree on the ruts where the trail meets the road).
- Which maker placed them is not looked up yet. A change of placing is a bake change: it goes with a planned bake, not alone.
