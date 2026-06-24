class_name WorldRoadPathData
extends RefCounted

var id: String = ""
var start_id: String = ""
var end_id: String = ""
var start_cell: Vector2i = Vector2i.ZERO
var end_cell: Vector2i = Vector2i.ZERO
var cells: Array[Vector2i] = []

## Configures a generated road path between two logical endpoints.
func setup(
	path_id: String,
	path_start_id: String,
	path_end_id: String,
	path_start_cell: Vector2i,
	path_end_cell: Vector2i,
	path_cells: Array[Vector2i]
) -> void:
	id = path_id
	start_id = path_start_id
	end_id = path_end_id
	start_cell = path_start_cell
	end_cell = path_end_cell
	cells = path_cells.duplicate()
