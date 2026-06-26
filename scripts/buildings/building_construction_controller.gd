class_name BuildingConstructionController
extends Node

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const BuildingPlacementValidatorScript := preload("res://scripts/buildings/building_placement_validator.gd")

@export var player_path: NodePath
@export var building_layer_path: NodePath
@export var world_generator_path: NodePath
@export var ground_layer_path: NodePath
@export var cultivation_controller_path: NodePath

var _player: Node
var _building_layer: WorldBuildingLayer
var _map_data: WorldMapData
var _ground_layer: WorldGroundTileLayer
var _cultivation_controller: CultivationController
var _validator := BuildingPlacementValidatorScript.new()
var _last_error: String = ""

func _ready() -> void:
	_player = get_node_or_null(player_path)
	_building_layer = get_node_or_null(building_layer_path) as WorldBuildingLayer
	_ground_layer = get_node_or_null(ground_layer_path) as WorldGroundTileLayer
	_cultivation_controller = get_node_or_null(cultivation_controller_path) as CultivationController

	var generator := get_node_or_null(world_generator_path) as WorldGenerator
	if generator == null:
		return

	generator.world_generated.connect(_on_world_generated)
	_map_data = generator.last_map_data

## Injects construction dependencies for headless tests without relying on scene paths.
func setup_for_tests(player: Node, building_layer: WorldBuildingLayer, map_data: WorldMapData) -> void:
	_player = player
	_building_layer = building_layer
	_map_data = map_data
	_ground_layer = null
	_cultivation_controller = null
	_last_error = ""

## Attempts to consume materials and place a complete building at the requested logical cell.
func try_build_at_cell(building_id: String, cell_position: Vector2i) -> bool:
	_last_error = ""

	var definition: RefCounted = BuildingCatalogScript.get_building(building_id)
	if definition == null:
		_last_error = "unknown_building"
		return false

	if not _is_unlocked(definition):
		_last_error = "realm_locked"
		return false

	if _map_data == null or not _validator.can_place_building(_map_data, building_id, cell_position):
		_last_error = "invalid_placement"
		return false

	var inventory := _get_inventory()
	if inventory == null or not inventory.has_items(definition.get("recipe")):
		_last_error = "missing_materials"
		return false

	if not inventory.remove_items(definition.get("recipe")):
		_last_error = "material_removal_failed"
		return false

	var placed := _place_building(building_id, cell_position)
	if placed == null:
		_refund_materials(inventory, definition.get("recipe"))
		_last_error = "placement_failed"
		return false

	_map_data.mark_structure_footprint(cell_position, definition.get("footprint"))
	return true

## Attempts to build at a rendered scene position by resolving it to a logical map cell.
func try_build_at_scene_position(building_id: String, scene_position: Vector2) -> bool:
	if _map_data == null:
		_last_error = "missing_map"
		return false

	return try_build_at_cell(building_id, _scene_position_to_cell(scene_position))

## Attempts to place an already-crafted building item while still validating and reserving map data.
func try_place_existing_at_scene_position(building_id: String, scene_position: Vector2) -> bool:
	_last_error = ""

	var definition: RefCounted = BuildingCatalogScript.get_building(building_id)
	if definition == null:
		_last_error = "unknown_building"
		return false

	if not _is_unlocked(definition):
		_last_error = "realm_locked"
		return false

	if _map_data == null:
		_last_error = "missing_map"
		return false

	var cell_position := _scene_position_to_cell(scene_position)
	if not _validator.can_place_building(_map_data, building_id, cell_position):
		_last_error = "invalid_placement"
		return false

	var placed := _place_building(building_id, cell_position)
	if placed == null:
		_last_error = "placement_failed"
		return false

	_map_data.mark_structure_footprint(cell_position, definition.get("footprint"))
	return true

## Returns the most recent construction failure reason as a compact debug string.
func get_last_error() -> String:
	return _last_error

func _on_world_generated(map_data: WorldMapData) -> void:
	_map_data = map_data

func _get_inventory() -> PlayerInventory:
	if _player == null or not _player.has_method("get_inventory"):
		return null

	return _player.call("get_inventory") as PlayerInventory

func _is_unlocked(definition: RefCounted) -> bool:
	return _get_realm() >= int(definition.get("unlock_realm"))

func _get_realm() -> PlayerCultivationState.Realm:
	if _cultivation_controller == null:
		return PlayerCultivationState.Realm.MORTAL

	return _cultivation_controller.get_cultivation_state().get_realm()

func _place_building(building_id: String, cell_position: Vector2i) -> Node2D:
	if _building_layer == null:
		return null

	return _building_layer.place_building(building_id, _get_scene_position(cell_position))

func _get_scene_position(cell_position: Vector2i) -> Vector2:
	var world_position := _map_data.cell_to_world_center(cell_position)
	if _ground_layer != null:
		return _ground_layer.world_to_map_position(world_position)

	return world_position

func _scene_position_to_cell(scene_position: Vector2) -> Vector2i:
	if _ground_layer != null:
		var render_cell_size := maxf(_ground_layer.render_cell_size, 1.0)
		return Vector2i(
			int(floor(scene_position.x / render_cell_size)),
			int(floor(scene_position.y / render_cell_size))
		)

	var cell_size := maxf(float(_map_data.cell_size), 1.0)
	return Vector2i(
		int(floor(scene_position.x / cell_size)),
		int(floor(scene_position.y / cell_size))
	)

func _refund_materials(inventory: PlayerInventory, recipe: Dictionary) -> void:
	for material_id in recipe.keys():
		inventory.add_item(String(material_id), int(recipe[material_id]))
