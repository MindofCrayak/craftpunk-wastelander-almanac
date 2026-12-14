extends Node
## Global decoupled signal hub for CraftPunk: Wastelander Almanac.

signal phase_changed(new_phase: int)
signal day_ended(new_day: int, new_month: int, new_season: String)
signal night_toggled(is_night: bool)

signal inventory_changed()
signal item_crafted(blueprint_id: StringName)
signal item_sold(blueprint_id: StringName, price: int)

signal decor_updated()
signal wagon_style_updated()
signal theme_colors_updated()
signal shelf_updated()

signal almanac_toggled(is_open: bool)
signal ledger_flag_set(key: String, value: Variant)
signal cache_collected(rewards: Dictionary)
