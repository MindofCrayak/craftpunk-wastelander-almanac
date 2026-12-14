@tool
class_name CivicBuildingData
extends Resource
## Two-layer Civic Progression:
## 1) Broken Landmark (3 progressive stages accepting partial donations)
## 2) Adaptive-Reuse Building (3-way A/B/C choice with champion NPCs & perks)

@export var building_id: StringName = &""
@export var town_id: StringName = &"ironford"
@export var display_name: String = ""
@export var is_adaptive_reuse: bool = false
@export var rebuilt_choice_id: String = "" ## "", "A", "B", or "C"
@export var current_stage: int = 0

## Each stage: { "title": String, "costs": { &"aluminum": 4, ... }, "delivered": {} }
@export var stages: Array = []

## Maps "A"/"B"/"C" -> { "title": String, "champions": String, "perk": String, "flag": String }
@export var option_choices: Dictionary = {}
