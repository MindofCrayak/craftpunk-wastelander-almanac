extends Node
## Unified Margin Paperclip Pinboard (max 3 active goals).
## Connects Civic Rebuilds & Catalogue Orders to Map pips, Scavenge Ribbon, and Workbench [Pinned] tags.

signal pinboard_updated()
signal pinned_goal_ready_to_deliver(goal_id: String, title: String)

const MAX_PINS := 3
const CivicDataScript: GDScript = preload("res://src/data/civic_building_data.gd")
const OrderDataScript: GDScript = preload("res://src/data/catalogue_order_data.gd")

## Each pin: { "id": String, "title": String, "costs": { &"aluminum": 4, ... } }
var pinned_entries: Array[Dictionary] = []
var civic_projects: Dictionary = {} ## StringName -> CivicBuildingData
var catalogue_orders: Dictionary = {} ## String -> CatalogueOrderData


func _ready() -> void:
	_seed_ironford_civic_projects()
	_seed_ironford_catalogue_orders()
	EventBus.inventory_changed.connect(_check_ready_goals)


func _seed_ironford_civic_projects() -> void:
	civic_projects.clear()
	var bridge: Resource = CivicDataScript.new()
	bridge.building_id = &"ironford_drawbridge"
	bridge.town_id = &"ironford"
	bridge.display_name = "South Gulch Drawbridge & Steam Crane"
	bridge.is_adaptive_reuse = false
	bridge.stages = [
		{ "title": "Stage 1: Brace the Span", "costs": { &"aluminum": 4, &"zinc": 4, &"hinges": 6 }, "delivered": {} },
		{ "title": "Stage 2: Rebuild the Winch", "costs": { &"gears": 4, &"wire": 6 }, "delivered": {} },
		{ "title": "Stage 3: Power & Counterweight", "costs": { &"carbon": 2, &"crystal_green": 2 }, "delivered": {} },
	]
	civic_projects[bridge.building_id] = bridge

	var ferry: Resource = CivicDataScript.new()
	ferry.building_id = &"ironford_ferry_terminal"
	ferry.town_id = &"ironford"
	ferry.display_name = "Shuttered Bremerton Ferry Terminal"
	ferry.is_adaptive_reuse = true
	ferry.stages = [
		{ "title": "Adaptive Rebuild Materials", "costs": { &"aluminum": 3, &"wire": 4, &"crystal_green": 2 }, "delivered": {} }
	]
	ferry.option_choices = {
		"A": { "title": "Union Prosthetic & Repair Co-op", "champions": "Hector Morales & Old Benny", "perk": "Free repairs + Draft Frame upgrades + Neighborhood Trust", "flag": "ferry_choice_union" },
		"B": { "title": "Okafor Precision Stamp-Foundry", "champions": "Nadia Okafor", "perk": "Batch stamping + Mint Stamp dividends + Corporate Clout", "flag": "ferry_choice_foundry" },
		"C": { "title": "\"The Drydock\" Hot-Rod Garage & Diner", "champions": "Bucky & Danny + Sal Brennan", "perk": "Motors Monthly swaps + Free Quirk tune-ups + Fast Subscribers", "flag": "ferry_choice_diner" },
	}
	civic_projects[ferry.building_id] = ferry

	if pinned_entries.is_empty():
		pin_goal("ironford_drawbridge_s1", "Drawbridge — Stage 1", bridge.stages[0]["costs"])


func _seed_ironford_catalogue_orders() -> void:
	catalogue_orders.clear()
	var o1: Resource = OrderDataScript.new()
	o1.order_uid = "order_hector_knee_01"
	o1.display_title = "Hector's Articulated Brass Prosthetic"
	o1.requester_npc_id = "hector_morales"
	o1.requester_name = "Hector Morales"
	o1.town_id = "ironford"
	o1.source_catalog_id = "motors_monthly"
	o1.order_letter_copy = "Custom spring-balanced knee assembly for a boiler-bay apprentice. Strictly Red-Free."
	o1.required_ingredients = { &"hinges": 2, &"springs": 2, &"crystal_blue": 1 }
	o1.forbid_red_crystal = true
	o1.reward_stamps_cents = 185
	o1.subscriber_reward = 3
	o1.people_delta = 10
	catalogue_orders[o1.order_uid] = o1

	var o2: Resource = OrderDataScript.new()
	o2.order_uid = "order_sal_press_lamp_01"
	o2.display_title = "Sal's Night-Press Darkroom Lamp"
	o2.requester_npc_id = "sal_brennan"
	o2.requester_name = "Sal Brennan"
	o2.town_id = "ironford"
	o2.source_catalog_id = "penny_dreadful"
	o2.order_letter_copy = "High-output substation lantern for printing late-night union broadsheets."
	o2.required_ingredients = { &"filament": 3, &"wire": 2, &"crystal_purple": 1 }
	o2.reward_stamps_cents = 210
	o2.subscriber_reward = 4
	o2.people_delta = 8
	catalogue_orders[o2.order_uid] = o2


func pin_goal(goal_id: String, title: String, costs: Dictionary) -> void:
	var norm_costs := {}
	for k in costs.keys():
		norm_costs[StringName(k)] = int(costs[k])
	for i in range(pinned_entries.size()):
		if pinned_entries[i]["id"] == goal_id:
			pinned_entries[i]["title"] = title
			pinned_entries[i]["costs"] = norm_costs
			pinboard_updated.emit()
			return
	if pinned_entries.size() >= MAX_PINS:
		pinned_entries.remove_at(0)
	pinned_entries.append({ "id": goal_id, "title": title, "costs": norm_costs, "notified": false })
	pinboard_updated.emit()


func unpin_goal(goal_id: String) -> void:
	for i in range(pinned_entries.size()):
		if pinned_entries[i]["id"] == goal_id:
			pinned_entries.remove_at(i)
			pinboard_updated.emit()
			return


func is_pinned(goal_id: String) -> bool:
	for p in pinned_entries:
		if p["id"] == goal_id:
			return true
	return false


func is_resource_pinned(res_id: StringName) -> bool:
	return get_reserved_quantity(res_id) > 0


func get_reserved_quantity(res_id: StringName) -> int:
	var total: int = 0
	for p in pinned_entries:
		var costs: Dictionary = p["costs"]
		if costs.has(res_id):
			total += int(costs[res_id])
	return total


func does_void_node_drop_pinned_item(loc_id: StringName) -> PackedStringArray:
	var hits := PackedStringArray()
	var loc: LocationData = CraftingDB.get_location(loc_id)
	if loc == null:
		return hits
	for res_id in loc.available_resources:
		if is_resource_pinned(res_id):
			var item: ResourceItem = CraftingDB.get_resource(res_id)
			hits.append(item.display_name if item != null else String(res_id))
	return hits


func donate_to_civic_stage(building_id: StringName, res_id: StringName) -> bool:
	if not civic_projects.has(building_id):
		return false
	var bldg: Resource = civic_projects[building_id]
	if bldg.current_stage >= bldg.stages.size():
		return false
	var st: Dictionary = bldg.stages[bldg.current_stage]
	var costs: Dictionary = st["costs"]
	var delivered: Dictionary = st["delivered"]
	var need: int = int(costs.get(res_id, 0))
	var have_del: int = int(delivered.get(res_id, 0))
	if have_del >= need or GameState.get_resource_count(res_id) <= 0:
		return false

	GameState.add_resource(res_id, -1)
	delivered[res_id] = have_del + 1

	var all_done := true
	for k in costs.keys():
		if int(delivered.get(k, 0)) < int(costs[k]):
			all_done = false
			break
	if all_done:
		var finished_goal_id := "%s_s%d" % [String(building_id), bldg.current_stage + 1]
		bldg.current_stage += 1
		unpin_goal(finished_goal_id)
		if bldg.current_stage >= bldg.stages.size():
			WorldLedger.set_flag(String(building_id) + "_complete", true)
			GameState.ironford_trust += 5
			GameState.subscribers += 4
	pinboard_updated.emit()
	return true


func _check_ready_goals() -> void:
	for p in pinned_entries:
		var costs: Dictionary = p["costs"]
		var all_met := true
		for res_id in costs.keys():
			if GameState.get_resource_count(StringName(res_id)) < int(costs[res_id]):
				all_met = false
				break
		if all_met and not bool(p.get("notified", false)):
			p["notified"] = true
			pinned_goal_ready_to_deliver.emit(String(p["id"]), String(p["title"]))
		elif not all_met:
			p["notified"] = false


func serialize() -> Dictionary:
	var pins_out: Array = []
	for p in pinned_entries:
		var c_str := {}
		for k in (p["costs"] as Dictionary).keys():
			c_str[String(k)] = int(p["costs"][k])
		pins_out.append({ "id": String(p["id"]), "title": String(p["title"]), "costs": c_str })

	var civic_out := {}
	for b_id in civic_projects.keys():
		var bldg: Resource = civic_projects[b_id]
		var deliv_stages: Array = []
		for st in bldg.stages:
			var d_str := {}
			for dk in (st["delivered"] as Dictionary).keys():
				d_str[String(dk)] = int(st["delivered"][dk])
			deliv_stages.append(d_str)
		civic_out[String(b_id)] = {
			"current_stage": int(bldg.current_stage),
			"rebuilt_choice_id": String(bldg.rebuilt_choice_id),
			"delivered_by_stage": deliv_stages,
		}
	return { "pins": pins_out, "civic": civic_out }


func deserialize(data: Dictionary) -> void:
	pinned_entries.clear()
	for raw_p in data.get("pins", []):
		if typeof(raw_p) == TYPE_DICTIONARY:
			var c_map := {}
			var raw_c: Dictionary = raw_p.get("costs", {})
			for k in raw_c.keys():
				c_map[StringName(k)] = int(raw_c[k])
			pinned_entries.append({
				"id": String(raw_p.get("id", "")),
				"title": String(raw_p.get("title", "")),
				"costs": c_map,
				"notified": false,
			})

	var civic_in: Dictionary = data.get("civic", {})
	for b_str in civic_in.keys():
		var b_id := StringName(b_str)
		if not civic_projects.has(b_id):
			continue
		var bldg: Resource = civic_projects[b_id]
		var st_dict: Dictionary = civic_in[b_str]
		bldg.current_stage = int(st_dict.get("current_stage", 0))
		bldg.rebuilt_choice_id = String(st_dict.get("rebuilt_choice_id", ""))
		var deliv_arr: Array = st_dict.get("delivered_by_stage", [])
		for idx in range(mini(deliv_arr.size(), bldg.stages.size())):
			var d_in: Dictionary = deliv_arr[idx]
			var d_named := {}
			for dk in d_in.keys():
				d_named[StringName(dk)] = int(d_in[dk])
			bldg.stages[idx]["delivered"] = d_named

	pinboard_updated.emit()
