class_name WorldDebugRenderer
extends Node2D

const TILE_SOURCE_SIZE: int = 64
const VARIANTS_PER_BIOME: int = 3
const ROAD_TILE_INDEX: int = 15

@export var world_generator_path: NodePath
@export_file("*.png") var tile_atlas_path: String = "res://art/generated/world_tiles.png"
@export var use_tile_atlas: bool = true
@export var debug_cell_size: float = 4.0
@export var show_grid: bool = false
@export var show_roads: bool = true
@export var show_resources: bool = true
@export var show_points_of_interest: bool = true
@export var show_spawn: bool = true

var _map_data: WorldMapData
var _tile_atlas: Texture2D

func _ready() -> void:
	_load_tile_atlas()

	var generator := get_node_or_null(world_generator_path) as WorldGenerator

	if generator == null:
		push_warning("WorldDebugRenderer could not find a WorldGenerator node.")
		return

	generator.world_generated.connect(_on_world_generated)

	if generator.last_map_data != null:
		set_map_data(generator.last_map_data)

func _draw() -> void:
	if _map_data == null:
		return

	for x in range(_map_data.width):
		for y in range(_map_data.height):
			var cell: WorldCellData = _map_data.cells[x][y]
			_draw_ground_cell(x, y, cell)

	if show_grid and debug_cell_size >= 4.0:
		_draw_grid()

	if show_roads:
		_draw_road_cells()

	if show_resources:
		_draw_resource_markers()

	if show_points_of_interest:
		_draw_point_of_interest_markers()

	if show_spawn:
		_draw_spawn_marker()

## Replaces the displayed map data and schedules a redraw.
func set_map_data(map_data: WorldMapData) -> void:
	_map_data = map_data
	queue_redraw()

## Reloads optional visual resources and redraws the current debug map.
func refresh_display() -> void:
	_tile_atlas = null
	_load_tile_atlas()
	queue_redraw()

## Returns the visual center of the debug map for camera reset logic.
func get_debug_map_center() -> Vector2:
	if _map_data == null:
		return Vector2.ZERO

	return Vector2(_map_data.width, _map_data.height) * debug_cell_size * 0.5

## Converts world-space pixel coordinates to the current debug-map coordinates.
func world_to_debug_position(world_position: Vector2) -> Vector2:
	if _map_data == null:
		return Vector2.ZERO

	return world_position / float(_map_data.cell_size) * debug_cell_size

func _on_world_generated(map_data: WorldMapData) -> void:
	set_map_data(map_data)

func _load_tile_atlas() -> void:
	if not use_tile_atlas:
		return

	_tile_atlas = load(tile_atlas_path) as Texture2D

	if _tile_atlas == null:
		var image := Image.new()
		var error := image.load(tile_atlas_path)

		if error == OK:
			_tile_atlas = ImageTexture.create_from_image(image)

	if _tile_atlas == null:
		push_warning("WorldDebugRenderer could not load tile atlas: %s" % tile_atlas_path)

func _draw_ground_cell(x: int, y: int, cell: WorldCellData) -> void:
	var cell_rect := Rect2(
		Vector2(x * debug_cell_size, y * debug_cell_size),
		Vector2(debug_cell_size, debug_cell_size)
	)

	if _tile_atlas == null:
		draw_rect(cell_rect, _get_biome_color(cell.biome_id), true)
	else:
		var tile_index := _get_biome_tile_index(cell.biome_id, x, y)
		_draw_tile_index(cell_rect, tile_index)

func _draw_tile_index(cell_rect: Rect2, tile_index: int) -> void:
	var source_rect := Rect2(
		Vector2(tile_index * TILE_SOURCE_SIZE, 0.0),
		Vector2(TILE_SOURCE_SIZE, TILE_SOURCE_SIZE)
	)
	draw_texture_rect_region(_tile_atlas, cell_rect, source_rect)

func _get_biome_tile_index(biome_id: int, x: int, y: int) -> int:
	var base_index := biome_id * VARIANTS_PER_BIOME
	var variant := _get_cell_variant(x, y, biome_id)
	return base_index + variant

func _get_cell_variant(x: int, y: int, salt: int) -> int:
	var hash_value := int(x * 928371 + y * 689287 + salt * 19349663)
	hash_value = abs(hash_value ^ (hash_value >> 11))
	return hash_value % VARIANTS_PER_BIOME

func _get_biome_color(biome_id: int) -> Color:
	match biome_id:
		BiomeType.Id.MORTAL_VALLEY:
			return Color(0.31, 0.58, 0.28)
		BiomeType.Id.SPIRIT_BAMBOO_FOREST:
			return Color(0.18, 0.72, 0.52)
		BiomeType.Id.CORRUPTED_WOOD_FOREST:
			return Color(0.34, 0.23, 0.38)
		BiomeType.Id.YIN_MIST_SWAMP:
			return Color(0.12, 0.34, 0.38)
		BiomeType.Id.SWORD_GRAVE_WASTELAND:
			return Color(0.58, 0.53, 0.44)
		_:
			return Color(0.85, 0.1, 0.1)

func _draw_grid() -> void:
	var map_pixel_size := Vector2(_map_data.width, _map_data.height) * debug_cell_size
	var grid_color := Color(0.05, 0.07, 0.06, 0.12)

	for x in range(_map_data.width + 1):
		var x_position := x * debug_cell_size
		draw_line(Vector2(x_position, 0.0), Vector2(x_position, map_pixel_size.y), grid_color)

	for y in range(_map_data.height + 1):
		var y_position := y * debug_cell_size
		draw_line(Vector2(0.0, y_position), Vector2(map_pixel_size.x, y_position), grid_color)

func _draw_road_cells() -> void:
	var road_color := Color(0.72, 0.58, 0.36, 0.86)
	var road_size := maxf(1.4, debug_cell_size * 0.72)
	var road_offset := Vector2.ONE * ((debug_cell_size - road_size) * 0.5)

	for path in _map_data.road_paths:
		for cell_position in path.cells:
			if _tile_atlas != null:
				var cell_rect := Rect2(
					Vector2(cell_position.x * debug_cell_size, cell_position.y * debug_cell_size),
					Vector2(debug_cell_size, debug_cell_size)
				)
				_draw_tile_index(cell_rect, ROAD_TILE_INDEX)
			else:
				var road_rect := Rect2(
					Vector2(cell_position.x * debug_cell_size, cell_position.y * debug_cell_size) + road_offset,
					Vector2(road_size, road_size)
				)
				draw_rect(road_rect, road_color, true)

func _draw_resource_markers() -> void:
	for marker in _map_data.resource_markers:
		var debug_position := _world_position_to_debug_position(marker.world_position)
		draw_circle(debug_position, 2.4, _get_resource_color(marker.resource_type))

func _draw_point_of_interest_markers() -> void:
	for marker in _map_data.points_of_interest:
		var debug_position := _world_position_to_debug_position(marker.world_position)
		var color := _get_point_of_interest_color(marker.poi_type)
		draw_circle(debug_position, 6.0, Color(0.03, 0.03, 0.03, 0.9))
		draw_circle(debug_position, 4.5, color)

func _draw_spawn_marker() -> void:
	if not _map_data.is_in_bounds(_map_data.spawn_cell):
		return

	var debug_position := _world_position_to_debug_position(_map_data.spawn_world_position)
	draw_circle(debug_position, 7.0, Color(1.0, 0.94, 0.38, 0.95))
	draw_circle(debug_position, 3.2, Color(0.08, 0.08, 0.05, 0.95))

func _world_position_to_debug_position(world_position: Vector2) -> Vector2:
	return world_position / float(_map_data.cell_size) * debug_cell_size

func _get_resource_color(resource_type: String) -> Color:
	match resource_type:
		WorldResourceType.TREE:
			return Color(0.09, 0.28, 0.11)
		WorldResourceType.STONE:
			return Color(0.72, 0.74, 0.72)
		WorldResourceType.GRASS:
			return Color(0.72, 0.86, 0.28)
		WorldResourceType.FOOD:
			return Color(0.94, 0.31, 0.26)
		_:
			return Color(1.0, 1.0, 1.0)

func _get_point_of_interest_color(poi_type: String) -> Color:
	match poi_type:
		WorldPointOfInterestType.VILLAGE:
			return Color(1.0, 0.65, 0.18)
		WorldPointOfInterestType.ABANDONED_SHRINE:
			return Color(0.78, 0.82, 1.0)
		WorldPointOfInterestType.CAVE_ENTRANCE:
			return Color(0.09, 0.07, 0.06)
		WorldPointOfInterestType.SPIRIT_VEIN:
			return Color(0.35, 0.98, 0.95)
		WorldPointOfInterestType.BOSS_ALTAR:
			return Color(0.95, 0.12, 0.12)
		_:
			return Color(1.0, 1.0, 1.0)
