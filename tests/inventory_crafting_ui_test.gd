extends SceneTree

const WorldGeneratorScript := preload("res://scripts/world/world_generator.gd")
const WorldTimeSystemScript := preload("res://scripts/world/world_time_system.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const FirstDayTutorialScript := preload("res://scripts/gameplay/first_day_tutorial_controller.gd")
const InventoryHudScript := preload("res://scripts/ui/inventory_crafting_hud.gd")
const InventorySlotViewScript := preload("res://scripts/ui/inventory_slot_view.gd")
const CraftingMenuHudScript := preload("res://scripts/ui/crafting_menu_hud.gd")
const CraftingIconButtonScript := preload("res://scripts/ui/crafting_icon_button.gd")
const CraftingRecipeDetailScript := preload("res://scripts/ui/crafting_recipe_detail_panel.gd")
const GAME_MAP := preload("res://scenes/map/game_map.tscn")

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	if not _validate_menu_and_crafting_flow():
		quit(1)
		return

	if not _validate_formal_scene_integration():
		quit(1)
		return

	print("Inventory and crafting UI test passed.")
	quit(0)

func _validate_menu_and_crafting_flow() -> bool:
	var host := Node.new()
	host.name = "InventoryUiTestHost"

	var generator: WorldGenerator = WorldGeneratorScript.new()
	generator.name = "WorldGenerator"
	generator.auto_generate_on_ready = false
	host.add_child(generator)

	var time_system: WorldTimeSystem = WorldTimeSystemScript.new()
	time_system.name = "WorldTimeSystem"
	time_system.auto_advance = false
	host.add_child(time_system)

	var player: GamePlayer = GamePlayerScript.new()
	player.name = "GamePlayer"
	player.world_generator_path = NodePath("../WorldGenerator")
	host.add_child(player)

	var tutorial: FirstDayTutorialScript = FirstDayTutorialScript.new()
	tutorial.name = "FirstDayTutorial"
	tutorial.player_path = NodePath("../GamePlayer")
	tutorial.time_system_path = NodePath("../WorldTimeSystem")
	host.add_child(tutorial)

	var inventory_hud: InventoryHudScript = InventoryHudScript.new()
	inventory_hud.name = "InventoryCraftingHud"
	inventory_hud.player_path = NodePath("../GamePlayer")
	host.add_child(inventory_hud)

	var crafting_hud: CraftingMenuHudScript = CraftingMenuHudScript.new()
	crafting_hud.name = "CraftingMenuHud"
	crafting_hud.player_path = NodePath("../GamePlayer")
	crafting_hud.tutorial_path = NodePath("../FirstDayTutorial")
	host.add_child(crafting_hud)
	root.add_child(host)

	if not _expect_true("inventory starts closed", not inventory_hud.is_menu_open()):
		host.free()
		return false

	if not _expect_true("crafting drawer starts closed", not crafting_hud.is_menu_open()):
		host.free()
		return false

	if not _expect_true("quick bar contains eight stable slots", inventory_hud.get_node("QuickBar").get_child_count() == 8):
		host.free()
		return false

	var quick_slots := _find_inventory_slot_views(inventory_hud.get_node("QuickBar"))
	var inventory_grid := inventory_hud.find_child("InventoryGrid", true, false)
	var inventory_slots := _find_inventory_slot_views(inventory_grid)

	if not _expect_true("all quick slots start empty", _all_inventory_slots_empty(quick_slots)):
		host.free()
		return false

	if not _expect_true("bag contains twenty empty fixed slots", inventory_slots.size() == 20 and _all_inventory_slots_empty(inventory_slots)):
		host.free()
		return false

	var category_rail := crafting_hud.get_node_or_null("CraftingCategoryRail")
	var recipe_tray := crafting_hud.get_node_or_null("CraftingRecipeTray")
	var recipe_detail := crafting_hud.get_node_or_null("CraftingRecipeDetail")

	if not _expect_true("crafting category rail stays visible", category_rail != null):
		host.free()
		return false

	if not _expect_true("category rail uses four reusable icon buttons", _count_nodes_with_script(category_rail, CraftingIconButtonScript) == 4):
		host.free()
		return false

	if not _expect_true("recipe tray uses compact popout dimensions", recipe_tray != null and recipe_tray.offset_right - recipe_tray.offset_left == 236.0):
		host.free()
		return false

	if not _expect_true("recipe detail is an independent component", recipe_detail != null and recipe_detail.get_script() == CraftingRecipeDetailScript):
		host.free()
		return false

	var inventory := player.get_inventory()
	inventory.add_item(WorldResourceType.STONE, 3)
	inventory.add_item(WorldResourceType.GRASS, 3)
	inventory.add_item(WorldResourceType.FOOD, 1)
	inventory_hud.refresh_slots()

	if not _expect_true("acquired stone occupies the first quick slot", quick_slots[0].get_item_id() == WorldResourceType.STONE):
		host.free()
		return false

	if not _expect_true("acquired grass occupies the second quick slot", quick_slots[1].get_item_id() == WorldResourceType.GRASS):
		host.free()
		return false

	if not _expect_true("unacquired quick slots remain empty", quick_slots[3].is_empty()):
		host.free()
		return false

	tutorial.refresh_progress()
	crafting_hud.refresh_tutorial_focus()

	if not _expect_true("axe objective automatically opens crafting", crafting_hud.is_menu_open()):
		host.free()
		return false

	if not _expect_true("axe objective selects stone axe", crafting_hud.get_selected_recipe() == PlayerCraftingSystem.STONE_AXE):
		host.free()
		return false

	if not _expect_true("craft button uses existing crafting logic", crafting_hud.craft_selected_recipe()):
		host.free()
		return false

	if not _expect_true("crafted axe enters inventory", inventory.get_count(PlayerCraftingSystem.STONE_AXE) == 1):
		host.free()
		return false

	if not _expect_true("crafting consumes two stones", inventory.get_count(WorldResourceType.STONE) == 1):
		host.free()
		return false

	inventory_hud.refresh_slots()

	if not _expect_true("crafted axe appears only after crafting", quick_slots[3].get_item_id() == PlayerCraftingSystem.STONE_AXE):
		host.free()
		return false

	inventory.remove_item(WorldResourceType.STONE, 1)
	inventory_hud.refresh_slots()

	if not _expect_true("depleted item clears its slot", quick_slots[0].is_empty()):
		host.free()
		return false

	if not _expect_true("other stacks keep their original slots", quick_slots[1].get_item_id() == WorldResourceType.GRASS):
		host.free()
		return false

	crafting_hud.refresh_tutorial_focus()

	if not _expect_true("leaving crafting objective closes tutorial drawer", not crafting_hud.is_menu_open()):
		host.free()
		return false

	inventory_hud.set_menu_open(true)
	crafting_hud.open_for_recipe(PlayerCraftingSystem.CAMPFIRE)
	inventory_hud.set_menu_open(false)

	if not _expect_true("one open drawer keeps gameplay input blocked", player.is_gameplay_input_blocked()):
		host.free()
		return false

	crafting_hud.set_menu_open(false)
	var input_released := not player.is_gameplay_input_blocked()
	host.free()
	return _expect_true("closing all drawers restores gameplay input", input_released)

func _validate_formal_scene_integration() -> bool:
	var game_map := GAME_MAP.instantiate()
	var inventory_hud := game_map.get_node_or_null("InventoryCraftingHud")
	var crafting_hud := game_map.get_node_or_null("CraftingMenuHud")
	var is_integrated: bool = (
		inventory_hud != null
		and crafting_hud != null
		and inventory_hud.get_script() == InventoryHudScript
		and crafting_hud.get_script() == CraftingMenuHudScript
		and inventory_hud.get("player_path") == NodePath("../GamePlayer")
		and crafting_hud.get("player_path") == NodePath("../GamePlayer")
		and crafting_hud.get("tutorial_path") == NodePath("../FirstDayTutorial")
	)
	game_map.free()
	return _expect_true("formal game map contains separate inventory and crafting HUDs", is_integrated)

func _expect_true(label: String, condition: bool) -> bool:
	if condition:
		return true

	printerr("Failed: %s" % label)
	return false

func _count_nodes_with_script(root_node: Node, target_script: Script) -> int:
	var result := 1 if root_node.get_script() == target_script else 0

	for child in root_node.get_children():
		result += _count_nodes_with_script(child, target_script)

	return result

func _find_inventory_slot_views(root_node: Node) -> Array[InventorySlotViewScript]:
	var result: Array[InventorySlotViewScript] = []

	var slot := root_node as InventorySlotViewScript

	if slot != null:
		result.append(slot)

	for child in root_node.get_children():
		result.append_array(_find_inventory_slot_views(child))

	return result

func _all_inventory_slots_empty(slots: Array[InventorySlotViewScript]) -> bool:
	for slot in slots:
		if not slot.is_empty():
			return false

	return true
