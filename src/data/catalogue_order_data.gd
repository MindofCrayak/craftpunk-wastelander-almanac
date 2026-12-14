@tool
class_name CatalogueOrderData
extends Resource
## Bespoke untimed Master Catalog commission (multi-day scavenging goal).

@export var order_uid: String = ""
@export var display_title: String = ""
@export var requester_npc_id: String = ""
@export var requester_name: String = ""
@export var town_id: String = "ironford"
@export var source_catalog_id: String = "googie_diner"
@export var target_blueprint_id: String = ""
@export_multiline var order_letter_copy: String = ""

@export var required_ingredients: Dictionary = {} ## { &"filament": 2, &"crystal_purple": 1, &"gears": 3 }
@export var forbid_red_crystal: bool = false
@export var deadline_days: int = 0 ## 0 = cozy untimed

@export var reward_stamps_cents: int = 450
@export var friendship_reward: int = 20
@export var subscriber_reward: int = 3
@export var people_delta: int = 5
@export var money_delta: int = 0
@export var completion_flags: Dictionary = {}


func can_fulfill_from_inventory() -> bool:
	for res_id in required_ingredients.keys():
		if GameState.get_resource_count(StringName(res_id)) < int(required_ingredients[res_id]):
			return false
	return true


func complete_order() -> bool:
	if not can_fulfill_from_inventory():
		return false
	for res_id in required_ingredients.keys():
		GameState.add_resource(StringName(res_id), -int(required_ingredients[res_id]))
	GameState.stamps_cents += reward_stamps_cents
	GameState.subscribers += subscriber_reward
	GameState.people_vs_money_score += (people_delta - money_delta)
	WorldLedger.set_flag("order_completed_" + order_uid, true)
	for fk: String in completion_flags.keys():
		WorldLedger.set_flag(fk, completion_flags[fk])
	PinboardTracker.unpin_goal("order:" + order_uid)
	return true
