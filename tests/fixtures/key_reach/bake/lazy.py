from bake import needs

SEEN = []
SEEN.append("loaded")


def late_sum(rows):
    return sum(rows)


def other():
    return needs.answer()
