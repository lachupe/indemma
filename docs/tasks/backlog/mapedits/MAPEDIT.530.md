---
id: "MAPEDIT.530"
kind: "mapedit"
status: "done"
priority: "P2"
area: "eregion"
renamed_from: []
owner: "unassigned"
verification: {"visual": "White marble elven temple aligned to the existing portal from 12343 north to 12344 with access to the sanctuary"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check model assignment and portal dimensions"
deep_check: "Inspect exterior and both interior rooms after baking"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "House kit"]
landed: "afd13fdd763e 2026-12-29"
landed_work: "c6f6669b6688"
review: {"reviewer": "elvenfresh", "model": "Codex GPT-6 high", "day": "2026-12-28", "sha": "273aa8e3b6dc", "verdict": "land", "check": ["test_alkarambar.py", "test_house_parts.py"], "remaining": "Visual verification on the next baked world remains pending.", "source": "Independent final comparison by elvenfresh, 25 fields across 16 rooms. Retry cleared at 273aa8e3b6, import order and Bake merges. See storage/topics/elven-1228/review2.md and review1.md.", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "afd13fdd763e 2026-12-29"}
user_word: {"quote": "Waiting on you: may 530, 1132 and 1535 be closed? Yes", "day": "2026-12-29", "source": "chat with the session Ten map edits 1227", "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
closed: "2026-12-29"
---

# MAPEDIT.530 — Eregion: Alkarambar 12344 and Sanctuary of the High Daedeltir 12345 become an instance behind a fine elven temple model, entered from 12343 south

## Request

Request: <the user's words or a faithful short description>
Rooms / stable keys: <IDs and names; relevant adjacent rooms>
Expected result: <what should change in geometry/presentation>

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: <expected result met, outstanding issue or not checked>
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.
## Goal and scope

The user's wish (through the coordinator, 2026-11-09): 12344 Alkarambar and 12345 Sanctuary of the High Daedeltir (Eregion, an
ancient elven temple entered from 12343 south) become an instance, with a fine elven house or temple model as its entrance.
P2.2 is fixing the broken floor and wall there now.

## Acceptance

- 12344 and 12345 are one instance (a space of their own), entered from 12343's south way.
- The entrance outside stands as an elven temple/house model.

## Validation

hand_edits_hold_smoke; place_by_hand check; a picture of the entrance.

## Decisions and evidence

Model inventory, 2026-11-09: no elven temple model. Installed and placed nowhere: `mapedits_temple_ancient_stone`
(building:temple-ancient-stone, a generic ancient stone temple for MAPEDIT.363). Requested with no prompt yet: `building:elven-hall`
(docs/model-requests.md). No Meshy without the user's word: the user picks (a) the ancient stone temple now, or (b) a new
elven-temple request, with the instance made now and the entrance model swapped in later.

## Handoff / resume

Updated: 2026-11-10 CET
Commit: branch mapedit/tharbad-eregion-1109 (see the hand-over)
Implemented: tools/place_by_hand/hand_20261109_tharbad_eregion.json: space:alkarambar (12344 + 12345, the rules' space) display instance, front 12343 north (the door; the record's 'south' is 12344's way out to 12343), entrance model res://assets/props/meshy-mapedits/Temple_Ancient_Stone.glb (building:temple-ancient-stone; the user, 2026-11-10: 'Stone temple now, elven later'). Row building:temple-elven added to docs/model-requests.md (owner coordinator, P2, requested; Meshy approved by the user 2026-11-10 for this one model; no model generated). Undo: drop the space line (spec hand-20261109-tharbad-eregion).
Validation: place_by_hand check; hand_edits_hold_smoke; see the hand-over
Next action: user looks at it in game
Blockers / unverified: the stone temple is 18 x 17 m on a default portal of 2 x 1 cells; size and look not inspected

Pulled from pkg-1110b (2026-11-10, follow-up session): as an instance, Alkarambar's two rooms left the land and their cells became a closed hollow 7.2 deep (release verify, pits: "1 unsaid hollow (286.5, -172.0)"). The bake's fill does not level the cells an instance vacates. Redo: give the vacated cells ground (the temple's footprint stands on them, or the land fill counts an instance's vacated cells), then the instance again. The stone temple model choice and the building:temple-elven request stand.

## Fable review note, 2026-11-11

The redo is blocked on FIX.442 (vacated cells become plain land); redo in one batch with the Sluice line of 531 after it lands.

Note (2026-11-10, P2.2 vacate worker): the vacated-cells rule FIX.442 is on branch fix/vacated-cells (WIP); with it the preview of this edit has no hollow at Alkarambar's cells (temple on level land).

## Model plan (2026-12-11)

- Thing: `building:temple-elven`
- Classification: ALREADY-WANTED
- Place: map rooms 12343 Entrance to an Ancient Temple (the outside), 12344 Alkarambar and 12345 Sanctuary of the High Daedeltir (the inside), Eregion
- Culture: elvish (Eregion, Ost-in-Edhil Noldor)
- Tone: sacred, white, quiet, cold, cracked by an old tremor but kept clean
- Existing models checked: request list row building:temple-elven (picture prompt written 2026-11-19, MAPEDIT.530 named in it); building:temple-ancient-stone is a different (Greenway) temple
- Verdict: Row exists; waits on its picture and Meshy step. Alabaster columns and marble doors in the words.
- Importance: P2

Waits on model: building:temple-elven

## Model question 2026-12-24

The user, asked about a new model here: "Align with house kit session". Not ordered; the question is with House kit (board, 2026-12-24).

## 2026-12-24 House kit

Answer to Mapedits: the elven temple front (12343 north) is built from the elven kit parts of FEAT.748, no paid model; the ancient stone temple stays until then.

## House kit 2026-12-24

House kit builds the temple front from its elven kit parts (FEAT.748); no model. The stone temple stays until then.

## Split of the work, 2026-12-24

House kit builds the temple front from its elven kit parts on a new branch after the current bake (nothing built yet; feat/house-kit-all-1223 does not hold it). Mapedits makes 12344 and 12345 one instance and fills the vacated cells, once House kit has given the front's footprint and door place. Both parts land in one bake.

## Split with House kit 2026-12-24

House kit builds the temple front on its own new branch from main after this bake. Mapedits makes 12344 + 12345 one space entered from 12343 and solid ground in the vacated cells (FIX.442), once House kit has sent the front's footprint and door place. Both go into the bake after this one.

## Note 2026-12-28

Capture rooms: 12343, 12344, 12345

## Note 2026-12-28

Approval from House Kit b37bd60271ea. New 6-column marble portico, paired 2.8 m opening, relief window in the western cell, rune frieze, hall and pedestal. Existing 12343 north to 12344 south and 12344 west to 12345 east unchanged. Geometry previews and checks in storage/topics/elven-1228/marble.md. Need baked visual check of hall, south jamb, both door states and sanctuary.

## Independent review 2026-12-28 · 00fa4749e601 · elvenfresh

- reviewer: elvenfresh
- model: Codex GPT-6 high
- day: 2026-12-28
- sha: 00fa4749e601
- verdict: land
- check: test_alkarambar.py, test_house_parts.py
- remaining: Visual verification on the next baked world remains pending.
- source: Independent final comparison by elvenfresh at 00fa4749e6, 25 fields across 16 rooms. See storage/topics/elven-1228/review2.md and review1.md.
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Independent review 2026-12-28 · 273aa8e3b6dc · elvenfresh

- reviewer: elvenfresh
- model: Codex GPT-6 high
- day: 2026-12-28
- sha: 273aa8e3b6dc
- verdict: land
- check: test_alkarambar.py, test_house_parts.py
- remaining: Visual verification on the next baked world remains pending.
- source: Independent final comparison by elvenfresh, 25 fields across 16 rooms. Retry cleared at 273aa8e3b6, import order and Bake merges. See storage/topics/elven-1228/review2.md and review1.md.
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Picture check 2026-12-29

Picture check on main 7faf72b0cd, 2026-12-29 (offline captures at 12343, 12344, 12345): the temple model stands at the entrance with its double door; 12344 and 12345 are one inside place of two joined rooms, entered from 12343, with a labelled way south back out. What the ticket asked for is there. Waits only for the user's look.

## Closed by the user, 2026-12-29

> Waiting on you: may 530, 1132 and 1535 be closed? Yes

Source: chat with the session Ten map edits 1227. Recorded by 7c9c9544-631c-59f0-8b4a-404938212f80.
