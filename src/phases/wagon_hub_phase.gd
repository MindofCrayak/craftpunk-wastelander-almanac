extends Control
## Unified 3-View Wagon Core with Left/Right room switching & Potion-Craft Up/Down extensions:
##   View 0: OUTSIDE SALESFLOOR (↑ Awning/Hanging/Wall/Floor Decor Pegs  |  ↓ Multi-Tier Display Cases & Market)
##   View 1: INTERIOR WORKBENCH & BIG PUBLIC WINDOW (↑ Bench & Window  |  ↓ Scout Station Harness Map)
##   View 2: LIVING QUARTERS (Crystal Radio, Almanac Desk, Scout Perch, Horse Quirk Console & Bunk/End Day)

const DisplayCaseScript: GDScript = preload("res://src/components/display_case_shelf.gd")
const WorkbenchScript: GDScript = preload("res://src/components/workbench_panel.gd")
const RadioScript: GDScript = preload("res://src/components/wagon_crystal_radio.gd")
const QuirkScript: GDScript = preload("res://src/components/steed_quirk_console.gd")
const RecSolverScript: GDScript = preload("res://src/components/recommendation_solver.gd")
const DebugOverlayScript: GDScript = preload("res://src/ui/storefront_debug_overlay.gd")
const ScavengeScene: PackedScene = preload("res://src/phases/scavenging_phase.tscn")

enum RoomView { SALESFLOOR = 0, WORKBENCH = 1, QUARTERS = 2 }

const GENRE_NAMES: PackedStringArray = ["Domestic", "Trade", "Adventure", "Magic", "Automata"]
const ZONE_NAMES: PackedStringArray = ["HANGING", "WALL", "FLOOR"]
const SHIFT_DURATION := 20.0

const DECOR_ANCHOR_DEFS: Array[Dictionary] = [
	{ "id": "hanging_left",  "label": "Hanging L", "zone": DecorItem.MountZone.HANGING, "pos": Vector2(215, 76) },
	{ "id": "hanging_right", "label": "Hanging R", "zone": DecorItem.MountZone.HANGING, "pos": Vector2(470, 76) },
	{ "id": "wall_left",     "label": "Wall L",    "zone": DecorItem.MountZone.WALL,    "pos": Vector2(190, 210) },
	{ "id": "wall_right",    "label": "Wall R",    "zone": DecorItem.MountZone.WALL,    "pos": Vector2(495, 210) },
	{ "id": "floor_left",    "label": "Floor L",   "zone": DecorItem.MountZone.FLOOR,   "pos": Vector2(120, 355) },
	{ "id": "floor_right",   "label": "Floor R",   "zone": DecorItem.MountZone.FLOOR,   "pos": Vector2(590, 355) },
]

const SPECIFIC_REQUESTS: Array[Dictionary] = [
	{
		"npc": "Hector Morales (Union Machinist)",
		"prompt": "\"Got a shift crew dropping tools off the gantry. Need something Trade-grade—strictly Red-Free Bronsonite.\"",
		"wanted_genre": Blueprint.Genre.TRADE,
		"red_free_strict": true,
		"required_tags": [],
		"bonus_tags": ["durable", "kinetic"],
		"bonus_cents": 20,
	},
	{
		"npc": "Barb Lindholm (Gate Weigh-Master)",
		"prompt": "\"Night shift's freezing by the scales. Got any cozy Domestic Manifestation Packet to warm the booth?\"",
		"wanted_genre": Blueprint.Genre.DOMESTIC,
		"red_free_strict": false,
		"required_tags": [],
		"bonus_tags": ["warm", "lantern"],
		"bonus_cents": 15,
	},
]

const THEME_PRESETS: Array[Dictionary] = [
	{"name": "Newsprint", "paper": Color(0.91, 0.88, 0.81, 1.0), "ink": Color(0.14, 0.13, 0.12, 1.0)},
	{"name": "Blueprint", "paper": Color(0.14, 0.24, 0.36, 1.0), "ink": Color(0.90, 0.94, 0.98, 1.0)},
	{"name": "Charcoal",  "paper": Color(0.16, 0.16, 0.17, 1.0), "ink": Color(0.88, 0.84, 0.76, 1.0)},
	{"name": "Sepia",     "paper": Color(0.87, 0.79, 0.66, 1.0), "ink": Color(0.22, 0.15, 0.10, 1.0)},
]

var _active_room: RoomView = RoomView.SALESFLOOR
var _salesfloor_lower_focus: bool = false ## ↑ Awning/Pegs vs ↓ Display Cases
var _workbench_scout_open: bool = false   ## ↑ Workbench & Window vs ↓ Scout Station

var _room_panels: Array[Control] = []
var _room_tab_btns: Array[Button] = []
var _vert_toggle_btn: Button
var _open_sign_btn: Button

# Salesfloor nodes
var _sales_upper_panel: Control
var _sales_lower_panel: Control
var _decor_peg_buttons: Dictionary = {} ## anchor_id -> Button
var _selected_decor_id: StringName = &""
var _decor_tray_status: Label
var _odds_label: RichTextLabel
var _sales_log: RichTextLabel
var _display_shelf: VBoxContainer
var _hype_label: Label
var _req_btn: Button
var _shopper_layer: Node2D
var _shoppers: Array[Dictionary] = []

# Workbench & Public Window nodes
var _wb_main_panel: Control
var _wb_scout_host: Control
var _scout_instance: Node
var _window_shopper_layer: Node2D
var _window_bell_banner: PanelContainer
var _window_bell_label: Label
var _tinker_status_label: Label

# Market Simulation State (runs across Salesfloor & visible through Workbench Window!)
var _markup_mult: float = 1.0
var _shift_active: bool = false
var _shift_timer: float = 0.0
var _crowd_inspiration: float = 1.0
var _hype_timer: float = 0.0
var _request_idx: int = 0
var _pending_request: Dictionary = {}
var _debug_overlay: CanvasLayer


func _ready() -> void:
	_build_ui()
	_refresh_decor_pegs()
	_refresh_odds_readout()
	_switch_room(RoomView.SALESFLOOR)
	EventBus.decor_updated.connect(_on_decor_or_shelf_updated)
	EventBus.shelf_updated.connect(_on_decor_or_shelf_updated)
	EventBus.inventory_changed.connect(_on_decor_or_shelf_updated)


func _on_decor_or_shelf_updated() -> void:
	_refresh_decor_pegs()
	_refresh_odds_readout()


func _unhandled_input(event: InputEvent) -> void:
	if _active_room == RoomView.WORKBENCH and _workbench_scout_open:
		if event.is_action_pressed("ui_up"):
			_set_vertical_extension(false)
		return
	if event.is_action_pressed("ui_left"):
		_switch_room(posmod(int(_active_room) - 1, 3) as RoomView)
	elif event.is_action_pressed("ui_right"):
		_switch_room(posmod(int(_active_room) + 1, 3) as RoomView)
	elif event.is_action_pressed("ui_down"):
		_set_vertical_extension(true)
	elif event.is_action_pressed("ui_up"):
		_set_vertical_extension(false)


func _build_ui() -> void:
	_debug_overlay = DebugOverlayScript.new()
	_debug_overlay.call("set_telemetry_provider", func():
		return {"hype_timer": _hype_timer, "markup": _markup_mult, "dilation": 1.0}
	)
	add_child(_debug_overlay)

	# --- Sub-Header Room Navigation Bar (sits right under Main HUD) ---
	var nav_bar := PanelContainer.new()
	nav_bar.position = Vector2(20, 58)
	nav_bar.size = Vector2(1880, 52)
	add_child(nav_bar)

	var nav_hbox := HBoxContainer.new()
	nav_hbox.add_theme_constant_override("separation", 12)
	nav_bar.add_child(nav_hbox)

	var map_btn := Button.new()
	map_btn.text = "← PNW Map"
	map_btn.pressed.connect(func(): GameState.set_phase(GameState.Phase.MAP))
	nav_hbox.add_child(map_btn)

	var room_titles: PackedStringArray = [
		"1. Outside Salesfloor",
		"2. Interior Workbench & Window",
		"3. Living Quarters",
	]
	for i in range(room_titles.size()):
		var r_btn := Button.new()
		r_btn.text = room_titles[i]
		r_btn.size_flags_horizontal = SIZE_EXPAND_FILL
		r_btn.pressed.connect(_switch_room.bind(i as RoomView))
		nav_hbox.add_child(r_btn)
		_room_tab_btns.append(r_btn)

	_vert_toggle_btn = Button.new()
	_vert_toggle_btn.text = "↓ Focus Display Cases"
	_vert_toggle_btn.custom_minimum_size = Vector2(240, 0)
	_vert_toggle_btn.pressed.connect(_toggle_vertical_extension)
	nav_hbox.add_child(_vert_toggle_btn)

	_open_sign_btn = Button.new()
	_open_sign_btn.text = "Flip Sign: OPEN Shop"
	_open_sign_btn.custom_minimum_size = Vector2(220, 0)
	_open_sign_btn.pressed.connect(_toggle_market_shift)
	nav_hbox.add_child(_open_sign_btn)

	# --- Room Content Container ---
	var room_host := Control.new()
	room_host.position = Vector2(20, 118)
	room_host.size = Vector2(1880, 944)
	add_child(room_host)

	var sales_room: Control = _build_salesfloor_room()
	var wb_room: Control = _build_workbench_room()
	var quarters_room: Control = _build_living_quarters_room()

	for rp in [sales_room, wb_room, quarters_room]:
		rp.set_anchors_preset(PRESET_FULL_RECT)
		room_host.add_child(rp)
		_room_panels.append(rp)


# ==============================================================================
# ROOM 0: OUTSIDE SALESFLOOR (Decor Pegs + Multi-Tier Display Cases + Crowd)
# ==============================================================================
func _build_salesfloor_room() -> Control:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)

	# UPPER BAND: Parked Wagon + Streetview + Click/Place Hanging/Wall/Floor Pegs
	_sales_upper_panel = HBoxContainer.new()
	_sales_upper_panel.size_flags_vertical = SIZE_EXPAND_FILL
	_sales_upper_panel.size_flags_stretch_ratio = 1.15
	_sales_upper_panel.add_theme_constant_override("separation", 14)
	root.add_child(_sales_upper_panel)

	var stage_frame := PanelContainer.new()
	stage_frame.custom_minimum_size = Vector2(1140, 440)
	stage_frame.clip_contents = true
	_sales_upper_panel.add_child(stage_frame)

	var street_clip := Control.new()
	street_clip.set_anchors_preset(PRESET_FULL_RECT)
	street_clip.clip_contents = true
	stage_frame.add_child(street_clip)

	var loc: LocationData = CraftingDB.get_location(GameState.active_location_id)
	var streetview := LocationStreetview.new()
	streetview.position = Vector2(560, 260)
	streetview.setup(loc)
	street_clip.add_child(streetview)

	var wagon_holder := Node2D.new()
	wagon_holder.position = Vector2(460, 250)
	wagon_holder.scale = Vector2(0.95, 0.95)
	wagon_holder.z_index = 4
	var wagon := WagonVisual.new()
	wagon_holder.add_child(wagon)
	street_clip.add_child(wagon_holder)

	_shopper_layer = Node2D.new()
	_shopper_layer.z_index = 8
	street_clip.add_child(_shopper_layer)

	# Visible Hanging / Wall / Floor Decor Anchor Pegs right over the wagon & sidewalk
	var peg_overlay := Control.new()
	peg_overlay.set_anchors_preset(PRESET_FULL_RECT)
	peg_overlay.z_index = 12
	street_clip.add_child(peg_overlay)

	for a_def: Dictionary in DECOR_ANCHOR_DEFS:
		var a_id: String = String(a_def["id"])
		var btn := Button.new()
		btn.position = a_def["pos"]
		btn.custom_minimum_size = Vector2(162, 42)
		btn.pressed.connect(_on_decor_peg_clicked.bind(a_id, int(a_def["zone"])))
		peg_overlay.add_child(btn)
		_decor_peg_buttons[a_id] = btn

	# Right side of Upper Band: Decor Prop Tray + Live Tiny-Bookshop Probability Odds
	var decor_panel := PanelContainer.new()
	decor_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	_sales_upper_panel.add_child(decor_panel)

	var dm := MarginContainer.new()
	dm.add_theme_constant_override("margin_left", 14)
	dm.add_theme_constant_override("margin_right", 14)
	dm.add_theme_constant_override("margin_top", 12)
	dm.add_theme_constant_override("margin_bottom", 12)
	decor_panel.add_child(dm)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	dm.add_child(dv)

	var dhdr := Label.new()
	dhdr.text = "DEPLOYABLE DECOR (Click Prop → Click Matching Peg)"
	dhdr.add_theme_font_size_override("font_size", 17)
	dv.add_child(dhdr)

	_decor_tray_status = Label.new()
	_decor_tray_status.text = "Select a Hanging, Wall, or Floor prop below, then click a peg on the wagon."
	_decor_tray_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_decor_tray_status)

	var tray_grid := GridContainer.new()
	tray_grid.columns = 2
	tray_grid.add_theme_constant_override("h_separation", 6)
	tray_grid.add_theme_constant_override("v_separation", 6)
	for d_id in GameState.unlocked_decor_ids:
		var d: DecorItem = CraftingDB.get_decor(d_id)
		if d == null:
			continue
		var b := Button.new()
		b.text = "[%s] %s" % [ZONE_NAMES[int(d.mount_zone)], d.display_name.left(20)]
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(_on_select_decor_prop.bind(d_id))
		tray_grid.add_child(b)
	dv.add_child(tray_grid)

	var clear_btn := Button.new()
	clear_btn.text = "Hand Empty (Click any peg to remove decor)"
	clear_btn.pressed.connect(func():
		_selected_decor_id = &""
		_decor_tray_status.text = "Hand empty: click any peg on the wagon to clear it."
	)
	dv.add_child(clear_btn)

	_odds_label = RichTextLabel.new()
	_odds_label.bbcode_enabled = true
	_odds_label.size_flags_vertical = SIZE_EXPAND_FILL
	dv.add_child(_odds_label)

	# LOWER BAND: Multi-Tier Display Cases + Market Controls & Live Log
	_sales_lower_panel = HBoxContainer.new()
	_sales_lower_panel.size_flags_vertical = SIZE_EXPAND_FILL
	_sales_lower_panel.size_flags_stretch_ratio = 1.0
	_sales_lower_panel.add_theme_constant_override("separation", 14)
	root.add_child(_sales_lower_panel)

	_display_shelf = DisplayCaseScript.new()
	_display_shelf.size_flags_horizontal = SIZE_EXPAND_FILL
	_display_shelf.size_flags_stretch_ratio = 1.65
	_display_shelf.case_message.connect(_append_sales_log)
	_sales_lower_panel.add_child(_display_shelf)

	var market_panel := PanelContainer.new()
	market_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	market_panel.size_flags_stretch_ratio = 1.0
	_sales_lower_panel.add_child(market_panel)

	var mm := MarginContainer.new()
	mm.add_theme_constant_override("margin_left", 14)
	mm.add_theme_constant_override("margin_right", 14)
	mm.add_theme_constant_override("margin_top", 12)
	mm.add_theme_constant_override("margin_bottom", 12)
	market_panel.add_child(mm)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	mm.add_child(mv)

	var price_row := HBoxContainer.new()
	var plbl := Label.new()
	plbl.text = "Price:"
	price_row.add_child(plbl)
	for pair in [["0.8x", 0.8], ["1.0x", 1.0], ["1.25x", 1.25]]:
		var pb := Button.new()
		pb.text = pair[0]
		var val: float = float(pair[1])
		pb.pressed.connect(func():
			_markup_mult = val
			_append_sales_log("Price markup set to %.2fx." % _markup_mult)
		)
		price_row.add_child(pb)
	mv.add_child(price_row)

	_hype_label = Label.new()
	_hype_label.text = "Crowd Inspiration: 1.00x | Sign: CLOSED"
	mv.add_child(_hype_label)

	_req_btn = Button.new()
	_req_btn.text = "Answer Counter Bell (Quiet)"
	_req_btn.disabled = true
	_req_btn.pressed.connect(_handle_specific_request)
	mv.add_child(_req_btn)

	_sales_log = RichTextLabel.new()
	_sales_log.bbcode_enabled = true
	_sales_log.size_flags_vertical = SIZE_EXPAND_FILL
	_sales_log.text = "[i]Welcome to your Salesfloor! Stock your 3-Tier Display Case, place Hanging/Wall/Floor decor, or switch to the Interior Workbench.[/i]\n"
	mv.add_child(_sales_log)

	return root


# ==============================================================================
# ROOM 1: INTERIOR WORKBENCH & PUBLIC WINDOW (+ ↓ SCOUT STATION EXTENSION)
# ==============================================================================
func _build_workbench_room() -> Control:
	var root := Control.new()

	_wb_main_panel = VBoxContainer.new()
	_wb_main_panel.set_anchors_preset(PRESET_FULL_RECT)
	_wb_main_panel.add_theme_constant_override("separation", 12)
	root.add_child(_wb_main_panel)

	# Upper Section: BIG PUBLIC SERVICE WINDOW facing the live street!
	var window_frame := PanelContainer.new()
	window_frame.custom_minimum_size = Vector2(0, 290)
	window_frame.clip_contents = true
	_wb_main_panel.add_child(window_frame)

	var win_bg := ColorRect.new()
	win_bg.set_anchors_preset(PRESET_FULL_RECT)
	win_bg.color = Color(0.68, 0.74, 0.70, 0.85)
	window_frame.add_child(win_bg)

	var win_street := TextureRect.new()
	win_street.set_anchors_preset(PRESET_FULL_RECT)
	win_street.texture = TextureCache.load_asset_texture("res://assets/maps/ironford_streetview_bg.jpg")
	win_street.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	win_street.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	win_street.modulate = Color(0.95, 0.96, 0.92, 0.72)
	window_frame.add_child(win_street)

	_window_shopper_layer = Node2D.new()
	_window_shopper_layer.position = Vector2(0, 120)
	window_frame.add_child(_window_shopper_layer)

	var win_sill_lbl := Label.new()
	win_sill_lbl.text = "  PUBLIC SERVICE WINDOW — Watch the Street While You Tinker"
	win_sill_lbl.position = Vector2(14, 10)
	win_sill_lbl.add_theme_font_size_override("font_size", 18)
	window_frame.add_child(win_sill_lbl)

	# Live Customer Request Pop-up right inside the window!
	_window_bell_banner = PanelContainer.new()
	_window_bell_banner.position = Vector2(460, 74)
	_window_bell_banner.custom_minimum_size = Vector2(960, 130)
	_window_bell_banner.visible = false
	window_frame.add_child(_window_bell_banner)

	var b_hbox := HBoxContainer.new()
	b_hbox.add_theme_constant_override("separation", 14)
	_window_bell_banner.add_child(b_hbox)

	_window_bell_label = Label.new()
	_window_bell_label.size_flags_horizontal = SIZE_EXPAND_FILL
	_window_bell_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_hbox.add_child(_window_bell_label)

	var win_ans_btn := Button.new()
	win_ans_btn.text = "Hand Packet Out Window →"
	win_ans_btn.pressed.connect(_handle_specific_request)
	b_hbox.add_child(win_ans_btn)

	# Lower Section: Tactile Tinkering Actions + Workbench Counter + ↓ Scout Station
	var bench_split := HBoxContainer.new()
	bench_split.size_flags_vertical = SIZE_EXPAND_FILL
	bench_split.add_theme_constant_override("separation", 16)
	_wb_main_panel.add_child(bench_split)

	var wb_panel := PanelContainer.new()
	wb_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	wb_panel.size_flags_stretch_ratio = 1.6
	bench_split.add_child(wb_panel)

	var wbm := MarginContainer.new()
	wbm.add_theme_constant_override("margin_left", 16)
	wbm.add_theme_constant_override("margin_right", 16)
	wbm.add_theme_constant_override("margin_top", 12)
	wbm.add_theme_constant_override("margin_bottom", 12)
	wb_panel.add_child(wbm)

	var wb: VBoxContainer = WorkbenchScript.new()
	wbm.add_child(wb)

	# Right side of Interior Lab: Tactile Tinkering Tools & Scout Desk Drop-Down
	var tools_panel := PanelContainer.new()
	tools_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	tools_panel.size_flags_stretch_ratio = 1.0
	bench_split.add_child(tools_panel)

	var tm := MarginContainer.new()
	tm.add_theme_constant_override("margin_left", 16)
	tm.add_theme_constant_override("margin_right", 16)
	tm.add_theme_constant_override("margin_top", 14)
	tm.add_theme_constant_override("margin_bottom", 14)
	tools_panel.add_child(tm)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 12)
	tm.add_child(tv)

	var thdr := Label.new()
	thdr.text = "TACTILE TINKERING BENCH"
	thdr.add_theme_font_size_override("font_size", 20)
	tv.add_child(thdr)

	_tinker_status_label = Label.new()
	_tinker_status_label.text = "Tap, snip, glue, or cast to prep materials, or drop down [↓] to your Scout Harness Station."
	_tinker_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(_tinker_status_label)

	var act_grid := GridContainer.new()
	act_grid.columns = 2
	act_grid.add_theme_constant_override("h_separation", 8)
	act_grid.add_theme_constant_override("v_separation", 8)
	for act_pair in [
		["Tap & Tune (Wire)", "Tapped brass coil cleanly!"],
		["Snip Collage", "Clipped crisp magazine pattern!"],
		["Glue & Tape", "Sealed wrapper seams with masking tape!"],
		["Cast Vessel", "Shaped fresh container mold (Bowl/Jar/Can)!"],
	]:
		var ab := Button.new()
		ab.text = act_pair[0]
		ab.custom_minimum_size = Vector2(0, 48)
		ab.size_flags_horizontal = SIZE_EXPAND_FILL
		var feedback: String = act_pair[1]
		ab.pressed.connect(func(): _tinker_status_label.text = feedback)
		act_grid.add_child(ab)
	tv.add_child(act_grid)

	var scout_drop_btn := Button.new()
	scout_drop_btn.text = "↓ Drop Down to Scout Station (Potion-Craft Void Map)"
	scout_drop_btn.custom_minimum_size = Vector2(0, 58)
	scout_drop_btn.pressed.connect(func(): _set_vertical_extension(true))
	tv.add_child(scout_drop_btn)

	# DOWN SUB-VIEW HOST: Embedded Scout Station (Potion-Craft Harness Map)
	_wb_scout_host = VBoxContainer.new()
	_wb_scout_host.set_anchors_preset(PRESET_FULL_RECT)
	_wb_scout_host.visible = false
	root.add_child(_wb_scout_host)

	var scout_top_bar := HBoxContainer.new()
	var climb_btn := Button.new()
	climb_btn.text = "↑ Climb Back Up to Interior Workbench & Window"
	climb_btn.custom_minimum_size = Vector2(420, 42)
	climb_btn.pressed.connect(func(): _set_vertical_extension(false))
	scout_top_bar.add_child(climb_btn)
	_wb_scout_host.add_child(scout_top_bar)

	return root


# ==============================================================================
# ROOM 2: LIVING QUARTERS (Radio, Almanac Desk, Scout Perch, Horse & Bunk)
# ==============================================================================
func _build_living_quarters_room() -> Control:
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)

	# Left Half: Crystal Radio Shelf + Theme/Paint Customization + Bunk (End Day)
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	split.add_child(left_panel)

	var lm := MarginContainer.new()
	lm.add_theme_constant_override("margin_left", 22)
	lm.add_theme_constant_override("margin_right", 22)
	lm.add_theme_constant_override("margin_top", 18)
	lm.add_theme_constant_override("margin_bottom", 18)
	left_panel.add_child(lm)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 14)
	lm.add_child(lv)

	var lhdr := Label.new()
	lhdr.text = "LIVING QUARTERS — CRYSTAL RADIO & BUNK"
	lhdr.add_theme_font_size_override("font_size", 22)
	lv.add_child(lhdr)

	var radio: PanelContainer = RadioScript.new()
	lv.add_child(radio)

	var theme_lbl := Label.new()
	theme_lbl.text = "Almanac Drafting Paper & Ink Theme:"
	lv.add_child(theme_lbl)
	var theme_row := HBoxContainer.new()
	for preset in THEME_PRESETS:
		var tb := Button.new()
		tb.text = preset["name"]
		tb.pressed.connect(func():
			GameState.theme_paper_color = preset["paper"]
			GameState.theme_ink_color = preset["ink"]
			EventBus.theme_colors_updated.emit()
		)
		theme_row.add_child(tb)
	lv.add_child(theme_row)

	var spacer := Control.new()
	spacer.size_flags_vertical = SIZE_EXPAND_FILL
	lv.add_child(spacer)

	var end_day_btn := Button.new()
	end_day_btn.text = "Turn In for the Night — End Day → Ledger & Autosave"
	end_day_btn.custom_minimum_size = Vector2(0, 58)
	end_day_btn.pressed.connect(func(): GameState.set_phase(GameState.Phase.LEDGER))
	lv.add_child(end_day_btn)

	# Right Half: Scout Perch + Horse Diagnostics + Almanac Desk
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	split.add_child(right_panel)

	var rm := MarginContainer.new()
	rm.add_theme_constant_override("margin_left", 22)
	rm.add_theme_constant_override("margin_right", 22)
	rm.add_theme_constant_override("margin_top", 18)
	rm.add_theme_constant_override("margin_bottom", 18)
	right_panel.add_child(rm)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 14)
	rm.add_child(rv)

	var rhdr := Label.new()
	rhdr.text = "SCOUT PERCH & ROBOTIC HORSE BAY"
	rhdr.add_theme_font_size_override("font_size", 22)
	rv.add_child(rhdr)

	var scout_row := HBoxContainer.new()
	var slbl := Label.new()
	slbl.text = "Active Scout:"
	scout_row.add_child(slbl)
	var scout_opt := OptionButton.new()
	var scouts := ["Crow", "Opossum", "Ferret", "Giant Spider"]
	for s_name in scouts:
		scout_opt.add_item(s_name)
	scout_opt.selected = maxi(0, scouts.find(GameState.selected_scout))
	scout_opt.item_selected.connect(func(idx: int):
		GameState.selected_scout = scouts[idx]
		EventBus.inventory_changed.emit()
	)
	scout_row.add_child(scout_opt)

	var arach_btn := CheckButton.new()
	arach_btn.text = "Arachnophobia Mode"
	arach_btn.button_pressed = GameState.arachnophobia_mode
	arach_btn.toggled.connect(func(p: bool):
		GameState.arachnophobia_mode = p
		EventBus.inventory_changed.emit()
	)
	scout_row.add_child(arach_btn)
	rv.add_child(scout_row)

	var quirk_console: Control = QuirkScript.new()
	rv.add_child(quirk_console)

	return split


# ==============================================================================
# NAVIGATION (LEFT/RIGHT ROOMS + UP/DOWN VERTICAL EXTENSIONS)
# ==============================================================================
func _switch_room(next_room: RoomView) -> void:
	_active_room = next_room
	for i in range(_room_panels.size()):
		_room_panels[i].visible = (i == int(_active_room))
	for i in range(_room_tab_btns.size()):
		_room_tab_btns[i].disabled = (i == int(_active_room))
	_sync_vertical_extension_ui()


func _toggle_vertical_extension() -> void:
	if _active_room == RoomView.SALESFLOOR:
		_set_vertical_extension(not _salesfloor_lower_focus)
	elif _active_room == RoomView.WORKBENCH:
		_set_vertical_extension(not _workbench_scout_open)


func _set_vertical_extension(down_active: bool) -> void:
	if _active_room == RoomView.SALESFLOOR:
		_salesfloor_lower_focus = down_active
	elif _active_room == RoomView.WORKBENCH:
		_workbench_scout_open = down_active
		if _workbench_scout_open and _scout_instance == null:
			_scout_instance = ScavengeScene.instantiate()
			_scout_instance.size_flags_vertical = SIZE_EXPAND_FILL
			_wb_scout_host.add_child(_scout_instance)
		elif not _workbench_scout_open and _scout_instance != null:
			_scout_instance.queue_free()
			_scout_instance = null
	_sync_vertical_extension_ui()


func _sync_vertical_extension_ui() -> void:
	if _active_room == RoomView.SALESFLOOR:
		_sales_upper_panel.visible = not _salesfloor_lower_focus
		_vert_toggle_btn.disabled = false
		_vert_toggle_btn.text = "↑ Back to Wagon & Decor Pegs" if _salesfloor_lower_focus else "↓ Expand Display Cases"
	elif _active_room == RoomView.WORKBENCH:
		_wb_main_panel.visible = not _workbench_scout_open
		_wb_scout_host.visible = _workbench_scout_open
		_vert_toggle_btn.disabled = false
		_vert_toggle_btn.text = "↑ Up to Workbench & Window" if _workbench_scout_open else "↓ Down to Scout Station"
	else:
		_vert_toggle_btn.disabled = true
		_vert_toggle_btn.text = "Living Quarters (Single Level)"


# ==============================================================================
# SPATIAL DECOR PLACEMENT (HANGING / WALL / FLOOR PEGS) & LIVE ODDS
# ==============================================================================
func _on_select_decor_prop(d_id: StringName) -> void:
	_selected_decor_id = d_id
	var d: DecorItem = CraftingDB.get_decor(d_id)
	if d != null:
		_decor_tray_status.text = "Holding [%s] %s — click a %s peg on the wagon!" % [
			ZONE_NAMES[int(d.mount_zone)], d.display_name, ZONE_NAMES[int(d.mount_zone)]
		]


func _on_decor_peg_clicked(anchor_id: String, peg_zone: int) -> void:
	if _selected_decor_id == &"":
		GameState.set_decor_mount(anchor_id, &"")
		_append_sales_log("Cleared decor from %s." % anchor_id)
		return
	var d: DecorItem = CraftingDB.get_decor(_selected_decor_id)
	if d == null:
		return
	if int(d.mount_zone) != peg_zone:
		_decor_tray_status.text = "%s belongs on a %s peg (not %s)!" % [
			d.display_name, ZONE_NAMES[int(d.mount_zone)], ZONE_NAMES[peg_zone]
		]
		return
	GameState.set_decor_mount(anchor_id, _selected_decor_id)
	_append_sales_log("Mounted %s on %s!" % [d.display_name, anchor_id])


func _refresh_decor_pegs() -> void:
	for a_def: Dictionary in DECOR_ANCHOR_DEFS:
		var a_id: String = String(a_def["id"])
		if not _decor_peg_buttons.has(a_id):
			continue
		var btn: Button = _decor_peg_buttons[a_id]
		var mounted_id: StringName = StringName(GameState.decor_mounts.get(a_id, &""))
		if mounted_id == &"":
			btn.text = "[%s] + Place" % String(a_def["label"])
		else:
			var d: DecorItem = CraftingDB.get_decor(mounted_id)
			btn.text = "%s: %s" % [String(a_def["label"]), (d.display_name.left(12) if d != null else String(mounted_id))]


func _refresh_odds_readout() -> void:
	if _odds_label == null:
		return
	var loc: LocationData = CraftingDB.get_location(GameState.active_location_id)
	var traffic_pct: int = roundi(GameState.get_total_foot_traffic_bonus() * 100.0)
	var lines := PackedStringArray(["[b]LIVE SALESFLOOR ODDS[/b] (Foot Traffic: +%d%%)" % traffic_pct])
	for g in range(GENRE_NAMES.size()):
		var loc_m: float = float(loc.genre_demand.get(g, 1.0)) if loc != null else 1.0
		var dec_m: float = GameState.get_decor_genre_multiplier(g)
		var est_pct: int = clampi(roundi(32.0 * loc_m * dec_m), 10, 95)
		lines.append("• %s: [b]%d%%[/b] (Decor %.2fx)" % [GENRE_NAMES[g], est_pct, dec_m])
	_odds_label.text = "\n".join(lines)


# ==============================================================================
# LIVE MARKET SIMULATION (VISIBLE ON SALESFLOOR & THROUGH WORKBENCH WINDOW)
# ==============================================================================
func _toggle_market_shift() -> void:
	if _shift_active:
		_end_market_shift()
		return
	_shift_active = true
	_shift_timer = SHIFT_DURATION
	_crowd_inspiration = 1.0
	_open_sign_btn.text = "Close Shop Early"
	_spawn_shoppers(5)
	_trigger_bell_if_available()
	_append_sales_log("[b]Sign flipped OPEN![/b] Townies are browsing your Display Cases (watch from the Salesfloor or Workbench Window)!")


func _end_market_shift() -> void:
	_shift_active = false
	_open_sign_btn.text = "Flip Sign: OPEN Shop"
	for s in _shoppers:
		if is_instance_valid(s["node"]):
			s["node"].queue_free()
		if is_instance_valid(s["win_node"]):
			s["win_node"].queue_free()
	_shoppers.clear()
	_window_bell_banner.visible = false
	_hype_label.text = "Crowd Inspiration: %.2fx | Sign: CLOSED" % _crowd_inspiration
	_append_sales_log("Market wave wrapped up. Restock Display Cases, craft more, or head to Living Quarters to End Day.")


func _spawn_shoppers(count: int) -> void:
	for i in range(count):
		var rig := PaperDollRig.new()
		rig.position = Vector2(140.0 + float(i) * 185.0, 380.0 + float(i % 2) * 18.0)
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([Vector2(-15, 0), Vector2(15, 0), Vector2(12, -62), Vector2(-12, -62)])
		poly.color = Color(0.24 + 0.1 * float(i % 3), 0.27, 0.24, 1.0)
		rig.add_child(poly)
		_shopper_layer.add_child(rig)

		# Mirror silhouette passing outside the Interior Workbench's Public Window!
		var win_rig := PaperDollRig.new()
		win_rig.position = Vector2(200.0 + float(i) * 310.0, 145.0)
		var w_poly := Polygon2D.new()
		w_poly.polygon = PackedVector2Array([Vector2(-24, 0), Vector2(24, 0), Vector2(18, -90), Vector2(-18, -90)])
		w_poly.color = poly.color
		win_rig.add_child(w_poly)
		_window_shopper_layer.add_child(win_rig)

		_shoppers.append({
			"node": rig,
			"win_node": win_rig,
			"dir": 1.0 if i % 2 == 0 else -1.0,
			"browse_cd": 1.8 + float(i) * 0.9,
		})


func _process(delta: float) -> void:
	if not _shift_active:
		return
	_shift_timer -= delta
	if _hype_timer > 0.0:
		_hype_timer = maxf(0.0, _hype_timer - delta)
		if _hype_timer <= 0.0:
			_crowd_inspiration = 1.0

	var hype_tag := " (HYPE %.0fs!)" % _hype_timer if _hype_timer > 0.0 else ""
	_hype_label.text = "Crowd Inspiration: %.2fx%s | Shift: %.0fs" % [_crowd_inspiration, hype_tag, maxf(0.0, _shift_timer)]

	for s in _shoppers:
		var rig: Node2D = s["node"]
		var win_rig: Node2D = s["win_node"]
		var dx: float = float(s["dir"]) * 44.0 * delta
		rig.position.x += dx
		win_rig.position.x += dx * 1.4
		if rig.position.x > 1020.0:
			s["dir"] = -1.0
		elif rig.position.x < 100.0:
			s["dir"] = 1.0

		s["browse_cd"] = float(s["browse_cd"]) - delta
		if float(s["browse_cd"]) <= 0.0:
			s["browse_cd"] = randf_range(3.2, 5.2)
			_attempt_shopper_buy()

	if _shift_timer <= 0.0:
		_end_market_shift()


func _attempt_shopper_buy() -> void:
	var candidates: Array[Dictionary] = GameState.get_all_active_shelf_entries()
	if candidates.is_empty():
		return
	var pick: Dictionary = candidates[randi() % candidates.size()]
	var bp_id: StringName = pick["bp_id"]
	var bp: Blueprint = CraftingDB.get_blueprint(bp_id)
	if bp == null:
		return

	var loc: LocationData = CraftingDB.get_location(GameState.active_location_id)
	var loc_mult: float = float(loc.genre_demand.get(bp.genre, 1.0)) if loc != null else 1.0
	var decor_mult: float = GameState.get_decor_genre_multiplier(bp.genre)
	var case_bonus: float = float(pick.get("appeal_bonus", 0.0))
	var price_factor: float = 1.15 if _markup_mult <= 0.85 else (0.78 if _markup_mult >= 1.2 else 1.0)
	var buy_chance: float = clampf(0.34 * loc_mult * decor_mult * (1.0 + case_bonus) * price_factor * _crowd_inspiration + GameState.get_total_foot_traffic_bonus(), 0.1, 0.95)

	if randf() <= buy_chance:
		var final_price: int = roundi(float(bp.base_price) * _markup_mult * decor_mult)
		GameState.add_crafted_item(bp_id, -1)
		GameState.stamps_cents += final_price
		GameState.today_sales_cents += final_price
		GameState.today_items_sold += 1
		GameState.ironford_trust += 1
		if GameState.get_crafted_count(bp_id) <= 0:
			GameState.set_display_case_slot(String(pick["case_id"]), int(pick["slot_idx"]), &"")
		EventBus.item_sold.emit(bp_id, final_price)
		_append_sales_log("[b]Browser[/b] bought [b]%s[/b] (%s) for %s." % [
			bp.display_name, GameState.get_packet_shape(bp_id), GameState.format_stamps(final_price)
		])


func _trigger_bell_if_available() -> void:
	if _request_idx >= SPECIFIC_REQUESTS.size():
		_req_btn.disabled = true
		_window_bell_banner.visible = false
		return
	_pending_request = SPECIFIC_REQUESTS[_request_idx]
	_req_btn.disabled = false
	_req_btn.text = "Bell Ringing! (%s)" % _pending_request["npc"]
	_window_bell_label.text = "[Public Window] %s: %s" % [_pending_request["npc"], _pending_request["prompt"]]
	_window_bell_banner.visible = true
	_append_sales_log("[b][Counter Bell][/b] %s: %s" % [_pending_request["npc"], _pending_request["prompt"]])


func _handle_specific_request() -> void:
	if _pending_request.is_empty():
		return
	var entries: Array[Dictionary] = GameState.get_all_active_shelf_entries()
	for pick in entries:
		var bp_id: StringName = pick["bp_id"]
		var bp: Blueprint = CraftingDB.get_blueprint(bp_id)
		if bp == null:
			continue
		var eval_res: Dictionary = RecSolverScript.evaluate_pitch(null, bp, _pending_request)
		if int(eval_res.get("outcome", 0)) != RecSolverScript.Outcome.REJECTED:
			var total_cents: int = bp.base_price + int(_pending_request["bonus_cents"])
			GameState.add_crafted_item(bp_id, -1)
			GameState.stamps_cents += total_cents
			GameState.today_sales_cents += total_cents
			GameState.today_items_sold += 1
			GameState.ironford_trust += 3
			GameState.people_vs_money_score += 2
			if GameState.get_crafted_count(bp_id) <= 0:
				GameState.set_display_case_slot(String(pick["case_id"]), int(pick["slot_idx"]), &"")
			EventBus.item_sold.emit(bp_id, total_cents)
			_crowd_inspiration = minf(1.8, _crowd_inspiration + 0.40)
			_hype_timer = 25.0
			_append_sales_log("Fulfilled with [b]%s[/b]! Earned %s & triggered 25s Crowd Hype!" % [bp.display_name, GameState.format_stamps(total_cents)])
			_request_idx += 1
			_pending_request = {}
			_req_btn.disabled = true
			_req_btn.text = "Answer Counter Bell (Quiet)"
			_window_bell_banner.visible = false
			return
	_append_sales_log("No matching Red-Free packet stocked on your Display Cases yet! Craft one at the Workbench.")


func _append_sales_log(msg: String) -> void:
	if _sales_log != null:
		_sales_log.append_text(msg + "\n")
