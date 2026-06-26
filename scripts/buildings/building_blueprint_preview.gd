class_name BuildingBlueprintPreview
extends Node2D

var _map_data: WorldMapData
var _building_id: String = ""
var _cell_position: Vector2i = Vector2i.ZERO
var _footprint: Vector2i = Vector2i.ONE
var _is_valid: bool = false
var _is_visible: bool = false

## Assigns map data used to convert logical cells into preview positions.
func setup_map_data(map_data: WorldMapData) -> void:
	_map_data = map_data
	queue_redraw()

## Shows a blueprint footprint at a logical cell using green or red validity color.
func show_blueprint(building_id: String, cell_position: Vector2i, footprint: Vector2i, is_valid: bool) -> void:
	_building_id = building_id
	_cell_position = cell_position
	_footprint = Vector2i(maxi(footprint.x, 1), maxi(footprint.y, 1))
	_is_valid = is_valid
	_is_visible = true
	visible = true
	if _map_data != null:
		global_position = _map_data.cell_to_world_center(cell_position)
	queue_redraw()

## Hides the current blueprint preview without changing construction state.
func hide_blueprint() -> void:
	_is_visible = false
	visible = false
	queue_redraw()

## Returns whether a blueprint preview is currently visible.
func is_showing_blueprint() -> bool:
	return _is_visible

## Returns the logical cell currently represented by this preview.
func get_preview_cell() -> Vector2i:
	return _cell_position

func _draw() -> void:
	if not _is_visible or _map_data == null:
		return

	var cell_size := float(_map_data.cell_size)
	var size := Vector2(float(_footprint.x) * cell_size, float(_footprint.y) * cell_size)
	var top_left := Vector2(-cell_size * 0.5, -cell_size * 0.5)
	var color := Color(0.20, 0.95, 0.35, 0.35) if _is_valid else Color(0.95, 0.20, 0.18, 0.35)
	draw_rect(Rect2(top_left, size), color, true)
	draw_rect(Rect2(top_left, size), Color(color.r, color.g, color.b, 0.85), false, 2.0)
