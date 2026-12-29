---
id: "FIX.791"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.791 — Pipeline: only landed, changed, pictured tickets reach the user; a move carries what is tied to it (root cause, 2026-12-02)
- kind: fix
- priority: P0 (it decides whether every other root-cause ticket's fixes are seen as fixed; the user's time is the scarcest resource)
- area: pipeline (task records, landing, verification, acceptance) and the hand layer's move
- evidence and running notes: `<storage>/rootcause-2026-12-02/findings/pipeline.md`

## Problem

On 2026-12-01 the acceptance page held 389 tickets. 24 were at stage `user` (verified by pictures). 365 were at stage
`shots` ("landed, waiting for pictures") and were forced onto the page with `tools/accept.py --unchecked`. The user
judged 151: 100 done, 51 broken, and skipped 238. 37 of the 51 broken came from one group, staged by the note "triage
2026-12-01: a landing or hand spec names it"; in that group as many were broken as done (37 : 37).

Counted per ticket, 32 of those 37 had never been changed by anything. The triage (a one-off script,
`<storage>/mapedit-triage-1201/classify.py`, commit 5dfbb7d85) called a ticket "landed" when its number appeared in a
commit subject or in a file under `tools/place_by_hand` or `data`:

1. 22 matched the commit that FILED them ("MAPEDIT.1254-1292 filed from the user requests ...", "MAPEDIT.1293-1315: 23
   map requests (finds.py)", "MAPEDIT.1150-1164: fifteen player requests filed and sorted").
2. 2 matched the commit that recorded their FAILED picture check ("Verdicts s1128f: ... MAPEDIT.1250, 1254, 1247 fail").
3. 8 matched a DATE: hand spec files and hand rows are named `mapedit_MMDD_place` (`mapedit_1119_*.json` is 2026-11-19,
   23 files; 263 rows `mapedit-1119` in layout_hand.json), so MAPEDIT.1111, 1114, 1116, 1119, 1122, 1123, 1129, 1130
   "had a hand spec".

MAPEDIT.1119 ("Literally MOVE IT one WEST OF 8467") is case 3. No spec for it exists. The rows of 8467, 8469 and 8470
in `data/overlays/layout_hand.json` are MAPEDIT.74's of 2026-10-25 (8469 at (457,-52), north of 8467 at (457,-53);
8470 at (456,-52)). The same ask is in MAPEDIT.794 and 795 (2026-11-15), each with the worker's note "Not done ... needs
the user"; 795 was shown on the 11-20 page anyway ("still north, added extra details in a new ticket"), 1119 was shown
on 12-01, and 794 is closed as done. The room was presented as fixed twice and never touched.

The same fault runs through the other sources of the page: the "likely-fixed sweep 2026-11-27" (85 rows; its notes
include "... BUT stage_note: acceptance 2026-11-20: broken"), the ticket cleanup's "landed on main: <sha> names it",
and `verify_tickets.py landings()` ("the first and last commit whose message names it").

Fixes that are real also fail to arrive. From 00:41 to 06:13 on 2026-12-02, 11 landing packages ran and 1 landed; the
hand-layer fixes (FIX.774, FIX.767, exact hand lines) were in six failed packages, each stopped by one room of another
branch; two failed packages pushed their world to the store before their gate and rotated main's world away; one push
said "done" without reaching origin (FIX.788); the disk filled twice from queued landing worktrees (FIX.789).

## Why it was possible

- **"Fixed" has no record.** A landing does not write which tickets it changes. So "is it landed" is re-derived by
  grep, by every sweep, with its own word list. Ticket numbers and spec dates share one number space in file names.
- **Stages are free text.** `task_index.py set_stage` (tools/task_index.py:396) accepts any stage with any note. `shots`
  means "landed" but needs no landing; three sweeps wrote 281 records into it.
- **The one guard had a switch.** `accept.py` refuses tickets not at `user` (accept.py:637) unless `--unchecked`, which
  covers a whole page; the page does not mark unverified rows.
- **Verification has no before.** The request picture is deleted after filing (28 of the 51 have none); no pre-fix
  picture or room fingerprint is kept. A verifier judges whether one state looks right, so an unchanged plausible room
  can pass, and a ticket with two asks passes on the visible one (MAPEDIT.1263: "Room moved, but the slope is
  missing"). The repo proves "nothing ELSE moved" (`room_fingerprint.gd --against`); nothing proves the ticket's room DID.
- **"Not done" is prose.** A worker's "Not done / not specced / needs the user" sits in Outcome or Handoff. It stops no
  staging, no page, no closing, and it never becomes a question on the page's questions section.
- **The verify step is the narrow point** (one capture Godot at a time; 269 records in `shots`), so the queue was
  drained by declaring.
- **A package is all or nothing**, and the bake pushes to the shared store before the gate.

## Why it was hard to fix

- For 32 tickets nothing was ever tried, so there was nothing to hold. The user met them as "still broken" and read a
  failed fix where there was none. That hides which code fixes really fail (the 10 of 49 really-landed ones, and the 5
  real ones in the triage group).
- MAPEDIT.1119's move is small in layout_hand.json and large around it: `data/overlays/rivers_hand.json` RV.1 is a
  polyline in absolute coordinates written for the rooms' present cells, readings.json holds the waterfall across the
  8469/8467 south-north side, and the way up crosses that side. A room move carries none of them. Three workers in
  simple batches saw this, stopped and wrote "needs the user"; the question never reached the user.
- Each acceptance round the unchanged tickets came back by another sweep (11-20 by pack membership, 11-27 likely-fixed,
  12-01 triage and cleanup). Each sweep was a one-off script outside the repo, so the lesson of the previous one was
  not in code.
- "Done" is not always acceptance: MAPEDIT.1003, 1014, 1254 and 1048 were ticked done the evening the user filed a fresh
  request on the same room (REQ-17, 21, 66, 25). The count of 100 done is too high by those.

## Solution

One rule: **a ticket moves forward only on evidence a tool wrote, never on a note a person or a sweep wrote.**

1. **`Fixes:` trailer, the only source of "landed".** A fix commit carries `Fixes: MAPEDIT.n[, ...]` (like `Changelog:`).
   `tools/land.sh` collects the trailers of the landed commits and writes into each named record `landed: <sha>
   <day>` and `stage: shots`. `tools/handover_check.sh` refuses a branch whose `Fixes:` names a MAPEDIT with rooms when
   the branch's room proof (`room_fingerprint.gd --against` the base) shows none of that ticket's rooms changed.
   An intake, verdict, acceptance or triage commit has no `Fixes:` and so can never land a ticket.
2. **Stages gated in `task_index.py set_stage`.** `shots` only from land.sh (needs `landed:` naming an ancestor of
   main); `user` only from `verify_tickets.py apply` (needs a verdicts file with the pictures' paths); a note starting
   "triage", "likely-fixed", "names it", "already on main" is refused. `task_index.py check` (in preflight) fails on a
   record at `shots`/`user` without `landed:`.
3. **Delete the text sweeps.** `verify_tickets.py landings()` reads `landed:`; the bucket "machine" needs it. No tool
   greps commit messages or file names for ticket ids. Rename `tools/place_by_hand/mapedit_MMDD_*.json` and the row
   sources `mapedit-MMDD` to `hand_2026MMDD_*` / `hand-2026MMDD` (119 files, a mechanical rename with the evidence
   strings), so a ticket number can no longer be a date.
4. **Unstage what the sweeps staged.** The 139 map edits still at `shots` on a sweep note (80 triage, 50 likely-fixed,
   9 cleanup; list in Covers) go back to the open pool with the note kept in the body as history. For each, one cheap
   check before anyone works on it: does the room's fingerprint differ from the bake of the day it was filed? If
   yes it may go to verify; if no it is open.
5. **Verification proves change.** At filing, `tools/finds.py accept` keeps the request picture beside the record
   (`docs/tasks/evidence/<ID>/request.webp`, or the store when large) and never deletes it. At capture,
   `verify_tickets.py capture` writes per ticket `changed: true|false` from the room fingerprint of the ticket's rooms
   in the landing's bake against the previous landing's bake (both world packs are in the store: `world`,
   `world-prev`, or the release set). `judge` shows request picture, the user's words, and the after pictures; `apply`
   refuses a pass where `changed` is false ("unchanged room: cannot pass"), and a pass that does not answer each
   clause of the words (the brief lists the clauses; 1263's "then the exit down may be a slope" is one).
6. **The page.** Remove `--unchecked`. The page shows stage `user` only, plus `## Cases to check` records and the
   questions section. If the user asks for "all possible", the tool prints the counts (verified / landed not
   pictured / open) and offers the verified set. Each row shows request picture and after picture side by side. A
   fresh request on a room with a ticket at `shots`/`user`/`fixing` links to it (`follows: ID`) and takes the older one
   off the page; the old one closes as "superseded by", not "done".
7. **"Needs the user" is a state.** A worker who cannot do a ticket sets `blocked_on: user` and writes `## Question
   for the user` (the page already shows that section). `set_stage` and `status: done` are refused while it stands. A
   pack lists only the tickets it changed in its `Fixes:`; "left" tickets are not members. Sweep once: the records
   whose last outcome line is "Not done / not specced / needs the user" (about 99 by a text scan, 16 of them at
   `shots`, some closed as done: 794, 1014) get the field or are reopened.
8. **A move carries what is tied to it.** `tools/place_by_hand.py` gets `move ROOM --to=X,Y[,Z]` (and `--block` for a
   set, `--by=dx,dy`): it lists every hand row tied to the room's cell or key (rivers_hand.json courses that pass its
   cell, readings waterfall/side rows, sides_hand.json, land_hand.json and heights_hand.json rows at the cell, ways
   across the changed sides) and either shifts them with the room (`--carry`) or refuses naming each. Half-cell moves
   (REQ-37) are plain float positions. Then do the K moves with it, MAPEDIT.1119 first (step "Verification").
9. **A fix that passed its own gate lands.** (a) `bake/release.sh` step 11 moves after land.sh's quick gate, or pushes to
   a per-package ref that becomes `world` only on LANDED; `world-prev` always holds the pack main's data/store.json
   names. (b) `store.sh push` checks the remote holds the commit before printing done (FIX.788). (c) On a gate red,
   `land_package.sh` names the branch that touched the red room/test (from the merge list and the room proof), drops
   it and resumes with the rest instead of failing all; the dropped branch goes back to its session. (d) Landing
   worktrees are made at their turn and removed at LANDED (FIX.789). (e) Count bands that are today's census become
   warnings (FIX.737); only rule checks (ratchets to 0) fail a package.
10. **Verify keeps up.** After every LANDED, capture runs for that package's `Fixes:` ids only (tens, not 509), on the
    picture machine, before the next page is built; `shots` older than 3 landings is listed in the coordinator's
    status as a debt, never moved by hand.

Deleted: `accept.py --unchecked`; `verify_tickets.py landings()` by message; stage notes written by sweeps; the
"likely-fixed" and "names it" classes; bare-MMDD spec names. Size: M-L (steps 1-7 are tools and tests, about 2-3 worker
days; step 8 one day; step 9 one day and overlaps FIX.788/789/737, which this ticket takes in).

## Contract tests

- `tests/test_stage_evidence.py`: every record at `shots` or `user` has `landed:` naming an ancestor of main; every
  record at `user` has a verdict with pictures and `changed: true`; no stage_note matches the sweep words. Ratchet 0.
- `tests/test_fixes_trailer.py`: land.sh on a fixture with a `Fixes:` commit sets `landed:`; a commit that only names an
  id in its subject sets nothing; handover_check refuses `Fixes: MAPEDIT.n` when none of n's rooms changed.
- `tests/test_accept_page.py`: the page refuses any id not at `user` (no flag exists); a record with `blocked_on: user`
  cannot be staged or closed; a `follows:` request removes the older ticket from the page.
- `tests/test_verify_changed.py`: `apply` refuses a pass with `changed: false`.
- `tests/test_spec_names.py`: no file under tools/place_by_hand and no row source matches `mapedit[_-]?\d{4}\b`.
- `tests/test_hand_move.py`: moving a room whose cell a river course passes without `--carry` is refused naming the
  course; with `--carry` the course's points in that cell shift by the same vector; nothing else moves.
- `tests/test_release_push_order.py` (shell fixture): a package whose gate fails leaves the store's `world` and
  `world-prev` refs unchanged; `store.sh push` exits non-zero when the remote lacks the commit.

## Verification on the user's rooms

- MAPEDIT.1119 with the new move: 8469 to (456,-53), one west of 8467 (457,-53); 8470 to (455,-53), one west of 8469;
  RV.1 carried so the stream passes the spring and falls into 8467's pool from the west; the way 8467 up 8469 across
  their east-west side. Pictures: play views from 8467 west and from 8469 east, an overview with the river. Close 794
  and 795 into it. This is the user's exact sentence; no question is needed.
- Replay the 12-01 page through the new rules: of the 389, only the 24 verified rows (and the Cases records) may
  appear; MAPEDIT.1119, 1005, 1250, 1247 and the 22 filed-only tickets must be refused with the reason printed.
- The 32 never-changed broken tickets show `changed: false` against the bake of their filing day.
- One night's queue replayed on paper: with step 9c, hand774b lands 9 of 10 branches (the lamp branch dropped).

## Covers

Layout moves and sizes (folder K), to be done with step 8 and closed through the new verify:

| item | rooms | note |
|---|---|---|
| MAPEDIT.1119 | 8470, 8469, 8467 | never attempted; with MAPEDIT.794 and MAPEDIT.795 (same ask) |
| MAPEDIT.795 | 8469 | open, broken 11-20; same ask as 1119 |
| MAPEDIT.794 | 8467 | closed as done with "not done": reopen into 1119 |
| MAPEDIT.1005 | 14960 | never attempted; scale the cave east up a bit |
| MAPEDIT.1086 | 111965, 111885 | new word: a room in the world one east of 111885 and lower |
| REQ-17 | 114101 | repeat of MAPEDIT.1003's 11-20 verdict; plus same instance as the western room |
| REQ-34 | 111408 block | repeat of open MAPEDIT.1140: the block 1 north |
| MAPEDIT.1140 | 111408 block | same ask as REQ-34 |
| REQ-66 | 15690 | repeat of MAPEDIT.1254 (verifier failed it 11-28): an instance; the room above on a proper rock |
| REQ-25 | 109292 | follow-up of MAPEDIT.1048: same storey beside the rooms with exit D, 1-2 m lower, cave open |
| REQ-06 | 3980 | new: burial mound top, one west, 1U 1W of the lower room |
| REQ-11 | 11450 | new: tower room above the previous room |
| REQ-37 | 8553 | new: half a cell north |
| REQ-52 | 112027 | new: east, taking a whole cell |
| REQ-81 | 119150 | new: 1 west |
| REQ-73 | 14631 | follow-up of MAPEDIT.1276: platform twice as high |

Tickets this fault put on the page unchanged (their rooms belong to the other analysts' tickets; this ticket covers
their staging, the "changed" proof and their unstaging):

| group | ids |
|---|---|
| filed-only, shown as landed (22) | MAPEDIT.1150 1152 1155 1162 1251 1256 1257 1260 1261 1267 1269 1272 1273 1275 1291 1296 1301 1302 1313 1314 1315 1317 |
| failed verdict, shown as landed (2) | MAPEDIT.1250 1247 |
| date read as id (8) | MAPEDIT.1111 1114 1116 1119 1122 1123 1129 1130 |
| likely-fixed sweep, broken (2) | MAPEDIT.1009 1086 |
| verified on one clause only (1) | MAPEDIT.1263 (119261: moved, slope missing) |
| still at `shots` on a sweep note, to unstage (139) | MAPEDIT.9 66 143 145 165 167 174 183 184 194 195 197 200 205 210 227 231 232 234 235 237 246 247 248 254 270 319 320 328 330 334 344 354 362 392 418 422 443 456 457 466 467 469 471 475 476 477 480 482 483 487 491 497 500 505 506 507 508 509 510 511 512 513 514 515 517 523 524 529 531 539 562 568 570 575 578 580 581 588 589 590 591 592 593 594 595 596 597 598 611 620 632 642 652 653 661 666 668 672 699 706 709 711 712 713 714 715 719 720 722 723 724 725 726 743 758 774 808 819 821 827 833 877 885 893 906 937 954 957 964 981 992 993 995 996 999 1149 1316 1318 |
| process tickets taken in | FIX.788 (push says done), FIX.789 (queue and worktrees fill the disk), FIX.737 (bands) |

## Not this class

- REQ-26 (107037): not a move. New information: the tunnels are huge gnarled trunks in the tree tops, not rock: a
  surface kind for the caves/textures ticket.
- REQ-57 (111518): not a move. A question on the room's words ("hangs above a charred valley above??? Is it above me?"):
  the heights-versus-words ticket; answer it as a question on the page.
- REQ-21 (22650, 9108): the move repeats MAPEDIT.1014's verdict, but the ask is a real huge rock as a special object
  with the room on top: needs a model, the models ticket; link MAPEDIT.1014.
- The rooms of the 32 never-changed tickets: each is fixed under its own class ticket (B, C, D, E, F, G, H, J); here only
  the rule that keeps them off the page until then.

## Handoff / resume

Updated: 2026-12-02 (coordinator)
Commit: none (filed from the root-cause run; analyst notes storage/rootcause-2026-12-02/findings/pipeline.md)
Implemented: nothing yet; this record is the analyst's ticket as written.
Validation: none yet
Next action: the coordinator assigns a session; the Covers map edits point here.
Blockers / unverified: the analyst marked which backlog additions were found by title only; check them before closing any.

Slice 1 (2026-12-02, UI-track session, branch fix/791-fixes-trailer): Solution step 1, first half. A `Fixes:` trailer in a
landed commit is the only source of "landed": tools/land_stages.py reads the trailers of base..head (git's own trailer
parsing) and writes `landed: "<sha> <day>"` (task_index.set_landed) and stage `shots` (never backwards, FIX.585); an open
record becomes needs-verification. The id-in-message and branch-field routes are deleted. Docs: landing.md "Screenshot
check", skill indemma-gate-and-hand-over step 4. Tests: tests/test_fixes_trailer.py (the filing commit, a failed verdict and
a date-named spec land nothing; a subject naming an id sets nothing; several trailers, newest wins; a branch field lands
nothing), test_landing (land.sh end to end), test_verify_tickets. Not yet: handover_check's room-proof refusal of
`Fixes: MAPEDIT.n` with none of n's rooms changed (a later slice: it needs the room fingerprint per ticket).

Slice 2 (2026-12-02, UI-track session, branch fix/791-stage-gate, on slice 1): Solution step 2. tools/task_index.py
`set_stage` refuses (StageRefused) `shots`, `live` and `user` without `landed:` of the form `<sha> <day>` naming an
ancestor of HEAD; `user` also needs the verdict's pictures (only `verify_tickets.py apply` passes them; a refused pass is
listed, not applied); a note in a sweep's words (triage, likely-fixed, names it, already on main) is refused at any stage.
`check` (land.sh runs it as `--landing`) fails a record whose pipeline fields the branch MOVED (stage, stage_note,
landed differ from origin/main) to those stages without `landed:`, so a worker appending an outcome to a sweep-staged
record is not stopped; `--strict` lists all of them (523 lines today) until slice 4 unstages them. Tests: test_task_index PipelineStageTest (five new), test_accept and
test_verify_tickets fixtures carry `landed:`. NOTE for the coordinator: records at `shots` from before this landing have
no `landed:`, so `verify_tickets.py apply` refuses their pass until slice 4 sorts them (re-landed by evidence or unstaged).

Slice 3 (2026-12-02, UI-track session, branch fix/791-no-sweeps, on slice 2): Solution steps 3 and 6, first part.
`accept.py --unchecked` is deleted: naming a ticket not at `user` (and without `## Cases to check`) is refused and the
counts are printed (verified / landed not pictured / the rest). `verify_tickets.py landings()` reads the records'
`landed:` field instead of commit messages, and the `machine` bucket needs it. Tests: test_fixes_trailer NoTextSweepTest
(no tool under tools/ reads ticket ids out of `git log`, except land_stages.py's trailer read; no --unchecked),
test_accept, test_verify_tickets. Not yet in step 3: the rename of `mapedit_MMDD_*` specs and `mapedit-MMDD` row
sources (touches bake inputs: its own slice, with a package bake).

Step 9a (2026-12-02, UI-track session, branch fix/791-world-prev, from main): tools/store_check.py send_world puts on
world-prev the world the pushing checkout's data/store.json records (main's, in a package), not merely the branch head, so
two dropped releases in turn (the 06:12 case) cannot rotate main's world away. Test: test_store_check
StoreRepo.test_two_dropped_releases_in_turn_leave_main_its_land. Step 11 still pushes before the gate; the per-package ref
is not built (the pin removes the harm).

Step 9c (2026-12-02, UI-track session, branch fix/791-drop-red, from main): tools/package_culprit.py puts each new gate
red on the branch that edits the red test, else on those whose own change picks it; land_package.sh merges land/NAME again
with the rest and queues `--resume NAME` first (landing_queue.py resume; the same package, skill indemma-run-batch step 6).
The room proof as a culprit source waits for the fingerprint per ticket. Tests: test_package_culprit, test_landing_queue;
drop_red_branches itself has no end-to-end fixture.

Slice 4 (2026-12-02, UI-track session, branch fix/791-prove, on slice 3): Solution step 4 and the test-proof route. The
coordinator's decision (2026-12-02), under the user's rule that only verified tickets reach the page: every active
record at shots/live/user without evidence a tool wrote goes back to the pool (tools/unstage_sweeps.py: stage cleared,
needs-verification -> open, a `## Unstaged 2026-12-02 (FIX.791)` section with the old stage, note and branch; a live
record's check kept as still to do: FIX.471); the 12 picture-verified tickets at user keep it with `verified_before:
"2026-12-02"` (task_index.VERIFIED_BEFORE, accepted at user only); a ticket that is no map edit and whose proof is a test
gets `proven: "<sha> <day> <tests>"` from `tools/verify_tickets.py prove ID` (the tests its record names, green on a clean
commit of main's line; set_stage accepts it for landed and for pictures). Done here: 16 proven (FIX.560, FEAT.348, FEAT.361,
FIX.633, 750, 751, 756, 757, 758, 759 on main 2ee3a12a3; FIX.554, 642, 647, 648, 651, 676 on 272b8c6a9), 12 kept by
verified_before, 280 unstaged (271 shots, 7 live, MAPEDIT.329 and 501 from user). Contract: tests/test_stage_evidence.py
(the repository's records, ratchet 0; prove and the unstaging on scratch records).
First candidates for the fingerprint check (staged by the old id-in-a-message landing rule, 52): FEAT.42 322 373 375 376
377 378 399 418 424 433 434 439 441 453, FIX.190 504 524 555 693 710 725 730 734 736 738 746 761 764 769 774 777 778 779
780 786 787, MAPEDIT.175 180 252 356 535 572 573 638 729 797 802 810 973 991, PERF.48. The FIX and FEAT ones whose
record names their tests can take `prove`; the map edits need step 5's `changed` and pictures.
Not yet: step 3's rename of `mapedit_MMDD` specs and row sources; step 5 (request pictures kept, `changed:` at capture);
steps 6-8 and 10.

Step 5a (2026-12-02, UI-track session, branch fix/791-request-pictures, on slice 4): the request picture stays with its
ticket (the user: "keep the screenshots with the tickets for later use"). Where: keep/finds/request-pictures/<ID>.webp,
not docs/tasks/evidence as the Solution says: a player's screen may show names and git would carry every picture forever;
keep/ is the durable home for what cost the user's time (README, ADR 0096) and finds' raw records already live there.
tools/finds.py accept --write copies it and writes `## Request picture` (`<keep>/finds/...`); `finds.py keep-pictures`
did the same for 55 tickets filed before whose picture was still in <storage>/request-shots (the 30-day sweep had taken
older ones). verify_tickets.py judge shows it as "the room BEFORE the fix". Tests: test_finds_pull (two), test_verify_tickets.
Step 5b (`changed:` at capture, apply refusing an unchanged room) is the next slice: it needs per-room prints taken before
and after a package (room_fingerprint.gd on the Fixes tickets' rooms), so it touches land_package.sh.

Step 5b (2026-12-02, UI-track session, branch fix/791-room-changed, on 5a): a pass needs its room changed.
tools/room_fingerprint.gd `--rooms=a,b` prints exactly those rooms on the game's own layers (checked: three rooms printed
twice, 0 differ, under a second each). tools/land_package.sh prints the rooms of the tickets the branches' `Fixes:`
trailers name (tools/room_changes.py plan) on main's world before its merges (synced first: the landing worktree may hold
a failed package's bake) and on the landed world after; `room_changes.py judge` writes <storage>/room-changes/<ID>.json
(`changed`, per room) for the tickets the landed commits name. verify_tickets capture carries it, judge tells the
verifier, apply refuses a pass with `changed: false`. A ticket with no room or no print gets no word (pictures alone);
a print that fails never stops a package. Also: the 30-day sweep of <storage>/request-shots never takes the picture of a
request still waiting, and pull keeps a picture whose request was filed elsewhere. Tests: test_room_changes,
test_verify_tickets (unchanged room refused), test_finds_pull (the sweep). Not covered end to end: the shell around the
prints in land_package.sh (no fixture). Before step 5's `changed` reaches the tickets of 12-01, they must land again
through a package with a Fixes: trailer.

Slice audit 2026-12-04 (wide5 coordinator, branch wide5/coordinator off main fa86f0f1d). Step by step against main's code:

| step | state | where (main) |
|---|---|---|
| 1 Fixes: trailer is "landed" | PARTLY | done: tools/land_stages.py:43 fixes(), :104 move() (`landed:`, stage shots); not done: tools/handover_check.py refusing `Fixes: MAPEDIT.n` when none of n's rooms changed (needs a Godot print of the branch; `room_changes.py trial` gives it on a trial bake only) |
| 2 stages gated | DONE | tools/task_index.py:522 set_stage, :462 SWEEP_NOTE, :383 check |
| 3 text sweeps deleted, specs renamed | DONE | verify_tickets.py:62 landings() reads `landed:`; tools/place_by_hand.py:1051 changed_specs(); 946d3f845 rename; tests/test_spec_names.py |
| 4 unstage the sweeps | PARTLY | done: tools/unstage_sweeps.py (280 unstaged), `prove`; not done: the per-ticket "fingerprint differs from the filing day's bake" check (a Godot) |
| 5 verification proves change | DONE (this slice adds the clauses) | request picture tools/finds.py:207; `changed` tools/room_changes.py:323 + land_package.sh:187; apply refuses unchanged (verify_tickets.py apply_verdicts); NEW: clauses_of()/unanswered_clauses(), judge numbers the asks, apply refuses a pass that does not answer each "yes" |
| 6 the page | DONE | accept.py has no --unchecked, :634 counts(); request/after pictures (d9aa61c0c); `follows:`/supersede task_index.py:579 |
| 7 "needs the user" is a state | DONE | task_index.py:550 block(), :438 refusals; accept.py:605 |
| 8 a move carries its ties | DONE (tool) | tools/hand_move.py, place_by_hand.py move, tests/test_hand_move.py; MAPEDIT.1119 landed 926753752 |
| 9a world-prev pinned | DONE | tools/store_check.py send_world (main's recorded world); per-package ref not built |
| 9b push verifies origin | DONE in code (FIX.788 record still open) | tools/store_check.py:1550 verify_sent() |
| 9c drop the red branch | DONE | tools/package_culprit.py, landing_queue.py resume; room proof as culprit source not yet |
| 9d worktrees at their turn | landed per FIX.789's Handoff (record still open: "Next action: land") | tools/landing_queue.py |
| 9e bands warn | NOT DONE here (FIX.737, open: measure every row) | data/count_bands.json |
| 10 verify keeps up | DONE | land_stages.py:284 queue_landing(), verify_tickets.py capture --queue, :657 debt() |

Verification state 2026-12-04: 115 records at needs-verification; 84 at shots without `prove_by` (P0 3, P1 36, P2 45);
26 of them have rooms the capture plan finds, 58 have none (FIX/FEAT prose without a room number: they need `prove` when
their tests show the fix, else a `Capture rooms:` line). The room picker reads FIX.833's "649 exits" as room 649.
Views for the 26: <storage>/coordinator/wide5-verify-views.txt (verify_capture.sh format, 4 views a ticket, P0 first).
Not yet: step 1's handover room proof, step 4's filing-day fingerprint, step 9e; the 58 roomless tickets.

State 2026-12-17 (old-bugs batch 14, main c52e8a20d8): no session owns it. Present on main: steps 2, 3, 5-8, 9a-9d, 10
(tools/land_stages.py, task_index.py set_stage/block, room_changes.py, hand_move.py, package_culprit.py, landing_queue.py;
tests/test_fixes_trailer.py, test_stage_evidence.py); the trailer route is in daily use (796826e358). Left: step 1's hand-over
room proof and step 4's filing-day fingerprint, both needing a branch's baked world that workers cannot make, and both covered
at landing by land_package.sh's before/after prints (`changed`, room_changes.py judge; apply refuses an unchanged room);
step 9e is FIX.737's. Proposed for the coordinator: record steps 1 and 4 as covered by the package `changed` check and close
FIX.791 once FIX.737 lands.

State 2026-12-20 (laptop stabilization, branch claude/fix-791-pipeline-90489c, commit 4c0b06f6e3). Checked against main
d00fcdb9de: steps 2, 3, 5, 6, 7, 8, 9a-9d and 10 are on main as the 12-17 note says; FIX.788 and FIX.789 are done. The
"649 exits" room-picker misread of 12-04 is gone (verify_tickets.rooms_of on FIX.833 returns no room).
This slice: the landing side of steps 1 and 5. land.sh's move() staged every `Fixes:` ticket at shots and queued it for
pictures BEFORE the package printed its rooms; room_changes judge then wrote `changed: false`, but only the tied feed acted
on it, so an unchanged `Fixes:` ticket waited in the picture queue for a pass apply must refuse. `land_stages.py feed` now
runs hold_unchanged() on the feed's fixes: such a ticket goes back to the pool with `## Verification DAY: failed` (as an
unheld height statement does); a record at user, a test-only one (prove_by) or a closed one is left. steps.log "feed:
held". Test: tests/test_tied_feed.py UnchangedFixes.
Left (next slices):
1. Step 1's hand-over refusal before landing (handover_check refusing `Fixes: MAPEDIT.n` with none of n's rooms changed):
   needs the branch's baked world, which workers cannot make. With this slice the landing catches it in the same package
   and reopens the ticket with the reason; proposal for the coordinator: record step 1 as covered by the package print.
2. Step 4's filing-day fingerprint for the old unstaged tickets: covered the same way once each lands again through a
   package with a `Fixes:` trailer; proposal: record as covered.
3. Step 9e (count bands warn, rules fail): a band policy change; bands widen only by the user's word, so it is FIX.737's
   (P2), not a code slice here. Close FIX.791 when the coordinator accepts 1 and 2 and FIX.737 carries 9e.

## Gap found 2026-12-20

Room prints (tools/room_fingerprint.gd --rooms via tools/room_prints.sh) walk only the MapRoomView, never the LocalSpaceRoot whose PortalIcon draws a way into a local space; FIX.1000's landed rim at 10037 printed unchanged though its space changed (measured on the test machine). Filed FIX.1313: the room print must cover the way's local-space icon, or the feed must print a ticket's spaces too.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
