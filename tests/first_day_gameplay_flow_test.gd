extends SceneTree

const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const WorldGeneratorScript := preload("res://scripts/world/world_generator.gd")
const WorldTimeSystemScript := preload("res://scripts/world/world_time_system.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const FirstDayTutorialScript := preload("res://scripts/gameplay/first_day_tutorial_controller.gd")
const TREE_SCENE := preload("res://scenes/resources/tree_resource.tscn")
const GRASS_SCENE := preload("res://scenes/resources/grass_resource.tscn")
const CAMPFIRE_SCENE := preload("res://scenes/buildings/campfire.tscn")
const GAME_MAP := preload("res://scenes/map/game_map.tscn")

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	if not _validate_bootstrap_recipe():
		quit(1)
		return

	if not _validate_resource_tool_rules():
		quit(1)
		return

	if not _validate_first_day_flow():
		quit(1)
		return

	if not _validate_game_map_nodes():
		quit(1)
		return

	print("First day gameplay flow test passed.")
	quit(0)

func _validate_bootstrap_recipe() -> bool:
	var requirements := PlayerCraftingSystem.get_recipe_requirements(PlayerCraftingSystem.STONE_AXE)

	return (
		_expect_true("stone axe does not require locked wood", not requirements.has(WorldResourceType.TREE))
		and _expect_true("stone axe requires two stones", int(requirements.get(WorldResourceType.STONE, 0)) == 2)
		and _expect_true("stone axe requires grass binding", int(requirements.get(WorldResourceType.GRASS, 0)) == 1)
	)

func _validate_resource_tool_rules() -> bool:
	var inventory := PlayerInventory.new()
	var tree := TREE_SCENE.instantiate() as WorldResourceInstance
	var grass := GRASS_SCENE.instantiate() as WorldResourceInstance

	if not _expect_true("grass can be gathered by hand", grass.can_gather_with(inventory)):
		tree.free()
		grass.free()
		return false

	if not _expect_true("tree is locked before crafting an axe", not tree.can_gather_with(inventory)):
		tree.free()
		grass.free()
		return false

	inventory.add_item(PlayerCraftingSystem.STONE_AXE, 1)
	var tree_unlocked := tree.can_gather_with(inventory)
	var tree_yield_is_enough := tree.gather_amount >= 3
	tree.free()
	grass.free()

	return (
		_expect_true("stone axe unlocks tree gathering", tree_unlocked)
		and _expect_true("one tree yields enough wood for the first campfire", tree_yield_is_enough)
	)

func _validate_first_day_flow() -> bool:
	var host := Node.new()
	host.name = "FirstDayTestHost"

	var time_system: WorldTimeSystem = WorldTimeSystemScript.new()
	time_system.name = "WorldTimeSystem"
	time_system.auto_advance = false
	host.add_child(time_system)

	var world_generator: WorldGenerator = WorldGeneratorScript.new()
	world_generator.name = "WorldGenerator"
	world_generator.auto_generate_on_ready = false
	host.add_child(world_generator)

	var building_layer: WorldBuildingLayerScript = WorldBuildingLayerScript.new()
	building_layer.name = "BuildingLayer"
	building_layer.campfire_scene = CAMPFIRE_SCENE
	host.add_child(building_layer)

	var player: GamePlayer = GamePlayerScript.new()
	player.name = "GamePlayer"
	player.world_generator_path = NodePath("../WorldGenerator")
	player.building_layer_path = NodePath("../BuildingLayer")
	host.add_child(player)

	var tutorial: FirstDayTutorialScript = FirstDayTutorialScript.new()
	tutorial.name = "FirstDayTutorial"
	tutorial.player_path = NodePath("../GamePlayer")
	tutorial.time_system_path = NodePath("../WorldTimeSystem")
	host.add_child(tutorial)
	root.add_child(host)

	var inventory := player.get_inventory()
	inventory.add_item(WorldResourceType.STONE, 3)
	inventory.add_item(WorldResourceType.GRASS, 3)
	inventory.add_item(WorldResourceType.FOOD, 1)
	tutorial.refresh_progress()

	if not _expect_step("gathering unlocks axe objective", tutorial, FirstDayTutorialScript.Step.CRAFT_STONE_AXE):
		host.free()
		return false

	if not player.craft_item(PlayerCraftingSystem.STONE_AXE):
		printerr("Failed: expected stone axe crafting to succeed")
		host.free()
		return false

	if not _expect_step("crafting axe unlocks tree objective", tutorial, FirstDayTutorialScript.Step.CHOP_TREE):
		host.free()
		return false

	var tree := TREE_SCENE.instantiate() as WorldResourceInstance

	if not player.gather_resource(tree):
		printerr("Failed: expected axe-equipped tree gathering to succeed")
		tree.free()
		host.free()
		return false

	tree.free()

	if not _expect_step("chopping tree unlocks campfire objective", tutorial, FirstDayTutorialScript.Step.CRAFT_CAMPFIRE):
		host.free()
		return false

	if not player.craft_item(PlayerCraftingSystem.CAMPFIRE):
		printerr("Failed: expected campfire crafting to succeed")
		host.free()
		return false

	if not _expect_step("placed fire starts night objective", tutorial, FirstDayTutorialScript.Step.SURVIVE_NIGHT):
		host.free()
		return false

	if not _expect_true("campfire is placed", building_layer.count_campfires() == 1):
		host.free()
		return false

	if not _expect_true("campfire protects player position", building_layer.is_position_protected(player.global_position)):
		host.free()
		return false

	time_system.day_number = 1
	time_system.set_time_of_day(0.82)
	tutorial.refresh_progress()
	time_system.day_number = 2
	time_system.set_time_of_day(0.22)
	tutorial.refresh_progress()

	if not _expect_step("surviving night unlocks recovery", tutorial, FirstDayTutorialScript.Step.RECOVER):
		host.free()
		return false

	player.get_survival_stats().hunger = 50.0

	if not player.eat_food_from_inventory():
		printerr("Failed: expected gathered food to be consumable")
		host.free()
		return false

	var completed := tutorial.is_completed()
	host.free()
	return _expect_true("food completes the first day", completed)

func _validate_game_map_nodes() -> bool:
	var game_map := GAME_MAP.instantiate()
	var player := game_map.get_node_or_null("GamePlayer")
	var building_layer := game_map.get_node_or_null("BuildingLayer")
	var tutorial := game_map.get_node_or_null("FirstDayTutorial")
	var guide_hud := game_map.get_node_or_null("FirstDayGuideHud")
	var is_integrated: bool = (
		player != null
		and building_layer != null
		and tutorial != null
		and guide_hud != null
		and player.get("building_layer_path") == NodePath("../BuildingLayer")
		and guide_hud.get("tutorial_path") == NodePath("../FirstDayTutorial")
	)
	game_map.free()
	return _expect_true("formal game map contains the complete first-day flow", is_integrated)

func _expect_step(label: String, tutorial: FirstDayTutorialScript, expected_step: int) -> bool:
	return _expect_true(label, tutorial.get_current_step() == expected_step)

func _expect_true(label: String, condition: bool) -> bool:
	if condition:
		return true

	printerr("Failed: %s" % label)
	return false
