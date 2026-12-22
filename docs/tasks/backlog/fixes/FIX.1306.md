---
id: "FIX.1306"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Distinct jobs and correct bake phase, map intake follows current stages"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_status_board tests.test_mapedit_inbox"
deep_check: "Status page and landing gate, no map bake"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
landed: "aac61c8524be 2026-12-20"
proven: "aac61c8524be 2026-12-20 test_mapedit_inbox.py,test_status_board.py,test_status_page.py"
proof_landing: "aac61c8524be 2026-12-20"
review: {"reviewer": "01a292eb-c562-76a2-b361-5d0643a296a7", "model": "GPT-6", "day": "2026-12-20", "scope": "44011d5ef04d49aa7f50415a26d3d0f6c7893ff35b6e32a4fdb9a449ace1fe44", "topic": {}, "checks": {"ticket-1": ["pass", "At aac61c8524 jobs_here() returned one launcher with default arguments using real parent/child PIDs, and one live bree-fit-1220 Preparing preview with preview_job attached. tests/test_status_board.py:352 retains preview-other and renders step 8c side tiles."], "ticket-2": ["pass", "Replayed preview_bake.sh markers through jobs_here and activity. Capture showed Taking screenshots, smoke and world_verify showed Testing, and map tests remained Testing after done. Standalone --no-bake capture reports Running. tests/test_status_board.py checks preflight, negative gate markers and active step 8c."], "ticket-3": ["pass", "tools/mapedit_inbox.py:145 canonicalizes the input stage per ADR 0441. In tests/test_mapedit_inbox.py:68-87 pickup via fixing becomes in-progress, 29 follows 28 and supersedes it, while room 9 stays open and in-progress."], "fast_check": ["pass", "Matching aac61c8524be proof in FIX.1306 records successful tests.test_status_board and tests.test_mapedit_inbox."], "deep_check": ["pass", "FIX.1306 proof includes test_status_page.py at aac61c8524be, landed on main under 90b2ea087e. No bake or deployment scripts changed."], "test": ["pass", "tests/test_status_board.py:352-394 now exercises default arguments, unrelated previews and actual capture and verification markers. tests/test_status_page.py:516 covers landing labels without a job, and test_mapedit_inbox.py protects same-room lineage."], "regression": ["pass", "Reviewed d470722cd7 and aac61c8524 against the earlier findings. Command token matching handles missing arguments, ancestry keeps independent jobs separate, and capture and checks precede the generic bracket parser. Replayed all previous failures successfully. Shared landing label leaves stage keys and job controls intact."]}}
closed: "2026-12-20"
---

# FIX.1306 — Show a bake once with its actual phase and keep map intake compatible with ticket stages
## Goal and scope

User, 2026-12-20 in Board and orga: "Why are there two bakings running at the same time, according to the boarD?" "And which state is the bake in?" "Fix the board please".
Report the actual activity of preview and landing jobs. Keep ticket stage compatibility after ADR 0441 so map intake and the board release preflight work. Preserve ADR 0398 deployment and existing job controls.

## Acceptance

- A preview and its launcher appear once with phase information. Keep separate previews separate.
- A landing in preflight, checks without a bake, or a screenshot job referencing preview output must not say Baking. An active release shows its step when reported.
- A new request in the same room follows the existing in-progress ticket, including an older fixing alias. Other rooms stay untouched.

## Validation

tests/test_status_board.py, tests/test_status_page.py, tests/test_mapedit_inbox.py. Check the rendered job row and real job formats.

## Decisions and evidence

The Bree preview produced two job records. The package phase classifier matched the word bake in negative messages. On main the map intake test failed with a missing follows field because pickup stores in-progress now.

## Handoff / resume

Updated 2026-12-20 CET. Tools only.

## Independent review 2026-12-20 · c91fc899aeb0 2026-12-20 · GPT-6 · 01a292eb-c562-76a2-b361-5d0643a296a7

- ticket-1 fail · With real parent and child PIDs and temporary job records for tools/preview_bake.sh and preview_bake followed by a space (tools/preview_bake.sh:238 with default arguments), jobs_here() returned both launcher and preview-test. tools/status.py:357 strips the trailing space required by startswith at line 405. Explicit --stale works and keeps unrelated previews.
- ticket-2 fail · tools/preview_bake.sh:352 emits [capture] room 1 into DIR. Passing that through tools/status.py:preview_phase and status_board.activity returns Baking · preview capture even with --no-bake. A standalone preview_bake --no-bake --then=capture:1 also returns Baking at tools/status_board.py:850. The package preflight and release cases pass.
- ticket-3 pass · tools/mapedit_inbox.py:145 canonicalizes the input stage per ADR 0441. In tests/test_mapedit_inbox.py:68-87 pickup via fixing becomes in-progress, 29 follows 28 and supersedes it, while room 9 stays open and in-progress.
- fast_check pass · Matching c91fc899aeb0 proof in FIX.1306 records successful tests.test_status_board and tests.test_mapedit_inbox.
- deep_check pass · FIX.1306 proof includes test_status_page.py at c91fc899aeb0, landed on main under 8d00e23a14. No bake or deployment scripts changed.
- test fail · tests/test_status_board.py:352-381 exercises --stale and the release step 8c, but misses default arguments and real preview capture and verification log markers. Add these cases alongside the passing map intake test.
- regression fail · The generic bracket match at tools/status.py:326 also reports Baking for [smoke] and [world_verify] emitted at tools/preview_bake.sh:341,373. A done line then reports Finishing throughout the map tests at line 381. Exercise actual preview log sequences in tests/test_status_board.py.

## Independent review 2026-12-20 · aac61c8524be 2026-12-20 · GPT-6 · 01a292eb-c562-76a2-b361-5d0643a296a7

- ticket-1 pass · At aac61c8524 jobs_here() returned one launcher with default arguments using real parent/child PIDs, and one live bree-fit-1220 Preparing preview with preview_job attached. tests/test_status_board.py:352 retains preview-other and renders step 8c side tiles.
- ticket-2 pass · Replayed preview_bake.sh markers through jobs_here and activity. Capture showed Taking screenshots, smoke and world_verify showed Testing, and map tests remained Testing after done. Standalone --no-bake capture reports Running. tests/test_status_board.py checks preflight, negative gate markers and active step 8c.
- ticket-3 pass · tools/mapedit_inbox.py:145 canonicalizes the input stage per ADR 0441. In tests/test_mapedit_inbox.py:68-87 pickup via fixing becomes in-progress, 29 follows 28 and supersedes it, while room 9 stays open and in-progress.
- fast_check pass · Matching aac61c8524be proof in FIX.1306 records successful tests.test_status_board and tests.test_mapedit_inbox.
- deep_check pass · FIX.1306 proof includes test_status_page.py at aac61c8524be, landed on main under 90b2ea087e. No bake or deployment scripts changed.
- test pass · tests/test_status_board.py:352-394 now exercises default arguments, unrelated previews and actual capture and verification markers. tests/test_status_page.py:516 covers landing labels without a job, and test_mapedit_inbox.py protects same-room lineage.
- regression pass · Reviewed d470722cd7 and aac61c8524 against the earlier findings. Command token matching handles missing arguments, ancestry keeps independent jobs separate, and capture and checks precede the generic bracket parser. Replayed all previous failures successfully. Shared landing label leaves stage keys and job controls intact.
