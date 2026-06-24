class_name WorldPointOfInterestData
extends RefCounted

var id: String = ""
var poi_type: String = ""
var cell_position: Vector2i = Vector2i.ZERO
var world_position: Vector2 = Vector2.ZERO
var biome_id: int = BiomeType.Id.MORTAL_VALLEY
var minimum_distance_from_spawn: int = 0
var minimum_distance_from_other_poi: int = 0

## Configures a point-of-interest marker without instancing art or gameplay scenes.
func setup(
	marker_id: String,
	marker_poi_type: String,
	marker_cell_position: Vector2i,
	marker_world_position: Vector2,
	marker_biome_id: int,
	marker_minimum_distance_from_spawn: int,
	marker_minimum_distance_from_other_poi: int
) -> void:
	id = marker_id
	poi_type = marker_poi_type
	cell_position = marker_cell_position
	world_position = marker_world_position
	biome_id = marker_biome_id
	minimum_distance_from_spawn = marker_minimum_distance_from_spawn
	minimum_distance_from_other_poi = marker_minimum_distance_from_other_poi
