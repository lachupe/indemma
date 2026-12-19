# HUD navigation and advanced access — initial outline

10 October 2026. Companion to [HUD v1](hud-v1.md). This document defines navigation separately from the play layout. The user has not chosen whether the top menu should reveal on pointer approach; the outline preserves that decision as open.

## Entry points

- A small explicit menu affordance opens the main menu. Existing menu/keyboard access remains available.
- Lower-right system buttons provide direct access to frequently used windows. Overflow contains less frequent destinations.
- Component details use a small explicit affordance: room details, character/weapon details, map/time details and alias/action configuration.
- Developer tools require an explicit Developer switch, off by default. Contextual developer detail actions appear only while enabled; developer shortcuts are gated too.

No hidden hover region may be the sole way to reach a menu or feature. Full reader uses Ctrl+L (FEAT.670); large map uses M in play context. Text-entry contexts retain normal typing.

## Destination contracts

| Entry | Destination and behavior |
|---|---|
| Account / characters | Existing account/character selection view; preserve active-session handling |
| Inventory | Existing inventory window; uses its established explicit request/refresh behavior |
| Info | Character information/details view; combine known stats with explicit requests as appropriate |
| Trade | Existing service/trade window for an explicitly selected/known keeper |
| Practice | Guild/practice view for a supported context; do not infer availability from room artwork alone |
| News / Mail / other long text | Dedicated reader where supported; otherwise full transcript with the requested response, preserving its source |
| Room details | Larger room-information window; compact prose remains intact |
| Map / search | Existing large-map, room search and navigation tools; preserve discovery rules |
| Preferences | Palette, layout/text scale, bindings/profile, log flow and accessibility settings |
| Actions / aliases | Shared catalogue, parameter/target policy, favorites, binding conflicts and import provenance |
| Developer | Existing editor/debug/capture/inspection tools, filtered by the gate |

Opening a window is a deliberate action and may use the existing handler's relevant game request. Navigation must not execute an unrelated macro or change a selected target/equipment set. Large game responses remain retained in the full transcript even when also shown in a dedicated reader.

## Candidate top-edge menubar

A pointer-revealed top menubar could preserve the Game/Map/Preferences/search tools while freeing normal play space. Compare with an always-available compact menu button before adopting it.

If implemented, define its activation strip/delay, keyboard route, visible affordance, behavior in first-person pointer capture, and treatment of fullscreen/expanded-reader modes. Keep the bar visible while a dropdown is open or keyboard navigation owns it. Closing must consume Escape once; menus cannot cause camera movement from the same key. Avoid layout shifts of the room/own/group band as the bar appears.

Menu grouping and ordering, exact keyboard shortcut, reveal timing and service-window response correlation remain for the navigation implementation pass. Reuse `src/runtime/app/main_menu.gd` and `src/runtime/hud/menu_registry.gd` rather than building a second menu tree.
