"""The value a reader takes of a hand line's number, None where it takes none: asked by the reader and by the line's receipt."""
from __future__ import annotations

import math

PACE_LEAST, PACE_MOST = 0.0, 4.0
RELIEF_LEAST, RELIEF_MOST = 0.70, 1.0


def _number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(float(value))


def water_pace(value):
    if isinstance(value, dict):
        value = value.get("pace")
    return min(max(float(value), PACE_LEAST), PACE_MOST) if _number(value) else None


def seat_scale(value):
    return float(value) if _number(value) and 0.0 < float(value) <= 1.0 else None


def relief_scale(value):
    return min(max(float(value), RELIEF_LEAST), RELIEF_MOST) if _number(value) else None
