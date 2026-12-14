extends Control
## Between-Day Decorate & Workshop Phase:
## Customize wagon shape, colors, and 3 taped magazine decor slots that help or hinder sales.

const WAGON_SHAPES: PackedStringArray = ["Classic Fold-Out", "Arch-Topped Apothecary", "Boxcar Press"]
const PALETTE: Array[Color] = [
	Color(0.84, 0.80, 0.72, 1.0),
	Color(0.76, 0.82, 0.74, 1.0),
	Color(0.82, 0.74, 0.68, 1.0),
	Color(0.72, 0.76, 0.82, 1.0),
]

const THEME_PRESETS: Array[Dictionary] = [
	{"name": "Newsprint", "paper": Color(0.91, 0.88, 0.81, 1.0), "ink": Color(0.14, 0.13, 0.12, 1.0)},
	{"name": "Blueprint", "paper": Color(0.14, 0.24, 0.36, 1.0), "ink": Color(0.90, 0.94, 0.98, 1.0)},
	{"name": "Charcoal", "paper": Color(0.16, 0.16, 0.17, 1.0), "ink": Color(0.88, 0.84, 0.76, 1.0)},
	{"name": "Sepia", "paper": Color(0.87, 0.79, 0.66, 1.0), "ink": Color(0.22, 0.15, 0.10, 1.0)},
]

var _modifier_label: Label


func _ready() -> void:
	_build_ui()
	_refresh_modifiers()


func _build_ui() -> void:
	var wagon_holder := Node2D.new()
	wagon_holder.position = Vector2(540, 540)
	wagon_holder.scale = Vector2(1.35, 1.35)
	var wagon := WagonVisual.new()
	var wagon_mat := ShaderMaterial.new()
	wagon_mat.shader = load("res://src/shaders/cutout_material.gdshader")
	wagon_mat.set_shader_parameter("glossiness", 0.68)
	wagon.material = wagon_mat
	wagon_holder.add_child(wagon)
	add_child(wagon_holder)

	var panel := PanelContainer.new()
	panel.position = Vector2(1060, 80)
	panel.custom_minimum_size = Vector2(780, 900)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var loc: LocationData = CraftingDB.get_location(GameState.active_location_id)
	var arrival := Label.new()
	arrival.text = "ARRIVED AT: %s" % (loc.display_name if loc != null else "Ironford")
	arrival.add_theme_font_size_override("font_size", 24)
	vbox.add_child(arrival)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = SIZE_EXPAND_FILL
	vbox.add_child(tabs)

	var dec_vbox := VBoxContainer.new()
	dec_vbox.name = "Decorate Wagon"
	dec_vbox.add_theme_constant_override("separation", 12)
	tabs.add_child(dec_vbox)

	var WorkbenchPanelScript: GDScript = preload("res://src/components/workbench_panel.gd")
	var wb: VBoxContainer = WorkbenchPanelScript.new()
	wb.name = "Workbench (Craft)"
	tabs.add_child(wb)

	# Move all decor controls into dec_vbox below
	var title := Label.new()
	title.text = "CUSTOMIZE LAYOUT, COLORS & 3 DECOR SLOTS"
	title.add_theme_font_size_override("font_size", 20)
	dec_vbox.add_child(title)

	# Wagon Shape selector
	var shape_lbl := Label.new()
	shape_lbl.text = "Wagon Shape:"
	dec_vbox.add_child(shape_lbl)
	var shape_row := HBoxContainer.new()
	for s_name in WAGON_SHAPES:
		var btn := Button.new()
		btn.text = s_name
		btn.pressed.connect(func():
			GameState.wagon_shape = s_name
			EventBus.wagon_style_updated.emit()
		)
		shape_row.add_child(btn)
	dec_vbox.add_child(shape_row)

	# Wagon Color selector
	var col_lbl := Label.new()
	col_lbl.text = "Wagon Paint:"
	dec_vbox.add_child(col_lbl)
	var col_row := HBoxContainer.new()
	for i in range(PALETTE.size()):
		var c: Color = PALETTE[i]
		var btn := Button.new()
		btn.text = "Swatch %d" % (i + 1)
		btn.pressed.connect(func():
			GameState.wagon_primary_color = c
			EventBus.wagon_style_updated.emit()
		)
		col_row.add_child(btn)
	dec_vbox.add_child(col_row)

	# Main Theme Colors (Drafting & Ink Customization)
	var theme_lbl := Label.new()
	theme_lbl.text = "Main Theme Colors (Drafting Background & Ink):"
	dec_vbox.add_child(theme_lbl)
	var theme_row := HBoxContainer.new()
	for preset in THEME_PRESETS:
		var btn := Button.new()
		btn.text = preset["name"]
		btn.pressed.connect(func():
			GameState.theme_paper_color = preset["paper"]
			GameState.theme_ink_color = preset["ink"]
			EventBus.theme_colors_updated.emit()
		)
		theme_row.add_child(btn)
	dec_vbox.add_child(theme_row)

	# 3 Taped Magazine Decor Slots
	var decor_lbl := Label.new()
	decor_lbl.text = "Taped Magazine Decor Slots (Push-Pull Sales Modifiers):"
	dec_vbox.add_child(decor_lbl)

	for slot_idx in range(GameState.MAX_DECOR_SLOTS):
		var slot_row := HBoxContainer.new()
		var s_lbl := Label.new()
		s_lbl.text = "Slot %d:" % (slot_idx + 1)
		s_lbl.custom_minimum_size = Vector2(80, 0)
		slot_row.add_child(s_lbl)

		var opt := OptionButton.new()
		opt.add_item("(Empty)", 0)
		var decor_ids: Array[StringName] = [&""]
		for d_id in GameState.unlocked_decor_ids:
			var d: DecorItem = CraftingDB.get_decor(d_id)
			if d != null:
				opt.add_item(d.display_name)
				decor_ids.append(d_id)
				if GameState.decor_slots[slot_idx] == d_id:
					opt.selected = decor_ids.size() - 1
		opt.item_selected.connect(func(idx: int):
			GameState.set_decor_slot(slot_idx, decor_ids[idx])
			_refresh_modifiers()
		)
		slot_row.add_child(opt)
		dec_vbox.add_child(slot_row)

	_modifier_label = Label.new()
	_modifier_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modifier_label.size_flags_vertical = SIZE_EXPAND_FILL
	dec_vbox.add_child(_modifier_label)

	var nav_row := HBoxContainer.new()
	var back_btn := Button.new()
	back_btn.text = "Back to Map"
	back_btn.pressed.connect(func(): GameState.set_phase(GameState.Phase.MAP))
	var open_shop_btn := Button.new()
	open_shop_btn.text = "Open Fold-Out Storefront →"
	open_shop_btn.pressed.connect(func(): GameState.set_phase(GameState.Phase.STOREFRONT))
	nav_row.add_child(back_btn)
	nav_row.add_child(open_shop_btn)
	vbox.add_child(nav_row)


func _refresh_modifiers() -> void:
	var traffic_pct: int = roundi(GameState.get_total_foot_traffic_bonus() * 100.0)
	_modifier_label.text = (
		"Live Decor Impact:\n"
		+ "• Foot Traffic Bonus: +%d%%\n" % traffic_pct
		+ "• Domestic Appeal: %.2fx\n" % GameState.get_decor_genre_multiplier(Blueprint.Genre.DOMESTIC)
		+ "• Trade Appeal: %.2fx\n" % GameState.get_decor_genre_multiplier(Blueprint.Genre.TRADE)
		+ "• Adventure Appeal: %.2fx\n" % GameState.get_decor_genre_multiplier(Blueprint.Genre.ADVENTURE)
		+ "• Magic Appeal: %.2fx\n" % GameState.get_decor_genre_multiplier(Blueprint.Genre.MAGIC)
		+ "• Automata Appeal: %.2fx" % GameState.get_decor_genre_multiplier(Blueprint.Genre.AUTOMATA)
	)
