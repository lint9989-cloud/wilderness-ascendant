class_name ResourceNodeCatalog
extends RefCounted

const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const ResourceNodeDefinitionScript := preload("res://scripts/resources/resource_node_definition.gd")

## Returns ecology resource node definitions that may appear in the requested biome.
static func get_nodes_for_biome(biome_id: int) -> Array[ResourceNodeDefinitionScript]:
	match biome_id:
		BiomeType.Id.MORTAL_VALLEY:
			return [
				_create("mortal_wood", MaterialCatalogScript.WOOD, biome_id, 3, 50.0, 3.0),
				_create("mortal_stone", MaterialCatalogScript.STONE, biome_id, 2, 46.0, 1.8),
				_create("mortal_grass", MaterialCatalogScript.GRASS, biome_id, 2, 30.0, 2.6),
				_create("mortal_vine", MaterialCatalogScript.VINE, biome_id, 1, 30.0, 0.8),
				_create("mortal_berry", MaterialCatalogScript.BERRY, biome_id, 1, 28.0, 1.1),
			]
		BiomeType.Id.SPIRIT_BAMBOO_FOREST:
			return [
				_create("spirit_bamboo_herb", MaterialCatalogScript.HERB, biome_id, 1, 28.0, 1.8),
				_create("spirit_bamboo_spirit_herb", MaterialCatalogScript.SPIRIT_HERB, biome_id, 1, 28.0, 1.2),
				_create("spirit_bamboo_spirit_dew", MaterialCatalogScript.SPIRIT_DEW, biome_id, 1, 24.0, 0.8),
				_create("spirit_bamboo_wood", MaterialCatalogScript.WOOD, biome_id, 2, 48.0, 1.4),
			]
		BiomeType.Id.CORRUPTED_WOOD_FOREST:
			return [
				_create("corrupted_bone", MaterialCatalogScript.BONE, biome_id, 1, 28.0, 1.2),
				_create("corrupted_hide", MaterialCatalogScript.HIDE, biome_id, 1, 28.0, 0.8),
				_create("corrupted_herb", MaterialCatalogScript.HERB, biome_id, 1, 26.0, 1.0),
			]
		BiomeType.Id.YIN_MIST_SWAMP:
			return [
				_create("yin_ghostlight_grass", MaterialCatalogScript.GHOSTLIGHT_GRASS, biome_id, 1, 26.0, 1.5),
				_create("yin_bone", MaterialCatalogScript.BONE, biome_id, 1, 28.0, 1.0),
				_create("yin_spirit_dew", MaterialCatalogScript.SPIRIT_DEW, biome_id, 1, 24.0, 0.8),
			]
		BiomeType.Id.SWORD_GRAVE_WASTELAND:
			return [
				_create("sword_grave_iron_ore", MaterialCatalogScript.IRON_ORE, biome_id, 1, 32.0, 1.6),
				_create("sword_grave_broken_sword", MaterialCatalogScript.BROKEN_SWORD_FRAGMENT, biome_id, 1, 34.0, 1.2),
				_create("sword_grave_spirit_stone", MaterialCatalogScript.SPIRIT_STONE_SHARD, biome_id, 1, 30.0, 1.0),
			]
		_:
			return []

static func _create(
	node_id: String,
	material_id: String,
	biome_id: int,
	gather_amount: int,
	placement_radius: float,
	weight: float
) -> ResourceNodeDefinitionScript:
	var definition: ResourceNodeDefinitionScript = ResourceNodeDefinitionScript.new()
	definition.setup(node_id, material_id, biome_id, gather_amount, placement_radius, weight)
	return definition
