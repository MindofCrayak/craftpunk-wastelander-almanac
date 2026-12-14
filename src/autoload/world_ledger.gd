extends Node
## Centralized WorldLedger: single source of truth for quest flags, town lock-outs,
## saved recipes, and deterministic calendar/tide overrides.

const SavedRecipeScript: GDScript = preload("res://src/data/saved_recipe.gd")

var tide_chart_rigged: bool = true ## Town 2 Steward Gideon override until exposed
var quest_flags: Dictionary = {
	"owl_awakened": true,
	"owl_booted": false,
	"horse_battery_crafted": true,
	"predecessor_buried": false,
	"red_graveyard_seeded": false,
	"miremont_tide_chart_rigged": true,
}

var saved_recipes: Dictionary = {} ## String (recipe_uid) -> SavedRecipe


func _ready() -> void:
	_seed_default_saved_recipes()


func _seed_default_saved_recipes() -> void:
	saved_recipes.clear()
	for bp_id in CraftingDB.blueprints:
		var bp: Blueprint = CraftingDB.blueprints[bp_id]
		var rec: Resource = SavedRecipeScript.new()
		rec.recipe_uid = String(bp_id)
		rec.blueprint_id = String(bp_id)
		rec.display_title = bp.display_name
		rec.contains_red_crystal = bp.uses_red_crystal
		rec.packet_shape_preset = "tin_can" if bp.genre == Blueprint.Genre.TRADE else ("crystal_twine" if bp.genre == Blueprint.Genre.MAGIC else "book_wrap")
		var costs := {}
		for d in [bp.required_materials, bp.required_crystals, bp.required_parts]:
			for k in d:
				costs[String(k)] = int(d[k])
		rec.ingredient_costs = costs
		saved_recipes[rec.recipe_uid] = rec


func set_flag(flag_name: String, value: Variant) -> void:
	quest_flags[flag_name] = value
	EventBus.ledger_flag_set.emit(flag_name, value)


func get_flag(flag_name: String, default_val: Variant = false) -> Variant:
	return quest_flags.get(flag_name, default_val)


func serialize() -> Dictionary:
	return {
		"tide_chart_rigged": tide_chart_rigged,
		"quest_flags": quest_flags.duplicate(true),
	}


func deserialize(data: Dictionary) -> void:
	tide_chart_rigged = bool(data.get("tide_chart_rigged", true))
	var loaded_flags: Variant = data.get("quest_flags", {})
	if typeof(loaded_flags) == TYPE_DICTIONARY:
		for k in (loaded_flags as Dictionary).keys():
			quest_flags[String(k)] = loaded_flags[k]
