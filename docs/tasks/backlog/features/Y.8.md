---
id: "Y.8"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.8"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5547-5588"
closed: "2026-10-29"
---

# Y.8 Skies, indoors, aloft (A1-A11)

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5547–5588

- **Y.8 Skies, indoors, aloft (A1-A11)** (4.0; S-M; high): the found tool takes the accepted verdicts and the sky rule
  reads them under the hand overlay. Decided (the user, 2026-10-03): a plain shipped overlay layer under the hand layers, each room with its quote as evidence (as readings_sides.json, readings_props.json), not through found.json. Comes after Y.3 (which fixes A2's rule part) and writes only rooms the rules still get wrong then; split agreed with Map Editing: its P2 owns A1 entirely (the 597 CITY rooms, per-room roofs in data/overlays/readings.json, notes "A1"/"town words"); Y.8 owns A2-A11, skips every room with a P2 line and reports disagreements with one to Map Editing instead of overriding. P2's rooms: `python3 tools/town_roofs.py --list=roof` (245 rooms environment interior, 10 also sky roofed; on main 22004567, the next round 15389375 queued); it left 158 A1 rooms read under rock (Blue Mountains 113, Ost-in-Edhil 40) to Y.3, and FIX.51 (Rampart Road 1608, read under rock by the "carved out of" match) to Y.3.
  First part on branch readings-Y3 (221a6904): only `up_a_tree` (A7, A8: 117 rooms) ships; the skies wait.
  Open questions: accept the space review that ships A2-A6's skies and environments for 554 rooms? Written, they make
  the found tool propose 938 entries against found.json (61 spaces gone, 43 added, 95 placements, 390 skies); run
  `python3 tools/readings_skies.py --with-skies`, then `found run`, review and accept.
  **The user, 2026-10-04, on the held space review:** "DO what apply per description says. Apply "common sense" and zone
  knowledge as well. We do the visuals, they may be different. game applies hard flags." So the skies part is applied
  (tools/readings_skies.py --with-skies, found run, accept), with common sense per place; no list review. Next after
  FIX.67b's found refresh lands (both touch found.json).
  **DONE on branch y8-skies (2026-10-04), for landing; unseen** (nothing rendered): the skies are written by default now
  (--hold-skies for the old behaviour): 461 rooms (underground 276, open 105, roofed 18; 62 only up_a_tree), 97 held in
  `SKY_HELD` with a reason each; found.json takes 754 entries (23 spaces added, 51 gone, 53 changed), bake-input, a second
  run proposes nothing. Per place and why: archive: readings-proposals/y8-space-review.md (git tag docs-archive-2026-10-21), "Applied 2026-10-04" (Mirkwood's
  web tunnels open and aloft under the region's canopy gloom, not rock caves; roofed open-sided shelters keep their roof).
  - Open questions: 60 rooms held because a hand layout builds on their old space (Rivendell's north in FIX.52's keep
    frame, Fornost's cellars in its hand instance, both White Ships' decks, Dreary Glade in FIX.64's temple, Carn Dum's
    court, the Greyflood's River Bottom caves, Pandora's Moria alcove, Sapo's Smial, Arvegil's Stone Hall, Weathertop's 20
    hall rooms in its hand instance, the Bridgefields' 3 hobbit holes): should those
    hand spaces take the words (Map Editing's call)? 12 held for found-tool limits (the Rohan catacombs: L-4 moves rooms
    of a frame as world rooms and the load refuses the stored moves; Theddin's Deep: a stored fit the load does not
    reproduce, main's "fit answers differ"): fix the tool, then drop them from SKY_HELD.
    **Tried 2026-10-08 after FIX.88 (branch found): the tool takes all 12** (stated, `found run` passes its three
    checks and tools/found_refresh.sh explains and accepts every entry), **but none is taken, because each moves a hand
    instance of the user's**, so they join the 60 as the same question (SKY_HELD's reasons say so). The Rohan
    catacombs' ten (7 entries: 4 skies to underground, the patch's anchor, seat and evidence): the way into the user's
    instance patch:mume:288842 (TODO 1.18, "the Underwater Tunnel under the Isen") goes from the Isen (mume:288842 down
    into the Underwater Channel) to the battlefield (mume:12925058 down into the Battlefield Tomb) and all 16 of its
    rooms are seated elsewhere (2 cells west, 2.3 lower); nothing else on the map differs; the bake's input changes in
    that one space. Theddin's Deep's two (14 entries, 5 flagged maze): a cave of ten rooms (cave:mume:2714657) splits
    out of the Weathertop instance patch:mume:16715582, whose patch takes another anchor, kind and parent; 82 rooms
    differ. To apply the catacombs if the user wants the battlefield's way in: the ten rooms as `sky: underground`,
    `environment: interior` (the generator's A2; on this machine its classes file is missing, so by hand in
    readings.json with the reading's quotes), then tools/found_refresh.sh. Hollow trees found as houses
    (Old Forest Road 3, Lorien's Treehouse, the Ent-home): a trunk's look rather than a house's.
  **Released 2026-10-10 (the user: "Yes, readings win" for the 60; the 12 off SKY_HELD; TODO B.6 P3):** after the
  found run, 21 stay released (tools/readings_skies.py SKY_RELEASED: Weathertop's Great Hall and halls, Carn Dum's
  two, Dreary Glade; 18 skies written, three not under NO_SUNDEATH); 48 are SKY_STOPPED_KEYS (their sky takes rooms
  out of the user's frames or a reading's space) and the Bridgefields' three stay in SKY_HELD. Still held besides:
  A3's 17 roofed shelters, the six Mirkwood web rooms, the arbour, Barad-dur (archive: tasks/place-readings/APPLY-2026-10-10.md (git tag docs-archive-2026-10-21)).
  **2026-10-10, P3b (the user: "Look-only sky"):** the 48 SKY_STOPPED_KEYS rooms written as `look_sky` (LOOK_ONLY_KEYS:
  33 under rock, 15 open, the sun flag winning; no `environment`): drawn as read, their spaces unchanged (TODO B.6).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
