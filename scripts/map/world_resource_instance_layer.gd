class_name WorldResourceInstanceLayer
extends Node2D

@export var world_generator_path: NodePath
@export var ground_layer_path: NodePath
@export var tree_scene: PackedScene
@export var stone_scene: PackedScene
@export var grass_scene: PackedScene
@export var food_scene: PackedScene

var _map_data: WorldMapData
var _ground_layer: WorldGroundTileLayer
var _instances_by_marker_id: Dictionary = {}

func _ready() -> void:
	_ground_layer = get_node_or_null(ground_layer_path) as WorldGroundTileLayer

	var generator := get_node_or_null(world_generator_path) as WorldGenerator

	if generator == null:
		push_warning("WorldResourceInstanceLayer could not find a WorldGenerator node.")
		return

	generator.world_generated.connect(_on_world_generated)

	if generator.last_map_data != null:
		set_map_data(generator.last_map_data)

## Replaces the map data and respawns resource instances from logical markers.
func set_map_data(map_data: WorldMapData) -> void:
	_map_data = map_data
	_clear_instances()
	_spawn_resource_instances()

## Returns how many visible resource instances remain on this layer.
func count_available_resources() -> int:
	var count := 0

	for marker_id in _instances_by_marker_id.keys():
		var instance := _instances_by_marker_id[marker_id] as WorldResourceInstance

		if instance != null and instance.can_gather():
			count += 1

	return count

func _on_world_generated(map_data: WorldMapData) -> void:
	set_map_data(map_data)

func _clear_instances() -> void:
	for child in get_children():
		child.remove_from_group("gatherable_resource")
		child.free()

	_instances_by_marker_id.clear()

func _spawn_resource_instances() -> void:
	if _map_data == null or _ground_layer == null:
		return

	for marker in _map_data.resource_markers:
		var scene := _get_scene_for_resource_type(marker.resource_type)

		if scene == null:
			continue

		var instance := scene.instantiate() as WorldResourceInstance

		if instance == null:
			continue

		var scene_position := _ground_layer.world_to_map_position(marker.world_position)
		add_child(instance)
		instance.setup_from_marker(marker, scene_position)
		_instances_by_marker_id[marker.id] = instance

func _get_scene_for_resource_type(resource_type: String) -> PackedScene:
	match resource_type:
		WorldResourceType.TREE:
			return tree_scene
		WorldResourceType.STONE:
			return stone_scene
		WorldResourceType.GRASS:
			return grass_scene
		WorldResourceType.FOOD:
			return food_scene
		_:
			return null
