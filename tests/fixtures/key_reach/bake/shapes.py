SIDES = 4
UNREAD = 9


def area(row):
    return row * row


def perimeter(row):
    return row * SIDES


def walk(module, rows):
    return [module.double(r) for r in rows]


def never_named():
    return UNREAD
