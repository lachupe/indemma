---
status: current
checked: 2026-12-22
---
# Map edits: from request to landing

The one process for the user's map-edit requests (`#createticket` in the client, or a chat request), from the inbox to the
package the integrator lands. The topic lead for map edits (**map-edit coordinator** below) owns the MAPEDIT queue.
Opus subsessions make the edits, a fresh Opus reviewer checks each ticket against the user's words
([ADR 0511](../adr/0511-a-ticket-names-its-proof-first-is-judged-on-the-whole-room-reviewed-by.md)), and the integrator bakes the result
together with the other tracks. Sessions talk through the [status board](../manual/status-board.md) only. Commands: [manual: map edits](../manual/map-edits.md); batch steps and
proofs: [agent workflow](../agent-workflow.md#small-map-edits-in-batches); the user's taste:
[decisions](../decisions/current-project-decisions.md).

## Roles

| Role | Who | Does | Never |
|---|---|---|---|
| Map-edit coordinator | the topic's lead session | intake, triage, batches, briefs, verification, hand-over branch | lands main, writes `found.json`, bakes |
| Worker | one Opus subsession per batch | edits one batch on its own branch, smokes, Outcome lines | edits shared files (below), touches another batch's rooms |
| Verifier | one fresh Opus agent per finished batch | checks every ticket against the user's words, diff and its own captures | edits; it sends findings back |
| Integrator | the coordinator, run by the board service (ADR 0368) | applies the specs, one release bake + gate per package, lands | — |

At most two or three agents run at once (workers and verifiers together).

## The loop

1. **Intake.** `tools/finds.py pull`, `review`, then `accept ID,ID --write` or `reject`: the Worker is the one queue
   and deletes each request once filed or rejected, so any machine sees the same list. Set the owner, close
   tests and duplicates as `superseded`, and commit the ticket files on the coordinator's branch.
2. **Triage.** Each open ticket is one of: work, done and waiting for the user's look (`needs-verification`), covered
   by a FIX, another track's (sides, land shapes P1.8, openings and ways in, villages: send it to that
   owner with a note; a model the ticket asks for: skill indemma-request-model adds its row, linked to the ticket), a duplicate, or a question for the user (asked one at a time, the answer recorded in the
   ticket at once).
   A ticket about a city (a town, village, castle or fort) is agreed with the House kit session before it is built and again
   before it is handed over (the user, 2026-12-24: "Any tickets about cities have to be aligned with house kit"); so is a rule
   change that alters rooms there.
3. **Group.** Open work goes into batches **by place**: one town, zone or space, about 8–15 tickets, areas disjoint
   by MMapper cells so no two batches move the same rooms. A place that already has a running batch session keeps it
   (later tickets there join that owner).
4. **Work.** One worker per batch, on `mapedit/<date>-<place>` cut from fresh `origin/main`, in its own worktree
   (`tools/worktree_setup.sh` first). For every ticket it reads the room's words, its neighbours' and the exits, and
   decides by itself following the decisions page: hand fixes for single odd places over new rules, a city's rooms stay
   in the city, small places are drawn in place, every arrow is a defect, the way in comes from both rooms' words. It
   prefers hand-placement specs (`mapedit_<date>_<place>.json` in `tools/place_by_hand/`), side lines and height statements
   (IDs reserved with `hand_ids.py new`) over code. A finding that needs code or a rule becomes a FIX/FEAT
   ticket, not a fix in the batch. It runs `tools/mapedit_batch.py remote BRANCH SPEC... --trial` and the relevant
   smokes by name on the desktop in the light lane, then writes each ticket's `Outcome <date> (batch, branch): … Undo:
   … Visual acceptance: pending.` line and pushes the branch.
5. **Verify.** The verifier takes the batch: ticket by ticket, the user's own words against the diff, the review
   page and off-screen captures it makes itself on the desktop. Each ticket is *met*, *partly met* (what is missing) or
   *another track's*. Missing work goes back to a worker (the same branch); another track's ticket goes to its owner
   with a note. Only a fully verified batch goes on.
6. **Hand over.** The coordinator merges the verified batch branches into one `mapedit/pkg-<date>-<n>`, cut from
   `origin/main`; conflicts are resolved by hand, `git diff --name-only --diff-filter=U` empty and no conflict markers
   before any commit. It sends the integrator: branch and SHA, the specs to apply in order (each `--force`, which takes only older work: FIX.560), the smoke
   results, the review/shot folders, whether a found refresh is needed, and one `Changelog:` trailer. Work joins the
   package that is open; late work waits for the next one.
7. **After the bake.** The coordinator lands the package (one release bake + gate; a red is fixed on the branch and the
   same package resumed, skill indemma-run-batch step 6, so hand over only pre-checked work). Tickets then stay `needs-verification` until the user has looked;
   the user's next `#createticket` on a place reopens it as a new ticket.

## Lessons from the first packages (2026-11-07/08)

- The landing script applies every changed spec in `tools/place_by_hand/`: a spec that must not land yet is renamed
  `.json.held`, with a line in its ticket.
- Height statements, layout moves and side lines are looked at with the preview bake (below), never a full trial; the
  landing package's bake still proves them: hand them over with what the verify must show; the integrator drops a
  statement that misses and reopens its ticket.
- The hand layers (`data/overlays/*_hand.json`) only gain entries in a batch; two branches that both append conflict in
  git although nothing contradicts. Resolve with `tools/hand_merge.py PATH` mid-merge (three-way, by id or key, each
  entry's own text kept; it refuses when one entry changed differently on both sides), never by hand-editing markers.
  The hand-over branch is built this way on the newest `origin/main`, so the integrator merges it cleanly.
- A batch held back from a package travels inside the next hand-over branch; tell the integrator which earlier
  branches it replaces, so they are not merged twice.
- Ticket counts: a batch's `Outcome` does not change the ticket's status; after the landing, done tickets go to
  `needs-verification` (the user's look), the rest stay `open` with what is Left and which track owns it.
- A spec entry's `state` takes only its schema values; notes go in its evidence.

## How to preview an edit

After the edit, in the batch's worktree (committed or not), one command bakes what the edit touches into the worktree's
scratch and takes one look at it:

```
tools/preview_bake.sh --then=capture:8260                     # a height statement, a layout move, a hand layer: the room's capture
tools/preview_bake.sh --steps=edges,sides --then=side_draw_smoke   # a door or side kind only: the edge table and the sides, one smoke
```

It picks the steps itself (`bake/needs.py`), never runs the found refresh, the store push, a census or a suite, and prints a
timing per step and `VERDICT: PASSED` or `FAILED`; the pictures land in `$SCRATCH/preview-<worktree>/capture/` (off screen).
`--then=` takes one smoke by name or `capture[:ROOMS[:DIR]]`. An edit that moves land (a height statement, a moved room)
takes 18-20 minutes (measured 2026-11-10: a height statement 1210 s on a fresh trial, 1053 s on the kept one; a moved room 1138 s),
plus about a minute for the capture; a light preview (edges, sides) takes 3-5 minutes. A landing package that starts meanwhile holds
the capture's Godot start until it ends (twice 22 minutes on 2026-11-10). Coordinate the trial on the board and wait for a landing package to end (exit 75 means
one runs: run it again later). What each step costs: [bake pipeline](bake-pipeline.md#the-preview-bake-feat222).

## Shared files

Batches do not edit these; a needed change goes in the hand-over: `data/overlays/layout_hand.json` (written by
`place_by_hand.py apply`: commit only the specs, the integrator applies them), `data/overlays/found.json`,
the `arrows*.json` specs, `town_icons.json`, `layout_batch.json`, `fix10.json`, `docs/model-requests.md`
(model wishes become rows sent to the model session), `TODO.md`, `CHANGELOG.md`.

## Jobs

Use the status board for job coordination. Check `tools/machine.sh --show` for limits and
`tools/godot_slot.sh --package-status` for a running package. Run Godot headless through the slot.
Wait for a package before capturing and take one capture at a time. Only the coordinator authorizes a trial bake.
