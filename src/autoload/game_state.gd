extends Node
## Holds all mutable player, wagon, inventory, Stamp currency, and 4-phase day state.
## Aligned with craftpunk_systems_pacing_ux_rules.md & craftpunk_world_cast_bible.md.

enum Phase {
	COLD_OPEN,  ## Prologue: The Wreck, Purple Crystal Spark, Owl Zap & Scout Choice
	MAP,        ## Morning Prep: Town/Region Map & Almanac
	DECORATE,   ## Morning Prep: Craftbook / Wagon Layout, Colors & 3 Decor Slots
	STOREFRONT, ## The Day: Fold-Out Shop Pitch (Tiny Bookshop loop)
	SCAVENGING, ## The Day / Night Option: Potion-Craft Scout Harness Map
	LEDGER,     ## End-of-Day Ledger & Autosave
}

const MAX_SHELF_SLOTS := 6
const MAX_DECOR_SLOTS := 3
const RADIO_STATIONS: PackedStringArray = [
	"1940s Noir & Parlour Jazz",
	"Fuzzy 90s Cascadia Grunge",
	"Hendrix-Style Psychedelic Riffs",
	"Pure PNW Rain & Static",
]

var current_phase: Phase = Phase.COLD_OPEN
var active_location_id: StringName = &"ironford_foundry_gate"

## 4-Tier Stamp Currency stored in cents (1c Pre-Sorted, 10c Postmarked, 100c Mint, 1000c Commemorative)
var stamps_cents: int = 125
var ironford_trust: int = 0
var subscribers: int = 12
var people_vs_money_score: int = 0 ## Positive = People/Neighbors, Negative = Money/Revenue
var today_sales_cents: int = 0
var today_items_sold: int = 0

## Scout & Accessibility Options
var selected_scout: String = "Crow" ## "Giant Spider", "Opossum", "Crow", "Ferret"
var arachnophobia_mode: bool = false
var clean_font_mode: bool = false
var radio_station_index: int = 1

## 4x4x4 Resource inventory (Tier 1 starter stock)
var resource_inventory: Dictionary = {
	&"wire": 3,
	&"hinges": 2,
	&"gears": 1,
	&"springs": 1,
	&"filament": 4,
	&"carbon": 2,
	&"zinc": 2,
	&"aluminum": 2,
	&"crystal_green": 3,
	&"crystal_blue": 1,
}

## Crafted Manifestation Packets: { &"glow_patch": 1, ... }
var crafted_inventory: Dictionary = {
	&"glow_patch": 1,
	&"walkie_stalkie": 1,
}

## 6 physical shelf slots holding blueprint IDs (empty = &"")
var shelf_slots: Array[StringName] = [&"glow_patch", &"walkie_stalkie", &"", &"", &"", &""]

## Unlocked & slotted magazine decor (3 legacy slots + 6 spatial Hanging/Wall/Floor anchors)
var unlocked_decor_ids: Array[StringName] = [
	&"cozy_patchwork", &"brass_wind_chime",
	&"tech_schematic", &"botanical_press",
	&"copper_kettle_crate", &"chalkboard_easel",
]
var decor_slots: Array[StringName] = [&"cozy_patchwork", &"", &""]

## Spatial Hanging / Wall / Floor decor anchor pegs on the Salesfloor
var decor_mounts: Dictionary = {
	"hanging_left": &"cozy_patchwork",
	"hanging_right": &"",
	"wall_left": &"tech_schematic",
	"wall_right": &"",
	"floor_left": &"copper_kettle_crate",
	"floor_right": &"",
}

## Narrow-framing progression: starts with 1 Multi-Tier Display Case, unlock more to expand variety
var display_cases: Array[Dictionary] = [
	{
		"id": "starter_3tier",
		"title": "Starter 3-Tier Display Case",
		"tiers": 3,
		"cols": 3,
		"unlocked": true,
		"cost_cents": 0,
		"slots": [&"glow_patch", &"walkie_stalkie", &"", &"", &"", &"", &"", &"", &""],
		"appeal_bonus": 0.0,
	},
	{
		"id": "apple_crate_table",
		"title": "Sidewalk Apple-Crate Table",
		"tiers": 2,
		"cols": 2,
		"unlocked": false,
		"cost_cents": 95,
		"slots": [&"", &"", &"", &""],
		"appeal_bonus": 0.08,
	},
	{
		"id": "apothecary_cabinet",
		"title": "Glass-Front Apothecary Cabinet",
		"tiers": 3,
		"cols": 2,
		"unlocked": false,
		"cost_cents": 180,
		"slots": [&"", &"", &"", &"", &"", &""],
		"appeal_bonus": 0.15,
	},
]

## Physical container silhouette chosen per Blueprint ID
const PACKET_SHAPE_KEYS: PackedStringArray = ["book_wrap", "round_bowl", "tin_can", "apothecary_jar", "crystal_twine"]
var packet_shapes: Dictionary = {
	&"glow_patch": "round_bowl",
	&"walkie_stalkie": "tin_can",
	&"room_baa": "round_bowl",
	&"dewaltz": "tin_can",
	&"clockwork_canary": "apothecary_jar",
}

## Between-day wagon customization
var wagon_shape: String = "Classic Fold-Out"
var wagon_primary_color: Color = Color(0.84, 0.80, 0.72, 1.0)
var wagon_trim_color: Color = Color(0.24, 0.22, 0.20, 1.0)

## Player-customizable main theme colors (Drafting Paper, Ink, Accent)
var theme_paper_color: Color = Color(0.91, 0.88, 0.81, 1.0)
var theme_ink_color: Color = Color(0.14, 0.13, 0.12, 1.0)
var theme_accent_color: Color = Color(0.82, 0.34, 0.22, 1.0)

## Robotic Horse decoupled state
var active_chassis_id: StringName = &"chassis_draft"
var active_shell_id: StringName = &"shell_clydesdale_patina"


func set_phase(new_phase: Phase) -> void:
	if current_phase == new_phase:
		return
	current_phase = new_phase
	if SaveManager != null:
		SaveManager.save_game()
	EventBus.phase_changed.emit(int(new_phase))


func format_stamps(cents: int) -> String:
	var comm: int = cents / 1000
	var rem: int = cents % 1000
	var mint: int = rem / 100
	rem = rem % 100
	var post: int = rem / 10
	var pre: int = rem % 10
	var parts := PackedStringArray()
	if comm > 0:
		parts.append("%d Comm." % comm)
	if mint > 0:
		parts.append("%d Mint" % mint)
	if post > 0:
		parts.append("%d Post." % post)
	if pre > 0 or parts.is_empty():
		parts.append("%d¢" % pre)
	return " · ".join(parts) + " (%d¢)" % cents


func get_display_scout_name() -> String:
	if arachnophobia_mode and selected_scout == "Giant Spider":
		return "Tiny Brass Crab"
	return selected_scout


func get_resource_count(id: StringName) -> int:
	return int(resource_inventory.get(id, 0))


func add_resource(id: StringName, amount: int) -> void:
	if amount == 0:
		return
	var next_val: int = maxi(0, get_resource_count(id) + amount)
	resource_inventory[id] = next_val
	EventBus.inventory_changed.emit()


func get_crafted_count(blueprint_id: StringName) -> int:
	return int(crafted_inventory.get(blueprint_id, 0))


func add_crafted_item(blueprint_id: StringName, amount: int) -> void:
	if amount == 0:
		return
	var next_val: int = maxi(0, get_crafted_count(blueprint_id) + amount)
	crafted_inventory[blueprint_id] = next_val
	EventBus.inventory_changed.emit()


func set_shelf_slot(slot_idx: int, blueprint_id: StringName) -> void:
	if slot_idx < 0 or slot_idx >= MAX_SHELF_SLOTS:
		return
	shelf_slots[slot_idx] = blueprint_id
	EventBus.shelf_updated.emit()


func set_decor_slot(slot_idx: int, decor_id: StringName) -> void:
	if slot_idx < 0 or slot_idx >= MAX_DECOR_SLOTS:
		return
	decor_slots[slot_idx] = decor_id
	EventBus.decor_updated.emit()


func set_decor_mount(anchor_id: String, decor_id: StringName) -> void:
	if not decor_mounts.has(anchor_id):
		return
	decor_mounts[anchor_id] = decor_id
	EventBus.decor_updated.emit()


func get_packet_shape(bp_id: StringName) -> String:
	return String(packet_shapes.get(bp_id, "book_wrap"))


func set_packet_shape(bp_id: StringName, shape_key: String) -> void:
	if not PACKET_SHAPE_KEYS.has(shape_key):
		return
	packet_shapes[bp_id] = shape_key
	EventBus.shelf_updated.emit()


func unlock_display_case(case_id: String) -> bool:
	for c in display_cases:
		if String(c["id"]) == case_id:
			if bool(c["unlocked"]):
				return true
			var cost: int = int(c["cost_cents"])
			if stamps_cents < cost:
				return false
			stamps_cents -= cost
			c["unlocked"] = true
			EventBus.shelf_updated.emit()
			EventBus.inventory_changed.emit()
			return true
	return false


func set_display_case_slot(case_id: String, slot_idx: int, bp_id: StringName) -> void:
	for c in display_cases:
		if String(c["id"]) == case_id and bool(c["unlocked"]):
			var slots: Array = c["slots"]
			if slot_idx >= 0 and slot_idx < slots.size():
				slots[slot_idx] = bp_id
				if case_id == "starter_3tier" and slot_idx < MAX_SHELF_SLOTS:
					shelf_slots[slot_idx] = bp_id
				EventBus.shelf_updated.emit()
			return


func get_all_active_shelf_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for c in display_cases:
		if not bool(c["unlocked"]):
			continue
		var slots: Array = c["slots"]
		for i in range(slots.size()):
			var bp_id: StringName = StringName(slots[i])
			if bp_id != &"" and get_crafted_count(bp_id) > 0:
				entries.append({
					"case_id": String(c["id"]),
					"slot_idx": i,
					"bp_id": bp_id,
					"appeal_bonus": float(c.get("appeal_bonus", 0.0)),
				})
	return entries


func _get_active_decor_ids() -> Array[StringName]:
	var active: Array[StringName] = []
	for anchor_id in decor_mounts.keys():
		var d_id: StringName = StringName(decor_mounts[anchor_id])
		if d_id != &"" and not active.has(d_id):
			active.append(d_id)
	for d_id in decor_slots:
		if d_id != &"" and not active.has(d_id):
			active.append(d_id)
	return active


func get_decor_genre_multiplier(genre: int) -> float:
	var mult: float = 1.0
	for decor_id in _get_active_decor_ids():
		var decor: DecorItem = CraftingDB.get_decor(decor_id)
		if decor != null and decor.genre_modifiers.has(genre):
			mult += float(decor.genre_modifiers[genre])
	return maxf(0.25, mult)


func get_total_foot_traffic_bonus() -> float:
	var bonus: float = 0.0
	for decor_id in _get_active_decor_ids():
		var decor: DecorItem = CraftingDB.get_decor(decor_id)
		if decor != null:
			bonus += decor.foot_traffic_bonus
	return bonus


func ensure_anti_softlock_floor() -> void:
	var total_packets: int = 0
	for qty in crafted_inventory.values():
		total_packets += int(qty)
	if stamps_cents < 10 and total_packets == 0 and get_resource_count(&"crystal_green") == 0:
		add_resource(&"crystal_green", 2)
		if get_resource_count(&"filament") == 0:
			add_resource(&"filament", 2)
