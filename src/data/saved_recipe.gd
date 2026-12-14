@tool
class_name SavedRecipe
extends Resource
## Potion-Craft-style saved Manifestation Packet recipe for 1-Click Quick-Wrap.

@export var recipe_uid: String = ""
@export var blueprint_id: String = ""
@export var display_title: String = ""
@export var ingredient_costs: Dictionary = {} ## { "filament": 1, "crystal_green": 1 }
@export var contains_red_crystal: bool = false
@export var packet_shape_preset: String = "book_wrap" ## "tin_can", "book_wrap", "crystal_twine", "apothecary_jar"
@export var svg_recipe_json: Dictionary = {}
