class_name FirstDayTutorialController
extends Node

signal objective_changed(step_id: int)
signal first_day_completed

enum Step {
	GATHER_BASICS,
	CRAFT_STONE_AXE,
	CHOP_TREE,
	CRAFT_CAMPFIRE,
	PLACE_CAMPFIRE,
	SURVIVE_NIGHT,
	RECOVER,
	COMPLETED,
}

const REQUIRED_STONE: int = 3
const REQUIRED_GRASS: int = 3
const REQUIRED_FOOD: int = 1
const REQUIRED_WOOD: int = 3
const REQUIRED_REST_SECONDS: float = 2.0

@export var player_path: NodePath
@export var time_system_path: NodePath

var current_step: int = Step.GATHER_BASICS
var _player: GamePlayer
var _time_system: WorldTimeSystem
var _night_was_seen: bool = false
var _rest_seconds: float = 0.0

func _ready() -> void:
	_player = get_node_or_null(player_path) as GamePlayer
	_time_system = get_node_or_null(time_system_path) as WorldTimeSystem
	_connect_player_events()
	start_first_day()

func _process(delta: float) -> void:
	refresh_progress(delta)

## Resets the guided first-day sequence to its initial gathering objective.
func start_first_day() -> void:
	current_step = Step.GATHER_BASICS
	_night_was_seen = false
	_rest_seconds = 0.0
	objective_changed.emit(current_step)

## Re-evaluates inventory, time, and resting progress for the active objective.
func refresh_progress(delta: float = 0.0) -> void:
	if current_step == Step.COMPLETED:
		return

	_sync_inventory_objectives()
	_update_night_objective()

	if current_step == Step.RECOVER and _player != null and _player.is_resting():
		record_rest(delta)

## Records resting time and completes the final recovery objective after two seconds.
func record_rest(seconds: float) -> void:
	if current_step != Step.RECOVER or seconds <= 0.0:
		return

	_rest_seconds += seconds

	if _rest_seconds >= REQUIRED_REST_SECONDS:
		_complete_first_day()

## Returns the current objective id for UI, saves, and tests.
func get_current_step() -> int:
	return current_step

## Returns true after every first-day objective has been completed.
func is_completed() -> bool:
	return current_step == Step.COMPLETED

## Returns the concise player-facing objective for the active step.
func get_objective_text() -> String:
	match current_step:
		Step.GATHER_BASICS:
			return _get_gather_objective_text()
		Step.CRAFT_STONE_AXE:
			return "制作一把石斧"
		Step.CHOP_TREE:
			return "使用石斧砍伐一棵树"
		Step.CRAFT_CAMPFIRE:
			return "制作并点燃火堆"
		Step.PLACE_CAMPFIRE:
			return "将火堆放置在安全位置"
		Step.SURVIVE_NIGHT:
			return "留在火堆附近，平安度过黑夜"
		Step.RECOVER:
			return "进食或休息，恢复自身状态"
		Step.COMPLETED:
			return "第一日完成"
		_:
			return ""

## Returns the current and total objective count as compact UI text.
func get_progress_text() -> String:
	if current_step == Step.COMPLETED:
		return "完成"

	return "%d/7" % [current_step + 1]

func _connect_player_events() -> void:
	if _player == null:
		return

	_player.resource_gathered.connect(_on_resource_gathered)
	_player.item_crafted.connect(_on_item_crafted)
	_player.campfire_placed.connect(_on_campfire_placed)
	_player.food_consumed.connect(_on_food_consumed)

func _sync_inventory_objectives() -> void:
	if _player == null:
		return

	var inventory := _player.get_inventory()

	if current_step == Step.GATHER_BASICS and _has_starting_materials(inventory):
		_set_step(Step.CRAFT_STONE_AXE)

	if current_step == Step.CRAFT_STONE_AXE and inventory.has_item(PlayerCraftingSystem.STONE_AXE):
		_set_step(Step.CHOP_TREE)

	if current_step == Step.CHOP_TREE and inventory.has_item(WorldResourceType.TREE, REQUIRED_WOOD):
		_set_step(Step.CRAFT_CAMPFIRE)

	if current_step == Step.CRAFT_CAMPFIRE and inventory.has_item(PlayerCraftingSystem.CAMPFIRE):
		_set_step(Step.PLACE_CAMPFIRE)

func _update_night_objective() -> void:
	if current_step != Step.SURVIVE_NIGHT or _time_system == null:
		return

	if _time_system.is_night():
		_night_was_seen = true
		return

	if _night_was_seen and _time_system.day_number >= 2:
		_set_step(Step.RECOVER)

func _has_starting_materials(inventory: PlayerInventory) -> bool:
	return (
		inventory.has_item(WorldResourceType.STONE, REQUIRED_STONE)
		and inventory.has_item(WorldResourceType.GRASS, REQUIRED_GRASS)
		and inventory.has_item(WorldResourceType.FOOD, REQUIRED_FOOD)
	)

func _get_gather_objective_text() -> String:
	if _player == null:
		return "徒手收集石头、野草和食物"

	var inventory := _player.get_inventory()
	return "徒手收集 石%d/%d  草%d/%d  食物%d/%d" % [
		mini(inventory.get_count(WorldResourceType.STONE), REQUIRED_STONE),
		REQUIRED_STONE,
		mini(inventory.get_count(WorldResourceType.GRASS), REQUIRED_GRASS),
		REQUIRED_GRASS,
		mini(inventory.get_count(WorldResourceType.FOOD), REQUIRED_FOOD),
		REQUIRED_FOOD,
	]

func _on_resource_gathered(resource_type: String, _amount: int, used_tool: bool) -> void:
	if current_step == Step.CHOP_TREE and resource_type == WorldResourceType.TREE and used_tool:
		_set_step(Step.CRAFT_CAMPFIRE)

func _on_item_crafted(item_id: String) -> void:
	if current_step == Step.CRAFT_STONE_AXE and item_id == PlayerCraftingSystem.STONE_AXE:
		_set_step(Step.CHOP_TREE)
	elif current_step == Step.CRAFT_CAMPFIRE and item_id == PlayerCraftingSystem.CAMPFIRE:
		_set_step(Step.PLACE_CAMPFIRE)

func _on_campfire_placed(_scene_position: Vector2) -> void:
	if current_step == Step.PLACE_CAMPFIRE:
		_set_step(Step.SURVIVE_NIGHT)

func _on_food_consumed(_food_value: float) -> void:
	if current_step == Step.RECOVER:
		_complete_first_day()

func _set_step(next_step: int) -> void:
	if next_step == current_step:
		return

	current_step = next_step
	objective_changed.emit(current_step)

func _complete_first_day() -> void:
	_set_step(Step.COMPLETED)
	first_day_completed.emit()
