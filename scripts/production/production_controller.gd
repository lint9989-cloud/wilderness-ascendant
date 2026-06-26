class_name ProductionController
extends Node

const ProductionCatalogScript := preload("res://scripts/production/production_catalog.gd")

@export var player_path: NodePath
@export var building_layer_path: NodePath
@export var cultivation_controller_path: NodePath

var _player: GamePlayer
var _building_layer: WorldBuildingLayer
var _cultivation_controller: CultivationController
var _test_realm: PlayerCultivationState.Realm = PlayerCultivationState.Realm.MORTAL
var _uses_test_realm: bool = false
var _last_error: String = ""

func _ready() -> void:
	_player = get_node_or_null(player_path) as GamePlayer
	_building_layer = get_node_or_null(building_layer_path) as WorldBuildingLayer
	_cultivation_controller = get_node_or_null(cultivation_controller_path) as CultivationController

## Injects dependencies for headless tests without relying on scene paths.
func setup_for_tests(player: GamePlayer, building_layer: WorldBuildingLayer, realm: PlayerCultivationState.Realm) -> void:
	_player = player
	_building_layer = building_layer
	_test_realm = realm
	_uses_test_realm = true
	_last_error = ""

## Produces one recipe immediately when station, realm, and materials are available.
func produce_recipe(recipe_id: String) -> bool:
	_last_error = ""
	var recipe := ProductionCatalogScript.get_recipe(recipe_id)
	if recipe == null:
		_last_error = "unknown_recipe"
		return false
	if _get_realm() < int(recipe.unlock_realm):
		_last_error = "realm_locked"
		return false
	if _building_layer == null or not _building_layer.has_building(recipe.station_building_id):
		_last_error = "missing_station"
		return false
	var inventory := _get_inventory()
	if inventory == null or not inventory.has_items(recipe.input_materials):
		_last_error = "missing_materials"
		return false
	if not inventory.remove_items(recipe.input_materials):
		_last_error = "material_removal_failed"
		return false
	inventory.add_item(recipe.output_item_id, recipe.output_amount)
	return true

## Returns the latest production failure reason.
func get_last_error() -> String:
	return _last_error

func _get_inventory() -> PlayerInventory:
	if _player == null:
		return null
	return _player.get_inventory()

func _get_realm() -> int:
	if _uses_test_realm:
		return int(_test_realm)
	if _cultivation_controller == null:
		return int(PlayerCultivationState.Realm.MORTAL)
	return int(_cultivation_controller.get_cultivation_state().get_realm())
