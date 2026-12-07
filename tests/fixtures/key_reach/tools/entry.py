from bake import shapes, tables
from bake.shapes import area as measure

LIMIT = 3


def run(rows):
    return [measure(r) for r in rows][:LIMIT]


def late(rows):
    from bake import lazy
    return lazy.late_sum(rows)


def dispatch(kind, value):
    return tables.RULES[kind](value)


def passes_module(rows):
    return shapes.walk(tables, rows)


def unused():
    return shapes.perimeter(1)


if __name__ == "__main__":
    run([])
