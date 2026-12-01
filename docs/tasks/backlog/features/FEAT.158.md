---
id: "FEAT.158"
kind: "feature"
status: "open"
priority: "P2"
area: "geometry/exits"
legacy_id: "FEAT.158"
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: c0bd3c161 (2026-10-29) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.158 — One-way kind on EdgeWay, read-only, with the one-ways census as a tool (one-ways study step 1)

## Goal and scope

Type: task. Depends on: FEAT.142 package 1 (EdgeWay, landed ec1c75c7f). Part of FEAT.141 (it extends package 1).

The one-ways study (`indemma-knowledge/proposals/oneways-2026-10-29/README.md`, branch `proposals/oneways-2026-10-29` of indemma-knowledge) sorts the map's 1,541
one-way exits into kinds: slide-or-slope 58, drop-or-ledge 62, climb-one-side 130, water-current 41,
trapdoor-or-chute 41, portal-or-magic 20, far-jump 121, guarded-or-door 86, maze 304, random-or-special 32,
silent 274, bent-way 184, reverse-unmapped 152, into-deathtrap 36 (README §1.2). Every drawing step after this
one reads that kind.

- Add to `EdgeWay` (`src/shared/rooms/edge_way.gd`, `src/shared/rooms/edge_ways.gd`): `one_way_kind` (the study's kinds),
  `high_face` (a or b, the face the way leaves from), `cue` (the quote of the sentence that says why) and the
  evidence (flag, words, way back length). Port the order of tests from the study's `tools/oneways_census.py`
  `classify()`, reading words through RuleSettings patterns, not inline regex.
- Show it in the room dossier's "Edges".
- Add the kinds to `tools/exits_census.py`'s summary, so that the counts can be re-run from the census.
- Read-only: no builder reads it yet.

## Acceptance

- Each one-way edge has a `one_way_kind`; a two-way edge has "".
- A synthetic-map rule test covers one example per kind: FALL flag, slide words, current, chute, a maze's room,
  RANDOM, an unmapped way back, a bent way back, silent.
- The census counts match the study's within the regex differences, which are written down.

## Validation

`tests/edge_ways_smoke.gd` extended; `tools/quick_gate.sh edge_ways_smoke`.

## Decisions and evidence

- Study: `indemma-knowledge/proposals/oneways-2026-10-29/README.md` §1, §4 item 1, §5 step 1.
- **The room below a one-way down (2026-10-29, the user): no mark.** "no use, i guess": its ceiling stays plain; the
  red cross on the way back says enough.

## Handoff / resume

Updated: 2026-10-29 CET
Commit: feat/oneway-marks (with FIX.321 and FEAT.159's Q2 mark)
Implemented: `OneWayKind` (src/shared/map/one_way_kind.gd), the one owner of the kind: the study's classify() order, words
through RuleSettings `oneway_*` (not in the digest's KEYS), plus the user's `growth-closes-behind` (dense growth words
into FOREST/BRUSH, before far-jump/bent-way/silent). EdgeWay has `one_way_kind`, `high_face`, `cue` and
evidence["one_way"] (reason, words, reverse, way back steps, flags); the dossier's Edges row shows it.
tools/exits_today.gd dumps `one_way_kind`/`says_one_way`; tools/exits_census.py writes the kind table in summary.txt.
Counts on adra-2026-09-20 (client): maze 303, silent 234, bent-way 175, reverse-unmapped 147, climb-one-side 130,
far-jump 104, growth-closes-behind 91, guarded-or-door 86, drop-or-ledge 68, trapdoor-or-chute 41, water-current 41,
into-deathtrap 36, random-or-special 33, slide-or-slope 30, portal-or-magic 20 (1,539).
Differences from the study, on purpose: growth takes ~90 the study called silent/bent-way/far-jump; the weak slope test
has no drawn dh (only MMapper z), so slide-or-slope is 30 not 58 (the rest fall to drop/climb/silent...); an exit back
flagged NO_EXIT is no exit (the study read it as reverse-unmapped: 147 not 152).
Validation: tests/edge_ways_smoke.gd check_kinds() (one synthetic pair per kind, the edge record, two-way "").
Next action: FEAT.159's land step reads `one_way_kind`.
Blockers / unverified: the kinds are regex, not a reading (study §6).
Proposed TODO / changelog text: One-way kind per edge (OneWayKind on EdgeWay), with the census's kind table.
