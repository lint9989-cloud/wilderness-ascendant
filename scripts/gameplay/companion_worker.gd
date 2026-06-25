class_name CompanionWorker
extends Node2D

const COMPANION_REFINEMENT_GROUP: StringName = &"human_refinement_target"

@export var companion_id: String = ""
@export_range(0.1, 5.0, 0.1) var work_power: float = 1.0

var _alive: bool = true
var _work_time: float = 0.0

func _ready() -> void:
	add_to_group(COMPANION_REFINEMENT_GROUP)

func _process(delta: float) -> void:
	_work_time += delta
	queue_redraw()

func _draw() -> void:
	if not _alive:
		return

	var bob := sin(_work_time * 5.0) * 1.2
	var outline := Color(0.04, 0.04, 0.05)
	draw_circle(Vector2(0.0, -12.0 + bob), 6.5, outline)
	draw_circle(Vector2(0.0, -12.0 + bob), 5.0, Color(0.85, 0.66, 0.43))
	draw_rect(Rect2(Vector2(-6.0, -5.0 + bob), Vector2(12.0, 18.0)), outline, true)
	draw_rect(Rect2(Vector2(-4.7, -3.8 + bob), Vector2(9.4, 15.6)), Color(0.28, 0.52, 0.34), true)
	draw_line(Vector2(-9.0, 2.0 + bob), Vector2(-17.0, -5.0 + bob), Color(0.56, 0.34, 0.18), 2.5)

## Configures this companion worker after recruitment.
func setup(new_companion_id: String, spawn_position: Vector2) -> void:
	companion_id = new_companion_id
	global_position = spawn_position
	_alive = true
	add_to_group(COMPANION_REFINEMENT_GROUP)
	show()
	queue_redraw()

## Returns true while the companion can work or be refined.
func is_alive_companion() -> bool:
	return _alive

## Consumes this companion as an involuntary refinement target.
func consume_for_refinement() -> void:
	_alive = false
	remove_from_group(COMPANION_REFINEMENT_GROUP)
	hide()
	queue_free()
