---
id: "FIX.2495"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Named hanging forms above water with clear routes, no duplicated floor props and no hints at hidden ways"}
topic_plan: "self"
fast_check: "tests/test_cave_shell.py synthetic wet and dry formation cases"
deep_check: "Decode affected formation tiles and verify sightlines, anchors and movement after a future shared bake"
landed: "b1682cfe8bf4 2027-01-01"
landed_work: "1549c3363ae9"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "independent reviewer of reviews 392-407", "model": "Fable 5.2", "day": "2027-01-01", "sha": "fcbacb9ae8", "verdict": "land", "check": ["test_cave_shell.py"], "remaining": "Review 399b: baked formation tiles and views from the water and a bridge are owed; too little clearance is not reported by the code.", "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "b1682cfe8bf4 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2495 — Cave roofs over water omit named stalactites, including the pair at Dol Guldur

## Goal and scope

Study finding, 31 December 2026. User request “Do a full scale study on the Dol guldur caves. Study, lore, API study.” No implementation request or package change implied.

The cave generator returns no planned ceiling formations in water rooms, even with explicit stalactites. Preserve swimming, hidden ways and clearance. Keep the larger lake section proposal separate. Related to FEAT.753 (cave detail), FEAT.925 (sizes), FIX.1123 (wrong floor props). ADRs 0091 and 0120 apply.

Formation choice is in bake/cave_shell/formations.py plan_room. The room wet flag is from frame_rule.WET_TERRAINS. tools/facts.py who lists the module as a reader of shell.surface and cave.pit. Check registration before any new writer.

## Acceptance

- Give explicitly described hanging stone a ceiling seat where supported and clear. Respect the pair in 115884, no generic floor substitute. Preserve existing dry cave behaviour and plain water without named growth.
- Keep the wet bed, water surface, all exits, climbing lanes and concealed routes intact. Test clearance from the player surface, including high water, and keep the roof cut clean. Distinguish submerged rooms and report insufficient clearance.
- No per-room code exceptions. Keep the number and shape of named landmarks distinct from general scatter.

## Validation

Extend tests/test_cave_shell.py with synthetic wet, dry, low and concealed cases. Compare formation tiles, room clearance and reverse views in the next appropriate shared bake after review.

Capture rooms: 115884 115877 115873 115893

## Decisions and evidence

13 of 250 wet shell rooms in the 30 December sizing census name stalactites by growth_of_text. Seven in Dol Guldur. All four water cells of its first lake have zero packed cave formations on the inspected baseline. 115893 names columns and must not gain generic ceiling spikes. See private knowledge proposals/dol-guldur-2026-12-31/survey.md.

## Handoff / resume

31 December 2026 UTC. Open finding only. No game files changed. Next check wet ceiling eligibility with the shared cave owner. A bake code change would require a future bake. No change to a running package.

## Note 2027-01-01

1 Jan: mended on fix/land-bake-d-0101, reviewed; needs the next bake to show. Pictures owed after it.

## Independent review 2027-01-01 · fcbacb9ae8 · independent reviewer of reviews 392-407

- reviewer: independent reviewer of reviews 392-407
- model: Fable 5.2
- day: 2027-01-01
- sha: fcbacb9ae8
- verdict: land
- check: test_cave_shell.py
- remaining: Review 399b: baked formation tiles and views from the water and a bridge are owed; too little clearance is not reported by the code.
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
