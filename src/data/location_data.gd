@tool
class_name LocationData
extends Resource
## Defines a Town parking spot or a Void scavenging stop on the Town / Region Map.

enum LocationType {
	TOWN_SPOT,
	VOID_STOP,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var city_name: String = "Ironford" ## "Ironford", "Miremont", "Bastion Sol", "Outer Void"
@export var access_rule: String = "always" ## "always", "low_tide", "new_moon"
@export var location_type: LocationType = LocationType.TOWN_SPOT
@export var archetype: String = "foundry_gate" ## "bazaar", "trade_sector", "school", "gas_station", "foundry_gate", "void"
@export var act: int = 1
@export var is_unlocked: bool = true
@export var map_position: Vector2 = Vector2.ZERO
@export_multiline var description: String = ""

## Storefront demand weights per Blueprint.Genre (for TOWN_SPOT).
@export var genre_demand: Dictionary = {}
## Specific NPCs who hang out at this location.
@export var resident_npcs: PackedStringArray = PackedStringArray()
## Searchable streetview details / flavor clues.
@export var searchable_clues: PackedStringArray = PackedStringArray()
## Available resource IDs in caches (for VOID_STOP).
@export var available_resources: Array[StringName] = []
@export var base_hazard_level: float = 0.2
