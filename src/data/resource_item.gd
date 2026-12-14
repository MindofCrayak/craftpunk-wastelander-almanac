@tool
class_name ResourceItem
extends Resource
## Represents a single material, mechanical part, or meteor crystal in the 4x4x4 taxonomy.

enum Category {
	PART,     ## Wire, Hinges, Gears, Springs
	MATERIAL, ## Filament, Carbon, Zinc, Aluminum
	CRYSTAL,  ## Green, Red, Purple, Blue
	CUTOUT,   ## Old-world magazine/photo print media
}

enum CrystalColor {
	NONE,
	GREEN,
	RED,
	PURPLE,
	BLUE,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var category: Category = Category.MATERIAL
@export var tier: int = 1 ## 1 = Day/Outer Void, 2 = Deep Ruins/Trade, 3 = High-Risk/3D-Ready
@export var crystal_color: CrystalColor = CrystalColor.NONE
@export_multiline var description: String = ""
@export var base_value: int = 5 ## In Stamp cents
@export var resonance_color: Color = Color.WHITE
