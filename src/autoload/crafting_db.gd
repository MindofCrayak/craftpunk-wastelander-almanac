extends Node
## Loads typed .tres databases and enforces 4x4x4 crafting rules.

var resources: Dictionary = {}  ## StringName -> ResourceItem
var blueprints: Dictionary = {} ## StringName -> Blueprint
var decors: Dictionary = {}     ## StringName -> DecorItem
var locations: Dictionary = {}  ## StringName -> LocationData
var horse_parts: Dictionary = {}## StringName -> HorsePart


func _ready() -> void:
	reload_all()


func reload_all() -> void:
	resources.clear()
	blueprints.clear()
	decors.clear()
	locations.clear()
	horse_parts.clear()

	_load_dir("res://data/resources", resources)
	_load_dir("res://data/blueprints", blueprints)
	_load_dir("res://data/decor", decors)
	_load_dir("res://data/locations", locations)
	_load_dir("res://data/horse", horse_parts)


func _load_dir(dir_path: String, target: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var res: Resource = load(dir_path.path_join(file_name))
			if res != null and "id" in res and res.id != &"":
				target[res.id] = res
		file_name = dir.get_next()
	dir.list_dir_end()


func get_resource(id: StringName) -> ResourceItem:
	return resources.get(id, null)


func get_blueprint(id: StringName) -> Blueprint:
	return blueprints.get(id, null)


func get_decor(id: StringName) -> DecorItem:
	return decors.get(id, null)


func get_location(id: StringName) -> LocationData:
	return locations.get(id, null)


func get_horse_part(id: StringName) -> HorsePart:
	return horse_parts.get(id, null)


## Core GDD Rule: Minimum for anything is >= 1 Material + >= 1 Crystal.
func is_recipe_valid(bp: Blueprint) -> bool:
	if bp == null:
		return false
	var mat_total: int = 0
	for count in bp.required_materials.values():
		mat_total += int(count)
	var crys_total: int = 0
	for count in bp.required_crystals.values():
		crys_total += int(count)
	return mat_total >= 1 and crys_total >= 1


func can_craft(blueprint_id: StringName) -> bool:
	var bp: Blueprint = get_blueprint(blueprint_id)
	if not is_recipe_valid(bp) or not bp.is_unlocked:
		return false
	for req_dict in [bp.required_materials, bp.required_crystals, bp.required_parts]:
		for item_id in req_dict:
			var needed: int = int(req_dict[item_id])
			if GameState.get_resource_count(StringName(item_id)) < needed:
				return false
	return true


func craft(blueprint_id: StringName) -> bool:
	if not can_craft(blueprint_id):
		return false
	var bp: Blueprint = get_blueprint(blueprint_id)
	for req_dict in [bp.required_materials, bp.required_crystals, bp.required_parts]:
		for item_id in req_dict:
			var needed: int = int(req_dict[item_id])
			GameState.add_resource(StringName(item_id), -needed)
	GameState.add_crafted_item(blueprint_id, 1)
	EventBus.item_crafted.emit(blueprint_id)
	return true
