@tool
class_name Blueprint
extends Resource
## Defines a craftable item blueprint and its 4x4x4 recipe requirements.

enum Genre {
	DOMESTIC,  ## Room-Baa, Insta-Potent, Dyson Sphere
	TRADE,     ## DeWaltz, Bosh-Bot, Level-Headed
	ADVENTURE, ## Walkie-Stalkie, Trail-Blazer, Swiss Army Spoon
	MAGIC,     ## Mood Ring of Mild Judgment, Lava Lamp
	AUTOMATA,  ## Helper Droid, Tamagot-Key, Clockwork Canary
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var genre: Genre = Genre.DOMESTIC
@export var tier: int = 1 ## 1 = Pocket/Static, 2 = Kinetic/Utility, 3 = Stacked, 4 = Monument
@export var uses_red_crystal: bool = false ## Triggers Red-Free buyer refusals (Hector, Mama Celeste)
@export_multiline var description: String = ""
@export var base_price: int = 25 ## In Stamp cents (100c = 1 Mint Stamp)
@export var shelf_size: int = 1 ## 1 = small static, 2+ = automated/large
@export var is_unlocked: bool = true

## Minimum 1 Material + 1 Crystal; optional Parts scale automation/size.
@export var required_materials: Dictionary = {} ## { &"filament": 1 }
@export var required_crystals: Dictionary = {}  ## { &"crystal_green": 1 }
@export var required_parts: Dictionary = {}     ## { &"wire": 1 }
@export var required_cutout_tag: StringName = &""
@export var trait_tags: PackedStringArray = PackedStringArray()
