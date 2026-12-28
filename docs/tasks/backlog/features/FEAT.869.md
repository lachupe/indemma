---
id: "FEAT.869"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"live": "Shop carried rows, container identity and marked dialog replies agree with observed game state"}
topic_plan: "docs/plan/dialog-reads.md"
fast_check: "quiet_read_smoke, trade_windows_smoke, inventory_actions_smoke"
deep_check: "Compare captured MUME traffic and panel state on the paired build"
---

# FEAT.869 — Verify marked dialog reads and shop inventory in a live MUME session

## Goal and scope

User, 2026-12-28 — “Especially containers and shops.” “But still, cap it with a timeout as before”

Verify FEAT.868 on a build containing both halves. Capture redacted request IDs, capability, target, elapsed time, processed and complete flags, and observed panel state.

## Acceptance

- Open a shop with unknown carried items. Verify Sell fills after inventory arrives, then confirm stock, a numbered lot, show and value. Compare post-trade carried state with a normal listing.
- Check duplicate pouches and a corpse after picking up a nearby object. Verify both ends of a transfer, including the visible tab.
- Check chat, paging, a missing close and a changed target using replay where live interruption would be unsafe. Verify the five-second core deadline, no unconfirmed purchase targets and no repeated mutations.
- Check guild skills and spells, inn offers, trophies, item details and the legacy fallback. Confirm the shared three instant commands per five seconds limit.

## Validation

Run quiet_read_smoke, trade_windows_smoke and inventory_actions_smoke. Compare sanitized live results against TestCommandRunner and TestCommandFlow. Follow the live-character notice rules. Do not initiate purchases or transfers for testing.

## Decisions and evidence

The offline gate passed on 4ea5278cce and core bc18ea7. Live behaviour is unverified. First confirm quiet 5 on the release build.
