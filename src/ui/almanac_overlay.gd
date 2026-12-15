extends CanvasLayer
## Diegetic Wastelander Almanac overlay (Primer, Inventory, Blueprints, 16-Day Calendar, Horse, Ledger/Editorial).

const EpilogueRuleScript: GDScript = preload("res://src/data/epilogue_rule_data.gd")
const CleanReaderScript: GDScript = preload("res://addons/consoleforge/nodes/clean_reader_overlay.gd")
const ThemeBuilderScript: GDScript = preload("res://src/ui/almanac_theme.gd")

var _panel: PanelContainer
var _clean_reader: PanelContainer
var _tab_container: TabContainer
var _inventory_label: RichTextLabel
var _blueprints_box: VBoxContainer
var _calendar_view: HBoxContainer
var _horse_box: VBoxContainer
var _quirk_console: VBoxContainer
var _ledger_label: RichTextLabel
var _editorial_rules: Array[Resource] = []


func _ready() -> void:
	layer = 20
	visible = false
	_seed_editorial_rules()
	_build_ui()
	EventBus.inventory_changed.connect(_refresh_all)
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.item_crafted.connect(_on_item_crafted)
	EventBus.item_sold.connect(_on_item_sold)
	EventBus.ledger_flag_set.connect(_on_flag_set)


func _on_day_ended(_d: int, _m: int, _s: String) -> void:
	_refresh_all()


func _on_item_crafted(_id: StringName) -> void:
	_refresh_all()


func _on_item_sold(_id: StringName, _p: int) -> void:
	_refresh_all()


func _on_flag_set(_k: String, _v: Variant) -> void:
	if visible:
		_refresh_all()


func _seed_editorial_rules() -> void:
	var r_cleared: Resource = EpilogueRuleScript.new()
	r_cleared.priority = 30
	r_cleared.required_flags = { "ironford_name_cleared": true }
	r_cleared.headline_text = "NEW COURIER CLEARS NAME ON DEAD MAN'S ROUTE"
	r_cleared.body_copy = "All four overdue Predecessor parcels have reached Ironford's hands."
	_editorial_rules.append(r_cleared)

	var r_people: Resource = EpilogueRuleScript.new()
	r_people.priority = 20
	r_people.min_communal_delta = 10
	r_people.headline_text = "CO-OP SOLIDARITY GROWS ALONG THE SHIPYARD GATE"
	r_people.body_copy = "Neighborly prices and honored slips have warmed Ironford's working shifts."
	_editorial_rules.append(r_people)

	var r_default: Resource = EpilogueRuleScript.new()
	r_default.priority = 5
	r_default.headline_text = "STRANGER ROLLS INTO IRONFORD IN FALLEN AGENT'S RIG"
	r_default.body_copy = "Gate weigh-masters and union machinists watch closely as the Almanac route resumes."
	_editorial_rules.append(r_default)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_almanac"):
		toggle()
		get_viewport().set_input_as_handled()
	elif visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		_toggle_clean_reader()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		if _clean_reader != null and _clean_reader.visible:
			_clean_reader.visible = false
		else:
			toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	visible = not visible
	if visible:
		_refresh_all()
	EventBus.almanac_toggled.emit(visible)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.07, 0.06, 0.72)
	add_child(dim)

	var center_wrap := CenterContainer.new()
	center_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center_wrap)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(1240, 780)
	_panel.theme = ThemeBuilderScript.call("build_theme")
	var spread_tex: Texture2D = TextureCache.load_asset_texture("res://assets/ui/almanac_spread_bg.jpg")
	if spread_tex != null:
		var sbt := StyleBoxTexture.new()
		sbt.texture = spread_tex
		_panel.add_theme_stylebox_override("panel", sbt)
	var wear_shader: Shader = load("res://addons/consoleforge/shaders/parchment_wear.gdshader")
	if wear_shader != null:
		var wear_mat := ShaderMaterial.new()
		wear_mat.shader = wear_shader
		wear_mat.set_shader_parameter("edge_burn", 0.22)
		wear_mat.set_shader_parameter("grain_strength", 0.04)
		_panel.material = wear_mat
	center_wrap.add_child(_panel)

	_clean_reader = CleanReaderScript.new()
	add_child(_clean_reader)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	_panel.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 14)
	margin.add_child(root_vbox)

	var header := HBoxContainer.new()
	root_vbox.add_child(header)

	var title := Label.new()
	title.text = "THE WASTELANDER ALMANAC — Field Agent Edition"
	title.add_theme_font_size_override("font_size", 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var reader_btn := Button.new()
	reader_btn.text = "Clean Reader [R]"
	reader_btn.pressed.connect(_toggle_clean_reader)
	header.add_child(reader_btn)

	var close_btn := Button.new()
	close_btn.text = "Close Book [Tab / Esc]"
	close_btn.pressed.connect(toggle)
	header.add_child(close_btn)

	_tab_container = TabContainer.new()
	_tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(_tab_container)

	# 0. Primer Tab
	var PrimerScript: GDScript = preload("res://src/components/almanac_primer_reader.gd")
	var primer_tab: VBoxContainer = PrimerScript.new()
	primer_tab.name = "Primer"
	_tab_container.add_child(primer_tab)

	# 1. Inventory Tab
	_inventory_label = RichTextLabel.new()
	_inventory_label.name = "Inventory"
	_inventory_label.bbcode_enabled = true
	_tab_container.add_child(_inventory_label)

	# 2. Blueprints Tab
	var bp_scroll := ScrollContainer.new()
	bp_scroll.name = "Blueprints"
	_blueprints_box = VBoxContainer.new()
	_blueprints_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_blueprints_box.add_theme_constant_override("separation", 10)
	bp_scroll.add_child(_blueprints_box)
	_tab_container.add_child(bp_scroll)

	# 3. Calendar / Lunar-Tidal 16-Day Grid Tab
	var CalScript: GDScript = preload("res://src/ui/almanac_calendar_view.gd")
	_calendar_view = CalScript.new()
	_calendar_view.name = "Calendar & Tides"
	_tab_container.add_child(_calendar_view)

	# 4. Robotic Horse & Quirk Diagnostics Tab
	var horse_split := VBoxContainer.new()
	horse_split.name = "Robotic Horse"
	horse_split.add_theme_constant_override("separation", 16)
	_horse_box = VBoxContainer.new()
	_horse_box.add_theme_constant_override("separation", 8)
	horse_split.add_child(_horse_box)
	var QuirkScript: GDScript = preload("res://src/components/steed_quirk_console.gd")
	_quirk_console = QuirkScript.new()
	horse_split.add_child(_quirk_console)
	_tab_container.add_child(horse_split)

	# 5. Ledger / Editorial / Save Tab
	var ledger_vbox := VBoxContainer.new()
	ledger_vbox.name = "Ledger & Save"
	_ledger_label = RichTextLabel.new()
	_ledger_label.bbcode_enabled = true
	_ledger_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ledger_vbox.add_child(_ledger_label)

	var save_row := HBoxContainer.new()
	var save_btn := Button.new()
	save_btn.text = "Save Almanac (Atomic JSON)"
	save_btn.pressed.connect(func(): SaveManager.save_game())
	var load_btn := Button.new()
	load_btn.text = "Load Almanac (JSON)"
	load_btn.pressed.connect(func(): SaveManager.load_game())
	save_row.add_child(save_btn)
	save_row.add_child(load_btn)
	ledger_vbox.add_child(save_row)
	_tab_container.add_child(ledger_vbox)


func _toggle_clean_reader() -> void:
	if _clean_reader == null:
		return
	if _clean_reader.visible:
		_clean_reader.visible = false
		return
	var station_doc := {
		"title": "THE WASTELANDER ALMANAC — %s M%d D%d" % [CalendarSystem.get_season_name(), CalendarSystem.month, CalendarSystem.day],
		"archetype": "field_almanac",
		"layers": {
			"L1": {
				"widgets": [
					{
						"type": "scroll_letter",
						"heading": "Field Agent Summary",
						"body": "Treasury: %s\nIronford Trust: %d  |  Subscribers: %d  |  People vs. Money: %+d\nActive Stop: %s\nWeather: %s  |  Tide: %s  |  Moon: %s" % [
							GameState.format_stamps(GameState.stamps_cents),
							GameState.ironford_trust,
							GameState.subscribers,
							GameState.people_vs_money_score,
							String(GameState.active_location_id),
							CalendarSystem.get_weather_name(),
							CalendarSystem.get_tide_state_name(),
							CalendarSystem.get_moon_phase_name(),
						]
					}
				]
			}
		}
	}
	_clean_reader.call("populate", station_doc, null, [
		"Tip: Use the Text Size slider (16–38px) for comfortable reading on Steam Deck or desktop.",
		"Press R or Esc to close Clean Reader."
	])
	_clean_reader.visible = true


func _refresh_all() -> void:
	if not is_inside_tree():
		return
	_refresh_inventory()
	_refresh_blueprints()
	_refresh_calendar()
	_refresh_horse()
	_refresh_ledger()


func _refresh_inventory() -> void:
	var lines := PackedStringArray()
	lines.append("[b]4x4x4 Salvage Satchel[/b]\n")
	for res_id in CraftingDB.resources:
		var item: ResourceItem = CraftingDB.resources[res_id]
		var count: int = GameState.get_resource_count(res_id)
		lines.append("• %s: [b]%d[/b]" % [item.display_name, count])
	lines.append("\n[b]Crafted Manifestation Packets[/b]\n")
	for bp_id in CraftingDB.blueprints:
		var bp: Blueprint = CraftingDB.blueprints[bp_id]
		var count: int = GameState.get_crafted_count(bp_id)
		lines.append("• %s: [b]%d[/b]" % [bp.display_name, count])
	_inventory_label.text = "\n".join(lines)


func _refresh_blueprints() -> void:
	for child in _blueprints_box.get_children():
		child.queue_free()
	for bp_id in CraftingDB.blueprints:
		var bp: Blueprint = CraftingDB.blueprints[bp_id]
		var row := HBoxContainer.new()
		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.text = "%s (%s) — %s" % [bp.display_name, GameState.format_stamps(bp.base_price), bp.description]
		var btn := Button.new()
		btn.text = "Quick-Wrap"
		btn.disabled = not CraftingDB.can_craft(bp_id)
		btn.pressed.connect(func(): CraftingDB.craft(bp_id))
		row.add_child(info)
		row.add_child(btn)
		_blueprints_box.add_child(row)


func _refresh_calendar() -> void:
	if _calendar_view != null and _calendar_view.has_method("refresh_calendar"):
		_calendar_view.call("refresh_calendar")


func _refresh_horse() -> void:
	for child in _horse_box.get_children():
		child.queue_free()
	var hdr := Label.new()
	hdr.text = "Decoupled Horse Rig: Internal Chassis (Stats) vs. Manifested Shell (Cosmetic)"
	_horse_box.add_child(hdr)

	for part_id in CraftingDB.horse_parts:
		var part: HorsePart = CraftingDB.horse_parts[part_id]
		if not part.is_unlocked:
			continue
		var btn := Button.new()
		var slot_label: String = "Chassis" if part.slot == HorsePart.PartSlot.CHASSIS else "Shell"
		var is_active: bool = (GameState.active_chassis_id == part_id or GameState.active_shell_id == part_id)
		btn.text = "[%s] %s%s — %s" % [slot_label, part.display_name, " (EQUIPPED)" if is_active else "", part.description]
		btn.pressed.connect(func():
			if part.slot == HorsePart.PartSlot.CHASSIS:
				GameState.active_chassis_id = part_id
			else:
				GameState.active_shell_id = part_id
			EventBus.wagon_style_updated.emit()
			_refresh_horse()
		)
		_horse_box.add_child(btn)


func _refresh_ledger() -> void:
	var best_rule: Resource = null
	for r in _editorial_rules:
		if bool(r.call("matches_world_state")):
			if best_rule == null or int(r.priority) > int(best_rule.priority):
				best_rule = r

	var editorial_block := ""
	if best_rule != null:
		editorial_block = "\n[b]NEXT EDITION FRONT-PAGE DRAFT:[/b]\n\"[b]%s[/b]\"\n[i]%s[/i]\n" % [
			best_rule.headline_text, best_rule.body_copy
		]

	_ledger_label.text = (
		"[b]Treasury:[/b] %s\n" % GameState.format_stamps(GameState.stamps_cents)
		+ "[b]Ironford Trust:[/b] %d\n" % GameState.ironford_trust
		+ "[b]People vs. Money:[/b] %+d\n" % GameState.people_vs_money_score
		+ "[b]Almanac Subscribers:[/b] %d\n" % GameState.subscribers
		+ "[b]Active Stop:[/b] %s\n" % String(GameState.active_location_id)
		+ editorial_block
	)
