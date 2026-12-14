extends Control
## Phase 4: End-of-Day Ledger (Autosave, Daily Stamp Receipt & Calendar Tick).

func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(PRESET_CENTER)
	panel.custom_minimum_size = Vector2(760, 520)
	panel.position = Vector2(-380, -260)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 14)
	var seal_tex: Texture2D = TextureCache.load_asset_texture("res://assets/ui/stamp_seal_emblem.svg")
	if seal_tex != null:
		var seal_rect := TextureRect.new()
		seal_rect.texture = seal_tex
		seal_rect.custom_minimum_size = Vector2(64, 64)
		seal_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		seal_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hdr_row.add_child(seal_rect)
	var title := Label.new()
	title.text = "END-OF-DAY LEDGER — ALMANAC STAMP RECEIPT"
	title.add_theme_font_size_override("font_size", 26)
	hdr_row.add_child(title)
	vbox.add_child(hdr_row)

	var summary := RichTextLabel.new()
	summary.bbcode_enabled = true
	summary.size_flags_vertical = SIZE_EXPAND_FILL
	summary.text = (
		"[b]Completed Day:[/b] %s — Month %d, Day %d\n" % [CalendarSystem.get_season_name(), CalendarSystem.month, CalendarSystem.day]
		+ "[b]Items Sold Today:[/b] %d\n" % GameState.today_items_sold
		+ "[b]Stamps Earned Today:[/b] %s\n" % GameState.format_stamps(GameState.today_sales_cents)
		+ "[b]Total Treasury:[/b] %s\n" % GameState.format_stamps(GameState.stamps_cents)
		+ "[b]Subscribers:[/b] %d   |   [b]People vs. Money:[/b] %+d\n\n" % [GameState.subscribers, GameState.people_vs_money_score]
		+ "[i]Silent autosave complete. Ready to begin Morning Prep.[/i]"
	)
	vbox.add_child(summary)

	var next_btn := Button.new()
	next_btn.text = "Advance Calendar (+1 Day) & Begin Morning Prep →"
	next_btn.custom_minimum_size = Vector2(0, 56)
	next_btn.pressed.connect(func():
		GameState.today_sales_cents = 0
		GameState.today_items_sold = 0
		CalendarSystem.end_day()
		SaveManager.save_game()
		GameState.set_phase(GameState.Phase.MAP)
	)
	vbox.add_child(next_btn)
