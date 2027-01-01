---
id: "FEAT.929"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "House Kit Grey Havens"
requests: ["64b8839d1b69d4e1476394d78fae40b8"]
implementers: ["01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "House Kit Grey Havens"]
stage: "in-progress"
branch: "feat/929-open-leaves-0101"
worktree: "mume3d-havens-four-0101"
assignment: {"session": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "name": "House Kit Grey Havens", "machine": "archalpha", "worktree": "mume3d-havens-four-0101", "branch": "feat/929-open-leaves-0101", "started": "2027-01-01T00:38:23Z"}
verification: {"visual": "Door leaves stay clear of eligible openings without creating a false usable door"}
topic_plan: "self"
fast_check: "house_door_smoke"
deep_check: "Street and reverse views, other cultures, real and hidden door regressions"
---

# FEAT.929 — House openings without a door in the map get a door leaf standing wide open, in all cities
## Goal and scope

Request from the Grey Havens session, 1 January. “Can we add some permanently open doors or so? Can we add more "life" to the city?” See also the in-game request below.
Outcome requested across cities. First preview the Harlond bakery from Main Road. Leave the six missing real doors in FIX.1292 to the house team.
Capture rooms: 1629 1638 3920
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Show the existing house kit leaf standing open at eligible mapped entrances with no operable door. Check street and interior views. Preserve the full clear opening, movement, sight and discovery.
- Preserve working and secret doors. Exclude ordinary lanes, blank walls, ruins and passages without an appropriate house leaf. Do not add a click target, exit or door state.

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

## Request, the user in the game, 2026-12-31

3920: "The houses without doors look strange. In all cities. Shall we have some wide open doors, even if no exit states so?" Pictures: keep/finds/request-pictures/REQUEST_ID.webp for each request id above; camera and room context in keep/finds/remote/records.

## Note 2027-01-01

Grey Havens preview 22e6772600, isolated from current integration. See storage/readings/havens-replace/review-1231/street-life.md, citydoors.tsv, doorlook.md. Release-world census 135 two-way level CITY exterior to roofed candidates across frames, 27 in the main Grey Havens frame, before final eligibility checks. Fornost 3920 west uses fornost_house gate, unlike the Havens gate_open. Rollout requires checking both and recording native leaf and fit in the baked entrance per ADR 0493. First look queued from 1629, 1638 and 1744. Do not merge this preview into the running package.

## Note 2027-01-01

Pilot preview 22e6772600 only, not for landing. house_door_smoke 400 checks passed. Three offscreen views captured in storage/readings/havens-replace/review-1231/doors2, storefronts facing 1629 north, 1744 west and reverse 1638 south. Both pairs visible from the street, sight lines through open. Bakery stock invisible from this angle, Forlond stall appears empty. Native band_body and mumecore libraries absent from preview checkout. Next review the user reaction to the preview and move fitting decisions to the recorded doorway. Handle cold-load dependency. Shared branch unchanged.
