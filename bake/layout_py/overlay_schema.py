from __future__ import annotations

import copy

LAYOUT_OVER = "over"
AUTO = "auto"
AUTO_FIELDS = ("display", "icon", "scale")


def without_auto(entry):
    result = entry
    for field in AUTO_FIELDS:
        value = entry.get(field)
        if isinstance(value, str) and value == AUTO:
            if result is entry:
                result = copy.deepcopy(entry)
            result.pop(field, None)
    return result
