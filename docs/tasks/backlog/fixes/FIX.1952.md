---
id: "FIX.1952"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Small fixes"
worker_size: "small"
verification: {"scenario": "TestAccountLines and full indemma-libs ctest pass with 0 failures"}
topic_plan: "self"
fast_check: "TestAccountLines"
deep_check: "ctest in indemma-libs"
review: {"reviewer": "indemma-reviewer (c78b8749-8073-4113-8059-501055536c58)", "model": "inherit", "day": "2026-12-26", "sha": "indemma-libs:b38058c1a828", "verdict": "land", "check": ["indemma-libs:TestAccountLines"], "source": "storage/small-fixes-1225/review-account-names.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "fix/account-unicode-names-1226@b38058c1a828"
worktree: "mume3d-libs-account-names"
stage_note: "indemma-libs local branch @ b38058c1a828 (amended with invented names, ctest 39/39 pass, review LAND; not pushed to public origin)"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-libs-account-names", "branch": "fix/account-unicode-names-1226@b38058c1a828", "started": "2026-12-26T21:58:52Z"}
---

# FIX.1952 — AccountLines drops non-ASCII character names and short no-host Delete columns
## Goal and scope

Request: the user, 2026-12-26 (chat): "One more bug - level 1 chars are not displayed in account menu", followed by the powwow `li lev` + character-creation log containing MUME's generated accented names (`Mhazghóun`, `Gholhâl`, `Kozbádír`, `Lidóghol`, `Bhognáni`, `Bihlábór`) and newly created `Bimbadur` (`00` / `new` / `nowhere` / `23 hrs`).
Outcome: Fix `parseAccountCharRow()` in `indemma-libs/mumetext/src/mumetext/AccountLines.cpp` so (1) `nameRe` uses `QRegularExpression::UseUnicodePropertiesOption` instead of ASCII-only `^\w+$` (no longer dropping non-ASCII character names), and (2) the minimum line length check is `d + DELETE_OFFSET + 1` instead of `d + DELETE_OFFSET + 4` (no longer dropping no-host rows whose `Delete` value is fewer than 4 characters). Add unit tests covering `Bimbadur` (level `00`), `Idwar` (level `01`), accented names, and short/blank no-host `Delete` columns in `TestAccountLines::rowTest()`.
Depends on: none.
Constraints: Reject blank `Delete` columns (`!row.deletion.isEmpty()`) and keep all 8 column-gap checks unchanged.

Fact and owner: `indemma-libs` `mumetext/src/mumetext/AccountLines.cpp` (`parseAccountCharRow()`).

## Acceptance

- `parseAccountCharRow()` accepts non-ASCII character names (`Mhazghóun`, `Gholhâl`, etc.) matching MUME's generated suggestions.
- `parseAccountCharRow()` accepts no-host rows with short `Delete` values (e.g. `now`) and still rejects blank `Delete` columns.
- `Bimbadur` (`00`, `new`, `nowhere`, `23 hrs`) and `Idwar` (`01`, `22 hrs`, `Fornost`, `14 days`) parse with exact fields (`level == 0`, `level == 1`).
- Full `indemma-libs` `ctest` passes with 0 failures.

## Validation

- Fast check: `TestAccountLines` (`rowTest()`).
- Deep check: full `ctest --test-dir build --output-on-failure` in `indemma-libs`.
- Note: user diagnostic pending on whether `Bimbadur` itself is missing in Indemma after Refresh/reconnect (since ASCII `Bimbadur` and `Idwar` already passed column rules).

## Decisions and evidence

- Investigation found neither `AccountScreen`, `RosterView`, `ProtocolDecoder`, nor `FrontendMessagesAccount` filters level `0` or `1` characters, and both ASCII `Bimbadur` (`00`) and archived `Idwar` (`01`) pass `parseAccountCharRow()` column checks.
- Code inspection of `AccountLines.cpp` exposed two real row-dropping bugs: ASCII-only `nameRe` (drops accented names MUME itself suggests) and `d + DELETE_OFFSET + 4` (drops short no-host `Delete` values).
- Sanitized creation dialog and sample rows archived in `indemma-knowledge/studies/char-creation-2026-12-26/`.

## Handoff / resume

Updated: 2026-12-26 CET
Commit: in progress in `mume3d-libs-account-names` (`fix/account-unicode-names-1226`)
Implemented: `AccountLines.cpp` + `TestAccountLines.cpp` edits applied; `ctest` running
Validation: pending `ctest` and independent review
Next action: commit, review, record, and hand over local `indemma-libs` branch to coordinator
Blockers / unverified: user confirmation on whether `Bimbadur` itself fails to appear after Refresh in Indemma

## Independent review 2026-12-26 · indemma-libs:359144aaf765 · indemma-reviewer (c78b8749-8073-4113-8059-501055536c58)

- reviewer: indemma-reviewer (c78b8749-8073-4113-8059-501055536c58)
- model: inherit
- day: 2026-12-26
- sha: indemma-libs:359144aaf765
- verdict: land
- check: indemma-libs:TestAccountLines
- source: storage/small-fixes-1225/review-account-names.md
- recorded_by: unregistered

## Independent review 2026-12-26 · indemma-libs:b38058c1a828 · indemma-reviewer (c78b8749-8073-4113-8059-501055536c58)

- reviewer: indemma-reviewer (c78b8749-8073-4113-8059-501055536c58)
- model: inherit
- day: 2026-12-26
- sha: indemma-libs:b38058c1a828
- verdict: land
- check: indemma-libs:TestAccountLines
- source: storage/small-fixes-1225/review-account-names.md
- recorded_by: unregistered

## Handover 2026-12-27

indemma-libs landed b38058c1a8 on origin/main (8076c92517). Worktree mume3d-libs-account-names and local branch fix/account-unicode-names-1226 removed. Awaits MMapper external/indemma-libs submodule bump (currently 780a841e) to reach the client.
