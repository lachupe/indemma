# 0055 — Never drop read data or look words because nothing draws them yet
Status: accepted
Date: 2026-11-12   Decided by: the user
Tags: data, readings, props

## The user's words
> do not drop data, because nothing can draw it right now. We need all data, we may be able to draw or visualise or just use it some time later.

> We need to make sure NOT to drop such information as this 'black dragon'.

## Context
Culture and provenance rows were filtered out of a review list as "nothing can draw those"; the props bake kept only the
kind `banner` of "huge banner with a black dragon", so all 74 banners were plain cloth.

## Decision
Tools, records, readings and reports keep every row and every look word through every merge (props bake, room record,
kind grouping), as a field, even when nothing draws it. A display may rank or group (a separate table, a "parked" state,
a count line) but never silently omit. A checker may reject a malformed answer but keeps the raw output.

## Why
Today's renderer is not the limit of what the data is for; dropped rows are lost evidence for later kits, icons, lore and
map edits.

## Consequences
For example a Numenorean builder picks its wall kit ([0056](archive/0056-strong-origin-proper-kit.md)). Tests are another matter
([0037](archive/0037-remove-outdated-tests.md)).

## Sources
The coordinator's notes, 2026-11-12.
