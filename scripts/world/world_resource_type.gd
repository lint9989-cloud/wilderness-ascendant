class_name WorldResourceType
extends RefCounted

const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")

const TREE: String = MaterialCatalogScript.WOOD
const STONE: String = MaterialCatalogScript.STONE
const GRASS: String = MaterialCatalogScript.GRASS
const FOOD: String = MaterialCatalogScript.BERRY

## Returns every basic starting resource id used in stage three.
static func get_starting_resource_types() -> Array[String]:
	return [
		TREE,
		STONE,
		GRASS,
		FOOD,
	]

## Returns the player-facing name for a basic resource type.
static func get_display_name(resource_type: String) -> String:
	return MaterialCatalogScript.get_display_name(resource_type)
