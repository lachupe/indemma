---
id: "FEAT.642"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.642 — Meshy API v2: meshy.py, img.py and prompt.py speak only v2 before v1 ends (features end 2027-01-15, stops 2027-03-15)
## Goal and scope

Request: branch review 2026-12-16. Meshy's API v2 went live 2026-12-02; v1 gets no features after 2027-01-15 and stops 2027-03-15. Main's tools/meshy/meshy.py still calls /v1/ for image3d, rig, retexture, remesh and the like (only text3d is on /v2).
Outcome: meshy.py, img.py and prompt.py speak only v2 through one sender (`send()` creates a task on /openapi/v2/<endpoint> and reads it back from /tasks/ID, results under "output"); `call()` refuses fields v2 answers with 400 (mode, model_type, remove_background, image_style_url, symmetry_mode, ...) before a request leaves the machine; image3d/multi3d name the paint model on every task; text3d is one call; docs updated; new tests/test_meshy_v2.py.

Fact and owner: tools/meshy/meshy.py.

## Acceptance

- No /v1/ call remains in tools/meshy; the python meshy tests pass without a paid call.

## Validation

tests/test_meshy_v2.py and the other Python meshy tests; no paid call needed.

## Decisions and evidence

Branch `feat/meshy-v2` @ 2e89ff2d1f (1 commit); merge-tree against main was clean on 2026-12-16. Hard deadline: 2027-01-15 (features end), 2027-03-15 (v1 stops).

## Handoff / resume

Updated: 2026-12-16
Commit: none on main
Implemented: nothing on main; the branch holds the whole change
Validation: none run in this cleanup
Next action: land feat/meshy-v2 as is after the Python meshy tests
Blockers / unverified: a live v2 task has not been run on main

## Branch notes 2026-12-16 (branch cleanup)

Branch origin/feat/meshy-v2 is worth landing (small, low risk, has a deadline); it is not deleted by this record.

## Refresh 2026-12-22

Landed 2026-12-16: ea62e75b67, 556c320e2d. tools/meshy/meshy.py speaks openapi/v2 and no v1 address is left in tools/. "Nothing on main; land feat/meshy-v2" is over. Reviewed before landing (the record did not say so): LAND with notes, notes fixed (<storage>/branch-review-1216/review-meshy-v2b.md). Open: the named check (tests/test_meshy_v2.py, tests/test_meshy_dry.py). No paid v2 job has been run from main as far as the record shows.

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
