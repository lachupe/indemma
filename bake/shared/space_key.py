from __future__ import annotations

PREFIX = "space:"


def names_space(value):
    return isinstance(value, str) and value.startswith(PREFIX)
