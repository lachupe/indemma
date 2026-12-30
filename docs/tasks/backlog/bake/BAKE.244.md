---
id: "BAKE.244"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Two release bakes in a row that change few edges add clearly less than 5 MB of edges.json.gz to the packed game repository"}
topic_plan: "self"
fast_check: "a unit test of the writer: the same bytes twice, the content comes back"
deep_check: "the next bake that runs anyway, sizes before and after"
---

# BAKE.244 — data/world/edges.json.gz adds about 5 MB to the game repository's history with every release bake
## Goal and scope

Request, the user, 2026-12-30: "The edges.json.gz growth in the game repo is noted in the ticket but isn't part of it. It touches
bake code, so it needs its own ticket and should wait for a bake that runs anyway." (split off FIX.2397, the store's size)
Outcome: a release bake no longer adds a whole new copy of `data/world/edges.json.gz` to the game repository's history.
Not before a bake that runs anyway: never start a bake for this.
Depends on: none. BAKE.146 (bake outputs leave the game repository for the world pack) would end this growth completely, for this
file and ten others. If BAKE.146 is built first, close this one as superseded by it.
Constraints: the file's readers get the same JSON; GitHub's 100 MB file limit (the plain JSON is 134 MB); the output is the same
bytes on every run and with any number of workers; docs/contracts/bake-rules.md. Old history is not rewritten.

Fact and owner: none changes (`edges.json.gz` keeps its writer).

## Acceptance

- Two release bakes in a row that change few edges add clearly less than one whole file (5 MB) to the packed game repository, measured
  with `git cat-file --batch-check='%(objectsize:disk)'` after a repack.
- Every reader of `edges.json.gz` reads the same content as before (the JSON inside compared, not the gzip bytes).
- The same input gives the same bytes on every run.

## Validation

Fast: a unit test of the writer (same bytes twice, the content comes back). Deep: the next bake that runs anyway, and the size
measured before and after.

## Decisions and evidence

- Measured 2026-12-30 on origin/main: 85 versions, 314 MB on disk (`git rev-list --objects origin/main -- data/world/edges.json.gz`), all
  since 2026-11-30. The current file is 5.3 MB. gzip hides small changes from git, so each version is stored whole.
- Tried in FIX.2397, 2026-12-29: `gzip --rsyncable` took 12 versions from 52 to 19 MB in git, for a file 9% larger. Python's `gzip`
  (`bake/shared/gzip_io.py`) has no such option.
- Proposals, not decided: (a) BAKE.146; (b) a full flush of the deflate stream at fixed content boundaries in `gzip_writer()` (zlib's
  `Z_FULL_FLUSH`), which does what `--rsyncable` does without an outside program. (b) is not tried.

## Handoff / resume

Updated: 2026-12-30
Commit: none; only measured.
Next action: decide between BAKE.146 and the writer change, then build it on the branch of a bake that runs anyway.
Blockers / unverified: waits for a bake that runs anyway.
