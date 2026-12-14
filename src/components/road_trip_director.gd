class_name RoadTripDirector
extends Node
## Oregon Trail road-trip leg gating & Pacific Drive endearing mechanical horse quirks.

signal road_card_triggered(card_data: Dictionary)
signal quirk_manifested(quirk_id: String, description: String)
signal destination_reached(location_id: StringName)

var horse_fuel_charges: int = 3
var uses_upgraded_hybrid_engine: bool = false
var active_horse_quirks: PackedStringArray = []


func can_depart_for(target_location_id: StringName, is_night: bool = false) -> Dictionary:
	var loc: LocationData = CraftingDB.get_location(target_location_id)
	if loc != null:
		if loc.access_rule == "low_tide" and not CalendarSystem.is_low_tide():
			return { "ok": false, "reason": "CAUSEWAY_FLOODED_HIGH_TIDE" }
		if loc.access_rule == "new_moon" and not (is_night and CalendarSystem.is_lunar_door_open()):
			return { "ok": false, "reason": "LUNAR_DOOR_SEALED" }
	if not uses_upgraded_hybrid_engine and horse_fuel_charges <= 0:
		if GameState.get_resource_count(&"crystal_green") < 1:
			return { "ok": false, "reason": "NEEDS_GREEN_CRYSTAL_CHARGE" }
		GameState.add_resource(&"crystal_green", -1)
		horse_fuel_charges = 3
	return { "ok": true, "reason": "" }


func execute_travel_leg(target_location_id: StringName, is_night_storm: bool = false) -> void:
	if not uses_upgraded_hybrid_engine:
		horse_fuel_charges = maxi(0, horse_fuel_charges - 1)

	if is_night_storm and active_horse_quirks.size() < 2 and randf() < 0.25:
		var pool := ["horn_twitches_left_ear", "brakes_spark_blue_tail", "headlight_winks_on_bumps"]
		var picked: String = pool[randi() % pool.size()]
		if not active_horse_quirks.has(picked):
			active_horse_quirks.append(picked)
			quirk_manifested.emit(picked, "A stormy surge gave the steed a harmless new quirk.")

	GameState.active_location_id = target_location_id
	destination_reached.emit(target_location_id)
