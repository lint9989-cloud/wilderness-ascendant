class_name BuildingPlacementValidator
extends RefCounted

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")

## Returns true when every footprint cell is inside the map and free for the requested building.
func can_place_building(map_data: WorldMapData, building_id: String, anchor_cell: Vector2i) -> bool:
	if map_data == null:
		return false

	var definition := BuildingCatalogScript.get_building(building_id)
	if definition == null:
		return false

	for offset_x in range(definition.footprint.x):
		for offset_y in range(definition.footprint.y):
			var cell_position := anchor_cell + Vector2i(offset_x, offset_y)
			if not map_data.is_in_bounds(cell_position):
				return false

			var cell: WorldCellData = map_data.get_cell(cell_position)
			if not _is_cell_available(cell):
				return false

	return true

func _is_cell_available(cell: WorldCellData) -> bool:
	if cell == null:
		return false

	if not cell.is_walkable:
		return false

	if cell.has_water:
		return false

	if cell.has_structure:
		return false

	if not cell.resource_id.is_empty():
		return false

	if not cell.point_of_interest_id.is_empty():
		return false

	return true
