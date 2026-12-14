class_name AlmanacThemeBuilder
extends RefCounted
## Builds a cohesive diegetic Wastelander Almanac Godot 4 Theme
## (weathered newsprint panels, charcoal ink rules, brass/ochre focus, masking-tape buttons).


static func build_theme() -> Theme:
	var t := Theme.new()

	# PanelContainer: Warm newsprint cream with crisp charcoal woodcut border
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.90, 0.87, 0.79, 0.96)
	panel_sb.border_color = Color(0.16, 0.14, 0.12, 1.0)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(4)
	panel_sb.shadow_color = Color(0.08, 0.07, 0.06, 0.25)
	panel_sb.shadow_size = 6
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	# Buttons: Masking-tape / brass-cardstock feel
	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.83, 0.78, 0.67, 1.0)
	btn_normal.border_color = Color(0.20, 0.18, 0.15, 1.0)
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(3)
	btn_normal.set_content_margin_all(8)

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = Color(0.93, 0.88, 0.74, 1.0)
	btn_hover.border_color = Color(0.58, 0.34, 0.18, 1.0)

	var btn_pressed := btn_normal.duplicate()
	btn_pressed.bg_color = Color(0.72, 0.66, 0.54, 1.0)

	var btn_disabled := btn_normal.duplicate()
	btn_disabled.bg_color = Color(0.76, 0.74, 0.69, 0.65)
	btn_disabled.border_color = Color(0.42, 0.40, 0.36, 0.6)

	var btn_focus := btn_hover.duplicate()
	btn_focus.border_color = Color(0.78, 0.42, 0.18, 1.0)
	btn_focus.set_border_width_all(3)

	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_pressed)
	t.set_stylebox("disabled", "Button", btn_disabled)
	t.set_stylebox("focus", "Button", btn_focus)

	t.set_stylebox("normal", "OptionButton", btn_normal)
	t.set_stylebox("hover", "OptionButton", btn_hover)
	t.set_stylebox("pressed", "OptionButton", btn_pressed)

	# TabContainer panel & tabs
	var tab_panel := panel_sb.duplicate()
	tab_panel.bg_color = Color(0.93, 0.90, 0.83, 0.98)
	t.set_stylebox("panel", "TabContainer", tab_panel)

	var tab_selected := btn_hover.duplicate()
	tab_selected.bg_color = Color(0.93, 0.90, 0.83, 1.0)
	var tab_unselected := btn_normal.duplicate()
	tab_unselected.bg_color = Color(0.77, 0.72, 0.62, 1.0)
	t.set_stylebox("tab_selected", "TabContainer", tab_selected)
	t.set_stylebox("tab_unselected", "TabContainer", tab_unselected)
	t.set_stylebox("tab_hovered", "TabContainer", btn_hover)

	# Dark charcoal ink typography for maximum readability on newsprint cream
	var ink := Color(0.13, 0.12, 0.10, 1.0)
	var muted_ink := Color(0.38, 0.35, 0.31, 1.0)
	for ctrl_type in ["Label", "Button", "OptionButton", "CheckButton", "RichTextLabel", "TabContainer", "LineEdit"]:
		t.set_color("font_color", ctrl_type, ink)
		t.set_color("default_color", ctrl_type, ink)
		t.set_color("font_hover_color", ctrl_type, ink)
		t.set_color("font_pressed_color", ctrl_type, ink)
		t.set_color("font_focus_color", ctrl_type, ink)
		t.set_color("font_selected_color", ctrl_type, ink)
		t.set_color("font_unselected_color", ctrl_type, muted_ink)
		t.set_color("font_disabled_color", ctrl_type, muted_ink)

	return t
