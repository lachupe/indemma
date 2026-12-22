---
id: "FEAT.648"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "2c9f1501d66b 2026-12-18"
implementers: ["bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485"]
review: {"reviewer": "Claude (indemma-reviewer)", "day": "2026-12-18", "sha": "ae157e0a31", "verdict": "land", "check": ["test_records.py", "test_task_index.py"], "source": "<storage>/reviews/claude/feat-648-ledger-r2.md, Re-check @ ae157e0a31: LAND", "landed": "2c9f1501d66b 2026-12-18", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FEAT.648 — Tickets on their own branch: ticket records leave main; commits still name the ticket they close
## Goal and scope

Request: the user, 2026-12-16: "Why cant we merge changes like tickets status change parallel to the code? Shall we may be
do it like beads proposes - keep tickets on a branch?" After the fast lane and the ticket branch were compared (pros and
cons in the session): "Commits can and must still mention which ticket they close. Move tickets onto their own branch."
Outcome: docs/tasks leaves main and lives on its own branch; a ticket change is written there at once by any session or
tool, never through the code landing queue; commits on main keep naming the ticket they close (`Fixes: ID`), and a landing
turns that into the ticket's state change. ADRs and plans stay on main.
Depends on: none.
Constraints: ADR 0400 (this decision); no staged migration (rip out the old path in the same change); one owner for reading
and writing ticket records; the user's acceptance page applies results without a landing.

Fact and owner: new: tickets.store (the ticket branch reader and writer), owner to be named by the design.

## Acceptance

- A ticket status or stage change from any session reaches the ticket branch in seconds, while a bake package runs.
- No ticket record remains on main; every tool that read docs/tasks (board, task_index.py, land.sh, verify_tickets.py,
  accept.py, the docs and gate checks, TODO.md and pipeline pages) reads the ticket branch, on arch and on the laptop.
- A commit landing on main with `Fixes: ID` moves that ticket to its next stage on the ticket branch; a landing whose
  trailer names an unknown ticket is refused.
- Two sessions writing different tickets at once both land; two writing the same ticket get a clear refusal or a merge,
  never a silent loss.
- Applying the acceptance page's results needs no code landing.

## Validation

Python tests for the ticket store (read, write, parallel writers, trailer -> stage), test_project_audit, the gate's
ticket checks; one trial on arch with a bake package running and a status change landing beside it.

## Decisions and evidence

- The user decided the ticket branch over the fast lane, 2026-12-16 (ADR 0400).
- Design first (step 1): inventory every reader and writer of docs/tasks; branch name; how checkouts read it (worktree,
  git show, a fetch per read); the merge rule for parallel writers; the landing trailer link; TODO.md and generated pages;
  then a Fable review of the design (long-reaching), then one build.

## Findings 2026-12-18 (the build)

Scope widened by the user, 2026-12-18: "tickets, docs, adr are on a branch - MUST BE. Nothing blocks pushing on this branch -
IF SOMETHING DOES, KILL IT" (ADR 0400 amendment).

Design as built (branch feat/648-tickets-branch):
- Branch `ledger` on origin (not `records`: origin holds `records/*` and `tickets/*` session branches, and git refuses
  `records` beside them, "directory file conflict"). Seeded 2026-12-18 from main d3ebe4a31deb (`Seeded-from:` trailer).
- One owner: tools/records.py (fact tickets.store). Each checkout holds a detached worktree of `ledger` in `.records` and
  links docs/tasks, docs/adr, docs/plan, docs/decisions and TODO.md to it (made by `records.py ensure`, worktree_setup.sh,
  and every reader's first sync), so every reader keeps its paths.
- Write: `records.write(message)` around a tool's change (task_index.py writers, land_stages.py, accept.py apply,
  verify_tickets.py apply/prove, ticket_review.py, finds.py accept, feed_backfill --apply); `records.py commit` for hand
  edits. The commit is built on origin/ledger with a scratch index (commit-tree) and pushed fast-forward; a lost race
  fetches and builds again (20 tries). Both sides changed: git merge-file, then the ticket-block rule (front matter keys
  from the further status, body blocks of both), ADR INDEX.md by adr_index.merge_texts; else Conflict, nothing written,
  the edit left in the copy. The only lock is `.records.lock` of that checkout, held for the seconds of one write; it never
  touches `.git/landing-lock` or `landing-queue.lock` (test_records proves it with both held).
- Read: `records.fresh()` (status.py, task_index readers, context_pack, ticket_review) fetches at most once a minute;
  the status service syncs on each refresh. Views (TODO.md, pipeline.md, category READMEs) are written into the copy.
- Landing: land.sh refuses a branch whose `Fixes:` names a ticket no record holds (`land_stages.py unknown`, exit 5),
  reads MMapper lines from the records the trailers name (`land_stages.py records`), and after its push writes the
  landed tickets' stages on `ledger` (`land_stages.py --base=`). land_package.sh's tied feed writes on `ledger`; its
  separate records landing is gone. handover_check refuses a branch carrying record paths.
- Removed: merge_task_views.py, merge_ticket_blocks.py (folded into records.merge_record), the TODO/record/ADR-index conflict
  handling in land.sh and land_package.sh, `task_index.py check --landing`, `--provisional`/`assign`, `--rebuild`,
  `adr_index.py merge`, the TODO.md/pipeline.md union attributes.

What stays on main (code, the bake or tests read it): everything else under docs/ (contracts incl. facts.json, specs,
current, manual, agents incl. worker-card.md, architecture, history, reviews, perf), AGENTS.md, CLAUDE.md, CONTEXT.md,
README.md, CHANGELOG.md, data/, tests/, tools/. bake/folders.json names no record path; bake and test sources only cite
docs/tasks paths in text. The ticket templates (docs/tasks/TEMPLATE.md, MAPEDIT-TEMPLATE.md) move with the records:
task_index.py new reads them through the link.

Cutover (coordinator): records keep landing on main until this branch lands. Right before landing it, run
`tools/records.py seed --from=origin/main` (catches `ledger` up with main's record changes since the last seed, by
git merge-tree; a conflict refuses and names files). If land.sh then stops on modify/delete conflicts under the record
paths (records landed on main meanwhile), run the seed again with that main, `git rm` those paths, finish the merge, land.
After the landing every checkout gets its copy on first use; old checkouts keep their real docs/tasks folder until it is
gone from git, then `ensure` moves leftovers aside as `<name>.pre-records`.

Status board (second pass): status_board.records_at/created_at, the goals and bake track, status_workers.board_at,
status_reconcile (records and its fingerprint) and agent_efficiency's history read the records branch, not origin/main;
status_reports checks report tickets against the records branch. A stage write now publishes the record itself, so the
board no longer projects a checkout's unpublished stage: a cleared stage is gone at once (no branch guard until a
commit), and a stale checkout cannot exist for writes (each write syncs first). The one rule that relied on unpublished
copies, "a previous worker cannot gate or release a hand-over", is now a refusal in `task_index.py stage`
(handed_on: an earlier assignee's gate or none while another session holds the ticket). project_audit lists the
records copy (tracked_files), resolves links lexically (docs/decisions/../agents is main's docs/agents), and skips paths
under the links in its gitignore check.

Review fixes (HOLD of 7c631e0b85, storage/reviews/claude/feat-648-ledger.md): (1) verify_tickets prove runs its tests
before the records write; only the closure is written under the lock. (2) No autostash: fast_forward merges unpublished
edits onto the new tip with merge3; one that cannot merge goes to .records.kept and is said, the copy never holds
markers. A refused write keeps its text in .records.kept, the copy back at the branch, the rest published. (3) Tickets
merge field by field (merge_ticket): one side's change wins; a field both changed is settled by this checkout's edit (not always the later one),
except status, which never moves back; each such field is printed and named in the commit ("Settled on merge").
SHOULDs: land.sh retries the stage write 3 times with --head=<landed sha> and prints the exact rerun; a records-branch
read error in `land_stages.py unknown` is exit 2 and lets the code land with a RED note (exit 1 stays "unknown
tickets"). Main no longer reads ledger files: the house census moved to tools/house_census.py, the ticket templates to
tools/ticket_templates/; the tests reading the real records (ADR coverage, the archived migration snapshot, real
backlog size and evidence) are removed: `tools/adr_index.py check` and `tools/task_index.py check` check the records.
Cutover note: if main changes docs/tasks/houses/census.py or the templates before cutover, carry them to tools/ by hand.
house_waves still writes its dry-run tables into docs/tasks/houses (a report; publish with tools/records.py commit).

Re-review fixes (feat-648-ledger-r2.md): prove checks the record again inside its write (provable: a ticket superseded,
blocked or given other tests while the tests ran is not closed); fast_forward resolves origin/ledger to one SHA (another
checkout's fetch cannot move it between the merge and the move); the edits wait in .records.kept/in-sync-* while the copy
moves (a killed sync loses none); kept texts carry the moment in their name (a later one never overwrites) and a
deletion ends `.deleted`; merge-file runs with 41-character markers (a heading rule in a body is no marker). land.sh tries
the stage write once under the landing lock; on failure it releases the lock, retries after the post-push steps and, if
all fail, tells the coordinator on the status board with the exact rerun.

Cutover on the branch (2026-12-18): ledger seeded from main c4b9f6ae60 (`records.py seed`), origin/main merged into the
branch with its 244 record paths dropped from the merge (192 modify/delete, 52 added by main; each one's main text equals
ledger's), links restored. land.sh now does this itself: after a merge that brings records back into a branch that
holds none, `tools/records.py absorb --from=<main>` seeds ledger from that main, drops them and relinks (test_records).
After the landing main holds no records, so it cannot recur; the absorb only acts in the cutover window. AGENTS.md step 2
says the ADR index is a record that step 1's brief links.

Old branches (re-check S9): land.sh runs `tools/records.py carry --onto=<main>` before the trailer check. A branch that
still holds records while main holds none sends its record changes since the merge base to ledger (merge3, field by field;
pushed without force; a record that cannot merge is kept in the repository's records-kept folder, outside the landing
worktree, and said), then drops them in one commit, so the merge meets no modify/delete; uncommitted record files are kept
aside first. check_merge refuses a merge result that holds records while main holds none. A failed absorb resets the merge
and says so (N7). Tests: three carry cases in test_records and the land.sh wiring in test_landing (N8).

B10 (r2 re-check): carry's ledger fetch overwrote FETCH_HEAD and land.sh recomputed the branch base from it (empty), so an
old branch's Fixes: and MMapper checks were skipped. Every records fetch now uses --no-write-fetch-head, carry gets main's
SHA, the recompute is gone (the carry commit does not move the merge base); a landing test refuses an old branch naming an
unknown ticket. N11: generated views are not kept as uncommitted records.

## Handoff / resume

Updated: 2026-12-18 CET
Commit: feat/648-tickets-branch (see the hand-over)
Implemented: the records branch and every reader and writer above; ADR 0400 amended
Validation: tests/test_records.py (temp repos: read, write, parallel writers, same-lines refusal, merge of a stale
writer, rollback, trailer -> stage on ledger, unknown trailer, landing lock untouched, seed catch-up) and the reworked
test_task_index, test_landing, test_handover_check, test_mapedit_inbox, test_finds_pull, test_ask_user,
test_stage_evidence, test_adr_index, test_project_audit
Hand-over: quick_gate --landing passed (203 modules); handover_check refuses only the cutover conflicts (records
changed on main since this branch's base: the seed + git rm step above resolves them). Next action: coordinator cutover (above), then a live trial with a package running and a status change beside it
Blockers / unverified: the laptop (edit machine) flow, a real package's feed on ledger, the status page served from the
shared checkout after cutover, Codex's .agents skill links (they point at the same skill files)

## Independent review

Reviewer: Claude (indemma-reviewer), 2026-12-18. Judged SHA: ae157e0a31. It contains the landed commit 2c9f1501d6. Verdict: LAND, the last of several rounds with a HOLD between. Original: <storage>/reviews/claude/feat-648-ledger-r2.md.

## Independent review 2026-12-18 · ae157e0a31 · Claude (indemma-reviewer)

- reviewer: Claude (indemma-reviewer)
- day: 2026-12-18
- sha: ae157e0a31
- verdict: land
- check: test_records.py, test_task_index.py
- source: <storage>/reviews/claude/feat-648-ledger-r2.md, Re-check @ ae157e0a31: LAND
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
