RULES = []


def register(function):
    RULES.append(function)
    return function


def run_all(value):
    return [rule(value) for rule in RULES]
