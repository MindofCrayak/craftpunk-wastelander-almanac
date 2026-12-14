extends Control
## Daytime Fold-Out Storefront Phase (Tiny Bookshop loop, player-paced).
## Simultaneous 6-8 FPS paper-doll buyers browse shelves; Special Requests inspire the buyer & crowd!

const DebugOverlayScript: GDScript = preload("res://src/ui/storefront_debug_overlay.gd")
const OwlParserScript: GDScript = preload("res://src/components/owl_dialogue_parser.gd")
const RecSolverScript: GDScript = preload("res://src/components/recommendation_solver.gd")

const DEAD_MANS_PARCELS: Array[Dictionary] = [
	{
		"id": "dmr_01_barb",
		"recipient": "Barb Lindholm (Gate Weigh-Master)",
		"req_bp": &"glow_patch",
		"summary": "Overdue Glow-Patch Nightlight for Barb's drafty scale booth.",
		"honor_label": "Honor Paid Slip (0¢ — Waives Gate Fee + 2 Subs)",
		"charge_label": "Collect Postage (110¢ — Cash Now)",
		"charge_cents": 110,
		"owl_honor": "Barb keeps Vance's < Tonnage/Lies > on carbon paper. Worth ten times a nightlight.",
		"owl_charge": "She paid without blinking, though we still pay full < Tariff/Toll > at her gate."
	},
	{
		"id": "dmr_02_hector",
		"recipient": "Hector Morales (Union Machinist)",
		"req_bp": &"dewaltz",
		"summary": "Trade-grade balancer for an apprentice's brass prosthetic knee.",
		"honor_label": "Donate on Agent's Tab (0¢ — Co-op Trust + 3 Subs)",
		"charge_label": "Bill Union Tin Jar (130¢ — Cash Now)",
		"charge_cents": 130,
		"owl_honor": "Hector showed your Scout how to < Weave/Quarter > rusted alleys!",
		"owl_charge": "Coin in the pouch, frost in the < Workshop/Union >."
	},
	{
		"id": "dmr_03_nadia",
		"recipient": "Nadia Okafor (Okafor Precision)",
		"req_bp": &"walkie_stalkie",
		"summary": "Calibration relay reserved for Nadia's automated stamp-lathe.",
		"honor_label": "Deliver on Old Terms (0¢ — Fair Truce + 3 Subs)",
		"charge_label": "Add Late Freight Fee (180¢ — Cash Now)",
		"charge_cents": 180,
		"owl_honor": "Sharp engineer. She didn't leave Hector out of < Malice/Greed >.",
		"owl_charge": "Ha! She actually admired the nerve."
	},
	{
		"id": "dmr_04_benny",
		"recipient": "Old Benny (Boiler-Casing Shack)",
		"req_bp": &"glow_patch",
		"summary": "Clean lantern patch promised free after zinc-lung cost Benny his berth.",
		"honor_label": "Leave Packet Free (0¢ — Unfogs Drydock Press Lead)",
		"charge_label": "Demand Scrap Collateral (95¢ + 2 Aluminum)",
		"charge_cents": 95,
		"owl_honor": "He mapped the drained < Torpedo/Drydock > culvert! There's a Printing Press down there!",
		"owl_charge": "Taking kettle tin from a man coughing < Zinc/Soot >. Efficient."
	}
]

var _log_label: RichTextLabel
var _shelf_buttons: Array[Button] = []
var _open_btn: Button
var _req_btn: Button
var _dmr_btn: Button
var _dmr_modal: PanelContainer
var _dmr_list: VBoxContainer
var _civic_box: VBoxContainer
var _debug_overlay: CanvasLayer
var _hype_label: Label
var _markup_mult: float = 1.0
var _shift_active: bool = false
var _shift_timer: float = 0.0
var _crowd_inspiration: float = 1.0
var _hype_timer: float = 0.0
var _bullet_time_scale: float = 1.0
var _request_idx: int = 0
var _pending_request: Dictionary = {}

## Simultaneous strolling paper-doll shoppers
var _shopper_layer: Node2D
var _shoppers: Array[Dictionary] = []

const SHIFT_DURATION := 18.0
const SPECIFIC_REQUESTS: Array[Dictionary] = [
	{
		"npc": "Hector Morales (Union Machinist)",
		"prompt": "\"Got a shift crew dropping tools off the gantry. Need something Trade-grade—and strictly Red-Free Bronsonite.\"",
		"desired_genre": Blueprint.Genre.TRADE,
		"wanted_genre": Blueprint.Genre.TRADE,
		"red_free_strict": true,
		"required_tags": [],
		"bonus_tags": ["durable", "kinetic"],
		"bonus_cents": 20,
	},
	{
		"npc": "Barb Lindholm (Gate Weigh-Master)",
		"prompt": "\"Night shift's freezing by the scales. Got any cozy Domestic Manifestation Packet to warm the booth?\"",
		"desired_genre": Blueprint.Genre.DOMESTIC,
		"wanted_genre": Blueprint.Genre.DOMESTIC,
		"red_free_strict": false,
		"required_tags": [],
		"bonus_tags": ["warm", "lantern"],
		"bonus_cents": 15,
	},
]


func _ready() -> void:
	_build_ui()
	_refresh_shelves()
	EventBus.shelf_updated.connect(_refresh_shelves)
	EventBus.inventory_changed.connect(_refresh_shelves)


func _build_ui() -> void:
	var loc: LocationData = CraftingDB.get_location(GameState.active_location_id)

	# Clipped Streetview Viewport on the left so panning/NPCs never bleed into the right-hand menu
	var street_clip := Control.new()
	street_clip.position = Vector2(20, 64)
	street_clip.size = Vector2(1020, 960)
	street_clip.clip_contents = true
	add_child(street_clip)

	# 4-Layer Pannable & Searchable Location Streetview behind the wagon
	var streetview := LocationStreetview.new()
	streetview.position = Vector2(510, 360)
	streetview.setup(loc)
	streetview.clue_inspected.connect(func(source_name: String, clue_text: String):
		if _log_label != null:
			_log_label.append_text("\n[b]%s[/b]: %s\n" % [source_name, clue_text])
	)
	street_clip.add_child(streetview)

	var wagon_holder := Node2D.new()
	wagon_holder.position = Vector2(510, 520)
	wagon_holder.scale = Vector2(1.18, 1.18)
	wagon_holder.z_index = 5
	var wagon := WagonVisual.new()
	var wagon_mat := ShaderMaterial.new()
	wagon_mat.shader = load("res://src/shaders/cutout_material.gdshader")
	wagon_mat.set_shader_parameter("glossiness", 0.65)
	wagon.material = wagon_mat
	wagon_holder.add_child(wagon)
	street_clip.add_child(wagon_holder)

	# Paper-doll Owl perched on the wagon roof (6-8 FPS stepped animation)
	var owl_rig := PaperDollRig.new()
	owl_rig.position = Vector2(-175, -110)
	var owl_tex: Texture2D = TextureCache.load_asset_texture("res://assets/cutouts/mechanical_owl.png")
	if owl_tex != null:
		var owl_spr := Sprite2D.new()
		owl_spr.texture = owl_tex
		owl_spr.scale = Vector2(0.08, 0.08)
		owl_spr.position = Vector2(0, -24)
		owl_rig.add_child(owl_spr)
	else:
		var owl_body := Polygon2D.new()
		owl_body.polygon = PackedVector2Array([Vector2(-16, 0), Vector2(16, 0), Vector2(12, -34), Vector2(-12, -34)])
		owl_body.color = Color(0.28, 0.25, 0.22, 1.0)
		owl_rig.add_child(owl_body)
	wagon_holder.add_child(owl_rig)

	# Foreground strolling customer layer
	_shopper_layer = Node2D.new()
	_shopper_layer.z_index = 8
	street_clip.add_child(_shopper_layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(1060, 70)
	panel.custom_minimum_size = Vector2(810, 940)
	panel.z_index = 20
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	_debug_overlay = DebugOverlayScript.new()
	_debug_overlay.call("set_telemetry_provider", func():
		return {"hype_timer": _hype_timer, "markup": _markup_mult, "dilation": _bullet_time_scale}
	)
	add_child(_debug_overlay)

	var title := Label.new()
	title.text = "FOLD-OUT STOREFRONT — %s" % (loc.display_name if loc != null else "Ironford")
	title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = SIZE_EXPAND_FILL
	vbox.add_child(tabs)

	var shop_vbox := VBoxContainer.new()
	shop_vbox.name = "Market Counter"
	shop_vbox.add_theme_constant_override("separation", 10)
	tabs.add_child(shop_vbox)

	var WorkbenchPanelScript: GDScript = preload("res://src/components/workbench_panel.gd")
	var wb: VBoxContainer = WorkbenchPanelScript.new()
	wb.name = "Counter Workbench"
	tabs.add_child(wb)

	var civic_scroll := ScrollContainer.new()
	civic_scroll.name = "Civic & Orders"
	_civic_box = VBoxContainer.new()
	_civic_box.size_flags_horizontal = SIZE_EXPAND_FILL
	_civic_box.add_theme_constant_override("separation", 12)
	civic_scroll.add_child(_civic_box)
	tabs.add_child(civic_scroll)
	_refresh_civic_projects()
	PinboardTracker.pinboard_updated.connect(_refresh_civic_projects)

	# Markup & Open Sign Controls
	var price_row := HBoxContainer.new()
	price_row.add_theme_constant_override("separation", 10)
	var price_lbl := Label.new()
	price_lbl.text = "Price Markup:"
	price_row.add_child(price_lbl)
	for pair in [["0.8x Neighborly", 0.8], ["1.0x Fair", 1.0], ["1.25x Steep", 1.25]]:
		var b := Button.new()
		b.text = pair[0]
		var val: float = float(pair[1])
		b.pressed.connect(func():
			_markup_mult = val
			_log_label.append_text("[i]Markup set to %.2fx.[/i]\n" % _markup_mult)
		)
		price_row.add_child(b)
	shop_vbox.add_child(price_row)

	var shelf_lbl := Label.new()
	shelf_lbl.text = "6 Physical Shelf Slots (Click slot to cycle/stock crafted Packets):"
	shop_vbox.add_child(shelf_lbl)

	var shelf_grid := GridContainer.new()
	shelf_grid.columns = 3
	shelf_grid.add_theme_constant_override("h_separation", 8)
	shelf_grid.add_theme_constant_override("v_separation", 8)
	shop_vbox.add_child(shelf_grid)

	for i in range(GameState.MAX_SHELF_SLOTS):
		var s_btn := Button.new()
		s_btn.custom_minimum_size = Vector2(235, 48)
		s_btn.pressed.connect(_on_shelf_clicked.bind(i))
		shelf_grid.add_child(s_btn)
		_shelf_buttons.append(s_btn)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	_open_btn = Button.new()
	_open_btn.text = "Flip Sign: OPEN Market Shift"
	_open_btn.custom_minimum_size = Vector2(220, 48)
	_open_btn.pressed.connect(_toggle_market_shift)
	_req_btn = Button.new()
	_req_btn.text = "Answer Counter Bell"
	_req_btn.disabled = true
	_req_btn.mouse_entered.connect(func():
		if not _req_btn.disabled:
			_bullet_time_scale = 0.25
	)
	_req_btn.mouse_exited.connect(func(): _bullet_time_scale = 1.0)
	_req_btn.pressed.connect(_handle_specific_request)
	_dmr_btn = Button.new()
	_dmr_btn.text = "Dead Man's Route (%d)" % _count_remaining_dmr()
	_dmr_btn.pressed.connect(_open_dmr_modal)
	action_row.add_child(_open_btn)
	action_row.add_child(_req_btn)
	action_row.add_child(_dmr_btn)
	shop_vbox.add_child(action_row)

	_hype_label = Label.new()
	_hype_label.text = "Crowd Inspiration: 1.00x  |  Sign: CLOSED"
	shop_vbox.add_child(_hype_label)

	_log_label = RichTextLabel.new()
	_log_label.bbcode_enabled = true
	_log_label.size_flags_vertical = SIZE_EXPAND_FILL
	_log_label.text = "[i]Stall unfolded. Stock shelves, pan the streetview for clues, or flip OPEN when ready![/i]\n"
	shop_vbox.add_child(_log_label)

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 10)
	var decorate_btn := Button.new()
	decorate_btn.text = "← Adjust Decor"
	decorate_btn.pressed.connect(func(): GameState.set_phase(GameState.Phase.DECORATE))
	var rescue_btn := Button.new()
	rescue_btn.text = "Sell Raw Green Bronsonite (10¢)"
	rescue_btn.pressed.connect(_sell_raw_bronsonite)
	var end_day_btn := Button.new()
	end_day_btn.text = "End Day -> Ledger"
	end_day_btn.pressed.connect(func(): GameState.set_phase(GameState.Phase.LEDGER))
	bottom_row.add_child(decorate_btn)
	bottom_row.add_child(rescue_btn)
	bottom_row.add_child(end_day_btn)
	vbox.add_child(bottom_row)

	# Dead Man's Route Modal
	_dmr_modal = PanelContainer.new()
	_dmr_modal.set_anchors_preset(PRESET_CENTER)
	_dmr_modal.custom_minimum_size = Vector2(820, 560)
	_dmr_modal.position = Vector2(-410, -280)
	_dmr_modal.z_index = 30
	_dmr_modal.visible = false
	add_child(_dmr_modal)

	var dm := MarginContainer.new()
	dm.add_theme_constant_override("margin_left", 24)
	dm.add_theme_constant_override("margin_right", 24)
	dm.add_theme_constant_override("margin_top", 20)
	dm.add_theme_constant_override("margin_bottom", 20)
	_dmr_modal.add_child(dm)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 12)
	dm.add_child(dv)

	var dmr_title := Label.new()
	dmr_title.text = "DEAD MAN'S ROUTE — 4 OVERDUE PREDECESSOR PARCELS"
	dmr_title.add_theme_font_size_override("font_size", 22)
	dv.add_child(dmr_title)

	_dmr_list = VBoxContainer.new()
	_dmr_list.add_theme_constant_override("separation", 10)
	_dmr_list.size_flags_vertical = SIZE_EXPAND_FILL
	dv.add_child(_dmr_list)

	var close_dmr := Button.new()
	close_dmr.text = "Close Route Ledger"
	close_dmr.pressed.connect(func(): _dmr_modal.visible = false)
	dv.add_child(close_dmr)


func _toggle_market_shift() -> void:
	if _shift_active:
		_end_market_shift()
		return
	_shift_active = true
	_shift_timer = SHIFT_DURATION
	_crowd_inspiration = 1.0
	_open_btn.text = "Wrap Up Shift Early"
	_spawn_shoppers(5)
	_trigger_bell_if_available()
	_log_label.append_text("\n[b]Sign flipped to OPEN![/b] Locals are browsing the street...\n")


func _end_market_shift() -> void:
	_shift_active = false
	_open_btn.text = "Flip Sign: OPEN Another Wave"
	for s in _shoppers:
		if is_instance_valid(s["node"]):
			s["node"].queue_free()
	_shoppers.clear()
	_hype_label.text = "Crowd Inspiration: %.2fx  |  Shift Wrapped" % _crowd_inspiration
	_log_label.append_text("[i]Market wave wrapped up. You can craft more, run another wave, or End Day.[/i]\n")


func _spawn_shoppers(count: int) -> void:
	for i in range(count):
		var rig := PaperDollRig.new()
		var start_x: float = 120.0 + float(i) * 165.0
		rig.position = Vector2(start_x, 700.0 + float(i % 2) * 26.0)
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([Vector2(-18, 0), Vector2(18, 0), Vector2(14, -74), Vector2(-14, -74)])
		poly.color = Color(0.22 + 0.1 * float(i % 3), 0.26, 0.24, 1.0)
		rig.add_child(poly)
		_shopper_layer.add_child(rig)
		_shoppers.append({
			"node": rig,
			"dir": 1.0 if i % 2 == 0 else -1.0,
			"browse_cd": 1.5 + float(i) * 0.9,
			"inspired": false,
		})


func _process(delta: float) -> void:
	if not _shift_active:
		return
	var sim_delta: float = delta * _bullet_time_scale
	_shift_timer -= sim_delta
	if _hype_timer > 0.0:
		_hype_timer = maxf(0.0, _hype_timer - sim_delta)
		if _hype_timer <= 0.0:
			_crowd_inspiration = 1.0

	var hype_tag := " (HYPE %.0fs!)" % _hype_timer if _hype_timer > 0.0 else ""
	_hype_label.text = "Crowd Inspiration: %.2fx%s  |  Shift: %.0fs remaining" % [_crowd_inspiration, hype_tag, maxf(0.0, _shift_timer)]

	for s in _shoppers:
		var rig: Node2D = s["node"]
		rig.position.x += float(s["dir"]) * 44.0 * sim_delta
		if rig.position.x > 920.0:
			s["dir"] = -1.0
		elif rig.position.x < 140.0:
			s["dir"] = 1.0

		s["browse_cd"] = float(s["browse_cd"]) - sim_delta
		if float(s["browse_cd"]) <= 0.0:
			s["browse_cd"] = randf_range(3.2, 5.5)
			_attempt_shopper_buy(s)

	if _shift_timer <= 0.0:
		_end_market_shift()


func _attempt_shopper_buy(shopper: Dictionary) -> void:
	var loc: LocationData = CraftingDB.get_location(GameState.active_location_id)
	var candidates: Array[int] = []
	for i in range(GameState.MAX_SHELF_SLOTS):
		var bp_id: StringName = GameState.shelf_slots[i]
		if bp_id != &"" and GameState.get_crafted_count(bp_id) > 0:
			candidates.append(i)
	if candidates.is_empty():
		return

	var slot_idx: int = candidates[randi() % candidates.size()]
	var bp_id: StringName = GameState.shelf_slots[slot_idx]
	var bp: Blueprint = CraftingDB.get_blueprint(bp_id)
	if bp == null:
		return

	var loc_mult: float = float(loc.genre_demand.get(bp.genre, 1.0)) if loc != null else 1.0
	var decor_mult: float = GameState.get_decor_genre_multiplier(bp.genre)
	var price_factor: float = 1.15 if _markup_mult <= 0.85 else (0.78 if _markup_mult >= 1.2 else 1.0)
	var buy_chance: float = clampf(0.32 * loc_mult * decor_mult * price_factor * _crowd_inspiration + GameState.get_total_foot_traffic_bonus(), 0.1, 0.95)

	if randf() <= buy_chance:
		var final_price: int = roundi(float(bp.base_price) * _markup_mult * decor_mult)
		GameState.add_crafted_item(bp_id, -1)
		GameState.stamps_cents += final_price
		GameState.today_sales_cents += final_price
		GameState.today_items_sold += 1
		GameState.ironford_trust += 1
		if _markup_mult <= 0.85:
			GameState.people_vs_money_score += 1
		elif _markup_mult >= 1.2:
			GameState.people_vs_money_score -= 1
		if GameState.get_crafted_count(bp_id) <= 0:
			GameState.set_shelf_slot(slot_idx, &"")
		EventBus.item_sold.emit(bp_id, final_price)
		_log_label.append_text("[b]Browser[/b] bought [b]%s[/b] for %s.\n" % [bp.display_name, GameState.format_stamps(final_price)])
		get_tree().call_group("economy_debug_overlay", "record_decision_trace", "AUTOBUY", "%s sold for %d¢" % [bp.display_name, final_price])
	else:
		get_tree().call_group("economy_debug_overlay", "record_decision_trace", "WALK_AWAY", "Skipped %s (Markup %.2fx)" % [bp.display_name, _markup_mult])


func _trigger_bell_if_available() -> void:
	if _request_idx >= SPECIFIC_REQUESTS.size():
		_req_btn.disabled = true
		return
	_pending_request = SPECIFIC_REQUESTS[_request_idx]
	_req_btn.disabled = false
	_req_btn.text = "Bell Ringing! (%s)" % _pending_request["npc"]
	_log_label.append_text("\n[b][Counter Bell][/b] %s: %s\n" % [_pending_request["npc"], _pending_request["prompt"]])


func _handle_specific_request() -> void:
	if _pending_request.is_empty():
		return
	for i in range(GameState.MAX_SHELF_SLOTS):
		var bp_id: StringName = GameState.shelf_slots[i]
		if bp_id == &"" or GameState.get_crafted_count(bp_id) <= 0:
			continue
		var bp: Blueprint = CraftingDB.get_blueprint(bp_id)
		if bp == null:
			continue
		var eval_res: Dictionary = RecSolverScript.evaluate_pitch(null, bp, _pending_request)
		var outcome: int = int(eval_res.get("outcome", 0))
		get_tree().call_group("economy_debug_overlay", "record_decision_trace", "REC_SOLVER", "%s -> score %d (%s)" % [bp.display_name, int(eval_res.get("score", 0)), String(eval_res.get("reason", ""))])
		if outcome != RecSolverScript.Outcome.REJECTED:
			var breakthrough_bonus: int = 15 if outcome == RecSolverScript.Outcome.HYBRID_BREAKTHROUGH else 0
			var total_cents: int = bp.base_price + int(_pending_request["bonus_cents"]) + breakthrough_bonus
			GameState.add_crafted_item(bp_id, -1)
			GameState.stamps_cents += total_cents
			GameState.today_sales_cents += total_cents
			GameState.today_items_sold += 1
			GameState.ironford_trust += 3
			GameState.people_vs_money_score += 2
			if GameState.get_crafted_count(bp_id) <= 0:
				GameState.set_shelf_slot(i, &"")
			EventBus.item_sold.emit(bp_id, total_cents)

			# Inspire both this buyer and the surrounding crowd (25s Crowd Hype aura)!
			_crowd_inspiration = minf(1.8, _crowd_inspiration + 0.40)
			_hype_timer = 25.0
			_bullet_time_scale = 1.0
			_log_label.append_text("→ Fulfilled with [b]%s[/b]! Earned %s & triggered 25s Crowd Hype (%.2fx)!\n" % [bp.display_name, GameState.format_stamps(total_cents), _crowd_inspiration])
			if not _shoppers.is_empty():
				_attempt_shopper_buy(_shoppers[0])

			_request_idx += 1
			_pending_request = {}
			_req_btn.disabled = true
			_req_btn.text = "Answer Counter Bell"
			return

	_log_label.append_text("→ No matching Red-Free packet on shelves yet! Craft one in Counter Workbench.\n")


func _on_shelf_clicked(slot_idx: int) -> void:
	var available: Array[StringName] = [&""]
	for bp_id in GameState.crafted_inventory:
		if int(GameState.crafted_inventory[bp_id]) > 0:
			available.append(StringName(bp_id))

	var current_id: StringName = GameState.shelf_slots[slot_idx]
	var cur_pos: int = available.find(current_id)
	var next_pos: int = (cur_pos + 1) % available.size()
	GameState.set_shelf_slot(slot_idx, available[next_pos])


func _refresh_shelves() -> void:
	for i in range(GameState.MAX_SHELF_SLOTS):
		if i >= _shelf_buttons.size():
			continue
		var bp_id: StringName = GameState.shelf_slots[i]
		if bp_id == &"":
			_shelf_buttons[i].text = "Slot %d: [Empty]" % (i + 1)
		else:
			var bp: Blueprint = CraftingDB.get_blueprint(bp_id)
			var stock: int = GameState.get_crafted_count(bp_id)
			_shelf_buttons[i].text = "%s (x%d)" % [bp.display_name if bp != null else String(bp_id), stock]


func _sell_raw_bronsonite() -> void:
	if GameState.get_resource_count(&"crystal_green") <= 0:
		_log_label.append_text("[i]No raw Green Bronsonite left to sell at the counter.[/i]\n")
		return
	GameState.add_resource(&"crystal_green", -1)
	GameState.stamps_cents += 10
	GameState.today_sales_cents += 10
	GameState.today_items_sold += 1
	EventBus.item_sold.emit(&"crystal_green", 10)
	_log_label.append_text("Sold 1 raw Green Bronsonite over the counter for [b]10¢[/b] (anti-softlock floor).\n")


func _count_remaining_dmr() -> int:
	var rem: int = 0
	for p in DEAD_MANS_PARCELS:
		if not bool(WorldLedger.get_flag(String(p["id"]) + "_resolved", false)):
			rem += 1
	return rem


func _open_dmr_modal() -> void:
	for c in _dmr_list.get_children():
		c.queue_free()
	for p in DEAD_MANS_PARCELS:
		var pid: String = p["id"]
		var done: bool = bool(WorldLedger.get_flag(pid + "_resolved", false))
		var req_bp: StringName = p["req_bp"]
		var has_stock: bool = GameState.get_crafted_count(req_bp) > 0

		var card := VBoxContainer.new()
		var hdr := Label.new()
		hdr.text = ("%s [DELIVERED]" if done else "%s (Needs: %s)") % [p["recipient"], String(req_bp)]
		card.add_child(hdr)
		if not done:
			var btn_row := HBoxContainer.new()
			var honor_btn := Button.new()
			honor_btn.text = p["honor_label"]
			honor_btn.disabled = not has_stock
			honor_btn.pressed.connect(func(): _resolve_dmr_parcel(p, true))
			var charge_btn := Button.new()
			charge_btn.text = p["charge_label"]
			charge_btn.disabled = not has_stock
			charge_btn.pressed.connect(func(): _resolve_dmr_parcel(p, false))
			btn_row.add_child(honor_btn)
			btn_row.add_child(charge_btn)
			card.add_child(btn_row)
		_dmr_list.add_child(card)
	_dmr_modal.visible = true


func _resolve_dmr_parcel(p: Dictionary, honored: bool) -> void:
	var req_bp: StringName = p["req_bp"]
	if GameState.get_crafted_count(req_bp) <= 0:
		return
	GameState.add_crafted_item(req_bp, -1)
	WorldLedger.set_flag(String(p["id"]) + "_resolved", true)

	if honored:
		GameState.ironford_trust += 3
		GameState.subscribers += 2
		GameState.people_vs_money_score += 12
		_log_label.append_text("\n[b]Owl:[/b] " + OwlParserScript.format_owl_line(p["owl_honor"])["bbcode"] + "\n")
	else:
		GameState.stamps_cents += int(p["charge_cents"])
		GameState.ironford_trust += 1
		GameState.people_vs_money_score -= 12
		if String(p["id"]) == "dmr_04_benny":
			GameState.add_resource(&"aluminum", 2)
		_log_label.append_text("\n[b]Owl:[/b] " + OwlParserScript.format_owl_line(p["owl_charge"])["bbcode"] + "\n")

	var rem: int = _count_remaining_dmr()
	_dmr_btn.text = "Dead Man's Route (%d)" % rem
	if rem == 0:
		WorldLedger.set_flag("ironford_name_cleared", true)
		_log_label.append_text("[b]All 4 Dead Man's Route parcels delivered! Ironford's suspicion is cleared.[/b]\n")
	_open_dmr_modal()


func _refresh_civic_projects() -> void:
	if _civic_box == null or not is_inside_tree():
		return
	for c in _civic_box.get_children():
		c.queue_free()

	for b_id in PinboardTracker.civic_projects:
		var bldg: Resource = PinboardTracker.civic_projects[b_id]
		var card := PanelContainer.new()
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var title := Label.new()
		title.text = bldg.display_name
		title.add_theme_font_size_override("font_size", 18)
		cv.add_child(title)

		if bldg.is_adaptive_reuse and bldg.rebuilt_choice_id == "":
			var pick_lbl := Label.new()
			pick_lbl.text = "Choose 1 Adaptive-Reuse Vision:"
			cv.add_child(pick_lbl)
			for opt_key in ["A", "B", "C"]:
				var opt: Dictionary = bldg.option_choices[opt_key]
				var opt_btn := Button.new()
				opt_btn.text = "%s: %s (%s) — %s" % [opt_key, opt["title"], opt["champions"], opt["perk"]]
				opt_btn.pressed.connect(func():
					bldg.rebuilt_choice_id = opt_key
					WorldLedger.set_flag(opt["flag"], true)
					_refresh_civic_projects()
				)
				cv.add_child(opt_btn)
		else:
			if bldg.is_adaptive_reuse:
				var chosen: Dictionary = bldg.option_choices[bldg.rebuilt_choice_id]
				var ch_lbl := Label.new()
				ch_lbl.text = "Chosen Vision %s: %s (%s)" % [bldg.rebuilt_choice_id, chosen["title"], chosen["champions"]]
				cv.add_child(ch_lbl)

			if bldg.current_stage >= bldg.stages.size():
				var done_lbl := Label.new()
				done_lbl.text = "COMPLETED! Permanent regional perk active."
				cv.add_child(done_lbl)
			else:
				var st: Dictionary = bldg.stages[bldg.current_stage]
				var st_row := HBoxContainer.new()
				var st_lbl := Label.new()
				st_lbl.text = st["title"]
				st_lbl.size_flags_horizontal = SIZE_EXPAND_FILL
				var goal_id := "%s_s%d" % [String(b_id), bldg.current_stage + 1]
				var pin_btn := Button.new()
				pin_btn.text = "Unpin" if PinboardTracker.is_pinned(goal_id) else "Paperclip to Margin"
				pin_btn.pressed.connect(func():
					if PinboardTracker.is_pinned(goal_id):
						PinboardTracker.unpin_goal(goal_id)
					else:
						PinboardTracker.pin_goal(goal_id, "%s — %s" % [bldg.display_name, st["title"]], st["costs"])
				)
				st_row.add_child(st_lbl)
				st_row.add_child(pin_btn)
				cv.add_child(st_row)

				var costs: Dictionary = st["costs"]
				var delivered: Dictionary = st["delivered"]
				for res_id in costs.keys():
					var need: int = int(costs[res_id])
					var deliv: int = int(delivered.get(res_id, 0))
					var don_btn := Button.new()
					don_btn.text = "Donate 1 %s (%d / %d)" % [String(res_id), deliv, need]
					don_btn.disabled = (deliv >= need or GameState.get_resource_count(res_id) <= 0)
					don_btn.pressed.connect(func(): PinboardTracker.donate_to_civic_stage(b_id, res_id))
					cv.add_child(don_btn)

		_civic_box.add_child(card)

	var ord_hdr := Label.new()
	ord_hdr.text = "BESPOKE MASTER CATALOGUE COMMISSIONS"
	ord_hdr.add_theme_font_size_override("font_size", 18)
	_civic_box.add_child(ord_hdr)

	for o_uid in PinboardTracker.catalogue_orders:
		var order: Resource = PinboardTracker.catalogue_orders[o_uid]
		var is_done: bool = bool(WorldLedger.get_flag("order_completed_" + String(o_uid), false))
		var o_card := PanelContainer.new()
		var ov := VBoxContainer.new()
		ov.add_theme_constant_override("separation", 6)
		o_card.add_child(ov)

		var o_title := Label.new()
		o_title.text = "%s — %s (%s)" % [
			order.display_title,
			order.requester_name,
			"DELIVERED" if is_done else GameState.format_stamps(int(order.reward_stamps_cents))
		]
		ov.add_child(o_title)

		var copy_lbl := Label.new()
		copy_lbl.text = order.order_letter_copy
		copy_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ov.add_child(copy_lbl)

		if not is_done:
			var req_parts := PackedStringArray()
			var req_dict: Dictionary = order.required_ingredients
			for r_key in req_dict.keys():
				var r_need: int = int(req_dict[r_key])
				var r_have: int = GameState.get_resource_count(StringName(r_key))
				req_parts.append("%s (%d/%d)" % [String(r_key), r_have, r_need])
			var req_lbl := Label.new()
			req_lbl.text = "Needs: " + ", ".join(req_parts)
			ov.add_child(req_lbl)

			var o_btns := HBoxContainer.new()
			var pin_id: String = "order:" + String(o_uid)
			var o_pin_btn := Button.new()
			o_pin_btn.text = "Unpin" if PinboardTracker.is_pinned(pin_id) else "Paperclip to Margin"
			o_pin_btn.pressed.connect(func():
				if PinboardTracker.is_pinned(pin_id):
					PinboardTracker.unpin_goal(pin_id)
				else:
					PinboardTracker.pin_goal(pin_id, order.display_title, req_dict)
			)
			var fulfill_btn := Button.new()
			fulfill_btn.text = "Fulfill Commission (+%d Subs)" % int(order.subscriber_reward)
			fulfill_btn.disabled = not bool(order.call("can_fulfill_from_inventory"))
			fulfill_btn.pressed.connect(func():
				if bool(order.call("complete_order")):
					_log_label.append_text("[b]Commission Fulfilled:[/b] %s (+%s, +%d Subs)!\n" % [
						order.display_title,
						GameState.format_stamps(int(order.reward_stamps_cents)),
						int(order.subscriber_reward),
					])
					_refresh_civic_projects()
			)
			o_btns.add_child(o_pin_btn)
			o_btns.add_child(fulfill_btn)
			ov.add_child(o_btns)

		_civic_box.add_child(o_card)
