---
id: "FEAT.358"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.358 — Release verify: counting checks warn in a band and fail only past it; rule checks stay hard
## Goal and scope

The user, 2026-11-25: "counting verify checks get a warn band + fail band (faces, pit counts, found flags, registry kinds); hand
statements, map match, keys/staleness stay hard". Every check of the release verify (`tools/world_bake.py --verify`, bake/verify.py)
is declared in one table, `data/count_bands.json`, as `rule` (each listed item a defect: fails on the first) or `counting` (a total
against the last landed value or a stated limit: ok within the warn band, a `warn:` line within the fail band, FAIL past it; no fail
band = report only). One helper, `bake/count_bands.py` (`check()`, command line `python3 -m bake.count_bands judge NAME N`), used by
the verify (`expect.count`), the found step of `tools/land_package.sh` (flagged entries) and the props bake + registry test (reading
kinds without a registry row). ADR 0137.

## Acceptance

- Counting, with bands (base; warn; fail): water reaches (3297 landed, at least; 10 %; under 800 fails, the old floor), faces on a cell
  line half a side+ (192 landed; 25 %; 100 %), faces on a cell line a whole side toward water/open land (8 landed; 50 %; 200 %), pits
  the words justify (35 landed; 30 %; 100 %), found flagged entries (limit 0; warn 1..5; fail over 5), reading kinds with no registry
  row (limit 0; warn 1..15; fail over 15: drawn nothing, outcome `decided:unregistered`); report only (no fail band, as the user said on
  2026-11-15): dry points beside water (60), the mouth census by reason (`mouth_unlaid_*`, limits from the old MOUTH_UNLAID_MOST),
  tilted mouths (26), mouths_hand rows (0).
- Rule (hard): fine/paint sha sums, manifest (keys/staleness), sizes, range, coarse mean, doors, plates, floors, ledges, rect parity (map
  match), unsaid pits, held plates/sheets, faces between rooms, open sides, bridges, deck clearance, water level/runs/reaches/sea, the
  mouths' moved/unnamed/after/rim/pocket checks, water outlines, planes tiles, canyon exits, hand statements, gem thresholds, landmarks.
- tests/test_count_bands.py: the bands on made-up counts; every `expect()` in bake/verify.py names a declared rule row and every
  `expect.count()` a counting row (a check that is neither fails); no `expect(True, ...)`; every row used; no name in both.

## Validation

`python3 -m unittest tests.test_count_bands tests.test_props_registry tests.test_props_bake tests.test_mouth_land tests.test_bake_manifest`;
the verify over the landed main bake (mume3d-landing at e618cade4: exit 0, five `warn:` lines of the mouth census, all else ok; log
storage/tmp/feat358-verify-landing.log); over the user's checkout the same single FAIL as main's own code (manifest: the gitignored
corridors.bin/rock.bin), verdicts otherwise equal; `tools/quick_gate.sh`.

## Decisions and evidence

- Pits stay a rule (the coordinator, 2026-11-26): s1126a's one unsaid ringed stand (14719) was a real fault; only the count of pits the
  words justify is counting. Faces between rooms likewise stay a rule; the faces census numbers are counting.
- The mouth census keeps "report only" (the user, 2026-11-15): its rows have no fail band and now say `warn:` when past their limit.
- Bands widen only by the user's word (ADR 0032).

## Handoff / resume

Updated: 2026-11-26 CET
Commit: tools/batch-c (see stage)
Implemented: bake/count_bands.py, data/count_bands.json, bake/verify.py checks named, land_package.sh found step, props_bake unregistered kinds, tests, ADR 0137
Validation: unit tests, verify over the landed main bake, quick gate
Next action: land with the next package (tools only, no bake)
Blockers / unverified: the found step's band not yet run by a real package
