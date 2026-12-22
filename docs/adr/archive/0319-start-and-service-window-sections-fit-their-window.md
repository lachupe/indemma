# 0319 — Start and service window sections fit their window
Status: superseded by 0491
Date: 2026-12-11
Tags: ui, profile, start-up
Tickets: FIX.918

## Context

The user reported that the profile editor still had lower sections that needed scrolling. The previous check used a
1280 × 1040 window. The editor also reserved space independently of the HUD's window area and the loading line.

## Decision

The profile editor keeps the preview, Appearance, identity, Discovery, the copy options when creating a profile,
and the footer within the window at the minimum logical layout size. The preview shares the available column height.
The identity and options columns stack when their combined minimum width exceeds the width available beside the
preview. Portraits use previous and next controls.

Start and service windows follow the same fit rule for their sections and actions. `WindowPlace.fit_content()` uses
the current HUD region to fit the window's content. Variable-length data such as a character roster, a shop's stock,
or a MUME reply can scroll inside its own pane as described in the [UI guide](../../current/ui-style.md#9-lists-and-tables).

## Verification

The fast smoke opens the windows at the layout size owned by `UiScale.DESIGN` and measures their visible controls
against the window boundaries. It also checks the profile form at the two Windows logical sizes from FIX.918.
