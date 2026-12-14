@tool
class_name DecorItem
extends Resource
## Taped magazine-cutout decor or wagon customization piece with push-pull sales modifiers.

enum Vibe {
	COZY,       ## Better Homes & Wastelands
	MECHANICAL, ## 90s Tech Catalogs
	MYSTIC,     ## Botanical Almanacs
	ECLECTIC,   ## Frontier Curios
}

enum MountZone {
	HANGING = 0, ## Awning rafters, roof hooks, chimes, banners
	WALL = 1,    ## Exterior/interior wagon siding posters & charts
	FLOOR = 2,   ## Sidewalk crates, rugs, easels, kettles
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var vibe: Vibe = Vibe.COZY
@export var mount_zone: MountZone = MountZone.WALL
@export_multiline var description: String = ""
@export var tint_color: Color = Color(0.85, 0.82, 0.74, 1.0)
@export var cost: int = 15

## Push-pull modifiers per Blueprint.Genre (e.g., { Blueprint.Genre.DOMESTIC: 0.25, Blueprint.Genre.TRADE: -0.10 }).
@export var genre_modifiers: Dictionary = {}
@export var foot_traffic_bonus: float = 0.0
