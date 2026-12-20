---
status: current
checked: 2026-12-19
---
# External third-party reviews (`tools/ext_review.py`)

Pack self-contained Markdown review bundles (with pinned GitHub links for public browsing) for a third-party reviewer
such as ChatGPT Instant, then ingest the marked downloadable Markdown result without spending local coding-agent quota.
See [ADR 0437](../adr/0437-third-party-reviews-use-a-paste-and-download-bundle-and-always-ask-the.md).

## Commands

Run from the worktree root. Bundles and ingested results are stored under `<storage>/reports/ext-review/<run_id>/`,
never under `docs/`.

| Job | Command |
|---|---|
| Pack a formal ticket review bundle | `python3 tools/ext_review.py pack ticket ID [ID...] [--copy]` |
| Pack an informal ticket review bundle | `python3 tools/ext_review.py pack ticket ID --advisory [--copy]` |
| Pack a branch or commit diff | `python3 tools/ext_review.py pack diff [BASE] [HEAD] [--title=TEXT] [--copy]` |
| Pack the latest failure logs | `python3 tools/ext_review.py pack logs --last-failure [--tail=250]` |
| Pack specific log files | `python3 tools/ext_review.py pack logs PATH [PATH...] [--tail=250]` |
| Pack an ADR and rules audit | `python3 tools/ext_review.py pack adr-audit [WORD...] [--max-adrs=15]` |
| Preview the newest marked download | `python3 tools/ext_review.py ingest [--run=RUN_ID] [--from=DIR]` |
| Apply a reviewed formal ticket file | `python3 tools/ext_review.py ingest FILE --apply --model=chatgpt-instant --reviewer=external:chatgpt-instant` |
| List recent runs | `python3 tools/ext_review.py list [--limit=20]` |
| Propose non-visual candidates | `python3 tools/ext_review.py propose [ID...] [--branch=NAME] [--limit=5] [--ask]` |

## Example workflow

```sh
python3 tools/ext_review.py pack diff origin/main HEAD --copy
python3 tools/ext_review.py ingest --run=20261219-235900-a1b2c3
```

For a formal ticket review, preview the verdicts first without `--apply`, inspect every `pass`/`fail` and its
evidence, and pass `--apply` only when you want `tools/ticket_review.py apply` to record the review under
`external:<name>`.

## Output marker contract

Each bundle instructs the reviewer to generate a downloadable file named `review-<run_id>.md` containing human-readable
notes followed by:

```markdown
<!-- INDEMMA-REVIEW-BEGIN:<run_id> -->
```json
{ ... }
```
<!-- INDEMMA-REVIEW-END:<run_id> -->
```

`ingest` checks the matching run ID, closing marker, valid JSON, and (for formal ticket runs) exact ticket keys,
`scope`, `landed`, `topic`, `ticket`, unchanged `criterion` strings, `pass`/`fail` verdicts, and non-empty evidence.
Advisory runs refuse `--apply`.

## Rules and common traps

- **Ask first, never block:** agents and the coordinator may propose third-party review candidates with
  `tools/ext_review.py propose`, must ask the user first, and must never block tickets or queues if the user is away.
- **`ledger` vs `main` links:** tickets, ADRs, plans, and decisions live on `ledger` (ADR 0400); the bundler pins
  those URLs to `ledger` and code URLs to `main` or the commit SHA automatically. Local-only branch commits emit a note
  instead of broken GitHub links.
- **What third-party chat reviewers cannot verify:** they cannot run tests, grep unbundled callers, or view `<keep>/`
  screenshots unless attached. Prefer non-visual changes, diffs, log analyses, and ADR/documentation audits, and keep
  formal closure behind your explicit `--apply` confirmation.
- **Large diffs:** `--max-diff-kb` (default 80) truncates oversized diffs at line boundaries and points to the pinned
  GitHub URL for omitted lines.
