class_name GrassDecorationLayer
extends Node2D

@export var world_generator_path: NodePath
@export var ground_layer_path: NodePath
@export_file("*.png") var decoration_atlas_path: String = "res://assets/ground_overlays/grass_decoration_atlas.png"
@export var target_biome_id: int = BiomeType.Id.MORTAL_VALLEY
@export_range(1, 256, 1) var atlas_cell_size: int = 80

@export_group("Grass Decoration Tuning")
## 中文说明：单个草地装饰在地图上显示的大小。
@export_range(32.0, 192.0, 1.0) var decoration_size: float = 80.0
## 中文说明：草地装饰相对格子中心的随机偏移范围。
@export_range(0.0, 64.0, 1.0) var placement_jitter: float = 16.0
## 中文说明：数值越高，每格额外叠加的小草越多。
@export_range(0.0, 1.0, 0.01) var decoration_density: float = 0.18
## 中文说明：数值越低，触发额外小草的区域越多；基础小草不受它影响。
@export_range(-1.0, 1.0, 0.01) var noise_threshold: float = -0.12
## 中文说明：控制额外小草的斑块大小；数值越低，斑块越大。
@export_range(0.001, 1.0, 0.001) var noise_frequency: float = 0.16
## 中文说明：控制手绘黑色线条的透明度/强度。
@export_range(0.0, 1.0, 0.01) var opacity: float = 0.88

@export_group("Grass Decoration Avoidance")
@export var avoid_roads: bool = true
@export var avoid_resources: bool = true
@export var avoid_points_of_interest: bool = true
## 中文说明：出生点周围清空半径；出生格本身仍保留小草。
@export_range(0, 8, 1) var spawn_clear_radius_cells: int = 0
@export_group("")

var _map_data: WorldMapData
var _ground_layer: WorldGroundTileLayer
var _decoration_texture: Texture2D
var _density_noise := FastNoiseLite.new()
var _target_rects: Array[Rect2] = []
var _source_rects: Array[Rect2] = []

func _ready() -> void:
	_ground_layer = get_node_or_null(ground_layer_path) as WorldGroundTileLayer
	_load_decoration_texture()

	var generator := get_node_or_null(world_generator_path) as WorldGenerator

	if generator == null:
		push_warning("GrassDecorationLayer could not find a WorldGenerator node.")
		return

	generator.world_generated.connect(_on_world_generated)

	if generator.last_map_data != null:
		set_map_data(generator.last_map_data)

func _draw() -> void:
	if _decoration_texture == null:
		return

	for index in range(_target_rects.size()):
		draw_texture_rect_region(
			_decoration_texture,
			_target_rects[index],
			_source_rects[index],
			Color(1.0, 1.0, 1.0, opacity)
		)

## Replaces the map data used by the decorative grass atlas layer.
func set_map_data(map_data: WorldMapData) -> void:
	_map_data = map_data
	_rebuild_decoration_placements()
	queue_redraw()

## Reloads the grass atlas and rebuilds deterministic decoration placements.
func refresh_overlay() -> void:
	_decoration_texture = null
	_load_decoration_texture()
	_rebuild_decoration_placements()
	queue_redraw()

func _on_world_generated(map_data: WorldMapData) -> void:
	set_map_data(map_data)

func _load_decoration_texture() -> void:
	if ResourceLoader.exists(decoration_atlas_path, "Texture2D"):
		_decoration_texture = load(decoration_atlas_path) as Texture2D

		if _decoration_texture != null:
			return

	var image := Image.new()
	var error := image.load(decoration_atlas_path)

	if error == OK:
		_decoration_texture = ImageTexture.create_from_image(image)
		return

	push_warning("GrassDecorationLayer could not load decoration atlas: %s" % decoration_atlas_path)

func _rebuild_decoration_placements() -> void:
	_target_rects.clear()
	_source_rects.clear()

	if _map_data == null or _ground_layer == null or _decoration_texture == null:
		return

	var atlas_columns: int = int(_decoration_texture.get_width() / atlas_cell_size)
	var atlas_rows: int = int(_decoration_texture.get_height() / atlas_cell_size)

	if atlas_columns <= 0 or atlas_rows <= 0:
		push_warning("GrassDecorationLayer decoration atlas has no valid %sx%s frames." % [atlas_cell_size, atlas_cell_size])
		return

	_density_noise.seed = _map_data.seed + 22001
	_density_noise.frequency = noise_frequency
	_density_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX

	for x in range(_map_data.width):
		for y in range(_map_data.height):
			var cell_position := Vector2i(x, y)
			var cell: WorldCellData = _map_data.cells[x][y]

			if not _should_draw_decoration(cell, cell_position):
				continue

			_add_cell_decoration(cell_position, 0, atlas_columns, atlas_rows)

			var extra_decoration_count := _get_extra_decoration_count(cell_position)

			for decoration_index in range(extra_decoration_count):
				_add_cell_decoration(cell_position, decoration_index + 1, atlas_columns, atlas_rows)

func _should_draw_decoration(cell: WorldCellData, cell_position: Vector2i) -> bool:
	if cell.biome_id != target_biome_id:
		return false

	if cell_position == _map_data.spawn_cell:
		return true

	if avoid_roads and cell.has_road:
		return false

	if avoid_resources and not cell.resource_id.is_empty():
		return false

	if avoid_points_of_interest and not cell.point_of_interest_id.is_empty():
		return false

	if spawn_clear_radius_cells > 0 and cell_position.distance_to(_map_data.spawn_cell) <= float(spawn_clear_radius_cells):
		return false

	return true

func _add_cell_decoration(
	cell_position: Vector2i,
	decoration_index: int,
	atlas_columns: int,
	atlas_rows: int
) -> void:
	_target_rects.append(_create_target_rect(cell_position, decoration_index))
	_source_rects.append(_create_source_rect(cell_position, decoration_index, atlas_columns, atlas_rows))

func _get_extra_decoration_count(cell_position: Vector2i) -> int:
	var noise_value := _density_noise.get_noise_2d(float(cell_position.x), float(cell_position.y))

	if noise_value < noise_threshold:
		return 0

	var threshold_span := maxf(0.001, 1.0 - noise_threshold)
	var noise_weight := clampf((noise_value - noise_threshold) / threshold_span, 0.0, 1.0)
	var extra_probability := decoration_density * noise_weight
	var extra_count := 0

	if _hash_float(cell_position.x, cell_position.y, 101) <= extra_probability:
		extra_count += 1

	if _hash_float(cell_position.x, cell_position.y, 127) <= extra_probability * 0.35:
		extra_count += 1

	return extra_count

func _create_target_rect(cell_position: Vector2i, decoration_index: int) -> Rect2:
	var render_cell_size := _ground_layer.render_cell_size
	var cell_center := Vector2(cell_position) * render_cell_size + Vector2.ONE * render_cell_size * 0.5
	var jitter := Vector2(
		(_hash_float(cell_position.x, cell_position.y, 211 + decoration_index * 41) * 2.0 - 1.0) * placement_jitter,
		(_hash_float(cell_position.x, cell_position.y, 307 + decoration_index * 41) * 2.0 - 1.0) * placement_jitter
	)
	var decoration_extent := Vector2.ONE * decoration_size

	return Rect2(cell_center - decoration_extent * 0.5 + jitter, decoration_extent)

func _create_source_rect(
	cell_position: Vector2i,
	decoration_index: int,
	atlas_columns: int,
	atlas_rows: int
) -> Rect2:
	var frame_count := atlas_columns * atlas_rows
	var frame_index := int(floor(_hash_float(cell_position.x, cell_position.y, 401 + decoration_index * 53) * float(frame_count)))
	frame_index = clampi(frame_index, 0, frame_count - 1)

	var frame_x := frame_index % atlas_columns
	var frame_y: int = int(frame_index / atlas_columns)
	var source_origin := Vector2(float(frame_x * atlas_cell_size), float(frame_y * atlas_cell_size))

	return Rect2(source_origin, Vector2.ONE * float(atlas_cell_size))

func _hash_float(x: int, y: int, salt: int) -> float:
	var value := int(x * 374761393 + y * 668265263 + salt * 1442695041 + _map_data.seed * 31)
	value = (value ^ (value >> 13)) * 1274126177
	value = value ^ (value >> 16)
	return float(abs(value) % 10000) / 9999.0
