---
id: "PERF.169"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance"
verification: {"measurement": "A table naming the loaded world's heap within 10 percent"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Equality tests of each packed part"
deep_check: "Start memory before and after"
review: {"reviewer": "Independent review 115-169", "model": "claude-opus-5-6", "day": "2026-12-26", "sha": "89c75cbe811d", "verdict": "land", "measured": "Loaded world 1,357,242,247 bytes, unnamed 0.40 %, unrecovered 0.06 %, two runs; incomplete world exits 1", "remaining": "acceptance 2 and 3: packing", "source": "<storage>/topics/performance-check-1226/review-115-169.md", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "826ccb57-9ae1-437a-8bb9-1a08b90892bd", "Performance", "Performance memory", "Performance tour and memory", "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"]
stage: "handed-over"
branch: "perf/169-world-accounting-1226@89c75cbe81"
worktree: "mume3d"
stage_note: "Gate and independent review passed; no bake. Measuring part only; packing stays open."
assignment: {"session": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "name": "Performance", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "perf/169-world-accounting-1226@89c75cbe81", "started": "2026-12-26T21:11:32Z"}
---

# PERF.169 — Name what the loaded world holds beyond its dictionaries, then pack overlay, plates and heights by size (ADR world store, step 3)

## Goal and scope

Request: the user, 2026-12-21: "May we invent a nice optimal in memory structure for the world storage? Which would profit all access types we have?", then on the study: "Ok, this may be done, centralized room data. File a ticket, add to the track, start a subsession implementing it".
Design: [ADR 0453](../../../adr/archive/0453-the-world-lives-in-packed-columns-and-shared-records-behind-the-typed.md). Study and logs: `<storage>/perf/world-store-1221/STUDY.md`; prototype on `poc/world-store-1221`, `tools/poc_world` (never to land).
Outcome: every part of the loaded world above 20 MB has a name and a size, and those worth it are packed by ADR 0453.
Known (deep copies, texts not counted): overlay `data` 114 MB and `base` 114 MB (whether they share records is not checked), land plates 61, height story 45, room rows 35, spaces 27, land info 19, found layer 19. The loaded world's heap is 1,715 MB; about half of it is not named by this list.
Depends on: PERF.167. Related: PERF.84 (the layout by key), FIX.821 (start memory).

## Acceptance

- A table of the loaded world's heap that adds up to within 10 % of the measured total.
- Each part packed answers the same as before for every record, and its old form is deleted.
- Parts left alone are named with the reason.

## Validation

- Fast: the equality tests of each part.
- Deep: the start's memory before and after.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing
Validation: none
Next action: the table
Blockers / unverified: none

## Loaded world measurement, 2026-12-26

Map stages grew by 1154 and 1169 MiB in Godot static counters on 7f443584cd. These are not retained sizes. First slice perf/169-world-accounting-1226 @ 6b804db7c6 measures one isolated normal reader graph before and after commit, counts last-reference releases, and separates recovery from unnamed bytes. See <storage>/topics/performance-laptop-1226/world-memory.md, review169.md and changes-review.md. Next: run tools/world_memory_probe.gd on a complete store, check >20 MiB categories and 10% residual. No packing decision yet.

## Loaded world table 2026-12-26

perf/169-world-accounting-1226 @ 7aeb5cc14f, tools/world_memory_probe.gd on the complete world (30,057 rooms), headless on arch. Live loaded world 1,294.4 MiB (1,357,242,247 bytes, the same in every run), repeat drift 0, unrecovered 0.8 MB (0.06 %), unnamed 2.9 %, no unnamed release over 20 MiB, exit 0. MiB released at last reference (order dependent, shared storage counted where it dies): overlay data 188.3, land images 188.2, features 97.1, overlay base 85.9, land pictures 69.5, plates and sockets 61.3, layout frames 60.4, edge rows and doors 59.4, ground rows 57.8, height story 53.8, side pieces 52.0, room table 49.6, baked room facts 43.1, room rows 35.9, overlay found and provenance 31.2, layout room places 27.1. Candidates, estimates only, nothing packed: share overlay base with data (up to about 85); overlay data as packed rows like rooms.var (perhaps 100 to 150; its file is 32 MiB unpacked); features as packed rows (perhaps 80; 7.2 MiB of JSON text for 20,376 entries); drop the duplicate parsed manifest kept by WorldPack (about 16). Images are pixel data and row blobs are already packed. Changed since the review of 6b804db7c6 (needs a new look): one row per layout field, cache and surface field, and the probe no longer reaches private members, which architecture_smoke refuses (14 over an allowance of 0). Landing gate and handover_check pass. Ticket points 2 and 3 (packing, kept-part reasons, start memory before and after) are not done.

## Independent review 2026-12-26 · 7aeb5cc14fa8 · Independent review 115-169

- reviewer: Independent review 115-169
- model: claude-opus-5-6
- day: 2026-12-26
- sha: 7aeb5cc14fa8
- verdict: land
- measured: loaded world 1294.4 MiB, 2.9 % unnamed, 0.06 % not recovered; no before, this is the first table
- remaining: acceptance 2 and 3: pack the chosen parts with equality tests and delete the old forms, name the parts left alone with reasons, start memory before and after
- source: <storage>/topics/performance-check-1226/review-115-169.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Review findings fixed 2026-12-26

perf/169-world-accounting-1226 @ 89c75cbe81; this replaces the table under 'Loaded world table'. Two separate final runs: 1,357,242,251 and 1,357,242,247 bytes (1294.4 MiB), unnamed 0.4 %, no unnamed row over 20 MiB, 0.8 MB unrecovered. MiB: land images 194.5, overlay data 188.3, features 97.1, overlay base 85.9, land pictures 69.5, plates and sockets 61.9, layout frames 60.4, edge rows and doors 59.4, ground rows 57.8, height story 53.8, side pieces 52.0, room table 49.6, baked room facts 43.1, room rows 35.9, overlay found and provenance 31.2, layout room places 27.1, land manifest 16.9, layout doors 15.8, world pack cache 15.8, land water 15.1. Held before loading, outside the table: 653.9 MB (engine, project start, the probe's preloads; not broken down). Repeat drift is removed; separate runs replace it. A scratch worktree without features.json.gz is refused: exit 1, names 'features', no rows; the installed world was not touched. Correction: before these two there were five probe logs, not six runs. Landing gate and handover_check pass. Changed since the review, not re-reviewed. Ticket points 2 and 3 are not done.

## Independent review 2026-12-26 · 89c75cbe811d · Independent review 115-169

- reviewer: Independent review 115-169
- model: claude-opus-5-6
- day: 2026-12-26
- sha: 89c75cbe811d
- verdict: land
- measured: Loaded world 1,357,242,247 bytes, unnamed 0.40 %, unrecovered 0.06 %, two runs; incomplete world exits 1
- remaining: acceptance 2 and 3: packing
- source: <storage>/topics/performance-check-1226/review-115-169.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Note 2026-12-27

Landed on main in 27155dae67 (2026-12-27 05:14), no bake. The commits carry no Fixes trailer because the ticket stays open for the rest of its work, so the stage still reads handed-over.
