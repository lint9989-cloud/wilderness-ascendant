class_name WorldGroundTileLayer
extends TileMapLayer

@export var world_generator_path: NodePath
@export var target_biome_id: int = BiomeType.Id.MORTAL_VALLEY
@export_range(0, 8, 1) var terrain_set_id: int = 0
@export_range(0, 32, 1) var terrain_id: int = 0
@export_range(16.0, 256.0, 1.0) var render_cell_size: float = 64.0
@export var auto_scale_to_render_cell_size: bool = true

var _map_data: WorldMapData

func _ready() -> void:
	_update_layer_scale()

	var generator := get_node_or_null(world_generator_path) as WorldGenerator

	if generator == null:
		push_warning("WorldGroundTileLayer could not find a WorldGenerator node.")
		return

	generator.world_generated.connect(_on_world_generated)

	if generator.last_map_data != null:
		set_map_data(generator.last_map_data)

## Replaces the displayed map data and redraws this terrain layer.
func set_map_data(map_data: WorldMapData) -> void:
	_map_data = map_data
	_render_target_biome()

## Returns the center of the rendered map in scene coordinates.
func get_map_center() -> Vector2:
	if _map_data == null:
		return Vector2.ZERO

	return Vector2(_map_data.width, _map_data.height) * render_cell_size * 0.5

## Returns the rendered map size in scene coordinates.
func get_map_size() -> Vector2:
	if _map_data == null:
		return Vector2.ZERO

	return Vector2(_map_data.width, _map_data.height) * render_cell_size

## Compatibility hook used by the shared camera controller.
func get_debug_map_center() -> Vector2:
	return get_map_center()

## Converts logical world-pixel positions into this layer's rendered scene coordinates.
func world_to_map_position(world_position: Vector2) -> Vector2:
	if _map_data == null:
		return Vector2.ZERO

	return world_position / float(_map_data.cell_size) * render_cell_size

## Redraws the layer after TileSet terrain rules are edited in the editor.
func refresh_terrain_cells() -> void:
	_render_target_biome()

func _on_world_generated(map_data: WorldMapData) -> void:
	set_map_data(map_data)

func _update_layer_scale() -> void:
	if not auto_scale_to_render_cell_size:
		return

	if tile_set == null:
		return

	var tile_size := tile_set.tile_size

	if tile_size.x <= 0 or tile_size.y <= 0:
		return

	scale = Vector2(
		render_cell_size / float(tile_size.x),
		render_cell_size / float(tile_size.y)
	)

func _render_target_biome() -> void:
	if _map_data == null:
		return

	if tile_set == null:
		push_warning("WorldGroundTileLayer needs an assigned TileSet.")
		return

	clear()

	var target_cells: Array[Vector2i] = []

	for x in range(_map_data.width):
		for y in range(_map_data.height):
			var cell: WorldCellData = _map_data.cells[x][y]

			if cell.biome_id == target_biome_id:
				target_cells.append(Vector2i(x, y))

	if target_cells.is_empty():
		return

	set_cells_terrain_connect(target_cells, terrain_set_id, terrain_id, true)
