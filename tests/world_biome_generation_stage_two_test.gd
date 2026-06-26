extends SceneTree

const WorldGeneratorScript := preload("res://scripts/world/world_generator.gd")

const EXPECTED_MAP_WIDTH: int = 256
const EXPECTED_MAP_HEIGHT: int = 256
const EXPECTED_CELL_SIZE: int = 64
const ISOLATED_RATIO_LIMIT: float = 0.01
const NOISE_RANGE_MINIMUM: float = 0.01

func _init() -> void:
	var generator: WorldGenerator = _create_stage_two_generator()
	var first_map: WorldMapData = generator.generate_world(1001)
	var first_signature := first_map.build_reproduction_signature()
	var repeated_map: WorldMapData = generator.generate_world(1001)
	var repeated_signature := repeated_map.build_reproduction_signature()

	if first_signature != repeated_signature:
		printerr("Stage two seed reproduction failed: %s != %s" % [first_signature, repeated_signature])
		_finish(generator, 1)
		return

	var different_map: WorldMapData = generator.generate_world(1002)
	var different_signature := different_map.build_reproduction_signature()

	if first_signature == different_signature:
		printerr("Stage two different seeds produced the same signature: %s" % first_signature)
		_finish(generator, 1)
		return

	var test_maps: Array[WorldMapData] = [first_map, different_map, generator.generate_world(20240617)]

	for map_data in test_maps:
		if not _validate_stage_two_map(map_data):
			_finish(generator, 1)
			return

	print("Stage two biome generation test passed.")
	print("Seed 1001 signature: %s" % first_signature)
	print("Seed 1002 signature: %s" % different_signature)
	print("Seed 1001 counts: %s" % [first_map.get_biome_counts()])
	print("Seed 1001 isolated cells: %s" % first_map.count_isolated_biome_cells())
	_finish(generator, 0)

func _create_stage_two_generator() -> WorldGenerator:
	var generator: WorldGenerator = WorldGeneratorScript.new()
	generator.map_width = EXPECTED_MAP_WIDTH
	generator.map_height = EXPECTED_MAP_HEIGHT
	generator.cell_size = EXPECTED_CELL_SIZE
	generator.auto_generate_on_ready = false
	generator.generate_spawn_and_starting_resources = false
	generator.generate_ecology_resources = false
	generator.generate_points_of_interest = false
	generator.generate_roads = false
	return generator

func _validate_stage_two_map(map_data: WorldMapData) -> bool:
	if map_data.width != EXPECTED_MAP_WIDTH or map_data.height != EXPECTED_MAP_HEIGHT:
		printerr("Unexpected stage two map size: %sx%s" % [map_data.width, map_data.height])
		return false

	if map_data.cell_size != EXPECTED_CELL_SIZE:
		printerr("Unexpected stage two cell size: %s" % map_data.cell_size)
		return false

	if map_data.spawn_cell != Vector2i(-1, -1):
		printerr("Stage two should not generate spawn data: %s" % map_data.spawn_cell)
		return false

	if not map_data.resource_markers.is_empty() or not map_data.points_of_interest.is_empty():
		printerr("Stage two should stay pure biome data.")
		return false

	if not map_data.road_paths.is_empty() or map_data.count_road_cells() > 0:
		printerr("Stage two should not generate roads.")
		return false

	if not _validate_biome_areas(map_data):
		return false

	if not _validate_noise_channels(map_data):
		return false

	var isolated_count := map_data.count_isolated_biome_cells()
	var isolated_ratio := float(isolated_count) / float(map_data.width * map_data.height)

	if isolated_ratio > ISOLATED_RATIO_LIMIT:
		printerr("Too many isolated biome cells: %s ratio=%s" % [isolated_count, isolated_ratio])
		return false

	return true

func _validate_biome_areas(map_data: WorldMapData) -> bool:
	var counts := map_data.get_biome_counts()
	var mortal_count: int = counts.get(BiomeType.Id.MORTAL_VALLEY, 0)

	for biome_id in BiomeType.get_all_ids():
		var biome_count: int = counts.get(biome_id, 0)

		if biome_count <= 0:
			printerr("Expected every core biome to appear. Counts=%s" % [counts])
			return false

		if biome_id != BiomeType.Id.MORTAL_VALLEY and mortal_count <= biome_count:
			printerr("Expected mortal valley to remain the largest biome. Counts=%s" % [counts])
			return false

	return true

func _validate_noise_channels(map_data: WorldMapData) -> bool:
	var height_range := Vector2(INF, -INF)
	var moisture_range := Vector2(INF, -INF)
	var spirit_range := Vector2(INF, -INF)
	var yin_range := Vector2(INF, -INF)

	for x in range(map_data.width):
		for y in range(map_data.height):
			var cell: WorldCellData = map_data.cells[x][y]
			height_range = _include_value(height_range, cell.height_value)
			moisture_range = _include_value(moisture_range, cell.moisture_value)
			spirit_range = _include_value(spirit_range, cell.spirit_value)
			yin_range = _include_value(yin_range, cell.yin_value)

	return (
		_validate_noise_range("height", height_range)
		and _validate_noise_range("moisture", moisture_range)
		and _validate_noise_range("spirit", spirit_range)
		and _validate_noise_range("yin", yin_range)
	)

func _include_value(current_range: Vector2, value: float) -> Vector2:
	return Vector2(minf(current_range.x, value), maxf(current_range.y, value))

func _validate_noise_range(label: String, value_range: Vector2) -> bool:
	var range_size := value_range.y - value_range.x

	if range_size < NOISE_RANGE_MINIMUM:
		printerr("Noise channel %s has too little variation: %s" % [label, value_range])
		return false

	if value_range.x < -1.01 or value_range.y > 1.01:
		printerr("Noise channel %s is outside expected FastNoiseLite range: %s" % [label, value_range])
		return false

	return true

func _finish(generator: Node, exit_code: int) -> void:
	if is_instance_valid(generator):
		generator.free()

	quit(exit_code)
