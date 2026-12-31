---
id: "FEAT.930"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "House Kit Rivendell"
track: "House kit"
verification: {"visual": "Four houses match their words and sites with working doors and no competing shells. Check the sixteen offline proposals separately."}
topic_plan: "self"
fast_check: "tests/test_whole_houses.py, tests/test_whole_size.py, tests/test_old_kit_list.py and new focused tests"
deep_check: "Whole house smoke and post-bake views for both sides of each arrival"
stage: "in-progress"
branch: "feat/hk-four-0101"
worktree: "mume3d-hk-four-0101"
stage_note: "4 installations on 6de107af38 plus offline study for 16. No separate bake."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House Kit Rivendell", "machine": "archalpha", "worktree": "mume3d-hk-four-0101", "branch": "feat/hk-four-0101", "started": "2026-12-31T19:31:31Z"}
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House Kit Rivendell"]
review: {"reviewer": "housekit_review", "model": "Codex", "day": "2026-12-31", "sha": "a2a76138891d", "verdict": "land", "check": ["test_whole_openings.py"], "remaining": "Shared integration only. Old kit recount, shader warm list, found refresh, game checks and after-bake views pending. Distinct captain artwork still required, keep ticket open.", "source": "storage/topics/buildings-study-1231/install20/independent.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a"}
requests: []
dropped_requests: ["FEAT.927"]
---

# FEAT.930 — Install the four existing homes from the twenty-home trial and survey sixteen outdoor conversions
## Goal and scope

User, 31 December 2026 — “Great, keep going. Have the House Kit workers install the first four, fix the remaining issues and work out how to convert the other 16. Show me how they look once the bake lands.”

Follow FEAT.927 and ADR 0439. Use the existing frames of the four homes. Size inside by use, survey the outside independently. The sixteen provisional frames are offline only. Keep the existing graph, terrain contacts, approach, door states and return paths.

## Acceptance

- 101801 has a roofed cabin, one entrance from the north, boards and bare earth near the oven and threshold.
- 3079 has its matching exterior, clear east arrival and the storm ship with the same captain in the paintings.
- 18767 keeps the north exit and has a half-open eastern wall with a stove usable from either side. No invented east exit.
- 99026 keeps working south and east entrances, small round windows and a clear walk to the table.
- Each shows one house with no competing old walls or roof. Check cutaway and visibility on entry and return.
- Record proposed conversions, site checks and blockers for all sixteen outdoor prototypes, including stove and west window at 110528 and fire ownership at 110540.

## Validation

Capture rooms: 101801 3079 18767 99026

Use one post-landing capture batch on the verified bake for approaches, arrivals and returns, including both doors of 99026 and both sides of the stove at 18767. Review the measured site plans separately from game pictures.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Independent review 2026-12-31 · a2a76138891d · housekit_review

- reviewer: housekit_review
- model: Codex
- day: 2026-12-31
- sha: a2a76138891d
- verdict: land
- check: test_whole_openings.py
- remaining: Shared integration only. Old kit recount, shader warm list, found refresh, game checks and after-bake views pending. Distinct captain artwork still required, keep ticket open.
- source: storage/topics/buildings-study-1231/install20/independent.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Request link 2026-12-31

The earlier homes are implementation precedent only. This request is for the four additional homes and their own captures. (requests none. dropped FEAT.927, which held requests of its own that are not settled there)

## Note 2026-12-31

Four trial homes implemented, pushed and independently reviewed for integration at feat/hk-four-0101 @ a2a7613889 on 6de107af38. House Kit New accepted for its shared branch. See storage/topics/buildings-study-1231/install20/INSTALLATION.md and AFTER-BAKE.md. All 16 staged outdoor sites measured, no live conversions. First candidates 110528 and 104817. The shared build owns old kit recount (exactly these four), view_country warm list, found refresh and combined game tests. No separate bake. Keep open for paired captain art (Tripo request 418028654fec), final checks and requested pictures.
