from __future__ import annotations


def reals(value):
    """`value` as Godot holds a parsed JSON value: every number a real."""
    if isinstance(value, bool):
        return value
    if isinstance(value, int):
        return float(value)
    if isinstance(value, list):
        return [reals(item) for item in value]
    if isinstance(value, dict):
        return {key: reals(item) for key, item in value.items()}
    return value
