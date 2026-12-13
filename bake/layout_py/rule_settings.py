from __future__ import annotations

from bake.layout_py.map_layout import catalogue, put


class NoSettings(LookupError):
    pass


def of(layout):
    if layout.settings is None:
        map_catalogue = catalogue(layout)
        held = map_catalogue.props.get("rule_settings") if map_catalogue is not None else None
        if held is None:
            raise NoSettings("the layout's catalogue holds no RuleSettings (MapCatalogue.rule_settings, read by RuleSettings.of_map)")
        put(layout, "settings", held)
    return layout.settings
