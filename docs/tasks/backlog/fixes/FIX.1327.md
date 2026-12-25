---
id: "FIX.1327"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "From inside each house whose model draws the way, a shut door shows one leaf and blocks, an open door shows the same leaf swung and lets the body pass, and both sides agree after crossing and returning"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "house_entry_probe.gd --entry=11214:east reports one owner, one leaf and equal hits on both faces, open and shut"
deep_check: "Sample every same-frame model-drawn way with a door on main (84 rows): exactly one owner per face; two-frame portals (9e386b9f3c) and way_object doors unchanged"
implementers: ["91013d92-6920-40ba-89b2-c14c56704d00", "House kit"]
landed: "1f264223cd0c 2026-12-22"
landed_work: "1f264223cd0c"
track: "House kit track"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1327 — A house's own door is neither drawn nor blocking from inside (84 ways, Tharbad sentry first)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Standing inside a house whose model draws the way, a shut door shows exactly one leaf in the doorway and blocks the body.
- Opened, the same leaf stands swung and the body passes. Both faces report the same state, leaf count and passage after crossing and returning.
- One rule decides who draws and blocks the inside face for every way. No list of rooms, no special case for the sentry.
- Two-frame portals (9e386b9f3c), ways drawn by WayObject, open arches and the cutaway of the roof and front stay as they are.
- A test fails when any way with a door has no owner, or two owners, on either face.

## Evidence, 2026-12-21, main f8f05de054

`house_entry_probe.gd --entry=11214:east`: 11214 east shut 39 hits, 1 owner, 1 leaf. 93651 west shut 0 hits, 0 owners, 0 leaves. 7 of 61 checks failed, all here.
`way_object.gd` draws_face() is false for a `model:` drawer whose faces share a frame. `map_roof.gd` take_off(true) hides the model's own leaf, whose label is not in FRONT_PARTS. 84 rows in the review's count.
Log and review: `<storage>/topics/feat-633/review-43/tharbad-rt030-walk.log`, `claude-1221/bugs-main.md` finding 1.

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

## Note 2026-12-21

Scope: acceptance point 5 covers every way this branch decides. The three rows whose model carries no leaf outside (21052, 21107, 98301 north) are a bake cause and go to FIX.1338 with their own test.

## Note 2026-12-21

Branch fix/house-inside-doors-1327 @ 1f264223cd, reviewed twice. Laptop: both smokes rc 0; probe: sentry clean on both faces (main: 7 failures). Of 93 faces that gain an owner, 1 hangs off its frame (21424 south, bake cause FIX.1341), 2 cannot be judged from data (2224|2227, 9117|9188). Decision by the House kit lead: do not land alone; it joins the next shared package with FIX.1341 and FIX.1338, one gate for all.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
