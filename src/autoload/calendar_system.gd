extends Node
## Tracks Days -> Months -> Seasons, PNW Weather, and Lunar/Tidal access tables.
## Unified 16-day months (4x4 Almanac Calendar grid, 4 seasonal months = 64 days/year).

enum MoonPhase {
	NEW_MOON = 0,
	WAXING = 1,
	FULL_MOON = 2,
	WANING = 3,
}

enum TideState {
	LOW_TIDE = 0,
	RISING = 1,
	HIGH_TIDE = 2,
	EBBING = 3,
}

enum Weather {
	CLEAR = 0,
	DRIZZLE = 1,
	PNW_RAIN = 2,
	DENSE_FOG = 3,
}

const SEASONS: PackedStringArray = ["Spring", "Summer", "Autumn", "Winter"]
const DAYS_PER_MONTH: int = 16
const MONTHS_PER_SEASON: int = 1

var day: int = 1
var month: int = 1
var season_index: int = 0
var is_night_run: bool = false
var current_weather: Weather = Weather.DRIZZLE


func get_total_day() -> int:
	return (month - 1) * DAYS_PER_MONTH + day


func get_season_name() -> String:
	return SEASONS[season_index % SEASONS.size()]


func get_weather_name() -> String:
	match current_weather:
		Weather.CLEAR:
			return "Clear Mossy Mist"
		Weather.DRIZZLE:
			return "Fuzzy PNW Drizzle"
		Weather.PNW_RAIN:
			return "Steady PNW Rain (+Domestic)"
		_:
			return "Dense Void Fog (+Magic)"


func calc_moon_for_dom(dom: int) -> MoonPhase:
	var clamped_dom: int = ((dom - 1) % DAYS_PER_MONTH) + 1
	if clamped_dom <= 2:
		return MoonPhase.NEW_MOON
	elif clamped_dom <= 7:
		return MoonPhase.WAXING
	elif clamped_dom <= 10:
		return MoonPhase.FULL_MOON
	return MoonPhase.WANING


func get_moon_phase() -> MoonPhase:
	return calc_moon_for_dom(day)


func get_moon_phase_name() -> String:
	match get_moon_phase():
		MoonPhase.NEW_MOON:
			return "New Moon (Lunar Door Open)"
		MoonPhase.WAXING:
			return "Waxing Crescent"
		MoonPhase.FULL_MOON:
			return "Full Moon (Purple Surge)"
		_:
			return "Waning Crescent"


func is_lunar_door_open() -> bool:
	return get_moon_phase() == MoonPhase.NEW_MOON


func calc_tide_for_abs_day(abs_day: int, night: bool = false) -> TideState:
	var slot: int = ((abs_day * 2) + (1 if night else 0)) % 4
	return slot as TideState


func get_tide_state() -> TideState:
	return calc_tide_for_abs_day(get_total_day(), is_night_run)


func is_low_tide() -> bool:
	return get_tide_state() == TideState.LOW_TIDE


func get_tide_state_name() -> String:
	match get_tide_state():
		TideState.LOW_TIDE:
			return "Low Tide (Miremont Causeway & Blue Crystals Open)"
		TideState.RISING:
			return "Rising Tide"
		TideState.HIGH_TIDE:
			return "High Tide"
		_:
			return "Ebbing Tide"


func set_night_run(enabled: bool) -> void:
	if is_night_run == enabled:
		return
	is_night_run = enabled
	EventBus.night_toggled.emit(is_night_run)


func get_crystal_yield_multiplier() -> float:
	var mult: float = 2.0 if is_night_run else 1.0
	var moon: MoonPhase = get_moon_phase()
	if moon == MoonPhase.FULL_MOON or moon == MoonPhase.NEW_MOON:
		mult += 0.35
	return mult


func get_hazard_multiplier() -> float:
	return 2.2 if is_night_run else 1.0


func end_day() -> void:
	day += 1
	if day > DAYS_PER_MONTH:
		day = 1
		month += 1
		if (month - 1) % MONTHS_PER_SEASON == 0:
			season_index = (season_index + 1) % SEASONS.size()
	is_night_run = false
	current_weather = Weather.values()[(day + month) % Weather.size()]
	GameState.ensure_anti_softlock_floor()
	EventBus.day_ended.emit(day, month, get_season_name())
