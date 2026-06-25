class_name DaoHeartIllusionOverlay
extends Control

@export var player_path: NodePath
@export_range(0.0, 10.0, 0.1) var pulse_speed: float = 2.4

var _player: Node
var _pulse_time: float = 0.0
var _hallucinating: bool = false

func _ready() -> void:
	_player = get_node_or_null(player_path)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	refresh_overlay_state()

func _process(delta: float) -> void:
	_pulse_time += delta
	refresh_overlay_state()

func _draw() -> void:
	if not _hallucinating:
		return

	var viewport_size := get_viewport_rect().size
	var pulse := 0.5 + 0.5 * sin(_pulse_time * pulse_speed)
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.12, 0.0, 0.06, 0.22 + pulse * 0.12), true)

	for index in range(8):
		var x := fposmod(float(index * 173) + _pulse_time * 31.0, maxf(viewport_size.x, 1.0))
		var y := fposmod(float(index * 97) + sin(_pulse_time + float(index)) * 35.0, maxf(viewport_size.y, 1.0))
		var center := Vector2(x, y)
		draw_circle(center, 18.0 + pulse * 10.0, Color(0.35, 0.05, 0.18, 0.18))
		draw_line(center + Vector2(-14.0, 0.0), center + Vector2(14.0, 0.0), Color(0.95, 0.35, 0.58, 0.23), 2.0)

## Refreshes whether the hallucination overlay should currently be visible.
func refresh_overlay_state() -> void:
	var next_hallucinating := _read_dao_heart() <= 0.0

	if _hallucinating == next_hallucinating:
		queue_redraw()
		return

	_hallucinating = next_hallucinating
	visible = _hallucinating
	queue_redraw()

## Returns true when Dao Heart collapse visuals are active.
func is_hallucinating() -> bool:
	return _hallucinating

func _read_dao_heart() -> float:
	if _player == null or not _player.has_method("get_survival_stats"):
		return 100.0

	var stats: PlayerSurvivalStats = _player.call("get_survival_stats") as PlayerSurvivalStats

	if stats == null:
		return 100.0

	return stats.dao_heart
