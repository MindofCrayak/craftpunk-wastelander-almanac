class_name AlmanacCalendarView
extends HBoxContainer
## Interactive 4x4 Tidal & Lunar Calendar inside the Wastelander Almanac.
## Displays Moon Phase, Printed Tide, Miremont Causeway, Bastion Lunar Door, and Red-Pencil corrections.

const TIDE_LABELS: PackedStringArray = ["LOW TIDE", "Rising", "HIGH TIDE", "Ebbing"]
const MOON_GLYPHS: PackedStringArray = ["● New", "◐ Wax", "○ Full", "◑ Wane"]

var _day_grid: GridContainer
var _detail_headline: Label
var _detail_body: RichTextLabel
var _day_buttons: Array[Button] = []
var _inspected_dom: int = 1


func _ready() -> void:
	add_theme_constant_override("separation", 20)
	_build_ui()
	refresh_calendar()


func _build_ui() -> void:
	var grid_panel := PanelContainer.new()
	var gm := MarginContainer.new()
	gm.add_theme_constant_override("margin_left", 12)
	gm.add_theme_constant_override("margin_right", 12)
	gm.add_theme_constant_override("margin_top", 12)
	gm.add_theme_constant_override("margin_bottom", 12)
	grid_panel.add_child(gm)

	_day_grid = GridContainer.new()
	_day_grid.columns = 4
	_day_grid.add_theme_constant_override("h_separation", 8)
	_day_grid.add_theme_constant_override("v_separation", 8)
	gm.add_child(_day_grid)
	add_child(grid_panel)

	for dom in range(1, CalendarSystem.DAYS_PER_MONTH + 1):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(130, 86)
		var captured_dom: int = dom
		btn.pressed.connect(func(): _inspect_day_of_month(captured_dom))
		btn.focus_entered.connect(func(): _inspect_day_of_month(captured_dom))
		_day_grid.add_child(btn)
		_day_buttons.append(btn)

	var insp_panel := PanelContainer.new()
	insp_panel.size_flags_horizontal = SIZE_EXPAND_FILL
	var im := MarginContainer.new()
	im.add_theme_constant_override("margin_left", 18)
	im.add_theme_constant_override("margin_right", 18)
	im.add_theme_constant_override("margin_top", 18)
	im.add_theme_constant_override("margin_bottom", 18)
	insp_panel.add_child(im)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 12)
	im.add_child(iv)

	_detail_headline = Label.new()
	_detail_headline.add_theme_font_size_override("font_size", 22)
	iv.add_child(_detail_headline)

	_detail_body = RichTextLabel.new()
	_detail_body.bbcode_enabled = true
	_detail_body.size_flags_vertical = SIZE_EXPAND_FILL
	iv.add_child(_detail_body)

	var note_lbl := Label.new()
	note_lbl.text = "Time is player-paced: advance days via End Day -> Ledger."
	iv.add_child(note_lbl)

	add_child(insp_panel)


func refresh_calendar() -> void:
	if _day_buttons.is_empty():
		return
	var today_dom: int = clampi(CalendarSystem.day, 1, CalendarSystem.DAYS_PER_MONTH)
	var month_start_day: int = CalendarSystem.get_total_day() - (today_dom - 1)
	var chart_rigged: bool = bool(WorldLedger.get_flag("miremont_tide_chart_rigged", true))
	var discrepancy_known: bool = bool(WorldLedger.get_flag("tide_discrepancy_spotted", false))

	for i in range(_day_buttons.size()):
		var dom: int = i + 1
		var abs_day: int = month_start_day + i
		var moon: int = int(CalendarSystem.calc_moon_for_dom(dom))
		var real_day_tide: int = int(CalendarSystem.calc_tide_for_abs_day(abs_day, false))
		var printed_day_tide: int = ((real_day_tide + 2) % 4) if (chart_rigged and abs_day % 3 == 0) else real_day_tide
		var marker: String = "★ " if dom == today_dom else ""
		var fudge_tag: String = " [?!]" if (discrepancy_known and printed_day_tide != real_day_tide) else ""
		_day_buttons[i].text = "%sDay %d\n%s\n%s%s" % [
			marker, dom, MOON_GLYPHS[moon], TIDE_LABELS[printed_day_tide], fudge_tag
		]

	_inspect_day_of_month(today_dom)


func _inspect_day_of_month(dom: int) -> void:
	_inspected_dom = clampi(dom, 1, CalendarSystem.DAYS_PER_MONTH)
	var today_dom: int = clampi(CalendarSystem.day, 1, CalendarSystem.DAYS_PER_MONTH)
	var abs_day: int = CalendarSystem.get_total_day() - (today_dom - 1) + (_inspected_dom - 1)

	var moon: int = int(CalendarSystem.calc_moon_for_dom(_inspected_dom))
	var real_day_tide: int = int(CalendarSystem.calc_tide_for_abs_day(abs_day, false))
	var real_night_tide: int = int(CalendarSystem.calc_tide_for_abs_day(abs_day, true))
	var chart_rigged: bool = bool(WorldLedger.get_flag("miremont_tide_chart_rigged", true))
	var is_fudged: bool = chart_rigged and (abs_day % 3 == 0)
	var printed_day_tide: int = ((real_day_tide + 2) % 4) if is_fudged else real_day_tide
	var printed_night_tide: int = ((real_night_tide + 2) % 4) if is_fudged else real_night_tide

	_detail_headline.text = "%s (Month %d) — Day %d Forecast" % [CalendarSystem.get_season_name(), CalendarSystem.month, _inspected_dom]
	var lines := PackedStringArray([
		"[b]Lunar Phase:[/b] %s" % MOON_GLYPHS[moon],
		"[b]Printed Day Tide:[/b] %s  |  [b]Night Tide:[/b] %s" % [TIDE_LABELS[printed_day_tide], TIDE_LABELS[printed_night_tide]],
		"[b]PNW Weather:[/b] %s" % CalendarSystem.get_weather_name(),
	])

	if is_fudged and bool(WorldLedger.get_flag("tide_discrepancy_spotted", false)):
		lines.append("\n[color=#b83b3b][i]Red-Pencil Margin Correction: Steward Gideon's table is off! Actual tide is %s (Day) / %s (Night).[/i][/color]" % [
			TIDE_LABELS[real_day_tide], TIDE_LABELS[real_night_tide]
		])
	if real_day_tide == CalendarSystem.TideState.LOW_TIDE or real_night_tide == CalendarSystem.TideState.LOW_TIDE:
		lines.append("\n[color=#388096]• Miremont Causeway Exposed (Low Tide)[/color]")
	if moon == CalendarSystem.MoonPhase.NEW_MOON:
		lines.append("[color=#8b5cf6]• Bastion Sol Viaduct: New Moon Alignment (Lunar Door visible at Night)[/color]")
	elif moon == CalendarSystem.MoonPhase.FULL_MOON:
		lines.append("[color=#8b5cf6]• Full Moon Surge: Peak Purple Bronsonite output at substations[/color]")

	_detail_body.text = "\n".join(lines)
