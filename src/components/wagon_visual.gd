class_name WagonVisual
extends Node2D
## Procedural Layered-2D fold-out storefront wagon & robotic horse silhouette.
## Reads live customization from GameState (shape, colors, 3 decor slots, horse shell).

func _ready() -> void:
	EventBus.wagon_style_updated.connect(queue_redraw)
	EventBus.decor_updated.connect(queue_redraw)
	EventBus.shelf_updated.connect(queue_redraw)


func _draw() -> void:
	var body_col: Color = GameState.wagon_primary_color
	var trim_col: Color = GameState.wagon_trim_color
	var shape_name: String = GameState.wagon_shape

	# Ground shadow
	draw_rect(Rect2(-260, 120, 560, 18), Color(0.12, 0.11, 0.10, 0.35))

	# Wagon body silhouette (uses transparent cutout PNG if present, else procedural fallback)
	var wagon_tex: Texture2D = TextureCache.load_asset_texture("res://assets/cutouts/wagon_foldout.png")
	if wagon_tex != null:
		draw_texture_rect(wagon_tex, Rect2(-250, -160, 450, 315), false, body_col.lerp(Color.WHITE, 0.85))
	else:
		var hull_rect := Rect2(-220, -90, 380, 190)
		if shape_name == "Arch-Topped Apothecary":
			draw_rect(Rect2(-220, -60, 380, 160), body_col)
			draw_circle(Vector2(-30, -60), 110.0, body_col)
		elif shape_name == "Boxcar Press":
			draw_rect(Rect2(-240, -110, 410, 210), body_col)
		else:
			draw_rect(hull_rect, body_col)
		draw_rect(hull_rect, trim_col, false, 4.0)
		var awning_pts := PackedVector2Array([
			Vector2(-230, -90),
			Vector2(170, -90),
			Vector2(205, -20),
			Vector2(-200, -20),
		])
		draw_colored_polygon(awning_pts, trim_col.lightened(0.15))
		# Procedural wheels only when using procedural hull fallback
		draw_circle(Vector2(-150, 110), 34.0, trim_col)
		draw_circle(Vector2(-150, 110), 14.0, body_col)
		draw_circle(Vector2(100, 110), 34.0, trim_col)
		draw_circle(Vector2(100, 110), 14.0, body_col)

	# 3 Taped Magazine Decor Banners (tucked neatly along the roof rack)
	for i in range(GameState.MAX_DECOR_SLOTS):
		var decor_id: StringName = GameState.decor_slots[i]
		var slot_x: float = -165.0 + float(i) * 105.0
		var banner_rect := Rect2(slot_x, -142, 86, 36)
		if decor_id != &"":
			var banner_tex: Texture2D = TextureCache.load_asset_texture("res://assets/decor/%s.jpg" % String(decor_id))
			if banner_tex != null:
				draw_texture_rect(banner_tex, banner_rect, false)
			else:
				var decor: DecorItem = CraftingDB.get_decor(decor_id)
				var col: Color = decor.tint_color if decor != null else Color.WHITE
				draw_rect(banner_rect, col)
			draw_rect(banner_rect, trim_col, false, 2.0)

	# 6 Physical Shelf Slots along counter with visual stacked Packet depletion
	for s in range(GameState.MAX_SHELF_SLOTS):
		var sx: float = -190.0 + float(s) * 56.0
		var shelf_rect := Rect2(sx, 140, 44, 34)
		var item_id: StringName = GameState.shelf_slots[s]
		draw_rect(shelf_rect, Color(0.2, 0.2, 0.2, 0.20))
		draw_rect(shelf_rect, trim_col, false, 2.0)

		if item_id != &"":
			var stock: int = mini(4, GameState.get_crafted_count(item_id))
			var tex: Texture2D = TextureCache.get_packet_texture(String(item_id))
			for p_idx in range(stock):
				var packet_pos := Vector2(sx + 6.0 + float(p_idx) * 3.0, 144.0 - float(p_idx) * 4.0)
				draw_texture_rect(tex, Rect2(packet_pos, Vector2(26, 26)), false)

	# Robotic Horse cutout on the right
	var horse_shell: HorsePart = CraftingDB.get_horse_part(GameState.active_shell_id)
	var horse_col: Color = horse_shell.shell_tint if horse_shell != null else Color(0.74, 0.64, 0.44, 1.0)
	var horse_tex: Texture2D = TextureCache.load_asset_texture("res://assets/cutouts/robotic_horse_clydesdale.png")
	if horse_tex != null:
		draw_texture_rect(horse_tex, Rect2(180, -105, 225, 235), false, horse_col.lerp(Color.WHITE, 0.85))
	else:
		draw_rect(Rect2(200, -10, 95, 55), horse_col)
		draw_rect(Rect2(270, -65, 32, 65), horse_col)
		draw_rect(Rect2(275, -75, 48, 28), horse_col)
		draw_line(Vector2(215, 45), Vector2(210, 120), trim_col, 6.0)
		draw_line(Vector2(275, 45), Vector2(282, 120), trim_col, 6.0)
	draw_line(Vector2(160, 20), Vector2(205, 16), trim_col, 4.0) # hitch
