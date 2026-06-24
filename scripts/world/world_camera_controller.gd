class_name WorldCameraController
extends Camera2D

@export var target_renderer_path: NodePath
@export var follow_target_path: NodePath
@export_range(0.1, 8.0, 0.05) var initial_zoom: float = 0.75
@export_range(0.1, 8.0, 0.05) var minimum_zoom: float = 0.35
@export_range(0.1, 8.0, 0.05) var maximum_zoom: float = 4.0
@export_range(1.01, 2.0, 0.01) var zoom_step: float = 1.15
@export var pan_speed: float = 700.0
@export var follow_target: bool = true

var _follow_node: Node

func _ready() -> void:
	enabled = true
	_set_uniform_zoom(initial_zoom)
	_follow_node = get_node_or_null(follow_target_path)
	_center_on_debug_map()

func _process(delta: float) -> void:
	if follow_target and _follow_node != null and _follow_node.has_method("get_follow_position"):
		position = _follow_node.call("get_follow_position")
		return

	if not Input.is_key_pressed(KEY_SHIFT):
		return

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
		return

	position += direction.normalized() * pan_speed * delta / zoom.x

func _unhandled_input(event: InputEvent) -> void:
	var mouse_event := event as InputEventMouseButton

	if mouse_event != null and mouse_event.pressed:
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_in()
			get_viewport().set_input_as_handled()
			return

		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_out()
			get_viewport().set_input_as_handled()
			return

	var key_event := event as InputEventKey

	if key_event == null or not key_event.pressed or key_event.echo:
		return

	match key_event.keycode:
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			_zoom_in()
			get_viewport().set_input_as_handled()
		KEY_MINUS, KEY_KP_SUBTRACT:
			_zoom_out()
			get_viewport().set_input_as_handled()
		KEY_0, KEY_HOME:
			_set_uniform_zoom(initial_zoom)
			_center_on_debug_map()
			get_viewport().set_input_as_handled()
		KEY_F:
			follow_target = not follow_target
			if follow_target and _follow_node != null and _follow_node.has_method("get_follow_position"):
				position = _follow_node.call("get_follow_position")
			get_viewport().set_input_as_handled()

func _zoom_in() -> void:
	_set_uniform_zoom(zoom.x * zoom_step)

func _zoom_out() -> void:
	_set_uniform_zoom(zoom.x / zoom_step)

func _set_uniform_zoom(next_zoom: float) -> void:
	var clamped_zoom := clampf(next_zoom, minimum_zoom, maximum_zoom)
	zoom = Vector2(clamped_zoom, clamped_zoom)

func _center_on_debug_map() -> void:
	var renderer := get_node_or_null(target_renderer_path)

	if renderer == null or not renderer.has_method("get_debug_map_center"):
		return

	position = renderer.call("get_debug_map_center")
