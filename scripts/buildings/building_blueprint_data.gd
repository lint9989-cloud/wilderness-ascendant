class_name BuildingBlueprintData
extends RefCounted

var blueprint_id: String = ""
var building_id: String = ""
var cell_position: Vector2i = Vector2i.ZERO
var scene_position: Vector2 = Vector2.ZERO
var required_materials: Dictionary = {}
var progress: float = 0.0
var required_work: float = 1.0

## Configures this blueprint's identity, placement, material needs, and total work.
func setup(
	new_blueprint_id: String,
	new_building_id: String,
	new_cell_position: Vector2i,
	new_scene_position: Vector2,
	new_required_materials: Dictionary,
	new_required_work: float = 1.0
) -> void:
	blueprint_id = new_blueprint_id
	building_id = new_building_id
	cell_position = new_cell_position
	scene_position = new_scene_position
	required_materials = new_required_materials.duplicate(true)
	required_work = maxf(new_required_work, 0.01)
	progress = 0.0

## Adds construction work while keeping progress inside the blueprint's valid range.
func add_work(amount: float) -> void:
	progress = clampf(progress + amount, 0.0, required_work)

## Returns true once accumulated work reaches the required work value.
func is_complete() -> bool:
	return progress >= required_work
