@tool
class_name EpilogueRuleData
extends Resource
## Declarative rule card for monthly Almanac editions & 6-page Epilogue assembly.

@export_range(1, 6) var page_number: int = 1
@export var priority: int = 10
@export var required_flags: Dictionary = {}
@export var min_counters: Dictionary = {}
@export var min_communal_delta: int = -9999
@export var headline_text: String = ""
@export_multiline var body_copy: String = ""
@export var woodcut_illustration: Texture2D
@export var owl_margin_note: String = ""


func matches_world_state() -> bool:
	for k: String in required_flags.keys():
		if WorldLedger.get_flag(k) != required_flags[k]:
			return false
	if GameState.people_vs_money_score < min_communal_delta:
		return false
	return true
