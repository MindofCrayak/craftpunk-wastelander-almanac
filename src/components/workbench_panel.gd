class_name WorkbenchPanel
extends VBoxContainer
## Reusable 1-click Manifestation Packet Workbench.
## Shows each Blueprint's Material + Crystal + Part recipe with live owned/needed counts.

const GENRE_NAMES: PackedStringArray = ["Domestic", "Trade", "Adventure", "Magic", "Automata"]
const PacketEditorScript: GDScript = preload("res://src/components/craftbook_packet_editor.gd")

var _list_box: VBoxContainer
var _feedback_label: Label
var _packet_editor: PanelContainer
var _editor_modal_layer: CanvasLayer
var _editor_dimmer: ColorRect


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_build_ui()
	_editor_modal_layer = CanvasLayer.new()
	_editor_modal_layer.layer = 35
	_editor_modal_layer.visible = false
	add_child(_editor_modal_layer)

	_editor_dimmer = ColorRect.new()
	_editor_dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_editor_dimmer.color = Color(0.08, 0.09, 0.08, 0.62)
	_editor_modal_layer.add_child(_editor_dimmer)

	var center_wrap := CenterContainer.new()
	center_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_editor_modal_layer.add_child(center_wrap)

	_packet_editor = PacketEditorScript.new()
	_packet_editor.packet_design_committed.connect(_on_packet_design_committed)
	_packet_editor.editor_cancelled.connect(_on_packet_editor_closed)
	center_wrap.add_child(_packet_editor)
	_refresh()
	EventBus.inventory_changed.connect(_refresh)
	EventBus.item_crafted.connect(_on_item_crafted)
	PinboardTracker.pinboard_updated.connect(_refresh)


func _build_ui() -> void:
	var hdr := Label.new()
	hdr.text = "WORKBENCH — 1-CLICK PACKET ASSEMBLY"
	hdr.add_theme_font_size_override("font_size", 22)
	add_child(hdr)

	_feedback_label = Label.new()
	_feedback_label.text = "Minimum recipe: 1 Material + 1 Bronsonite Crystal (+ Parts for kinetic/automata)."
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_feedback_label)

	var mat_frame := Control.new()
	mat_frame.size_flags_vertical = SIZE_EXPAND_FILL
	mat_frame.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(mat_frame)

	var mat_tex: Texture2D = TextureCache.load_asset_texture("res://assets/crafting/workbench_mat.jpg")
	if mat_tex != null:
		var mat_bg := TextureRect.new()
		mat_bg.set_anchors_preset(PRESET_FULL_RECT)
		mat_bg.texture = mat_tex
		mat_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mat_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		mat_bg.modulate = Color(1.0, 1.0, 1.0, 0.22)
		mat_bg.mouse_filter = MOUSE_FILTER_IGNORE
		mat_frame.add_child(mat_bg)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(PRESET_FULL_RECT)
	mat_frame.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_list_box)


func _refresh() -> void:
	if not is_inside_tree():
		return
	for c in _list_box.get_children():
		c.queue_free()

	for bp_id in CraftingDB.blueprints:
		var bp: Blueprint = CraftingDB.blueprints[bp_id]
		if not bp.is_unlocked:
			continue

		var card := PanelContainer.new()
		var card_vbox := VBoxContainer.new()
		card_vbox.add_theme_constant_override("separation", 4)
		card.add_child(card_vbox)

		var top_row := HBoxContainer.new()
		var icon := TextureRect.new()
		var preset := "tin_can" if bp.genre == Blueprint.Genre.TRADE else ("crystal_twine" if bp.genre == Blueprint.Genre.MAGIC else "book_wrap")
		icon.texture = TextureCache.get_packet_texture(String(bp_id), preset)
		icon.custom_minimum_size = Vector2(36, 36)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_row.add_child(icon)

		var title := Label.new()
		var owned_pkt: int = GameState.get_crafted_count(bp_id)
		title.text = "%s [%s · T%d] — %s  (Stock: %d)" % [
			bp.display_name,
			GENRE_NAMES[int(bp.genre)],
			bp.tier,
			GameState.format_stamps(bp.base_price),
			owned_pkt,
		]
		title.size_flags_horizontal = SIZE_EXPAND_FILL
		top_row.add_child(title)

		var design_btn := Button.new()
		design_btn.text = "Design SVG"
		design_btn.pressed.connect(func():
			_editor_modal_layer.visible = true
			_packet_editor.call("open_for_blueprint", bp_id, bp.display_name, bp.uses_red_crystal)
		)
		top_row.add_child(design_btn)

		var craft_btn := Button.new()
		craft_btn.text = "1-Click Quick-Wrap"
		craft_btn.disabled = not CraftingDB.can_craft(bp_id)
		craft_btn.pressed.connect(func(): CraftingDB.craft(bp_id))
		top_row.add_child(craft_btn)
		card_vbox.add_child(top_row)

		var req_row := HBoxContainer.new()
		req_row.add_theme_constant_override("separation", 10)
		for req_dict in [bp.required_materials, bp.required_crystals, bp.required_parts]:
			for item_id in req_dict:
				var need: int = int(req_dict[item_id])
				var have: int = GameState.get_resource_count(StringName(item_id))
				var id_str := String(item_id)
				var icon_path := ("res://assets/crystals/%s.jpg" % id_str) if id_str.begins_with("crystal_") else ("res://assets/crafting/%s.png" % id_str)
				var ing_tex: Texture2D = TextureCache.load_asset_texture(icon_path)
				if ing_tex != null:
					var ing_icon := TextureRect.new()
					ing_icon.texture = ing_tex
					ing_icon.custom_minimum_size = Vector2(24, 24)
					ing_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					ing_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					req_row.add_child(ing_icon)
				var res_item: ResourceItem = CraftingDB.get_resource(StringName(item_id))
				var r_name: String = res_item.display_name if res_item != null else id_str
				var reserved: int = PinboardTracker.get_reserved_quantity(StringName(item_id))
				var pill := Label.new()
				if reserved > 0:
					var spare: int = maxi(0, have - reserved)
					pill.text = "%s (%d/%d | %d Pinned, %d Spare)" % [r_name.split(" ")[0], have, need, reserved, spare]
				else:
					pill.text = "%s (%d/%d)" % [r_name.split(" ")[0], have, need]
				req_row.add_child(pill)

		card_vbox.add_child(req_row)

		_list_box.add_child(card)


func _on_packet_design_committed(_uid: String, _tex: ImageTexture, _svg: String) -> void:
	if _editor_modal_layer != null:
		_editor_modal_layer.visible = false
	_refresh()


func _on_packet_editor_closed() -> void:
	if _editor_modal_layer != null:
		_editor_modal_layer.visible = false


func _on_item_crafted(bp_id: StringName) -> void:
	var bp: Blueprint = CraftingDB.get_blueprint(bp_id)
	if bp != null:
		_feedback_label.text = "Manifested 1x %s! Ready to stock on your shelves." % bp.display_name
