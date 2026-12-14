class_name DisplayCaseShelf
extends VBoxContainer
## Visual Multi-Tier Display Case widget for the Outside Salesfloor.
## Starts with 1 Starter 3-Tier Display Case; players unlock additional cases to display more variety
## and can cycle each item's physical shape (Book Wrap, Round Bowl, Tin Can, Apothecary Jar, Crystal Bundle).

signal case_message(text: String)

const SHAPE_LABELS: Dictionary = {
	"book_wrap": "Flat Book",
	"round_bowl": "Round Bowl",
	"tin_can": "Tin Can",
	"apothecary_jar": "Jar",
	"crystal_twine": "Bundle",
}

const GENRE_ACCENTS: Array[Color] = [
	Color(0.32, 0.68, 0.42, 1.0), # Domestic
	Color(0.76, 0.50, 0.24, 1.0), # Trade
	Color(0.28, 0.56, 0.72, 1.0), # Adventure
	Color(0.58, 0.34, 0.76, 1.0), # Magic
	Color(0.62, 0.56, 0.34, 1.0), # Automata
]

var _cases_row: HBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_cases_row = HBoxContainer.new()
	_cases_row.add_theme_constant_override("separation", 16)
	_cases_row.size_flags_horizontal = SIZE_EXPAND_FILL
	_cases_row.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(_cases_row)

	EventBus.shelf_updated.connect(refresh_cases)
	EventBus.inventory_changed.connect(refresh_cases)
	refresh_cases()


func refresh_cases() -> void:
	if not is_inside_tree() or _cases_row == null:
		return
	for child in _cases_row.get_children():
		child.queue_free()

	for c_dict: Dictionary in GameState.display_cases:
		var case_id: String = String(c_dict["id"])
		var unlocked: bool = bool(c_dict["unlocked"])
		var card := PanelContainer.new()
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		var card_margin := MarginContainer.new()
		card_margin.add_theme_constant_override("margin_left", 12)
		card_margin.add_theme_constant_override("margin_right", 12)
		card_margin.add_theme_constant_override("margin_top", 10)
		card_margin.add_theme_constant_override("margin_bottom", 10)
		card.add_child(card_margin)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		card_margin.add_child(cv)

		var title_lbl := Label.new()
		var bonus_pct: int = roundi(float(c_dict.get("appeal_bonus", 0.0)) * 100.0)
		var bonus_tag := (" (+%d%% Appeal)" % bonus_pct) if bonus_pct > 0 else ""
		title_lbl.text = "%s%s" % [String(c_dict["title"]), bonus_tag]
		title_lbl.add_theme_font_size_override("font_size", 17)
		cv.add_child(title_lbl)

		if not unlocked:
			var lock_desc := Label.new()
			lock_desc.text = "Locked Display Case (%d Tiers · %d Shelf Slots)" % [int(c_dict["tiers"]), (c_dict["slots"] as Array).size()]
			lock_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.add_child(lock_desc)

			var cost: int = int(c_dict["cost_cents"])
			var unlock_btn := Button.new()
			unlock_btn.text = "Unlock Display Case (%s)" % GameState.format_stamps(cost)
			unlock_btn.disabled = GameState.stamps_cents < cost
			unlock_btn.pressed.connect(_on_unlock_case.bind(case_id, String(c_dict["title"])))
			cv.add_child(unlock_btn)
		else:
			var tiers: int = int(c_dict["tiers"])
			var cols: int = int(c_dict["cols"])
			var slots: Array = c_dict["slots"]

			for t in range(tiers):
				var tier_hdr := Label.new()
				tier_hdr.text = "Tier %d" % (tiers - t)
				tier_hdr.add_theme_font_size_override("font_size", 13)
				cv.add_child(tier_hdr)

				var shelf_row := HBoxContainer.new()
				shelf_row.add_theme_constant_override("separation", 8)
				for col_idx in range(cols):
					var slot_idx: int = t * cols + col_idx
					if slot_idx >= slots.size():
						continue
					shelf_row.add_child(_build_shelf_slot_card(case_id, slot_idx, StringName(slots[slot_idx])))
				cv.add_child(shelf_row)

				# Wooden shelf plank divider
				var plank := ColorRect.new()
				plank.custom_minimum_size = Vector2(0, 5)
				plank.color = Color(0.42, 0.30, 0.20, 0.85)
				cv.add_child(plank)

		_cases_row.add_child(card)


func _build_shelf_slot_card(case_id: String, slot_idx: int, bp_id: StringName) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)

	var bp: Blueprint = CraftingDB.get_blueprint(bp_id) if bp_id != &"" else null
	var stock: int = GameState.get_crafted_count(bp_id) if bp_id != &"" else 0

	var slot_btn := Button.new()
	slot_btn.custom_minimum_size = Vector2(126, 74)
	slot_btn.pressed.connect(_on_cycle_slot.bind(case_id, slot_idx))

	if bp != null and stock > 0:
		var shape_key: String = GameState.get_packet_shape(bp_id)
		var accent: Color = GENRE_ACCENTS[int(bp.genre) % GENRE_ACCENTS.size()]
		slot_btn.icon = TextureCache.get_packet_texture(String(bp_id), shape_key, accent)
		slot_btn.expand_icon = true
		slot_btn.text = "%s\nx%d" % [bp.display_name.left(13), stock]
	else:
		slot_btn.text = "[Empty]\n+ Stock"

	box.add_child(slot_btn)

	if bp != null and stock > 0:
		var shape_key: String = GameState.get_packet_shape(bp_id)
		var shape_btn := Button.new()
		shape_btn.text = "Shape: %s" % String(SHAPE_LABELS.get(shape_key, "Book"))
		shape_btn.add_theme_font_size_override("font_size", 12)
		shape_btn.pressed.connect(_on_cycle_shape.bind(bp_id))
		box.add_child(shape_btn)

	return box


func _on_cycle_slot(case_id: String, slot_idx: int) -> void:
	var available: Array[StringName] = [&""]
	for bp_id in GameState.crafted_inventory:
		if int(GameState.crafted_inventory[bp_id]) > 0:
			available.append(StringName(bp_id))

	var cur_id: StringName = &""
	for c in GameState.display_cases:
		if String(c["id"]) == case_id:
			var slots: Array = c["slots"]
			if slot_idx < slots.size():
				cur_id = StringName(slots[slot_idx])
			break

	var cur_pos: int = available.find(cur_id)
	var next_id: StringName = available[(cur_pos + 1) % available.size()]
	GameState.set_display_case_slot(case_id, slot_idx, next_id)


func _on_cycle_shape(bp_id: StringName) -> void:
	var cur: String = GameState.get_packet_shape(bp_id)
	var idx: int = GameState.PACKET_SHAPE_KEYS.find(cur)
	var next_key: String = GameState.PACKET_SHAPE_KEYS[(idx + 1) % GameState.PACKET_SHAPE_KEYS.size()]
	GameState.set_packet_shape(bp_id, next_key)
	var bp: Blueprint = CraftingDB.get_blueprint(bp_id)
	var label_name: String = bp.display_name if bp != null else String(bp_id)
	case_message.emit("Reshaped %s into a %s!" % [label_name, String(SHAPE_LABELS.get(next_key, next_key))])


func _on_unlock_case(case_id: String, title: String) -> void:
	if GameState.unlock_display_case(case_id):
		case_message.emit("Unlocked %s! You can now stock more variety on the salesfloor." % title)
