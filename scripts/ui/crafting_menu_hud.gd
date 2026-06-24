class_name CraftingMenuHud
extends CanvasLayer

const ItemDisplayCatalogScript := preload("res://scripts/ui/item_display_catalog.gd")
const GameUiStyleFactoryScript := preload("res://scripts/ui/game_ui_style_factory.gd")
const CraftingIconButtonScript := preload("res://scripts/ui/crafting_icon_button.gd")
const CraftingRecipeDetailPanelScript := preload("res://scripts/ui/crafting_recipe_detail_panel.gd")
const FirstDayTutorialScript := preload("res://scripts/gameplay/first_day_tutorial_controller.gd")

const INPUT_LOCK_ID: String = "crafting_menu"
const RECIPE_SLOT_SIZE := Vector2(60.0, 60.0)

@export var player_path: NodePath
@export var tutorial_path: NodePath

var _player: GamePlayer
var _tutorial: FirstDayTutorialScript
var _recipe_tray: PanelContainer
var _recipe_detail: CraftingRecipeDetailPanelScript
var _category_buttons: Dictionary = {}
var _recipe_buttons: Dictionary = {}
var _recipe_grid: GridContainer
var _category_title: Label
var _selected_category: String = ItemDisplayCatalogScript.CATEGORY_ALL
var _selected_recipe: String = PlayerCraftingSystem.STONE_AXE
var _last_tutorial_step: int = -1

func _ready() -> void:
	_player = get_node_or_null(player_path) as GamePlayer
	_tutorial = get_node_or_null(tutorial_path) as FirstDayTutorialScript
	_build_interface()
	select_category(ItemDisplayCatalogScript.CATEGORY_ALL)
	select_recipe(_selected_recipe)
	set_menu_open(false)
	_update_interface()

func _process(_delta: float) -> void:
	_sync_tutorial_recipe()
	_update_interface()

func _input(event: InputEvent) -> void:
	var key_event := event as InputEventKey

	if key_event == null or not key_event.pressed or key_event.echo:
		return

	if key_event.keycode == KEY_C:
		if is_menu_open():
			set_menu_open(false)
		else:
			select_category(_selected_category)

		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_ESCAPE and is_menu_open():
		set_menu_open(false)
		get_viewport().set_input_as_handled()

## Opens or closes the recipe tray and detail card while leaving category icons visible.
func set_menu_open(is_open: bool) -> void:
	if _recipe_tray != null:
		_recipe_tray.visible = is_open

	if _recipe_detail != null:
		_recipe_detail.visible = is_open

	if _player != null:
		_player.set_gameplay_input_lock(INPUT_LOCK_ID, is_open)

## Returns whether the crafting tray and detail card are visible.
func is_menu_open() -> bool:
	return _recipe_tray != null and _recipe_tray.visible

## Selects and opens a crafting category, rebuilding only its recipe slots.
func select_category(category_id: String) -> void:
	if category_id not in ItemDisplayCatalogScript.get_category_ids():
		return

	_selected_category = category_id
	set_menu_open(true)
	_rebuild_recipe_grid()
	var visible_recipes := ItemDisplayCatalogScript.get_recipe_ids_for_category(category_id)

	if _selected_recipe not in visible_recipes and not visible_recipes.is_empty():
		select_recipe(visible_recipes[0])

## Selects a recipe and rebuilds its dynamic material rows.
func select_recipe(recipe_id: String) -> void:
	if recipe_id not in PlayerCraftingSystem.get_recipe_ids():
		return

	_selected_recipe = recipe_id

	if _recipe_detail != null:
		_recipe_detail.set_recipe(recipe_id)

	_update_interface()

## Opens the owning category and selects a recipe for tutorial or contextual guidance.
func open_for_recipe(recipe_id: String) -> void:
	if recipe_id not in PlayerCraftingSystem.get_recipe_ids():
		return

	_selected_category = ItemDisplayCatalogScript.get_recipe_category(recipe_id)
	set_menu_open(true)
	_rebuild_recipe_grid()
	select_recipe(recipe_id)

## Attempts to craft the selected recipe through the existing player crafting system.
func craft_selected_recipe() -> bool:
	if _player == null:
		return false

	var crafted := _player.craft_item(_selected_recipe)

	if _recipe_detail != null:
		_recipe_detail.update_view()

	_update_interface()
	return crafted

## Returns the selected recipe id for UI tests and future state restoration.
func get_selected_recipe() -> String:
	return _selected_recipe

## Returns the selected category id for UI tests and future state restoration.
func get_selected_category() -> String:
	return _selected_category

## Applies tutorial-driven recipe focus immediately for tests and debug refreshes.
func refresh_tutorial_focus() -> void:
	_sync_tutorial_recipe()

func _build_interface() -> void:
	_build_category_rail()
	_build_recipe_tray()
	_build_recipe_detail()

func _build_category_rail() -> void:
	var rail := PanelContainer.new()
	rail.name = "CraftingCategoryRail"
	rail.offset_left = 18.0
	rail.offset_top = 300.0
	rail.offset_right = 82.0
	rail.offset_bottom = 590.0
	rail.add_theme_stylebox_override("panel", GameUiStyleFactoryScript.make_panel_style())
	add_child(rail)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_bottom", 8)
	rail.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	margin.add_child(layout)

	var title := Label.new()
	title.text = "制作"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(0.84, 0.78, 0.57))
	layout.add_child(title)

	for category_id in ItemDisplayCatalogScript.get_category_ids():
		var button: CraftingIconButtonScript = CraftingIconButtonScript.new()
		button.custom_minimum_size = Vector2(50.0, 50.0)
		button.toggle_mode = true
		button.configure(category_id, _get_category_color(category_id))
		GameUiStyleFactoryScript.style_button(button, _get_category_color(category_id))
		button.pressed.connect(_on_category_pressed.bind(category_id))
		layout.add_child(button)
		_category_buttons[category_id] = button

func _build_recipe_tray() -> void:
	_recipe_tray = PanelContainer.new()
	_recipe_tray.name = "CraftingRecipeTray"
	_recipe_tray.offset_left = 90.0
	_recipe_tray.offset_top = 300.0
	_recipe_tray.offset_right = 326.0
	_recipe_tray.offset_bottom = 500.0
	_recipe_tray.add_theme_stylebox_override("panel", GameUiStyleFactoryScript.make_panel_style())
	add_child(_recipe_tray)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	_recipe_tray.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)

	_category_title = Label.new()
	_category_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_category_title.add_theme_font_size_override("font_size", 16)
	header.add_child(_category_title)

	var close_button := Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(28.0, 28.0)
	close_button.tooltip_text = "收起制作栏"
	GameUiStyleFactoryScript.style_button(close_button, Color(0.42, 0.31, 0.28))
	close_button.pressed.connect(set_menu_open.bind(false))
	header.add_child(close_button)

	_recipe_grid = GridContainer.new()
	_recipe_grid.columns = 3
	_recipe_grid.add_theme_constant_override("h_separation", 7)
	_recipe_grid.add_theme_constant_override("v_separation", 7)
	layout.add_child(_recipe_grid)

func _build_recipe_detail() -> void:
	_recipe_detail = CraftingRecipeDetailPanelScript.new()
	_recipe_detail.name = "CraftingRecipeDetail"
	_recipe_detail.offset_left = 334.0
	_recipe_detail.offset_top = 300.0
	_recipe_detail.offset_right = 664.0
	_recipe_detail.offset_bottom = 560.0
	add_child(_recipe_detail)
	_recipe_detail.setup_player(_player)
	_recipe_detail.craft_requested.connect(_on_detail_craft_requested)

func _rebuild_recipe_grid() -> void:
	if _recipe_grid == null:
		return

	for child in _recipe_grid.get_children():
		child.queue_free()

	_recipe_buttons.clear()

	for recipe_id in ItemDisplayCatalogScript.get_recipe_ids_for_category(_selected_category):
		var button: CraftingIconButtonScript = CraftingIconButtonScript.new()
		button.custom_minimum_size = RECIPE_SLOT_SIZE
		button.toggle_mode = true
		button.configure(recipe_id, ItemDisplayCatalogScript.get_item_color(recipe_id))
		button.tooltip_text = "%s\n%s" % [
			ItemDisplayCatalogScript.get_display_name(recipe_id),
			ItemDisplayCatalogScript.get_recipe_description(recipe_id),
		]
		GameUiStyleFactoryScript.style_button(button, ItemDisplayCatalogScript.get_item_color(recipe_id))
		button.pressed.connect(select_recipe.bind(recipe_id))
		_recipe_grid.add_child(button)
		_recipe_buttons[recipe_id] = button

func _update_interface() -> void:
	if _player == null:
		return

	var inventory := _player.get_inventory()
	var crafting := _player.get_crafting_system()

	for category_id in _category_buttons.keys():
		var button := _category_buttons[category_id] as CraftingIconButtonScript
		var craftable_count := _count_craftable_recipes(category_id)
		button.button_pressed = category_id == _selected_category and is_menu_open()
		button.set_ready_badge(craftable_count > 0)
		button.tooltip_text = "%s，可制作 %d 项" % [
			ItemDisplayCatalogScript.get_category_display_name(category_id),
			craftable_count,
		]

	if not is_menu_open():
		return

	_category_title.text = ItemDisplayCatalogScript.get_category_display_name(_selected_category)

	for recipe_id in _recipe_buttons.keys():
		var button := _recipe_buttons[recipe_id] as CraftingIconButtonScript
		var can_craft := crafting.can_craft(inventory, recipe_id)
		button.button_pressed = recipe_id == _selected_recipe
		button.set_unavailable(not can_craft and recipe_id != _selected_recipe)
		button.set_ready_badge(can_craft)

	_recipe_detail.update_view()

func _count_craftable_recipes(category_id: String) -> int:
	if _player == null:
		return 0

	var result := 0
	var inventory := _player.get_inventory()

	for recipe_id in ItemDisplayCatalogScript.get_recipe_ids_for_category(category_id):
		if _player.get_crafting_system().can_craft(inventory, recipe_id):
			result += 1

	return result

func _sync_tutorial_recipe() -> void:
	if _tutorial == null:
		return

	var tutorial_step := _tutorial.get_current_step()

	if tutorial_step == _last_tutorial_step:
		return

	_last_tutorial_step = tutorial_step

	if tutorial_step == FirstDayTutorialScript.Step.CRAFT_STONE_AXE:
		open_for_recipe(PlayerCraftingSystem.STONE_AXE)
	elif tutorial_step == FirstDayTutorialScript.Step.CRAFT_CAMPFIRE:
		open_for_recipe(PlayerCraftingSystem.CAMPFIRE)
	elif is_menu_open():
		set_menu_open(false)

func _on_category_pressed(category_id: String) -> void:
	if is_menu_open() and category_id == _selected_category:
		set_menu_open(false)
	else:
		select_category(category_id)

func _on_detail_craft_requested(_recipe_id: String) -> void:
	craft_selected_recipe()

func _get_category_color(category_id: String) -> Color:
	match category_id:
		ItemDisplayCatalogScript.CATEGORY_TOOLS:
			return Color(0.54, 0.60, 0.62)
		ItemDisplayCatalogScript.CATEGORY_LIGHT:
			return Color(0.92, 0.52, 0.16)
		ItemDisplayCatalogScript.CATEGORY_CAMP:
			return Color(0.58, 0.45, 0.26)
		_:
			return Color(0.52, 0.58, 0.42)
