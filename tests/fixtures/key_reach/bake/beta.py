import sys

from bake import registry
from bake.registry import register


@register
def first(value):
    return value + 1


def second(value):
    return helper(value)


def helper(value):
    return value


def by_name(name):
    return getattr(sys.modules[__name__], name)


def writes():
    global COUNT
    COUNT = 1


COUNT = 0
