---
id: "R.4"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "R.4"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5034-5100"
---

# R.4 The layout's findings kept as data, not found again on every load

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5034–5100

- **R.4 The layout's findings kept as data, not found again on every load** (F H · U M · I H · C L) *user,
  2026-10-01, for later*: "A lot of what the layout and finding castles does may be moved to permanent settings in
  the overlay ... it shouldn't be like the code does instances all the time every run." Today the space rules
  (`src/world/space_rules.gd` and `src/map/space_rules_*.gd`: towers, keeps, houses, caves, mazes) and much of the
  layout run on every load and store only rule plus seed. Instead: run them as a tool, write their results (members,
  footprints, scales, displays) into the shipped layers with provenance (`origin: rule`, the rule and its evidence),
  and let the load read data; the rules run again only when asked or when the map changes (a re-export), with a
  diff to review. Order (the user): the map's layout in a proper state first, then the rendering rules. Also the
  coordinator's "promote" idea: the user's worth-keeping edits moved from `data/world_overlay.json` into the shipped
  layers. Look at it after R.2 and the Pandora package; a design first.
  The catalogue is `docs/dynamic-rules.md` (81 rules); the user's answers to its nine questions are at its end
  (2026-10-01): one `found.json`, fixed ids, footprints stored, the bake reads it, review by diff, thresholds as
  data; elevation later; the duplicates still to go through with the user.
  - **S-2 / R.4: the arrow census and the displaced cut (the user, 2026-10-10, binding):** "The displaced code should
    catch ANY DISPLACED rooms. No rule of 10, even rule of 1." (so cut = 2: any way spanning |dx|+|dy|+|dz| >= 2
    cells). "If there is an arrow - there is most likely something to fix. It should be analyzed. If it is possible to
    make a miniature, that fits into some place and the amount of arrows goes to 0 - win." "Sometimes it might be
    instance instead. Or one room squash. Get rid of arrows, as much as possible." "This shouldn't be a dynamic rule,
    this is very much desired movement." So: an OFFLINE finder proposes; accepted placements are written as stored
    data into the shipped layers (spaces.json, tools/place_by_hand specs, pandora.json, found.json through the found
    tool), each with its evidence (the arrows it removes) and its undo; the game draws them as stated; the live
    displaced rule keeps working as today (rule_settings.json's cut stays 10) for anything not stated.
Step 1 done 2026-10-10 (branch arrow-census: tools/arrow_census.gd/.py, 498 arrows, 89 candidates) and the facing ways' build details 2026-10-11 (branch facing-ways: RoomLayout.placed_ways() `facing` rule; exit_directions 889 -> 861, vertical_ways 275 -> 252); history in docs/history/todo-done-2026-10.md
    - **Step 2 applied 2026-10-11 (branch arrows-apply)** (the user: "Ship the fix, skip the doubtful for now"):
      `tools/arrow_census.py --from=proposals.json --check --apply --hold=tools/place_by_hand/arrows_held.json` writes
      `tools/place_by_hand/arrows.json`, applied into spaces.json as hand lines (evidence `arrow:<id>`, the arrows
      removed, the undo). All 89 still held on main; 58 applied (move 22, squash 23, slot miniature 8, instance 5):
      arrows 498 -> 353, none new, 23 new cuts. Held 31: the 10 partial; 3 doubtful (A020, A062, A081 remove one-room
      jumps); 18 that broke a check (held.json and the tool: SPECIAL/maze ways parted A082-A087, A070; a way down
      A064; found houses or caves A005, A016, A019, A042, A072; A065 an old hand line; A021 Moria's fit; A028, A040
      vertical_ways; A046 local_spaces' window). The doubtful classes skipped (24 one-room jumps, 12 stretched, the
      crossing_cut ways). Owed: the found refresh's review (11 unexplained placements, anchors moved).
      - Open questions: are the one-room jumps MMapper squeezing, to be squashed into half cells, or kept? Are
        stretched roads and rivers reshaped by hand or left as lines? Are the cut crossings arrows to remove too?
    - **The arrows left, to analyse (353, by cause on the new dump):** displaced part 151, one-way 100, unknown 64,
      squeeze 24, stretched 14; plus the 31 held candidates above.
    - **Direction first (the user, 2026-10-11, binding):** "check must check directions as well... First check is
      direction, then all the rest. If direction says up, it is up. However it might be actually to the west, if its
      in open or some mine tricks, or description says otherwise, but most of the time it is just up!" And for a way
      up or down whose rooms are not stacked: "ONE narrow stair in the lower room facing the upper room; the upper
      room shows only the arrow". Done 2026-10-11 (branch farm-and-directions): tests/exit_directions_smoke.gd checks
      every exit as drawn (compass within 45 degrees, up/down over or under), exemptions counted (crossing, maze,
      random/special, deathtrap, open-air ledge), 889 failures in tests/golden/exit_directions.json. vertical_ways
      now fails a same-frame pair drawn beside (262 new "beside" entries). The census counts the "touch", "inside"
      and STEP_REACH ups drawn beside as defects (1643; 1992 defects with the 349 arrows), and finds the
      `flattened_storey` cause.
      - Open: the words saying otherwise have no parsed hint yet (those failures stay in the queue, marked "inside a
        place" where ExitLines says so).
      - **The facing ways, done 2026-10-11 (branch facing-ways; docs/ledge-design.md section 16).** The user's
        decisions: "Up or down exits should be better aligned in the direction of the corresponding room. There is
        could be exactly one ledge with stairs going upwards towards the room"; the partner room's direction wins over
        the words' side, the words still decide the way's look (stairs, path, ladder); south placements stay "but
        possible use a longer stairway"; of the Stairfalls: "Why is the stair facing in wrong direction? The idea was to
        have ONE stair going up, no exit down really needed, just an arrow. The stair could be like 3 times less narrow.
        The upper room could be even higher an more steep, with drop"; "Direction first: up means up; deviations only
        in the open air, for mines or tricks, or when the words say otherwise." Built: RoomLayout.placed_ways()'s
        - Open: no picture taken (14975, 108025, 17756 and an indoor flight); a few facing flights still meet a flight
          linked to the room below (38016, 606, way_placement_smoke prints them); a one-way way down to a room beside
          has only its arrow; the indoor "beside" pairs stay in the queues (stacking them is the fix, the stack proposals).
    - **Stack proposals for the user's review (2026-10-11, not applied):** archive: tasks/arrows/PROPOSALS-stack-2026-10-11.md (git tag docs-archive-2026-10-21)
      and proposals-stack.json, the fix class "stack": an upper floor MMapper drew beside its lower one moved onto its
      footprint a storey up. 222 proposals, 31 indoor (4811 Noble's House -> 4819 Upper Hall, 5599 -> 5588 Ruined
      Tower, 115525 -> 115524 Guard Tower, 13307 -> 13328 Ost-in-Edhil, 3141 Under the Barn -> 3143 Barn, 102599 ->
      102600 Fornost's Small Tower, 95746 -> 11636 Tharbad's keep, ...) and 191 outdoor slopes listed apart.
      - Open questions: which stack proposals to apply (by id), and are the outdoor slopes stacks or ledges?
  - **Done 2026-10-02**: landings 1-8 on main (the last 7e83c1f6: Hobbiton shipped as the user laid it out, `found bake-input` the one producer, the bake byte-identical through found.json). The S-18 joins (66, the user accepted) are held on worktree-agent-a0cba293e045dbcfe for the user's look, with two red tests.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17); P.16 decided 10-11
