# Player statistics

Deferred on 2026-12-28. The user wrote “Write this down as track and tickets, this is not our main profile at the moment.” Existing goals retain their order. The user subsequently approved only FEAT.853 as a standalone HUD improvement.

## Topic acceptance

- Use existing session readers without sending additional commands or adding a protocol layer.
- Keep observations separate from estimates. Repeated snapshots, reconnects and character switches must never invent gains or leak another character’s data.
- Preserve gameplay controls and keep recorded history local to the character.

## Sequence

FEAT.852 tracks the outcome. FEAT.853 ships independently. Mood, non-normal alertness and spellcasting belong directly below variables (ADR 0577). For the larger project start with FEAT.854, then FEAT.855. Build the views and history from the same events. Defer ratings and exploration until attribution is reliable.

- [FEAT.853](../tasks/backlog/features/FEAT.853.md) — Show the latest XP gain below the XP and TP bars
- [FEAT.854](../tasks/backlog/features/FEAT.854.md) — Record per-character sessions and XP and TP rates
- [FEAT.855](../tasks/backlog/features/FEAT.855.md) — Attribute XP to mob and player deaths
- [FEAT.856](../tasks/backlog/features/FEAT.856.md) — Show live hunt statistics and a character sheet breakdown
- [FEAT.857](../tasks/backlog/features/FEAT.857.md) — Save and revisit adventures across reconnects
- [FEAT.858](../tasks/backlog/features/FEAT.858.md) — Rate recent kills against the character’s hunt
- [FEAT.859](../tasks/backlog/features/FEAT.859.md) — Explore mapped adventures, combat efficiency and spell uptime

## Reference

[WebCockpit events](https://github.com/Khazdul/webcockpit/blob/5aa45888ed44f37c6be662083c3f9225da1d3bcd/src/runs/events.ts) groups death lines over 500 ms and divides XP. For the HUD group positive changes directly. For attribution preserve uncertain XP. [Statistics](https://github.com/Khazdul/webcockpit/blob/5aa45888ed44f37c6be662083c3f9225da1d3bcd/src/runs/stats.ts) separates gain graphs from net progress.
