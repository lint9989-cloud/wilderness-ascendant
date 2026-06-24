class_name DebugPlayer
extends Node2D

@export var world_generator_path: NodePath
@export var debug_renderer_path: NodePath
@export var move_speed: float = 120.0

var survival_stats: PlayerSurvivalStats = PlayerSurvivalStats.new()
var _demon_state: PlayerDemonState = PlayerDemonState.new()

var _map_data: WorldMapData
var _debug_renderer: WorldDebugRenderer
var _facing_direction := Vector2.DOWN
var _walk_time: float = 0.0
var _was_gather_pressed: bool = false
var _was_eat_pressed: bool = false

func _ready() -> void:
	_debug_renderer = get_node_or_null(debug_renderer_path) as WorldDebugRenderer

	var generator := get_node_or_null(world_generator_path) as WorldGenerator

	if generator == null:
		push_warning("DebugPlayer could not find a WorldGenerator node.")
		return

	generator.world_generated.connect(_on_world_generated)

	if generator.last_map_data != null:
		_on_world_generated(generator.last_map_data)

## Returns the current map-aware position for camera follow behavior.
func get_follow_position() -> Vector2:
	return global_position

## Returns the player's current survival stat container.
func get_survival_stats() -> PlayerSurvivalStats:
	return survival_stats

## Returns this debug player's hidden demon-state container.
func get_demon_state() -> PlayerDemonState:
	return _demon_state

## Records a finite positive human refinement gain in this living debug player's linked states.
func record_human_refinement(demon_intent_gain: float) -> void:
	if demon_intent_gain <= 0.0 or is_nan(demon_intent_gain) or is_inf(demon_intent_gain):
		return
	if not survival_stats.is_alive():
		return

	var previous_demon_intent: float = _demon_state.demon_intent
	_demon_state.add_demon_intent(demon_intent_gain)
	var accepted_demon_intent: float = _demon_state.demon_intent - previous_demon_intent
	survival_stats.apply_dao_heart_change(-accepted_demon_intent * 0.5)

## Applies one debug gather action to the survival stats.
func debug_gather() -> bool:
	return survival_stats.apply_gather_action()

## Applies one debug food action to the survival stats.
func debug_eat() -> void:
	survival_stats.apply_food(18.0)

func _process(delta: float) -> void:
	var is_resting := Input.is_key_pressed(KEY_SHIFT)
	var input_direction := _get_input_direction()
	var is_moving := not input_direction.is_zero_approx()

	survival_stats.tick(delta, is_moving, is_resting)
	_handle_debug_survival_actions()

	if not is_moving:
		queue_redraw()
		return

	_facing_direction = input_direction
	_walk_time += delta
	position += input_direction * move_speed * delta
	_clamp_to_debug_map()
	queue_redraw()

func _draw() -> void:
	var bob := sin(_walk_time * 12.0) * 0.7
	var body_color := Color(0.95, 0.77, 0.38)
	var robe_color := Color(0.18, 0.24, 0.46)
	var outline_color := Color(0.04, 0.04, 0.05)

	draw_circle(Vector2(0.0, -7.5 + bob), 4.2, outline_color)
	draw_circle(Vector2(0.0, -7.5 + bob), 3.2, body_color)
	draw_rect(Rect2(Vector2(-4.2, -3.0 + bob), Vector2(8.4, 10.0)), outline_color, true)
	draw_rect(Rect2(Vector2(-3.1, -2.0 + bob), Vector2(6.2, 8.2)), robe_color, true)

	var arm_swing := sin(_walk_time * 14.0) * 2.0
	draw_line(Vector2(-4.0, 1.0 + bob), Vector2(-7.0, 5.0 + bob + arm_swing), outline_color, 1.6)
	draw_line(Vector2(4.0, 1.0 + bob), Vector2(7.0, 5.0 + bob - arm_swing), outline_color, 1.6)
	draw_line(Vector2(-2.2, 7.0 + bob), Vector2(-4.8, 12.0 + bob - arm_swing), outline_color, 1.8)
	draw_line(Vector2(2.2, 7.0 + bob), Vector2(4.8, 12.0 + bob + arm_swing), outline_color, 1.8)

	var facing_tip := _facing_direction.normalized() * 6.0
	draw_line(Vector2.ZERO, facing_tip, Color(1.0, 0.95, 0.5), 1.2)

func _on_world_generated(map_data: WorldMapData) -> void:
	_map_data = map_data

	if _debug_renderer == null:
		return

	position = _debug_renderer.world_to_debug_position(map_data.spawn_world_position)
	_clamp_to_debug_map()
	queue_redraw()

func _get_input_direction() -> Vector2:
	if Input.is_key_pressed(KEY_SHIFT):
		return Vector2.ZERO

	var direction := Vector2.ZERO

	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1.0

	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1.0

	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y -= 1.0

	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1.0

	if direction.is_zero_approx():
		return Vector2.ZERO

	return direction.normalized()

func _handle_debug_survival_actions() -> void:
	var gather_pressed := Input.is_key_pressed(KEY_G)

	if gather_pressed and not _was_gather_pressed:
		debug_gather()

	_was_gather_pressed = gather_pressed

	var eat_pressed := Input.is_key_pressed(KEY_F)

	if eat_pressed and not _was_eat_pressed:
		debug_eat()

	_was_eat_pressed = eat_pressed

func _clamp_to_debug_map() -> void:
	if _debug_renderer == null or _map_data == null:
		return

	var map_size := Vector2(_map_data.width, _map_data.height) * _debug_renderer.debug_cell_size
	position.x = clampf(position.x, 0.0, map_size.x)
	position.y = clampf(position.y, 0.0, map_size.y)
