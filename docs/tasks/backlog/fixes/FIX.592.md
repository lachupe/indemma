---
id: "FIX.592"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.592 — Verifier red: found.json behind the rules: space:dead-end-in-a-narrowing-tunnel not stored, space:dense-tangled-bushes differs
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

found_fresh_smoke: `found.json holds the rules' 1214 spaces as they find them now (45 turned down by a shipped layer): ["space:dead-end-in-a-narrowing-tunnel is not stored", "space:dense-tangled-bushes differs"]`; found_equivalence_smoke: 17 checks on the same two spaces (fingerprint, the same 1283 spaces, field by field, the map report). Rule code changed without the found refresh by its designated writer (data/overlays/found.json). The verifier is still searching found_fresh's landing (report 20261121-000133).

## Acceptance

- found_fresh_smoke and found_equivalence_smoke green after the designated writer's refresh (or the rule change that made the difference reverted).
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

Cause (2026-11-21, FIX.592 owner): not a deliberate rule change and not a stale refresh. `tools/found_refresh.sh --dry-run` at
da1d3040b found 0 entries while the smokes were red: the found tool and a load disagreed. `SpaceRules.stored_apart_rooms()` kept
found.json's room keys as written; a load binds them to map ids (OverlayIO), the found tool reads the raw file (`FoundLayer.read()`),
where the three bush rooms without a server id stay `fp:` keys that `key_of()` never gives. In the tool S-18's share for
space:dense-tangled-bushes (hand line MAPEDIT.631, `remove` of the ten bush rooms) fell to 7/17 < KEEP_SHARE, so it merged bushes and
tunnel into one 14-room cave and found.json kept that; a load (10/14) kept them apart, as MAPEDIT.631 asks. The fix binds each key
(`SpaceIds.bound_key()`); RULES_VERSION 10 -> 11. found_refresh.sh then refused (its base layers' statements aa44cea4d4f1 are not the
header's 25785fb7275c; likely it copies only `*.json`, not props.json.gz: a follow-up), so found.json went through the tool's own
verbs: found run, review (4 entries, all the hand line's), accept --all, bake-input, status fresh.

## Handoff / resume

Updated: 2026-11-21 CET
Commit: 6d439cfc2 (branch fix/592-found-refresh)
Implemented: stored_apart_rooms() binds fp: keys; RULES_VERSION 11, RULES_CODE; found.json refreshed by the found tool
Validation: quick_gate found_fresh_smoke found_equivalence_smoke rules_hash_smoke found_stale_smoke found_ids_smoke green; plain quick_gate passed; preview bake (land) + found_fresh_smoke passed; its map tier: 0 reds new against main 23ed63796 (recorded), and green where main is red: found_fresh, found_equivalence, vertical_entrance
Next action: land.sh --gate --bake-from (the preview bake); then the verifier's next run
Blockers / unverified: found_refresh.sh refuses when entries need explaining (base layers' statements aa44cea4d4f1, header's 25785fb7275c; perhaps its copy of the layers takes only *.json, not props.json.gz): not fixed here

## Outcome

Fixed at the source: the found tool (raw found.json, `fp:` keys) and a load (bound map ids) disagreed on S-18's keep-apart for
the MAPEDIT.631 hand line, so found.json held a merged bushes+tunnel space. SpaceRules.stored_apart_rooms() now binds each key;
found.json refreshed through the found tool's run/accept/bake-input: space:dead-end-in-a-narrowing-tunnel (4 rooms, the instance
MAPEDIT.631 asked for) added, space:dense-tangled-bushes 14 -> 10 rooms. Not a deliberate rule change, not a re-record.

Landing follow-up (coordinator, 2026-11-21): the land bake test_sites red "instances_hand space:dense-tangled-bushes site 1
entrance 1: 117136:d is no way into the space": MAPEDIT.717's hand row (the Damp, Narrowing Tunnel site, its two hidden ways
down) was keyed on the old merged space; it now sits on space:dead-end-in-a-narrowing-tunnel, the tunnel's own space.
tests/sites_ratchet.json lays_nothing 11 -> 10 (lowered, as the test asks).
