@tool
class_name HorsePart
extends Resource
## Robotic Horse progression: decoupled Internal Chassis (stats) and Manifested Shell (cosmetics).

enum PartSlot {
	CHASSIS, ## Draft Frame, Racer Frame, Trail Frame (stats only)
	SHELL,   ## Breed Silhouette & Finish (purely cosmetic, zero stat penalties)
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var slot: PartSlot = PartSlot.CHASSIS
@export_multiline var description: String = ""
@export var is_unlocked: bool = false

## Stats (used when slot == CHASSIS)
@export var cargo_bonus: int = 0
@export var speed_bonus: float = 0.0
@export var crystal_resistance: float = 0.0

## Visuals (used when slot == SHELL)
@export var shell_tint: Color = Color(0.75, 0.72, 0.65, 1.0)
@export var silhouette_name: String = "Clydesdale"
