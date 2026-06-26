class_name PlayerBuildingInteractor
extends Node

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")

var _player: GamePlayer
var _building_layer: WorldBuildingLayer
var _construction_controller: Node

## Assigns dependencies used by player building actions.
func setup(player: GamePlayer, building_layer: WorldBuildingLayer, construction_controller: Node) -> void:
	_player = player
	_building_layer = building_layer
	_construction_controller = construction_controller

## Places one crafted campfire item through the construction controller when available.
func place_campfire() -> bool:
	if _player == null:
		return false
	var can_place_with_controller := _construction_controller != null and _construction_controller.has_method("try_place_existing_at_scene_position")
	if _building_layer == null and not can_place_with_controller:
		_player.set_last_interaction_message("当前无法放置火堆")
		return false
	if not _player.get_inventory().remove_item(PlayerCraftingSystem.CAMPFIRE, 1):
		_player.set_last_interaction_message("背包中没有火堆")
		return false
	if can_place_with_controller:
		var placed := bool(_construction_controller.call("try_place_existing_at_scene_position", BuildingCatalogScript.CAMPFIRE, _player.global_position))
		if not placed:
			_player.get_inventory().add_item(PlayerCraftingSystem.CAMPFIRE, 1)
			_player.set_last_interaction_message("营火放置失败：%s" % _get_construction_error())
			return false
		_player.set_last_interaction_message("火堆已经点燃")
		_player.emit_campfire_placed(_player.global_position)
		return true
	var campfire := _building_layer.place_campfire(_player.global_position)
	if campfire == null:
		_player.get_inventory().add_item(PlayerCraftingSystem.CAMPFIRE, 1)
		_player.set_last_interaction_message("火堆放置失败")
		return false
	_player.set_last_interaction_message("火堆已经点燃")
	_player.emit_campfire_placed(_player.global_position)
	return true

## Builds one catalog building at the owning player's current scene position.
func build_catalog_building(building_id: String) -> bool:
	if _player == null:
		return false
	if _construction_controller == null or not _construction_controller.has_method("try_build_at_scene_position"):
		_player.set_last_interaction_message("当前无法建造")
		return false
	var built := bool(_construction_controller.call("try_build_at_scene_position", building_id, _player.global_position))
	if built:
		_player.set_last_interaction_message("建造完成")
		if building_id == BuildingCatalogScript.CAMPFIRE:
			_player.emit_campfire_placed(_player.global_position)
		return true
	_player.set_last_interaction_message("建造失败：%s" % _get_construction_error())
	return false

func _get_construction_error() -> String:
	if _construction_controller != null and _construction_controller.has_method("get_last_error"):
		return String(_construction_controller.call("get_last_error"))
	return ""
