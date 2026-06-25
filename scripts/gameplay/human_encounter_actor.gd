class_name HumanEncounterActor
extends Node2D

const HUMAN_REFINEMENT_GROUP: StringName = &"human_refinement_target"

@export var display_name: String = "陌生人"
@export var refinement_value: float = 30.0

var actor_id: String = ""
var _available: bool = true
var _bob_time: float = 0.0

func _ready() -> void:
	add_to_group(HUMAN_REFINEMENT_GROUP)

func _process(delta: float) -> void:
	_bob_time += delta
	queue_redraw()

func _draw() -> void:
	if not _available:
		return

	var bob := sin(_bob_time * 4.0) * 1.5
	var robe := Color(0.34, 0.45, 0.62)
	var skin := Color(0.90, 0.70, 0.48)
	var outline := Color(0.04, 0.04, 0.05)
	draw_circle(Vector2(0.0, -14.0 + bob), 7.5, outline)
	draw_circle(Vector2(0.0, -14.0 + bob), 5.8, skin)
	draw_rect(Rect2(Vector2(-7.0, -6.0 + bob), Vector2(14.0, 22.0)), outline, true)
	draw_rect(Rect2(Vector2(-5.4, -4.5 + bob), Vector2(10.8, 18.5)), robe, true)
	draw_line(Vector2(-8.0, 2.0 + bob), Vector2(-15.0, 9.0 + bob), outline, 2.0)
	draw_line(Vector2(8.0, 2.0 + bob), Vector2(15.0, 9.0 + bob), outline, 2.0)
	draw_circle(Vector2(0.0, -26.0 + bob), 3.0, Color(0.75, 0.95, 1.0, 0.42))

## Configures this procedural human encounter actor.
func setup(new_actor_id: String, spawn_position: Vector2, new_display_name: String = "陌生人") -> void:
	actor_id = new_actor_id
	display_name = new_display_name
	global_position = spawn_position
	_available = true
	add_to_group(HUMAN_REFINEMENT_GROUP)
	show()
	queue_redraw()

## Returns true while this human can still be recruited or refined.
func is_available() -> bool:
	return _available

## Consumes the human after recruitment or refinement.
func consume(_reason: String) -> void:
	_available = false
	remove_from_group(HUMAN_REFINEMENT_GROUP)
	hide()
	queue_free()
