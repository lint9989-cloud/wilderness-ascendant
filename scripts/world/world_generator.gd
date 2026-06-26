class_name WorldGenerator
extends Node

signal world_generated(map_data: WorldMapData)

const WorldEcologyResourceGeneratorScript := preload("res://scripts/world/world_ecology_resource_generator.gd")

const DEFAULT_MAP_WIDTH: int = 256
const DEFAULT_MAP_HEIGHT: int = 256
const DEFAULT_CELL_SIZE: int = 64

@export var map_width: int = DEFAULT_MAP_WIDTH
@export var map_height: int = DEFAULT_MAP_HEIGHT
@export var cell_size: int = DEFAULT_CELL_SIZE

@export var world_seed: int = 1001
@export var use_random_seed: bool = false
@export var auto_generate_on_ready: bool = true

@export_range(0.001, 0.05, 0.001) var height_noise_frequency: float = 0.012
@export_range(0.001, 0.05, 0.001) var moisture_noise_frequency: float = 0.015
@export_range(0.001, 0.05, 0.001) var spirit_noise_frequency: float = 0.018
@export_range(0.001, 0.05, 0.001) var yin_noise_frequency: float = 0.014
@export_range(0, 4, 1) var biome_smoothing_iterations: int = 2
@export var guarantee_biome_regions: bool = true
@export var generate_spawn_and_starting_resources: bool = true
@export var generate_ecology_resources: bool = true
@export var generate_points_of_interest: bool = true
@export var generate_roads: bool = true

var last_map_data: WorldMapData

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	if auto_generate_on_ready:
		var seed_to_use := world_seed

		if use_random_seed:
			seed_to_use = create_random_seed()

		generate_world(seed_to_use)

## Generates a logical map only; renderers and spawners should read the returned data.
func generate_world(seed_value: int) -> WorldMapData:
	set_world_seed(seed_value)

	var map_data := WorldMapData.new()
	map_data.setup(world_seed, map_width, map_height, cell_size)

	var biome_generator := WorldBiomeGenerator.new()
	biome_generator.height_frequency = height_noise_frequency
	biome_generator.moisture_frequency = moisture_noise_frequency
	biome_generator.spirit_frequency = spirit_noise_frequency
	biome_generator.yin_frequency = yin_noise_frequency
	biome_generator.smoothing_iterations = biome_smoothing_iterations
	biome_generator.guarantee_regions = guarantee_biome_regions
	biome_generator.generate_biomes(map_data, world_seed)

	if generate_spawn_and_starting_resources:
		var spawn_generator := WorldSpawnGenerator.new()
		spawn_generator.generate_spawn_and_starting_resources(map_data, world_seed)

	if generate_ecology_resources:
		var ecology_generator := WorldEcologyResourceGeneratorScript.new()
		ecology_generator.generate_ecology_resources(map_data, world_seed)

	if generate_points_of_interest:
		var poi_generator := WorldPointOfInterestGenerator.new()
		poi_generator.generate_points_of_interest(map_data, world_seed)

	if generate_roads:
		var road_generator := WorldRoadGenerator.new()
		road_generator.generate_roads(map_data)

	last_map_data = map_data
	_print_generation_summary(map_data)
	world_generated.emit(map_data)

	return map_data

## Stores a controlled seed used by every random decision in world generation.
func set_world_seed(seed_value: int) -> void:
	world_seed = seed_value
	_rng.seed = world_seed

## Creates a new seed for fresh worlds without affecting deterministic generation.
func create_random_seed() -> int:
	var seed_rng := RandomNumberGenerator.new()
	seed_rng.randomize()
	return seed_rng.randi()

func _print_generation_summary(map_data: WorldMapData) -> void:
	var counts := map_data.get_biome_counts()
	var total_cells := map_data.width * map_data.height
	var count_text := ""

	for biome_id in BiomeType.get_all_ids():
		if not count_text.is_empty():
			count_text += " "

		count_text += "%s=%s" % [
			BiomeType.get_display_name(biome_id),
			counts.get(biome_id, 0),
		]

	print(
		"World generated seed=%s size=%sx%s cells=%s %s isolated=%s spawn=%s resources=%s poi=%s roads=%s road_cells=%s signature=%s"
		% [
			map_data.seed,
			map_data.width,
			map_data.height,
			total_cells,
			count_text,
			map_data.count_isolated_biome_cells(),
			map_data.spawn_cell,
			map_data.resource_markers.size(),
			map_data.points_of_interest.size(),
			map_data.road_paths.size(),
			map_data.count_road_cells(),
			map_data.build_reproduction_signature(),
		]
	)
