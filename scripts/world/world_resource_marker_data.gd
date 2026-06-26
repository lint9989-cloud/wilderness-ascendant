class_name WorldResourceMarkerData
extends RefCounted

var id: String = ""
var resource_type: String = ""
var cell_position: Vector2i = Vector2i.ZERO
var display_offset: Vector2 = Vector2.ZERO
var world_position: Vector2 = Vector2.ZERO
var placement_radius: float = 48.0
var gather_amount: int = 0

## Configures a resource marker without instancing any art or gameplay scene.
func setup(
	marker_id: String,
	marker_resource_type: String,
	marker_cell_position: Vector2i,
	marker_display_offset: Vector2,
	marker_world_position: Vector2,
	marker_placement_radius: float,
	marker_gather_amount: int = 0
) -> void:
	id = marker_id
	resource_type = marker_resource_type
	cell_position = marker_cell_position
	display_offset = marker_display_offset
	world_position = marker_world_position
	placement_radius = marker_placement_radius
	gather_amount = maxi(marker_gather_amount, 0)
