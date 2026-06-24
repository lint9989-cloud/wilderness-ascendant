class_name WorldRoadAnchorData
extends RefCounted

var id: String = ""
var cell_position: Vector2i = Vector2i.ZERO

## Stores a road endpoint used while building the road network.
func setup(anchor_id: String, anchor_cell_position: Vector2i) -> void:
	id = anchor_id
	cell_position = anchor_cell_position
