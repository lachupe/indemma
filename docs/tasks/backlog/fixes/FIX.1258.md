---
id: "FIX.1258"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1258 — status.py report and leftover record-sync folders after the records branch cutover (FEAT.648)
## Goal and scope

Request: Orga (board message 10475e9a7977, relayed by the coordinator as 24075a6afded, 2026-12-18): "after the FEAT.648
cutover, status.py report must read ticket records from the ledger branch; today 'report --sha=625575e162
--tickets=FEAT.648' fails 'Missing at this revision'. Also: nothing reports a leftover .records.kept/in-sync-* folder."
Outcome: `tools/status.py report --sha=SHA --tickets=ID` finds a ticket whose record lives on the records branch
FEAT.648 introduces, so an author can file the user report on a branch tip that carries no record. A leftover
`.records.kept/in-sync-*` folder is reported (by the board, the session start or the record sync) instead of lying silent.
Depends on: FEAT.648 (landing as job land-feat648, branch tip 625575e162).
Constraints: ADR of FEAT.648 (records on their own branch); one reader for ticket records, no second lookup path.

Fact and owner: ticket record location; owner from `tools/facts.py who status.py` when picked up.

## Acceptance

- After FEAT.648 lands, `status.py report --sha=<a code branch tip> --tickets=FEAT.648 ...` stores the report.
- A ticket ID that exists nowhere is still refused.
- A `.records.kept/in-sync-*` folder left by an interrupted sync appears in a check the user or coordinator sees.

## Validation

Python tests for the report lookup and the leftover-folder check; named at pickup.

## Decisions and evidence

The FEAT.648 author report could not be stored for this reason and was relayed by board message 24075a6afded:
"moves ticket records, ADRs and docs to their own branch; ticket and doc pushes no longer wait behind gates or bakes;
land.sh carries old branches' record edits."

## Handoff / resume

Updated: 2026-12-18 UTC
Commit: none
Implemented: nothing yet
Validation: none
Next action: pick up after FEAT.648 lands
Blockers / unverified: FEAT.648 must land first
