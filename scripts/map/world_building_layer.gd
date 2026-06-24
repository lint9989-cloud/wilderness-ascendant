class_name WorldBuildingLayer
extends Node2D

const CampfireInstanceScript := preload("res://scripts/buildings/campfire_instance.gd")

@export var campfire_scene: PackedScene

## Places a campfire at a scene position and returns the created instance.
func place_campfire(scene_position: Vector2) -> CampfireInstanceScript:
	if campfire_scene == null:
		return null

	var campfire := campfire_scene.instantiate() as CampfireInstanceScript

	if campfire == null:
		return null

	add_child(campfire)
	campfire.global_position = scene_position
	return campfire

## Returns true when any placed campfire protects the requested world position.
func is_position_protected(world_position: Vector2) -> bool:
	for child in get_children():
		var campfire := child as CampfireInstanceScript

		if campfire != null and campfire.protects_position(world_position):
			return true

	return false

## Returns how many campfires are currently placed in the world.
func count_campfires() -> int:
	var result := 0

	for child in get_children():
		if child is CampfireInstanceScript:
			result += 1

	return result
