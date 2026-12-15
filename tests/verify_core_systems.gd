extends Node
## Comprehensive headless verification suite for CraftPunk: Wastelander Almanac.
## Run with: Godot_v4.6.2-stable_win64_console.exe --headless --path . res://tests/verify_core_systems.tscn

const OwlParserScript: GDScript = preload("res://src/components/owl_dialogue_parser.gd")
const RecSolverScript: GDScript = preload("res://src/components/recommendation_solver.gd")
const EpilogueRuleScript: GDScript = preload("res://src/data/epilogue_rule_data.gd")

const TEST_SAVE_PATH: String = "user://test_audit_save.json"

var _failures: int = 0


func _ready() -> void:
	await _run_all_checks()
	if _failures == 0:
		print("ALL CORE SYSTEM CHECKS PASSED.")
		get_tree().quit(0)
	else:
		push_error("FAILED %d CORE CHECK(S)." % _failures)
		get_tree().quit(1)


func _expect(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAILED: " + msg)
		_failures += 1


func _run_all_checks() -> void:
	# 1. CraftingDB 4x4x4 databases & recipe validation
	_expect(CraftingDB.resources.size() >= 12, "Expected >= 12 resources, got %d" % CraftingDB.resources.size())
	_expect(CraftingDB.blueprints.size() >= 5, "Expected >= 5 blueprints, got %d" % CraftingDB.blueprints.size())
	_expect(CraftingDB.decors.size() >= 3, "Expected >= 3 decor items, got %d" % CraftingDB.decors.size())
	_expect(CraftingDB.locations.size() >= 3, "Expected >= 3 locations, got %d" % CraftingDB.locations.size())

	var invalid_bp := Blueprint.new()
	invalid_bp.id = &"invalid_test"
	invalid_bp.required_materials = { &"filament": 1 }
	invalid_bp.required_crystals = {}
	_expect(not CraftingDB.is_recipe_valid(invalid_bp), "Recipe without crystal must be rejected")

	var before_roombaa: int = GameState.get_crafted_count(&"room_baa")
	_expect(CraftingDB.craft(&"room_baa"), "Starter inventory should craft room_baa")
	_expect(GameState.get_crafted_count(&"room_baa") == before_roombaa + 1, "Crafted count should increment")

	# 2. GameState Stamp formatting, Decor multipliers & Anti-Softlock floor
	var stamp_str: String = GameState.format_stamps(229)
	_expect(stamp_str.contains("2 Mint") and stamp_str.contains("229¢"), "Unexpected stamp formatting: %s" % stamp_str)

	GameState.set_decor_slot(0, &"cozy_patchwork")
	_expect(GameState.get_decor_genre_multiplier(Blueprint.Genre.DOMESTIC) > 1.0, "cozy_patchwork should boost Domestic appeal")
	GameState.set_decor_mount("floor_right", &"chalkboard_easel")
	GameState.set_packet_shape(&"glow_patch", "apothecary_jar")
	_expect(GameState.get_packet_shape(&"glow_patch") == "apothecary_jar", "Packet shape should update cleanly")
	GameState.stamps_cents = 500
	_expect(GameState.unlock_display_case("apple_crate_table"), "Should unlock Sidewalk Apple-Crate Table")

	var saved_inv: Dictionary = GameState.resource_inventory.duplicate()
	var saved_crafted: Dictionary = GameState.crafted_inventory.duplicate()
	var saved_cents: int = GameState.stamps_cents
	GameState.resource_inventory.clear()
	GameState.crafted_inventory.clear()
	GameState.stamps_cents = 0
	GameState.ensure_anti_softlock_floor()
	_expect(GameState.get_resource_count(&"crystal_green") >= 2, "Anti-softlock floor must restore starter Green Bronsonite")
	GameState.resource_inventory = saved_inv
	GameState.crafted_inventory = saved_crafted
	GameState.stamps_cents = saved_cents

	# 3. Unified 16-Day CalendarSystem math & rollover
	_expect(CalendarSystem.DAYS_PER_MONTH == 16, "CalendarSystem must use 16-day months")
	_expect(CalendarSystem.calc_moon_for_dom(1) == CalendarSystem.MoonPhase.NEW_MOON, "Day 1 should be New Moon")
	_expect(CalendarSystem.calc_moon_for_dom(9) == CalendarSystem.MoonPhase.FULL_MOON, "Day 9 should be Full Moon")
	CalendarSystem.day = 16
	CalendarSystem.month = 1
	CalendarSystem.season_index = 0
	CalendarSystem.end_day()
	_expect(CalendarSystem.day == 1 and CalendarSystem.month == 2 and CalendarSystem.season_index == 1, "Day 16 end_day() must roll to Month 2 Day 1 Summer")

	# 4. OwlDialogueParser glitch vs. repaired skull formatting
	WorldLedger.set_flag("owl_skull_repaired", false)
	var glitch_out: Dictionary = OwlParserScript.format_owl_line("Civilized < Brass/Syncopation >.")
	_expect(String(glitch_out["bbcode"]).contains("[shake"), "Unrepaired Owl line should contain shake BBCode")
	WorldLedger.set_flag("owl_skull_repaired", true)
	var clean_out: Dictionary = OwlParserScript.format_owl_line("Civilized < Brass/Syncopation >.")
	_expect(not String(clean_out["bbcode"]).contains("[shake") and String(clean_out["bbcode"]).contains("[b]Brass[/b]") and int(clean_out["glitch_count"]) == 0, "Repaired Owl line should resolve cleanly")
	WorldLedger.set_flag("owl_skull_repaired", false)

	# 5. RecommendationSolver Red-Free rejection & tag matching
	var red_bp := Blueprint.new()
	red_bp.genre = Blueprint.Genre.TRADE
	red_bp.uses_red_crystal = true
	var red_eval: Dictionary = RecSolverScript.evaluate_pitch(null, red_bp, { "wanted_genre": Blueprint.Genre.TRADE, "red_free_strict": true })
	_expect(int(red_eval["outcome"]) == RecSolverScript.Outcome.REJECTED, "Red-Free buyer must reject Red crystal blueprint")

	var clean_bp := Blueprint.new()
	clean_bp.genre = Blueprint.Genre.TRADE
	clean_bp.uses_red_crystal = false
	clean_bp.trait_tags = PackedStringArray(["durable", "kinetic"])
	var clean_eval: Dictionary = RecSolverScript.evaluate_pitch(null, clean_bp, {
		"wanted_genre": Blueprint.Genre.TRADE,
		"red_free_strict": true,
		"required_tags": ["durable"],
		"bonus_tags": ["kinetic"],
	})
	_expect(int(clean_eval["outcome"]) == RecSolverScript.Outcome.HYBRID_BREAKTHROUGH, "Matching genre + required + bonus tags should score HYBRID_BREAKTHROUGH")

	# 6. PinboardTracker Civic Donations & CatalogueOrderData completion
	_expect(PinboardTracker.get_reserved_quantity(&"aluminum") > 0, "Default Drawbridge pin should reserve aluminum")
	GameState.add_resource(&"aluminum", 2)
	_expect(PinboardTracker.donate_to_civic_stage(&"ironford_drawbridge", &"aluminum"), "Civic donation should succeed when resource is in bag")

	var hector_order: Resource = PinboardTracker.catalogue_orders.get("order_hector_knee_01", null)
	_expect(hector_order != null, "Expected starter order_hector_knee_01 in PinboardTracker")
	if hector_order != null:
		GameState.add_resource(&"hinges", 2)
		GameState.add_resource(&"springs", 2)
		GameState.add_resource(&"crystal_blue", 1)
		var subs_before: int = GameState.subscribers
		_expect(bool(hector_order.call("complete_order")), "Hector catalogue order should fulfill cleanly")
		_expect(GameState.subscribers == subs_before + 3, "Catalogue order should grant subscriber reward")
		_expect(bool(WorldLedger.get_flag("order_completed_order_hector_knee_01", false)), "Catalogue order completion flag should be set")

	# 7. EpilogueRuleData world-state evaluation
	var ep_rule: Resource = EpilogueRuleScript.new()
	ep_rule.min_communal_delta = 10
	ep_rule.required_flags = { "order_completed_order_hector_knee_01": true }
	GameState.people_vs_money_score = 25
	_expect(bool(ep_rule.call("matches_world_state")), "EpilogueRuleData should match satisfied flags & People leaning")

	# 8. TextureCache .png and .jpg loading across newly converted Stitch assets
	_expect(TextureCache.load_asset_texture("res://assets/cutouts/wagon_foldout.png") != null, "Expected wagon_foldout.png to load")
	_expect(TextureCache.load_asset_texture("res://assets/cutouts/npc_barb_lindholm.png") != null, "Expected npc_barb_lindholm.png to load")
	_expect(TextureCache.load_asset_texture("res://assets/cutouts/scout_beetle.png") != null, "Expected scout_beetle.png to load")
	_expect(TextureCache.load_asset_texture("res://assets/ui/almanac_spread_bg.jpg") != null, "Expected almanac_spread_bg.jpg to load")
	_expect(TextureCache.load_asset_texture("res://assets/crafting/workbench_mat.jpg") != null, "Expected workbench_mat.jpg to load")
	_expect(TextureCache.load_asset_texture("res://assets/crafting/gears.png") != null, "Expected gears.png to load")

	# 9. Atomic SaveManager v3 round-trip (GameState + Calendar + WorldLedger + PinboardTracker)
	WorldLedger.set_flag("audit_sentinel_flag", "verified")
	GameState.stamps_cents = 777
	CalendarSystem.day = 5
	_expect(SaveManager.save_game(TEST_SAVE_PATH), "SaveManager.save_game failed")

	WorldLedger.set_flag("audit_sentinel_flag", "mutated")
	GameState.stamps_cents = 12
	CalendarSystem.day = 14
	PinboardTracker.pinned_entries.clear()

	_expect(SaveManager.load_game(TEST_SAVE_PATH), "SaveManager.load_game failed")
	_expect(String(WorldLedger.get_flag("audit_sentinel_flag", "")) == "verified", "WorldLedger flag did not round-trip")
	_expect(GameState.stamps_cents == 777 and CalendarSystem.day == 5, "GameState/CalendarSystem did not round-trip")
	_expect(not PinboardTracker.pinned_entries.is_empty(), "PinboardTracker pins did not round-trip")
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(TEST_SAVE_PATH)

	# 10. Ephemeral Scene Instantiation, Freeing & Post-Free Signal Emission (Zero Signal Leaks)
	var scene_paths: Array[String] = [
		"res://src/phases/cold_open_phase.tscn",
		"res://src/phases/town_region_map.tscn",
		"res://src/phases/wagon_hub_phase.tscn",
		"res://src/phases/decorate_phase.tscn",
		"res://src/phases/storefront_phase.tscn",
		"res://src/phases/scavenging_phase.tscn",
		"res://src/phases/ledger_phase.tscn",
		"res://src/ui/almanac_overlay.tscn",
	]
	for sp in scene_paths:
		var packed: PackedScene = load(sp)
		_expect(packed != null, "Could not load scene: " + sp)
		if packed != null:
			var inst: Node = packed.instantiate()
			add_child(inst)
			await get_tree().process_frame
			inst.queue_free()
			await get_tree().process_frame

	# Emit global signals after all ephemeral scenes are freed to verify zero dangling lambda receivers
	EventBus.inventory_changed.emit()
	EventBus.shelf_updated.emit()
	EventBus.ledger_flag_set.emit("post_free_probe", true)
	EventBus.day_ended.emit(CalendarSystem.day, CalendarSystem.month, CalendarSystem.get_season_name())
	PinboardTracker.pinboard_updated.emit()
	await get_tree().process_frame
