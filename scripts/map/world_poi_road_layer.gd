class_name WorldPoiRoadLayer
extends Node2D

@export var world_generator_path: NodePath
@export var ground_layer_path: NodePath
@export_range(1.0, 24.0, 1.0) var road_width: float = 4.0

var _map_data: WorldMapData
var _ground_layer: WorldGroundTileLayer
var _rendered_poi_positions: Array[Vector2] = []
var _rendered_road_cells: Array[Vector2] = []

func _ready() -> void:
	_ground_layer = get_node_or_null(ground_layer_path) as WorldGroundTileLayer
	var generator := get_node_or_null(world_generator_path) as WorldGenerator

	if generator != null:
		generator.world_generated.connect(_on_world_generated)

		if generator.last_map_data != null:
			set_map_data(generator.last_map_data)

func _draw() -> void:
	for road_position in _rendered_road_cells:
		draw_circle(road_position, road_width, Color(0.46, 0.34, 0.20, 0.72))

	for marker in _map_data.points_of_interest if _map_data != null else []:
		var position := _map_to_scene_position(marker.world_position)
		var color := _get_poi_color(marker.poi_type)
		draw_circle(position, 14.0, Color(0.03, 0.03, 0.03, 0.72))
		draw_circle(position, 10.0, color)
		draw_line(position + Vector2(-9.0, 0.0), position + Vector2(9.0, 0.0), Color(1.0, 0.94, 0.65, 0.75), 2.0)

## Replaces the map data used for procedural POI and road rendering.
func set_map_data(map_data: WorldMapData) -> void:
	_map_data = map_data
	_rebuild_render_cache()
	queue_redraw()

## Returns how many generated points of interest this layer will draw.
func get_rendered_poi_count() -> int:
	return _rendered_poi_positions.size()

## Returns how many generated road cells this layer will draw.
func get_rendered_road_cell_count() -> int:
	return _rendered_road_cells.size()

func _on_world_generated(map_data: WorldMapData) -> void:
	set_map_data(map_data)

func _rebuild_render_cache() -> void:
	_rendered_poi_positions.clear()
	_rendered_road_cells.clear()

	if _map_data == null:
		return

	for marker in _map_data.points_of_interest:
		_rendered_poi_positions.append(_map_to_scene_position(marker.world_position))

	var road_cells: Dictionary = {}
	for path in _map_data.road_paths:
		for cell_position in path.cells:
			road_cells[cell_position] = true

	for cell_position in road_cells.keys():
		_rendered_road_cells.append(_cell_to_scene_position(cell_position))

func _map_to_scene_position(world_position: Vector2) -> Vector2:
	if _ground_layer != null:
		return _ground_layer.world_to_map_position(world_position)

	if _map_data == null:
		return world_position

	return world_position / float(maxi(_map_data.cell_size, 1)) * 64.0

func _cell_to_scene_position(cell_position: Vector2i) -> Vector2:
	if _map_data == null:
		return Vector2(cell_position) * 64.0 + Vector2.ONE * 32.0

	return _map_to_scene_position(_map_data.cell_to_world_center(cell_position))

func _get_poi_color(poi_type: String) -> Color:
	match poi_type:
		WorldPointOfInterestType.VILLAGE:
			return Color(0.95, 0.76, 0.35)
		WorldPointOfInterestType.ABANDONED_SHRINE:
			return Color(0.62, 0.72, 1.0)
		WorldPointOfInterestType.CAVE_ENTRANCE:
			return Color(0.38, 0.34, 0.35)
		WorldPointOfInterestType.SPIRIT_VEIN:
			return Color(0.35, 0.96, 0.72)
		WorldPointOfInterestType.BOSS_ALTAR:
			return Color(0.92, 0.18, 0.16)
		_:
			return Color(0.8, 0.8, 0.8)
