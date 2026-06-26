class_name WorldBuildingLayer
extends Node2D

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const BuildingInstanceScript := preload("res://scripts/buildings/building_instance.gd")
const CampfireInstanceScript := preload("res://scripts/buildings/campfire_instance.gd")

@export var campfire_scene: PackedScene
@export var generic_building_scene: PackedScene

## Places any catalog building at a scene position and returns the created instance.
func place_building(building_id: String, scene_position: Vector2) -> Node2D:
	var definition: RefCounted = BuildingCatalogScript.get_building(building_id)
	if definition == null:
		return null

	if building_id == BuildingCatalogScript.CAMPFIRE:
		return place_campfire(scene_position)

	if generic_building_scene == null:
		return null

	var building: BuildingInstanceScript = generic_building_scene.instantiate() as BuildingInstanceScript
	if building == null:
		return null

	add_child(building)
	building.global_position = scene_position
	building.setup_from_definition(definition)
	return building

## Places a campfire at a scene position and returns the created instance.
func place_campfire(scene_position: Vector2) -> CampfireInstanceScript:
	if campfire_scene == null:
		return null

	var campfire: CampfireInstanceScript = campfire_scene.instantiate() as CampfireInstanceScript

	if campfire == null:
		return null

	add_child(campfire)
	campfire.global_position = scene_position
	return campfire

## Returns true when any placed protective building covers the requested world position.
func is_position_protected(world_position: Vector2) -> bool:
	for child in get_children():
		var campfire: CampfireInstanceScript = child as CampfireInstanceScript

		if campfire != null and campfire.protects_position(world_position):
			return true

		var building: BuildingInstanceScript = child as BuildingInstanceScript

		if building != null and building.protects_position(world_position):
			return true

	return false

## Returns how many campfires are currently placed in the world.
func count_campfires() -> int:
	var result: int = 0

	for child in get_children():
		if child is CampfireInstanceScript:
			result += 1

	return result

## Returns true when at least one placed building matches the requested id.
func has_building(building_id: String) -> bool:
	return get_first_building_by_id(building_id) != null

## Returns the first placed building with the requested id, or null.
func get_first_building_by_id(building_id: String) -> Node2D:
	for child in get_children():
		var building := child as BuildingInstanceScript
		if building != null and building.building_id == building_id:
			return building
		if building_id == BuildingCatalogScript.CAMPFIRE and child is CampfireInstanceScript:
			return child as Node2D
	return null
