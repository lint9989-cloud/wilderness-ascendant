extends SceneTree

const WorldGeneratorScript := preload("res://scripts/world/world_generator.gd")
const WorldGroundTileLayerScript := preload("res://scripts/map/world_ground_tile_layer.gd")
const WorldResourceLayerScript := preload("res://scripts/map/world_resource_instance_layer.gd")
const WorldResourceInstanceScript := preload("res://scripts/resources/world_resource_instance.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")

const TREE_SCENE := preload("res://scenes/resources/tree_resource.tscn")
const STONE_SCENE := preload("res://scenes/resources/stone_resource.tscn")
const GRASS_SCENE := preload("res://scenes/resources/grass_resource.tscn")
const FOOD_SCENE := preload("res://scenes/resources/food_resource.tscn")
const GRASSLAND_TILE_SET := preload("res://art/tiles/gassland.tres")

func _init() -> void:
	if not _validate_resource_layer_instancing():
		quit(1)
		return

	if not _validate_gathering_flow():
		quit(1)
		return

	if not _validate_crafting_flow():
		quit(1)
		return

	print("Stage four gather and crafting test passed.")
	quit(0)

func _validate_resource_layer_instancing() -> bool:
	var generator: WorldGenerator = WorldGeneratorScript.new()
	generator.auto_generate_on_ready = false
	generator.generate_ecology_resources = false
	generator.generate_points_of_interest = false
	generator.generate_roads = false
	var map_data := generator.generate_world(1001)

	var ground_layer: WorldGroundTileLayer = WorldGroundTileLayerScript.new()
	ground_layer.tile_set = GRASSLAND_TILE_SET
	ground_layer.render_cell_size = 64.0
	ground_layer.set_map_data(map_data)

	var resource_layer: WorldResourceInstanceLayer = WorldResourceLayerScript.new()
	resource_layer.tree_scene = TREE_SCENE
	resource_layer.stone_scene = STONE_SCENE
	resource_layer.grass_scene = GRASS_SCENE
	resource_layer.food_scene = FOOD_SCENE
	resource_layer.set("_ground_layer", ground_layer)
	resource_layer.set_map_data(map_data)

	var expected_count := map_data.resource_markers.size()
	var actual_count := resource_layer.count_available_resources()

	if actual_count != expected_count:
		printerr("Resource layer count mismatch: %s != %s" % [actual_count, expected_count])
		return false

	if resource_layer.get_child_count() != expected_count:
		printerr("Resource instance child count mismatch.")
		return false

	resource_layer.free()
	ground_layer.free()
	generator.free()
	return true

func _validate_gathering_flow() -> bool:
	var player: GamePlayer = GamePlayerScript.new()
	var resource: WorldResourceInstance = WorldResourceInstanceScript.new()
	resource.resource_type = WorldResourceType.TREE
	resource.gather_amount = 2

	if not player.gather_resource(resource):
		printerr("Expected gathering to succeed.")
		return false

	if player.get_inventory().get_count(WorldResourceType.TREE) != 2:
		printerr("Gathered tree was not added to inventory.")
		return false

	if resource.can_gather():
		printerr("Gathered resource should become unavailable.")
		return false

	if player.gather_resource(resource):
		printerr("Expected second gather on the same resource to fail.")
		return false

	player.free()
	resource.free()
	return true

func _validate_crafting_flow() -> bool:
	if not _validate_material_shortage():
		return false

	for item_id in PlayerCraftingSystem.get_recipe_ids():
		if not _validate_recipe_crafting(item_id):
			return false

	return true

func _validate_material_shortage() -> bool:
	var player: GamePlayer = GamePlayerScript.new()
	player.get_inventory().add_item(WorldResourceType.TREE, 1)

	if player.craft_item(PlayerCraftingSystem.STONE_AXE):
		printerr("Crafting should fail when materials are missing.")
		return false

	if player.get_inventory().get_count(WorldResourceType.TREE) != 1:
		printerr("Failed crafting should not consume materials.")
		return false

	player.free()
	return true

func _validate_recipe_crafting(item_id: String) -> bool:
	var player: GamePlayer = GamePlayerScript.new()
	var inventory := player.get_inventory()
	var requirements := PlayerCraftingSystem.get_recipe_requirements(item_id)

	for material_id in requirements.keys():
		inventory.add_item(material_id, requirements[material_id])

	if not player.get_crafting_system().can_craft(inventory, item_id):
		printerr("Expected recipe to be craftable: %s" % item_id)
		return false

	if not player.craft_item(item_id):
		printerr("Expected crafting to succeed: %s" % item_id)
		return false

	if inventory.get_count(item_id) != 1:
		printerr("Crafted item was not added: %s" % item_id)
		return false

	for material_id in requirements.keys():
		if inventory.get_count(material_id) != 0:
			printerr("Crafting did not consume material: %s" % material_id)
			return false

	player.free()
	return true
